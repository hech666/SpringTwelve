// Adapted from RemoveWidgetBackground 2.1.1. See docs/RemoveWidgetBackground-LICENSE.
#import "AxsWidgetBackgroundSupport.h"
#import "AxsWidgetBackgroundPolicy.h"
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>

static BOOL enabled;
static NSSet<NSString *> *exclusions;
static unsigned systemMajor;
static IMP originalLayout, originalMove, originalDisplay, originalRect;
static char savedColor, savedOpaque, eligibleLayer, pendingRefresh;
static __thread AxsWidgetDrawing *drawing;

static BOOL WidgetScene(UIScene *scene) {
    return [scene isKindOfClass:NSClassFromString(@"CHUISWidgetScene")] ||
        [scene isKindOfClass:NSClassFromString(@"CHUISAvocadoWindowScene")];
}

static BOOL Eligible(UIWindow *window) {
    if (!enabled || !WidgetScene(window.windowScene)) return NO;
    UIWindowScene *scene = window.windowScene;
    NSString *identifier = AxsWidgetIdentifier(scene);
    return identifier && ![exclusions containsObject:identifier];
}

static void UpdateOpacity(CALayer *layer, BOOL active);
static void ScheduleWindowRefresh(UIWindow *window);

static BOOL SetEligibility(CALayer *layer, BOOL active) {
    if (active == [objc_getAssociatedObject(layer, &eligibleLayer) boolValue]) return NO;
    objc_setAssociatedObject(layer, &eligibleLayer, active ? @YES : nil, OBJC_ASSOCIATION_RETAIN);
    return YES;
}

static void UpdateColor(UIView *view, BOOL active, BOOL render) {
    BOOL hosting=[NSStringFromClass(view.class) containsString:@"UIHostingView"];
    UIWindow *window=active ? view.window : nil;
    BOOL surface=active && window && (render || view==window ||
        view==window.rootViewController.viewIfLoaded ||
        (hosting && CGRectContainsRect([view convertRect:view.bounds toView:window],
                                        CGRectInset(window.bounds,1.0,1.0))));
    // Prepare transparent backing before the first display, including worker draws.
    if (surface || objc_getAssociatedObject(view.layer, &savedOpaque))
        UpdateOpacity(view.layer, surface);
    UIColor *old = objc_getAssociatedObject(view, &savedColor);
    if (active && (!hosting || surface)) {
        UIColor *color = view.backgroundColor;
        if (!color || [color isEqual:UIColor.clearColor]) return;
        objc_setAssociatedObject(view, &savedColor, color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        view.backgroundColor = UIColor.clearColor;
    } else if (old) {
        if ([view.backgroundColor isEqual:UIColor.clearColor]) view.backgroundColor = old;
        objc_setAssociatedObject(view, &savedColor, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void ViewChanged(UIView *view, SEL cmd) {
    // The original callback can start a worker draw. Publish the decision
    // before it does, then recheck in case the scene changed during layout.
    BOOL render = [view.layer isKindOfClass:NSClassFromString(@"RBLayer")];
    BOOL initial = render && Eligible(view.window);
    BOOL changed = render && SetEligibility(view.layer, initial);
    if (changed) UpdateOpacity(view.layer, initial);
    IMP original = cmd == @selector(layoutSubviews) ? originalLayout : originalMove;
    ((void (*)(id, SEL))original)(view, cmd);
    BOOL active = Eligible(view.window);
    UpdateColor(view, active, render);
    if (render && (SetEligibility(view.layer, active) || changed)) {
        [view.layer setNeedsDisplay];
        if (active) ScheduleWindowRefresh(view.window);
    }
}

static void UpdateOpacity(CALayer *layer, BOOL active) {
    if (active && layer.opaque) {
        objc_setAssociatedObject(layer, &savedOpaque, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        layer.opaque = NO;
    } else if (!active && objc_getAssociatedObject(layer, &savedOpaque)) {
        if (!layer.opaque) layer.opaque = YES;
        objc_setAssociatedObject(layer, &savedOpaque, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void Display(CALayer *layer, SEL cmd) {
    // A nested non-widget display must not consume its parent's rectangle count.
    AxsWidgetDrawing *parent = drawing;
    AxsWidgetDrawing current = { systemMajor, 0 };
    drawing = NULL;
    @try {
        BOOL active = [objc_getAssociatedObject(layer, &eligibleLayer) boolValue];
        if (NSThread.isMainThread) {
            id delegate = layer.delegate;
            active = [delegate isKindOfClass:UIView.class] && Eligible([(UIView *)delegate window]);
            UpdateOpacity(layer, active);
        }
        if (active) drawing = &current;
        ((void (*)(id, SEL))originalDisplay)(layer, cmd);
    } @finally {
        drawing = parent;
    }
}

static void SetRect(id shape, SEL cmd, CGRect rect) {
    if (AxsWidgetShouldClearRect(drawing, rect.size.width, rect.size.height)) rect = CGRectZero;
    ((void (*)(id, SEL, CGRect))originalRect)(shape, cmd, rect);
}

static void Install(Class cls, SEL sel, IMP hook, IMP *original, const char *arg) {
    if (!*original && AxsWidgetMethodMatches(cls, sel, @encode(void), arg))
        MSHookMessageEx(cls, sel, hook, original);
}

static void InstallRenderer(void) {
    Install(NSClassFromString(@"RBShape"), NSSelectorFromString(@"setRect:"),
            (IMP)SetRect, &originalRect, @encode(CGRect));
    Install(NSClassFromString(@"RBLayer"), @selector(display), (IMP)Display, &originalDisplay, NULL);
    Install(UIView.class, @selector(layoutSubviews), (IMP)ViewChanged, &originalLayout, NULL);
    Install(UIView.class, @selector(didMoveToWindow), (IMP)ViewChanged, &originalMove, NULL);
}

// Record both missing geometry and successful draws on multi-layer widgets.
enum { DrewLayer = 1, WaitingForLayer = 2 };
static unsigned RefreshTree(UIView *view, BOOL active, Class renderLayer) {
    BOOL render = renderLayer && [view.layer isKindOfClass:renderLayer];
    if (render) SetEligibility(view.layer, active);
    UpdateColor(view, active, render);
    unsigned result = 0;
    if (render) {
        [view.layer setNeedsDisplay];
        if (active && originalDisplay && originalRect && !drawing && view.window &&
            view.bounds.size.width > 1 && view.bounds.size.height > 1) {
            [view.layer displayIfNeeded];
            result = DrewLayer;
        } else result = WaitingForLayer;
    }
    for (UIView *child in view.subviews.copy) result |= RefreshTree(child, active, renderLayer);
    return result;
}

// A preference change runs this directly. A layout/move callback enters
// through the main queue so we never recursively lay out its window.
static void PrepareWindow(UIWindow *window, BOOL retry) {
    objc_setAssociatedObject(window, &pendingRefresh, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL active = Eligible(window);
    if (active) {
        // RenderBox may have loaded between the preference change and
        // the first scene attachment without a bundle notification.
        if (!originalDisplay || !originalRect) InstallRenderer();
        UIView *root = window.rootViewController.viewIfLoaded;
        [root setNeedsLayout];
        [window layoutIfNeeded];
        [root layoutIfNeeded];
        active = Eligible(window);
    }
    unsigned result = RefreshTree(window, active, NSClassFromString(@"RBLayer"));
    BOOL missing = active ? result != DrewLayer :
        (enabled && WidgetScene(window.windowScene) && !AxsWidgetIdentifier(window.windowScene));
    // A real attachment takes precedence over the single fallback timer.
    if (retry && missing) {
        NSObject *token = [NSObject new];
        objc_setAssociatedObject(window, &pendingRefresh, token, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UIWindow *weakWindow = window;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            UIWindow *late = weakWindow;
            if (late && objc_getAssociatedObject(late, &pendingRefresh) == token)
                PrepareWindow(late, NO);
        });
    } else objc_setAssociatedObject(window, &pendingRefresh, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void ScheduleWindowRefresh(UIWindow *window) {
    if (!enabled || !WidgetScene(window.windowScene) ||
        [objc_getAssociatedObject(window, &pendingRefresh) isEqual:@YES]) return;
    objc_setAssociatedObject(window, &pendingRefresh, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIWindow *weakWindow = window;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *current = weakWindow;
        if (current && [objc_getAssociatedObject(current, &pendingRefresh) isEqual:@YES])
            PrepareWindow(current, YES);
    });
}

static void RefreshWidgetWindows(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (!WidgetScene(scene)) continue;
        // Also restore original colors for disabled or newly excluded widgets.
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy)
            PrepareWindow(window, YES);
    }
}

static void ReloadRenderer(void) {
    NSDictionary *prefs = AxsWidgetPreferences(YES);
    id global = prefs[@"enabled"], local = prefs[@"widgetEnabled"];
    BOOL next = (!global || ([global respondsToSelector:@selector(boolValue)] && [global boolValue])) &&
                [local respondsToSelector:@selector(boolValue)] && [local boolValue];
    NSSet *nextExclusions = AxsWidgetExclusions(prefs);
    if (enabled == next && [exclusions isEqualToSet:nextExclusions]) return;
    exclusions = nextExclusions;
    enabled = next;
    if (enabled) InstallRenderer();
    if (originalLayout) RefreshWidgetWindows();
}

static void PreferencesChanged(CFNotificationCenterRef center, void *observer, CFStringRef name,
                               const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{ ReloadRenderer(); });
}

__attribute__((constructor)) static void StartWidgetRenderer(void) {
    @autoreleasepool {
        NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
        if (![bundle isEqualToString:@"com.apple.chronod"] &&
            ![bundle hasPrefix:@"com.apple.chrono.WidgetRenderer-"]) return;
        systemMajor = (unsigned)NSProcessInfo.processInfo.operatingSystemVersion.majorVersion;
        dispatch_async(dispatch_get_main_queue(), ^{
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
                PreferencesChanged, CFSTR("com.axs.home-backdrop-glass-test.preferences-changed"),
                NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
            ReloadRenderer();
            [NSNotificationCenter.defaultCenter addObserverForName:UIWindowDidBecomeVisibleNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    if ([note.object isKindOfClass:UIWindow.class]) ScheduleWindowRefresh(note.object);
                }];
            for (NSNotificationName event in @[UISceneWillConnectNotification,
                    UISceneWillEnterForegroundNotification, UISceneDidActivateNotification]) {
                [NSNotificationCenter.defaultCenter addObserverForName:event
                    object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                        if (!enabled || !WidgetScene(note.object)) return;
                        for (UIWindow *window in [(UIWindowScene *)note.object windows])
                            ScheduleWindowRefresh(window);
                    }];
            }
            [NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    if (enabled && (!originalDisplay || !originalRect)) {
                        InstallRenderer();
                        if (originalDisplay && originalRect)
                            dispatch_async(dispatch_get_main_queue(), ^{ if (enabled) RefreshWidgetWindows(); });
                    }
                }];
        });
    }
}
