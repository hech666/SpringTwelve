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
static char savedColor, savedOpaque, eligibleLayer;
static __thread AxsWidgetDrawing *drawing;

static BOOL Eligible(UIWindow *window) {
    if (!enabled || !window) return NO;
    UIWindowScene *scene = window.windowScene;
    if (![scene isKindOfClass:NSClassFromString(@"CHUISWidgetScene")] &&
        ![scene isKindOfClass:NSClassFromString(@"CHUISAvocadoWindowScene")]) return NO;
    NSString *identifier = AxsWidgetIdentifier(scene);
    return identifier && ![exclusions containsObject:identifier];
}

static void UpdateOpacity(CALayer *layer, BOOL active);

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
    if (render) {
        objc_setAssociatedObject(view.layer, &eligibleLayer, active ? @YES : nil, OBJC_ASSOCIATION_RETAIN);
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
    // Keep RBShape geometry intact. Clearing these rectangles causes the
    // widget host to composite a black fill above the liquid-glass backdrop.
    Install(NSClassFromString(@"RBLayer"), @selector(display), (IMP)Display, &originalDisplay, NULL);
    Install(UIView.class, @selector(layoutSubviews), (IMP)Layout, &originalLayout, NULL);
    Install(UIView.class, @selector(didMoveToWindow), (IMP)Moved, &originalMove, NULL);
}

static void RefreshTree(UIView *view, BOOL active, Class renderLayer) {
    UpdateColor(view, active);
    if (renderLayer && [view.layer isKindOfClass:renderLayer]) {
        UpdateOpacity(view.layer, active);
        [view.layer setNeedsDisplay];
    }
    for (UIView *child in view.subviews.copy) RefreshTree(child, active, renderLayer);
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
    if (!originalLayout) return;
    Class renderLayer = NSClassFromString(@"RBLayer");
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows)
            RefreshTree(window, Eligible(window), renderLayer);
    }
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
            [NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    if (enabled && (!originalDisplay || !originalRect)) InstallRenderer();
                }];
        });
    }
}
