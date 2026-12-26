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
static void ScheduleWindowRefresh(UIWindow *window, BOOL invalidate);

static void UpdateColor(UIView *view, BOOL active) {
    // A background display callback cannot safely query UIKit for its window.
    // Cache the last main-thread decision only on the actual render layer.
    BOOL render=[view.layer isKindOfClass:NSClassFromString(@"RBLayer")];
    BOOL hosting=[NSStringFromClass(view.class) containsString:@"UIHostingView"];
    UIWindow *window=active ? view.window : nil;
    BOOL surface=active && window && (render || view==window ||
        view==window.rootViewController.viewIfLoaded ||
        (hosting && CGRectContainsRect([view convertRect:view.bounds toView:window],
                                        CGRectInset(window.bounds,1.0,1.0))));
    // Prepare transparent backing before the first display, including worker draws.
    if (surface || objc_getAssociatedObject(view.layer, &savedOpaque))
        UpdateOpacity(view.layer, surface);
    if (render && active != [objc_getAssociatedObject(view.layer, &eligibleLayer) boolValue]) {
        objc_setAssociatedObject(view.layer, &eligibleLayer, active ? @YES : nil, OBJC_ASSOCIATION_RETAIN);
        // A late attachment may have drawn before the scene had a widget ID.
        [view.layer setNeedsDisplay];
        // The scene may have become eligible after its activation callback.
        // Defer until this layout/move completes. Coalesce by widget window.
        if (active && window && !drawing) ScheduleWindowRefresh(window, NO);
    }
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

static void Layout(UIView *view, SEL cmd) {
    ((void (*)(id, SEL))originalLayout)(view, cmd);
    UpdateColor(view, Eligible(view.window));
}

static void Moved(UIView *view, SEL cmd) {
    ((void (*)(id, SEL))originalMove)(view, cmd);
    UpdateColor(view, Eligible(view.window));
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
    Install(UIView.class, @selector(layoutSubviews), (IMP)Layout, &originalLayout, NULL);
    Install(UIView.class, @selector(didMoveToWindow), (IMP)Moved, &originalMove, NULL);
}

static void RefreshTree(UIView *view, BOOL active, Class renderLayer, BOOL invalidate) {
    UpdateColor(view, active);
    if (renderLayer && [view.layer isKindOfClass:renderLayer]) {
        UpdateOpacity(view.layer, active);
        if (invalidate) [view.layer setNeedsDisplay];
        // Hidden pages can stay dirty until the first swipe. Commit the new
        // backing while the widget scene is still connected and has geometry.
        if (active && !drawing && view.window &&
            view.bounds.size.width > 1 && view.bounds.size.height > 1)
            [view.layer displayIfNeeded];
    }
    for (UIView *child in view.subviews.copy) RefreshTree(child, active, renderLayer, invalidate);
}

static void PrepareWindow(UIWindow *window, BOOL invalidate) {
    if (!Eligible(window)) return;
    UIView *root = window.rootViewController.viewIfLoaded;
    [root setNeedsLayout];
    [root layoutIfNeeded];
    if (!Eligible(window)) return;
    RefreshTree(window, YES, NSClassFromString(@"RBLayer"), invalidate);
}

// Coalesce visibility and activation for each window. Query eligibility again
// after UIKit has attached the scene, even when the preferences haven't changed.
static void ScheduleWindowRefresh(UIWindow *window, BOOL invalidate) {
    if (!enabled || !WidgetScene(window.windowScene) ||
        objc_getAssociatedObject(window, &pendingRefresh)) return;
    objc_setAssociatedObject(window, &pendingRefresh, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIWindow *weakWindow = window;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *current = weakWindow;
        if (!current) return;
        PrepareWindow(current, invalidate);
        // Keep one trailing pass for a late identifier or replacement layer.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            UIWindow *late = weakWindow;
            if (!late) return;
            // Keep the pending marker through layout so a replacement layer
            // cannot schedule another trailing pass from inside this one.
            @try { PrepareWindow(late, YES); }
            @finally { objc_setAssociatedObject(late, &pendingRefresh, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        });
    });
}

static void RefreshWidgetWindows(void) {
    Class renderLayer = NSClassFromString(@"RBLayer");
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (!WidgetScene(scene)) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            // Draw connected, sized render layers in the preference pass.
            // Windows created later enter the same path through layout/move.
            BOOL active = Eligible(window);
            if (active || (enabled && !AxsWidgetIdentifier(scene))) ScheduleWindowRefresh(window, NO);
            RefreshTree(window, active, renderLayer, YES);
        }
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
                    if ([note.object isKindOfClass:UIWindow.class]) ScheduleWindowRefresh(note.object, YES);
                }];
            for (NSNotificationName event in @[UISceneWillConnectNotification,
                    UISceneWillEnterForegroundNotification, UISceneDidActivateNotification]) {
                [NSNotificationCenter.defaultCenter addObserverForName:event
                    object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                        if (!enabled || !WidgetScene(note.object)) return;
                        for (UIWindow *window in [(UIWindowScene *)note.object windows])
                            ScheduleWindowRefresh(window, YES);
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
