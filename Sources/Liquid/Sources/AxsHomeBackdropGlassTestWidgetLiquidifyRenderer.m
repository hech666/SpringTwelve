#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <os/lock.h>
#import <dispatch/dispatch.h>
#import "../Headers/AxsHomeBackdropGlassTestWidgetLiquidifyRectPolicy.h"
#include <math.h>
#include <stdatomic.h>
#include <string.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

/* Liquidify-derived remote widget route. Keep this renderer route separate
 * from the SpringBoard widget-host/controller implementation in Widget.m.
 * The original uses per-window eligibility plus per-RBLayer-display thread
 * state; it does not blanket-hide a content view or zero every large shape. */
static NSString * const AxsLWidgetDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsLWidgetChangedName = @"com.axs.home-backdrop-glass-test.preferences-changed";
static NSString * const AxsLWidgetShouldClearKey = @"liquideffect_widgetShouldClearBackground";
static NSString * const AxsLWidgetDidSkipFirstKey = @"liquideffect_widgetDidSkipFirst";
static NSString * const AxsLWidgetDidSkipFirstNKey = @"liquideffect_widgetDidSkipFirstN";
static NSString * const AxsLWidgetBundleKey = @"liquideffect_widgetBundleIdentifier";
static NSString * const AxsLWidgetExcludedBundlesKey = @"widgetExcludedBundleIdentifiers";
static os_unfair_lock AxsLWidgetExemptionLock = OS_UNFAIR_LOCK_INIT;
static NSSet<NSString *> *AxsLWidgetExemptBundleIdentifiers;

static char AxsLWidgetWindowEnabledKey;
static char AxsLWidgetWindowBundleKey;
static char AxsLWidgetViewOriginalColorKey;
static char AxsLWidgetViewColorRecordedKey;
static NSHashTable<UIView *> *AxsLWidgetTrackedViews;
static atomic_bool AxsLWidgetFeatureEnabled;
static NSInteger AxsLWidgetPlatformMajor;
static BOOL AxsLWidgetWindowFrameHookInstalled;
static BOOL AxsLWidgetWindowSceneHookInstalled;
static BOOL AxsLWidgetWindowSetSceneHookInstalled;
static BOOL AxsLWidgetDidMoveHookInstalled;
static BOOL AxsLWidgetLayoutHookInstalled;
static BOOL AxsLWidgetLayerHookInstalled;
static BOOL AxsLWidgetShapeHookInstalled;
static IMP AxsLWidgetOriginalInitFrame;
static IMP AxsLWidgetOriginalInitWindowScene;
static IMP AxsLWidgetOriginalSetWindowScene;
static IMP AxsLWidgetOriginalDidMoveToWindow;
static IMP AxsLWidgetOriginalLayoutSubviews;
static IMP AxsLWidgetOriginalLayerDisplay;
static IMP AxsLWidgetOriginalShapeSetRect;

static BOOL AxsLWidgetProcessIsRenderer(void) {
    NSString *identifier = NSBundle.mainBundle.bundleIdentifier;
    if ([identifier isEqualToString:@"com.apple.chronod"]) return YES;
    return [identifier hasPrefix:@"com.apple.chrono.WidgetRenderer-"];
}

static NSDictionary *AxsLWidgetPreferenceValues(void) {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsLWidgetDomain];
    [defaults synchronize];
    NSDictionary *values = [defaults persistentDomainForName:AxsLWidgetDomain];
    if ([values isKindOfClass:NSDictionary.class] && values.count > 0) return values;

    /* WidgetRenderer is a separate process/container. RWB 2.1.1 explicitly
     * reopens the absolute preferences plist there; the normal suite lookup
     * can otherwise return an empty domain even though SpringBoard saved it. */
    NSUserDefaults *rendererDefaults = [[NSUserDefaults alloc]
        initWithSuiteName:@"/var/mobile/Library/Preferences/com.axs.home-backdrop-glass-test.plist"];
    [rendererDefaults synchronize];
    values = [rendererDefaults dictionaryRepresentation];
    if ([values isKindOfClass:NSDictionary.class] && values.count > 0) return values;
    values = [NSDictionary dictionaryWithContentsOfFile:
        @"/var/mobile/Library/Preferences/com.axs.home-backdrop-glass-test.plist"];
    return [values isKindOfClass:NSDictionary.class] ? values : @{};
}

static BOOL AxsLWidgetReadEnabled(void) {
    NSDictionary *values = AxsLWidgetPreferenceValues();
    id global = values[@"enabled"];
    id widget = values[@"widgetEnabled"];
    return (!global || [global boolValue]) && widget && [widget boolValue];
}

/* Disabled: the renderer path was clearing the wrong UIView/CALayer
 * backgrounds. Keep widget backgrounds native; the liquid switch still
 * controls the SpringBoard host glass. */
static const BOOL AxsLWidgetBackgroundRemovalEnabled = NO;

static void AxsLWidgetRefreshExemptions(void) {
    NSDictionary *values = AxsLWidgetPreferenceValues();
    id raw = values[AxsLWidgetExcludedBundlesKey];
    NSMutableSet<NSString *> *set = [NSMutableSet set];
    if ([raw isKindOfClass:NSArray.class]) {
        for (id value in (NSArray *)raw) {
            if ([value isKindOfClass:NSString.class] && [value length] > 0)
                [set addObject:value];
        }
    }
    NSSet<NSString *> *snapshot = [set copy];
    os_unfair_lock_lock(&AxsLWidgetExemptionLock);
    AxsLWidgetExemptBundleIdentifiers = snapshot;
    os_unfair_lock_unlock(&AxsLWidgetExemptionLock);
}

static BOOL AxsLWidgetBundleIsExempt(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || identifier.length == 0) return NO;
    os_unfair_lock_lock(&AxsLWidgetExemptionLock);
    NSSet<NSString *> *snapshot = AxsLWidgetExemptBundleIdentifiers;
    BOOL result = [snapshot containsObject:identifier];
    os_unfair_lock_unlock(&AxsLWidgetExemptionLock);
    return result;
}

static BOOL AxsLWidgetEnabledNow(void) {
    return atomic_load_explicit(&AxsLWidgetFeatureEnabled, memory_order_relaxed);
}

static NSString *AxsLWidgetSceneBundleIdentifier(UIScene *scene) {
    if (!scene) return nil;
    @try {
        id widget = [scene valueForKey:@"widget"];
        id identifier = [widget valueForKey:@"extensionBundleIdentifier"];
        if ([identifier isKindOfClass:NSString.class] && [identifier length] > 0)
            return identifier;
    } @catch (__unused NSException *exception) { }
    return nil;
}

/* Liquidify accepts its two concrete widget scenes directly; otherwise it
 * checks that the scene exposes a non-empty widget extension bundle ID. */
static BOOL AxsLWidgetSceneEligible(UIScene *scene, NSString **bundleIdentifier) {
    if (bundleIdentifier) *bundleIdentifier = nil;
    if (!scene) return NO;
    BOOL knownWidgetScene = NO;
    for (Class cls = object_getClass(scene); cls; cls = class_getSuperclass(cls)) {
        NSString *name = NSStringFromClass(cls);
        if ([name isEqualToString:@"CHUISWidgetScene"] ||
            [name isEqualToString:@"CHUISAvocadoWindowScene"]) {
            knownWidgetScene = YES;
            break;
        }
    }
    NSString *identifier = AxsLWidgetSceneBundleIdentifier(scene);
    if (bundleIdentifier) *bundleIdentifier = identifier;
    return knownWidgetScene || identifier.length > 0;
}

static BOOL AxsLWidgetWindowMarked(UIWindow *window) {
    return [objc_getAssociatedObject(window, &AxsLWidgetWindowEnabledKey) boolValue];
}

static NSString *AxsLWidgetWindowBundleIdentifier(UIWindow *window) {
    id identifier = objc_getAssociatedObject(window, &AxsLWidgetWindowBundleKey);
    return [identifier isKindOfClass:NSString.class] ? identifier : nil;
}

static void AxsLWidgetRestoreViewsForWindow(UIWindow *window);

static void AxsLWidgetSetWindowState(UIWindow *window, UIScene *scene) {
    if (!window) return;
    NSString *identifier = nil;
    BOOL eligible = AxsLWidgetEnabledNow() &&
        AxsLWidgetSceneEligible(scene ?: window.windowScene, &identifier);
    objc_setAssociatedObject(window, &AxsLWidgetWindowEnabledKey, @(eligible),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(window, &AxsLWidgetWindowBundleKey,
                             eligible ? identifier : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!eligible) AxsLWidgetRestoreViewsForWindow(window);
}

static BOOL AxsLWidgetIsHostingView(UIView *view) {
    NSString *name = NSStringFromClass(object_getClass(view));
    return [name rangeOfString:@"UIHostingView"].location != NSNotFound;
}

static NSArray<NSString *> *AxsLWidgetExcludedClassNames(void) {
    static NSArray<NSString *> *needles;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        needles = @[@"UIKB", @"UIKeyboard", @"UIInputSet", @"UITextEffects",
                    @"UIRemoteKeyboard", @"UIPeripheralHost", @"SBWidgetIcon"];
    });
    return needles;
}

static BOOL AxsLWidgetClassIsExcluded(Class cls) {
    NSArray<NSString *> *needles = AxsLWidgetExcludedClassNames();
    for (Class current = cls; current; current = class_getSuperclass(current)) {
        NSString *name = NSStringFromClass(current);
        for (NSString *needle in needles)
            if ([name rangeOfString:needle].location != NSNotFound) return YES;
    }
    return NO;
}

static BOOL AxsLWidgetIsExcludedView(UIView *view) {
    /* Exact Liquidify keyboard ancestry filter plus its SBWidgetIcon guard. */
    for (UIView *cursor = view; cursor; cursor = cursor.superview)
        if (AxsLWidgetClassIsExcluded(object_getClass(cursor))) return YES;
    UIWindow *window = view.window;
    if (AxsLWidgetClassIsExcluded(object_getClass(window))) return YES;
    if (window.windowScene && AxsLWidgetClassIsExcluded(object_getClass(window.windowScene))) return YES;
    return NO;
}

static void AxsLWidgetRestoreViewColor(UIView *view) {
    if (!view || !objc_getAssociatedObject(view, &AxsLWidgetViewColorRecordedKey)) return;
    id original = objc_getAssociatedObject(view, &AxsLWidgetViewOriginalColorKey);
    if ([view.backgroundColor isEqual:UIColor.clearColor])
        view.backgroundColor = original == [NSNull null] ? nil : original;
    objc_setAssociatedObject(view, &AxsLWidgetViewOriginalColorKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(view, &AxsLWidgetViewColorRecordedKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void AxsLWidgetRestoreViewsForWindow(UIWindow *window) {
    if (!window || !AxsLWidgetTrackedViews) return;
    for (UIView *view in AxsLWidgetTrackedViews.allObjects) {
        if (view == window || view.window == window || !view.window)
            AxsLWidgetRestoreViewColor(view);
    }
}

static void AxsLWidgetClearEligibleViewBackground(UIView *view) {
    if (!AxsLWidgetBackgroundRemovalEnabled) return;
    if (!view || AxsLWidgetIsHostingView(view) || AxsLWidgetIsExcludedView(view)) return;
    UIWindow *window = view.window;
    if (!window || !AxsLWidgetWindowMarked(window)) return;
    if (!objc_getAssociatedObject(view, &AxsLWidgetViewColorRecordedKey)) {
        objc_setAssociatedObject(view, &AxsLWidgetViewOriginalColorKey,
                                 view.backgroundColor ?: (id)[NSNull null],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &AxsLWidgetViewColorRecordedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (![view.backgroundColor isEqual:UIColor.clearColor]) {
        /* A native renderer re-applied its color; retain that newest baseline. */
        objc_setAssociatedObject(view, &AxsLWidgetViewOriginalColorKey,
                                 view.backgroundColor ?: (id)[NSNull null],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    view.backgroundColor = UIColor.clearColor;
    if (!AxsLWidgetTrackedViews) AxsLWidgetTrackedViews = [NSHashTable weakObjectsHashTable];
    [AxsLWidgetTrackedViews addObject:view];
}

static void AxsLWidgetRefreshWindows(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsLWidgetRefreshWindows(); });
        return;
    }
    BOOL enabled = AxsLWidgetReadEnabled();
    AxsLWidgetRefreshExemptions();
    atomic_store_explicit(&AxsLWidgetFeatureEnabled, enabled, memory_order_relaxed);
    UIApplication *application = UIApplication.sharedApplication;
    for (UIScene *scene in application.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            NSString *identifier = nil;
            BOOL eligible = enabled && AxsLWidgetSceneEligible(scene, &identifier);
            objc_setAssociatedObject(window, &AxsLWidgetWindowEnabledKey, @(eligible),
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(window, &AxsLWidgetWindowBundleKey,
                                     eligible ? identifier : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (!eligible) AxsLWidgetRestoreViewsForWindow(window);
        }
    }
    if (!enabled) {
        for (UIView *view in AxsLWidgetTrackedViews.allObjects)
            AxsLWidgetRestoreViewColor(view);
    }
}

static UIWindow *AxsLWidgetInitWithFrame(UIWindow *self, SEL _cmd, CGRect frame) {
    UIWindow *result = ((UIWindow *(*)(id, SEL, CGRect))AxsLWidgetOriginalInitFrame)(self, _cmd, frame);
    if (result) AxsLWidgetSetWindowState(result, result.windowScene);
    return result;
}

static UIWindow *AxsLWidgetInitWithWindowScene(UIWindow *self, SEL _cmd, UIScene *scene) {
    UIWindow *result = ((UIWindow *(*)(id, SEL, id))AxsLWidgetOriginalInitWindowScene)(self, _cmd, scene);
    if (result) AxsLWidgetSetWindowState(result, scene);
    return result;
}

static void AxsLWidgetSetWindowScene(UIWindow *self, SEL _cmd, UIScene *scene) {
    ((void (*)(id, SEL, id))AxsLWidgetOriginalSetWindowScene)(self, _cmd, scene);
    AxsLWidgetSetWindowState(self, scene);
}

static void AxsLWidgetDidMoveToWindow(UIView *self, SEL _cmd) {
    ((void (*)(id, SEL))AxsLWidgetOriginalDidMoveToWindow)(self, _cmd);
    UIWindow *window = self.window;
    if (AxsLWidgetEnabledNow() && window && AxsLWidgetWindowMarked(window) &&
        !AxsLWidgetIsHostingView(self) && !AxsLWidgetIsExcludedView(self))
        AxsLWidgetClearEligibleViewBackground(self);
    else
        AxsLWidgetRestoreViewColor(self);
}

static void AxsLWidgetLayoutSubviews(UIView *self, SEL _cmd) {
    ((void (*)(id, SEL))AxsLWidgetOriginalLayoutSubviews)(self, _cmd);
    UIWindow *window = self.window;
    if (AxsLWidgetEnabledNow() && window && AxsLWidgetWindowMarked(window) &&
        !AxsLWidgetIsHostingView(self) && !AxsLWidgetIsExcludedView(self))
        AxsLWidgetClearEligibleViewBackground(self);
    else
        AxsLWidgetRestoreViewColor(self);
}

static void AxsLWidgetLayerDisplay(CALayer *self, SEL _cmd) {
    if (!AxsLWidgetBackgroundRemovalEnabled) {
        ((void (*)(id, SEL))AxsLWidgetOriginalLayerDisplay)(self, _cmd);
        return;
    }
    id delegate = self.delegate;
    UIView *view = [delegate isKindOfClass:UIView.class] ? delegate : nil;
    UIWindow *window = view.window;
    NSString *widgetBundle = AxsLWidgetWindowBundleIdentifier(window) ?: @"<widget>";
    if (!AxsLWidgetEnabledNow() || !window || !AxsLWidgetWindowMarked(window) ||
        AxsLWidgetIsExcludedView(view)) {
        ((void (*)(id, SEL))AxsLWidgetOriginalLayerDisplay)(self, _cmd);
        return;
    }

    NSMutableDictionary *threadDictionary = NSThread.currentThread.threadDictionary;
    id oldClear = threadDictionary[AxsLWidgetShouldClearKey];
    id oldFirst = threadDictionary[AxsLWidgetDidSkipFirstKey];
    id oldFirstN = threadDictionary[AxsLWidgetDidSkipFirstNKey];
    id oldBundle = threadDictionary[AxsLWidgetBundleKey];
    threadDictionary[AxsLWidgetShouldClearKey] = @YES;
    [threadDictionary removeObjectForKey:AxsLWidgetDidSkipFirstKey];
    [threadDictionary removeObjectForKey:AxsLWidgetDidSkipFirstNKey];
    threadDictionary[AxsLWidgetBundleKey] = widgetBundle;
    if (@available(iOS 17.0, *)) {
        /* RWB 2.1.1 makes the widget render layer non-opaque before display;
         * clearing only RBShape geometry is insufficient on this renderer. */
        if (self.opaque) self.opaque = NO;
    }
    @try {
        ((void (*)(id, SEL))AxsLWidgetOriginalLayerDisplay)(self, _cmd);
    } @finally {
        if (oldClear) threadDictionary[AxsLWidgetShouldClearKey] = oldClear;
        else [threadDictionary removeObjectForKey:AxsLWidgetShouldClearKey];
        if (oldFirst) threadDictionary[AxsLWidgetDidSkipFirstKey] = oldFirst;
        else [threadDictionary removeObjectForKey:AxsLWidgetDidSkipFirstKey];
        if (oldFirstN) threadDictionary[AxsLWidgetDidSkipFirstNKey] = oldFirstN;
        else [threadDictionary removeObjectForKey:AxsLWidgetDidSkipFirstNKey];
        if (oldBundle) threadDictionary[AxsLWidgetBundleKey] = oldBundle;
        else [threadDictionary removeObjectForKey:AxsLWidgetBundleKey];
    }
}

static BOOL AxsLWidgetShapeShouldPassOriginal(CGRect rect, NSMutableDictionary *threadDictionary) {
    if (!AxsLWidgetBackgroundRemovalEnabled) return YES;
    if (!AxsLWidgetEnabledNow() || ![threadDictionary[AxsLWidgetShouldClearKey] boolValue]) return YES;
    NSString *widgetBundle = threadDictionary[AxsLWidgetBundleKey];
    if (![widgetBundle isKindOfClass:NSString.class]) return YES;
    if (AxsLWidgetBundleIsExempt(widgetBundle)) return YES;
    /* A native view/background may update on a worker thread during teardown. */
    return !AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(
        rect.size.width, rect.size.height);
}

static void AxsLWidgetShapeSetRect(id self, SEL _cmd, CGRect rect) {
    NSMutableDictionary *threadDictionary = NSThread.currentThread.threadDictionary;
    if (AxsLWidgetShapeShouldPassOriginal(rect, threadDictionary)) {
        ((void (*)(id, SEL, CGRect))AxsLWidgetOriginalShapeSetRect)(self, _cmd, rect);
        return;
    }

    unsigned ordinal = 1;
    NSInteger major = AxsLWidgetPlatformMajor;
    if (major >= 17) {
        NSInteger count = [threadDictionary[AxsLWidgetDidSkipFirstNKey] integerValue] + 1;
        threadDictionary[AxsLWidgetDidSkipFirstNKey] = @(count);
        ordinal = (unsigned)count;
    } else if (major >= 16) {
        if (![threadDictionary[AxsLWidgetDidSkipFirstKey] boolValue]) {
            threadDictionary[AxsLWidgetDidSkipFirstKey] = @YES;
            ordinal = 1;
        } else {
            ordinal = 2;
        }
    }
    CGRect forwarded = AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(major, ordinal) ?
        CGRectZero : rect;
    ((void (*)(id, SEL, CGRect))AxsLWidgetOriginalShapeSetRect)(self, _cmd, forwarded);
}

static const char *AxsLWidgetUnqualify(const char *type) {
    while (type && strchr("rnNoORV", *type)) ++type;
    return type;
}

static BOOL AxsLWidgetMethodSignatureMatches(Method method, const char *returnType,
                                              NSUInteger argumentCount,
                                              const char *argumentType) {
    if (!method) return NO;
    NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    const char *result = AxsLWidgetUnqualify(signature.methodReturnType);
    if (!result || result[0] != returnType[0] || signature.numberOfArguments != argumentCount) return NO;
    if (argumentType) {
        const char *argument = AxsLWidgetUnqualify([signature getArgumentTypeAtIndex:2]);
        if (!argument || strcmp(argument, argumentType) != 0) return NO;
    }
    return YES;
}

static BOOL AxsLWidgetHook(Class cls, SEL selector, IMP replacement, IMP *original,
                           const char *returnType, NSUInteger argumentCount,
                           const char *argumentType) {
    if (!cls || !replacement || !original) return NO;
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || !method_getImplementation(method) ||
        !AxsLWidgetMethodSignatureMatches(method, returnType, argumentCount, argumentType)) return NO;
    MSHookMessageEx(cls, selector, replacement, original);
    return *original != NULL;
}

static void AxsLWidgetInstall(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsLWidgetInstall(); });
        return;
    }
    if (!AxsLWidgetProcessIsRenderer()) return;
    Class windowClass = objc_getClass("UIWindow");
    if (!AxsLWidgetWindowFrameHookInstalled)
        AxsLWidgetWindowFrameHookInstalled = AxsLWidgetHook(windowClass, @selector(initWithFrame:),
            (IMP)AxsLWidgetInitWithFrame, &AxsLWidgetOriginalInitFrame, "@", 3, @encode(CGRect));
    if (!AxsLWidgetWindowSceneHookInstalled)
        AxsLWidgetWindowSceneHookInstalled = AxsLWidgetHook(windowClass, @selector(initWithWindowScene:),
            (IMP)AxsLWidgetInitWithWindowScene, &AxsLWidgetOriginalInitWindowScene, "@", 3, "@");
    if (!AxsLWidgetWindowSetSceneHookInstalled)
        AxsLWidgetWindowSetSceneHookInstalled = AxsLWidgetHook(windowClass, @selector(setWindowScene:),
            (IMP)AxsLWidgetSetWindowScene, &AxsLWidgetOriginalSetWindowScene, "v", 3, "@");
    Class viewClass = objc_getClass("UIView");
    if (!AxsLWidgetDidMoveHookInstalled)
        AxsLWidgetDidMoveHookInstalled = AxsLWidgetHook(viewClass, @selector(didMoveToWindow),
            (IMP)AxsLWidgetDidMoveToWindow, &AxsLWidgetOriginalDidMoveToWindow, "v", 2, NULL);
    if (!AxsLWidgetLayoutHookInstalled)
        AxsLWidgetLayoutHookInstalled = AxsLWidgetHook(viewClass, @selector(layoutSubviews),
            (IMP)AxsLWidgetLayoutSubviews, &AxsLWidgetOriginalLayoutSubviews, "v", 2, NULL);
    if (!AxsLWidgetLayerHookInstalled)
        AxsLWidgetLayerHookInstalled = AxsLWidgetHook(objc_getClass("RBLayer"), @selector(display),
            (IMP)AxsLWidgetLayerDisplay, &AxsLWidgetOriginalLayerDisplay, "v", 2, NULL);
    if (!AxsLWidgetShapeHookInstalled)
        AxsLWidgetShapeHookInstalled = AxsLWidgetHook(objc_getClass("RBShape"), @selector(setRect:),
            (IMP)AxsLWidgetShapeSetRect, &AxsLWidgetOriginalShapeSetRect,
            "v", 3, @encode(CGRect));
    AxsLWidgetRefreshWindows();
}

static void AxsLWidgetPreferenceChanged(CFNotificationCenterRef center, void *observer,
                                        CFStringRef name, const void *object,
                                        CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    dispatch_async(dispatch_get_main_queue(), ^{ AxsLWidgetRefreshWindows(); });
}

__attribute__((constructor)) static void AxsLWidgetInitialize(void) {
    if (!AxsLWidgetProcessIsRenderer()) return;
    AxsLWidgetPlatformMajor = NSProcessInfo.processInfo.operatingSystemVersion.majorVersion;
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        AxsLWidgetPreferenceChanged, (__bridge CFStringRef)AxsLWidgetChangedName, NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsLWidgetRefreshWindows();
        AxsLWidgetInstall();
        [[NSNotificationCenter defaultCenter] addObserverForName:NSBundleDidLoadNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                AxsLWidgetInstall();
            }];
    });
}
