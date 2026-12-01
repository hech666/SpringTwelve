#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <string.h>
#import "HaogeSpringTwelveBatteryConfig.h"
#import "HaogeSpringTwelveBatteryHooks.h"
#import "HaogeSpringTwelvePreferences.h"
#import "HaogeSpringTwelveBatteryFeature.h"
#if __has_include(<CydiaSubstrate/CydiaSubstrate.h>)
#import <CydiaSubstrate/CydiaSubstrate.h>
#elif __has_include(<substrate.h>)
#import <substrate.h>
#else
extern void MSHookMessageEx(Class, SEL, IMP, IMP *);
#endif

static const void *haoge_springtwelve_battery_gestureKey = &haoge_springtwelve_battery_gestureKey;
static const void *haoge_springtwelve_battery_statusGestureKey = &haoge_springtwelve_battery_statusGestureKey;
static const void *haoge_springtwelve_battery_interactionWasOffKey = &haoge_springtwelve_battery_interactionWasOffKey;
static const void *haoge_springtwelve_battery_gestureUpdatingKey = &haoge_springtwelve_battery_gestureUpdatingKey;
static NSString * const haoge_springtwelve_battery_viewNames[] = {
    @"_UIStatusBarBatteryView", @"STUIStatusBarBatteryView", @"SBStatusBarBatteryView",
    @"_UIStatusBar", @"STUIStatusBar", @"UIStatusBar"
};
enum { HAOGE_BATTERY_CLASS_COUNT = 6, HAOGE_BATTERY_VIEW_CLASS_COUNT = 3, HAOGE_BATTERY_MAX_RETRIES = 30 };

typedef NS_ENUM(NSUInteger, HaogeSpringTwelveBatteryGestureKind) {
    HaogeSpringTwelveBatteryGestureKindBattery,
    HaogeSpringTwelveBatteryGestureKindStatusBar
};

static NSMapTable<UIView *, NSNumber *> *haoge_springtwelve_battery_views;
static NSTimer *haoge_springtwelve_battery_retryTimer;
static NSUInteger haoge_springtwelve_battery_retryCount;
static BOOL haoge_springtwelve_battery_hooksActive;
static BOOL haoge_springtwelve_battery_installing;
static NSMutableArray *haoge_springtwelve_battery_observerTokens;
static Class haoge_springtwelve_battery_hookedClasses[HAOGE_BATTERY_CLASS_COUNT];
static BOOL haoge_springtwelve_battery_hookAttempted[HAOGE_BATTERY_CLASS_COUNT][3];
static BOOL haoge_springtwelve_battery_hookSucceeded[HAOGE_BATTERY_CLASS_COUNT][3];
static IMP haoge_springtwelve_battery_layoutOriginals[HAOGE_BATTERY_CLASS_COUNT];
static IMP haoge_springtwelve_battery_windowOriginals[HAOGE_BATTERY_CLASS_COUNT];
static IMP haoge_springtwelve_battery_pointOriginals[HAOGE_BATTERY_VIEW_CLASS_COUNT];

@interface HaogeSpringTwelveBatteryLongPressTarget : NSObject <UIGestureRecognizerDelegate>
- (void)haoge_springtwelve_battery_handleBatteryLongPress:(UILongPressGestureRecognizer *)recognizer;
- (void)haoge_springtwelve_battery_handleStatusBarLongPress:(UILongPressGestureRecognizer *)recognizer;
@end
static HaogeSpringTwelveBatteryLongPressTarget *haoge_springtwelve_battery_target;

static const void *haoge_springtwelve_battery_keyForKind(HaogeSpringTwelveBatteryGestureKind kind) {
    return kind == HaogeSpringTwelveBatteryGestureKindBattery
        ? haoge_springtwelve_battery_gestureKey : haoge_springtwelve_battery_statusGestureKey;
}
static void haoge_springtwelve_battery_restoreInteractionIfOwned(UIView *view) {
    NSNumber *wasOff = objc_getAssociatedObject(view, haoge_springtwelve_battery_interactionWasOffKey);
    if (!wasOff) return;
    // Restore only our own false->true change; do not overwrite an external off.
    if (!wasOff.boolValue && view.userInteractionEnabled) view.userInteractionEnabled = NO;
    objc_setAssociatedObject(view, haoge_springtwelve_battery_interactionWasOffKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void haoge_springtwelve_battery_removeOwnedGestures(UIView *view) {
    if (!view || objc_getAssociatedObject(view, haoge_springtwelve_battery_gestureUpdatingKey)) return;
    objc_setAssociatedObject(view, haoge_springtwelve_battery_gestureUpdatingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
    UIGestureRecognizer *battery = objc_getAssociatedObject(view, haoge_springtwelve_battery_gestureKey);
    if (battery) {
        [view removeGestureRecognizer:battery];
        objc_setAssociatedObject(view, haoge_springtwelve_battery_gestureKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIGestureRecognizer *status = objc_getAssociatedObject(view, haoge_springtwelve_battery_statusGestureKey);
    if (status) {
        [view removeGestureRecognizer:status];
        objc_setAssociatedObject(view, haoge_springtwelve_battery_statusGestureKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    haoge_springtwelve_battery_restoreInteractionIfOwned(view);
    } @finally {
        objc_setAssociatedObject(view, haoge_springtwelve_battery_gestureUpdatingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
static void haoge_springtwelve_battery_installGesture(UIView *view, HaogeSpringTwelveBatteryGestureKind kind) {
    if (!view || !NSThread.isMainThread) {
        if (view) dispatch_async(dispatch_get_main_queue(), ^{ haoge_springtwelve_battery_installGesture(view, kind); });
        return;
    }
    if (!haoge_springtwelve_battery_hooksActive) return;
    if (!haoge_springtwelve_battery_views)
        haoge_springtwelve_battery_views = [NSMapTable weakToStrongObjectsMapTable];
    NSNumber *knownKind = [haoge_springtwelve_battery_views objectForKey:view];
    if (knownKind && knownKind.unsignedIntegerValue == HaogeSpringTwelveBatteryGestureKindBattery)
        kind = HaogeSpringTwelveBatteryGestureKindBattery;
    [haoge_springtwelve_battery_views setObject:@(kind) forKey:view];
    if (!HaogeSpringTwelveBatteryCanPresent()) {
        haoge_springtwelve_battery_removeOwnedGestures(view);
        return;
    }
    const void *key = haoge_springtwelve_battery_keyForKind(kind);
    if (objc_getAssociatedObject(view, key)) return;
    // Do not turn a noninteractive full status bar into a new touch recipient.
    if (kind == HaogeSpringTwelveBatteryGestureKindStatusBar && !view.userInteractionEnabled) return;
    if (objc_getAssociatedObject(view, haoge_springtwelve_battery_gestureUpdatingKey)) return;
    objc_setAssociatedObject(view, haoge_springtwelve_battery_gestureUpdatingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
    if (!view.userInteractionEnabled) {
        if (!objc_getAssociatedObject(view, haoge_springtwelve_battery_interactionWasOffKey))
            objc_setAssociatedObject(view, haoge_springtwelve_battery_interactionWasOffKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        view.userInteractionEnabled = YES;
    }
    if (!haoge_springtwelve_battery_target) haoge_springtwelve_battery_target = [HaogeSpringTwelveBatteryLongPressTarget new];
    SEL action = kind == HaogeSpringTwelveBatteryGestureKindBattery
        ? @selector(haoge_springtwelve_battery_handleBatteryLongPress:)
        : @selector(haoge_springtwelve_battery_handleStatusBarLongPress:);
    UILongPressGestureRecognizer *gesture = [[UILongPressGestureRecognizer alloc]
        initWithTarget:haoge_springtwelve_battery_target action:action];
    gesture.minimumPressDuration = 0.4;
    // Never cancel or delay the system's touches; status fallback is right-edge gated.
    gesture.cancelsTouchesInView = NO;
    gesture.delaysTouchesBegan = NO;
    gesture.delaysTouchesEnded = NO;
    gesture.delegate = haoge_springtwelve_battery_target;
    objc_setAssociatedObject(view, key, gesture, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [view addGestureRecognizer:gesture];
    } @finally {
        objc_setAssociatedObject(view, haoge_springtwelve_battery_gestureUpdatingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

@implementation HaogeSpringTwelveBatteryLongPressTarget
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if (!haoge_springtwelve_battery_hooksActive || !HaogeSpringTwelveBatteryCanPresent()) return NO;
    UIView *view = gestureRecognizer.view;
    if (!view) return NO;
    if (objc_getAssociatedObject(view, haoge_springtwelve_battery_statusGestureKey) == gestureRecognizer) {
        CGFloat width = CGRectGetWidth(view.bounds);
        if (width <= 0.0) return NO;
        // Preserve the original fallback: only the rightmost 28% is actionable.
        for (UIView *child = touch.view; child; child = child.superview) {
            if (objc_getAssociatedObject(child, haoge_springtwelve_battery_gestureKey)) return NO;
            if (child == view) break;
        }
        CGPoint point = [touch locationInView:view];
        return CGRectContainsPoint(view.bounds, point) && point.x - CGRectGetMinX(view.bounds) > width * 0.72;
    }
    return objc_getAssociatedObject(view, haoge_springtwelve_battery_gestureKey) == gestureRecognizer;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
 shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    (void)gestureRecognizer; (void)otherGestureRecognizer;
    return YES;
}
- (void)haoge_springtwelve_battery_handleBatteryLongPress:(UILongPressGestureRecognizer *)recognizer {
    if (recognizer.state == UIGestureRecognizerStateBegan && haoge_springtwelve_battery_hooksActive && HaogeSpringTwelveBatteryCanPresent())
        HaogeSpringTwelveBatteryOverlayShow();
}
- (void)haoge_springtwelve_battery_handleStatusBarLongPress:(UILongPressGestureRecognizer *)recognizer {
    if (recognizer.state != UIGestureRecognizerStateBegan || !haoge_springtwelve_battery_hooksActive || !HaogeSpringTwelveBatteryCanPresent()) return;
    UIView *view = recognizer.view;
    CGFloat width = CGRectGetWidth(view.bounds);
    CGPoint point = [recognizer locationInView:view];
    if (width <= 0.0 || !CGRectContainsPoint(view.bounds, point) || point.x - CGRectGetMinX(view.bounds) <= width * 0.72) return;
    HaogeSpringTwelveBatteryOverlayShow();
}
@end

static BOOL haoge_springtwelve_battery_hasOurBatteryGesture(UIView *view) {
    return view && objc_getAssociatedObject(view, haoge_springtwelve_battery_gestureKey) != nil;
}
static void haoge_springtwelve_battery_installGestureForClassIndex(UIView *view, NSUInteger index) {
    if (!view) return;
    if (index < HAOGE_BATTERY_VIEW_CLASS_COUNT) {
        // The battery container is more specific than the status-bar fallback.
        UIGestureRecognizer *status = objc_getAssociatedObject(view, haoge_springtwelve_battery_statusGestureKey);
        if (status) {
            [view removeGestureRecognizer:status];
            objc_setAssociatedObject(view, haoge_springtwelve_battery_statusGestureKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        haoge_springtwelve_battery_installGesture(view, HaogeSpringTwelveBatteryGestureKindBattery);
    } else if (!haoge_springtwelve_battery_hasOurBatteryGesture(view)) {
        haoge_springtwelve_battery_installGesture(view, HaogeSpringTwelveBatteryGestureKindStatusBar);
    }
}

#define HAOGE_BATTERY_HOOKS(N) \
static void haoge_springtwelve_battery_layoutHook##N(id self, SEL cmd) { \
    IMP original = haoge_springtwelve_battery_layoutOriginals[N]; \
    if (original) ((void(*)(id,SEL))original)(self,cmd); \
    if (haoge_springtwelve_battery_hooksActive) haoge_springtwelve_battery_installGestureForClassIndex((UIView *)self,N); \
} \
static void haoge_springtwelve_battery_windowHook##N(id self, SEL cmd) { \
    IMP original = haoge_springtwelve_battery_windowOriginals[N]; \
    if (original) ((void(*)(id,SEL))original)(self,cmd); \
    if (haoge_springtwelve_battery_hooksActive && [(UIView *)self window]) haoge_springtwelve_battery_installGestureForClassIndex((UIView *)self,N); \
}
HAOGE_BATTERY_HOOKS(0)
HAOGE_BATTERY_HOOKS(1)
HAOGE_BATTERY_HOOKS(2)
HAOGE_BATTERY_HOOKS(3)
HAOGE_BATTERY_HOOKS(4)
HAOGE_BATTERY_HOOKS(5)
#undef HAOGE_BATTERY_HOOKS

#define HAOGE_BATTERY_POINT_HOOK(N) \
static BOOL haoge_springtwelve_battery_pointHook##N(id self, SEL cmd, CGPoint point, UIEvent *event) { \
    if (haoge_springtwelve_battery_hooksActive && HaogeSpringTwelveBatteryCanPresent() && \
        haoge_springtwelve_battery_hasOurBatteryGesture((UIView *)self)) \
        return CGRectContainsPoint([(UIView *)self bounds], point); \
    IMP original = haoge_springtwelve_battery_pointOriginals[N]; \
    return original ? ((BOOL(*)(id,SEL,CGPoint,UIEvent *))original)(self,cmd,point,event) : NO; \
}
HAOGE_BATTERY_POINT_HOOK(0)
HAOGE_BATTERY_POINT_HOOK(1)
HAOGE_BATTERY_POINT_HOOK(2)
#undef HAOGE_BATTERY_POINT_HOOK

static IMP haoge_springtwelve_battery_replacements[HAOGE_BATTERY_CLASS_COUNT][2] = {
    {(IMP)haoge_springtwelve_battery_layoutHook0,(IMP)haoge_springtwelve_battery_windowHook0},
    {(IMP)haoge_springtwelve_battery_layoutHook1,(IMP)haoge_springtwelve_battery_windowHook1},
    {(IMP)haoge_springtwelve_battery_layoutHook2,(IMP)haoge_springtwelve_battery_windowHook2},
    {(IMP)haoge_springtwelve_battery_layoutHook3,(IMP)haoge_springtwelve_battery_windowHook3},
    {(IMP)haoge_springtwelve_battery_layoutHook4,(IMP)haoge_springtwelve_battery_windowHook4},
    {(IMP)haoge_springtwelve_battery_layoutHook5,(IMP)haoge_springtwelve_battery_windowHook5}
};
static IMP haoge_springtwelve_battery_pointReplacements[HAOGE_BATTERY_VIEW_CLASS_COUNT] = {
    (IMP)haoge_springtwelve_battery_pointHook0,
    (IMP)haoge_springtwelve_battery_pointHook1,
    (IMP)haoge_springtwelve_battery_pointHook2
};

static BOOL haoge_springtwelve_battery_methodHasSelfAndSelector(Method method) {
    if (!method || method_getNumberOfArguments(method) < 2) return NO;
    char selfType[16] = {0}, selectorType[16] = {0};
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, selectorType, sizeof(selectorType));
    return selfType[0] == '@' && selectorType[0] == ':';
}
static BOOL haoge_springtwelve_battery_methodReturnsVoid0(Class cls, SEL selector) {
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || method_getNumberOfArguments(method) != 2 || !haoge_springtwelve_battery_methodHasSelfAndSelector(method)) return NO;
    char result[16] = {0};
    method_getReturnType(method, result, sizeof(result));
    return result[0] == 'v';
}
static BOOL haoge_springtwelve_battery_methodPointInside(Class cls) {
    SEL selector = @selector(pointInside:withEvent:);
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || method_getNumberOfArguments(method) != 4 || !haoge_springtwelve_battery_methodHasSelfAndSelector(method)) return NO;
    char result[16] = {0}, point[128] = {0}, event[32] = {0};
    method_getReturnType(method, result, sizeof(result));
    method_getArgumentType(method, 2, point, sizeof(point));
    method_getArgumentType(method, 3, event, sizeof(event));
    return (result[0] == 'B' || result[0] == 'c') &&
        strcmp(point, @encode(CGPoint)) == 0 && event[0] == '@';
}
static void haoge_springtwelve_battery_hookMethod(Class cls, NSUInteger index, NSUInteger methodIndex,
                                                    SEL selector, IMP replacement, IMP *original,
                                                    BOOL signatureValid) {
    if (!cls || index >= HAOGE_BATTERY_CLASS_COUNT || methodIndex >= 3 ||
        haoge_springtwelve_battery_hookAttempted[index][methodIndex] || !signatureValid) return;
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) return;
    // Do not require direct ownership: MSHookMessageEx installs a class-scoped
    // override for inherited methods; each named class has a distinct wrapper.
    haoge_springtwelve_battery_hookAttempted[index][methodIndex] = YES;
    MSHookMessageEx(cls, selector, replacement, original);
    haoge_springtwelve_battery_hookSucceeded[index][methodIndex] = (*original != NULL);
    // A hook request must never be repeated: an absent original is a failure,
    // not proof that Substrate made no runtime change.
}
static BOOL haoge_springtwelve_battery_installOnClass(Class cls, NSUInteger index) {
    if (!cls || index >= HAOGE_BATTERY_CLASS_COUNT || ![cls isSubclassOfClass:UIView.class]) return NO;
    for (NSUInteger previous = 0; previous < index; previous++) {
        if (haoge_springtwelve_battery_hookedClasses[previous] == cls)
            return haoge_springtwelve_battery_installOnClass(cls, previous);
    }
    if (haoge_springtwelve_battery_hookedClasses[index] && haoge_springtwelve_battery_hookedClasses[index] != cls)
        return NO; // Objective-C classes are not unloaded/replaced in SpringBoard.
    haoge_springtwelve_battery_hookedClasses[index] = cls;
    SEL layout = @selector(layoutSubviews), window = @selector(didMoveToWindow);
    haoge_springtwelve_battery_hookMethod(cls, index, 0, layout,
        haoge_springtwelve_battery_replacements[index][0], &haoge_springtwelve_battery_layoutOriginals[index],
        haoge_springtwelve_battery_methodReturnsVoid0(cls, layout));
    haoge_springtwelve_battery_hookMethod(cls, index, 1, window,
        haoge_springtwelve_battery_replacements[index][1], &haoge_springtwelve_battery_windowOriginals[index],
        haoge_springtwelve_battery_methodReturnsVoid0(cls, window));
    BOOL lifecycleHooked = haoge_springtwelve_battery_hookSucceeded[index][0] || haoge_springtwelve_battery_hookSucceeded[index][1];
    if (index < HAOGE_BATTERY_VIEW_CLASS_COUNT) {
        SEL pointInside = @selector(pointInside:withEvent:);
        haoge_springtwelve_battery_hookMethod(cls, index, 2, pointInside,
            haoge_springtwelve_battery_pointReplacements[index], &haoge_springtwelve_battery_pointOriginals[index],
            haoge_springtwelve_battery_methodPointInside(cls));
    }
    return lifecycleHooked;
}

static void haoge_springtwelve_battery_invalidateRetryTimer(void) {
    [haoge_springtwelve_battery_retryTimer invalidate];
    haoge_springtwelve_battery_retryTimer = nil;
}
static void haoge_springtwelve_battery_installPass(void);
static void haoge_springtwelve_battery_scheduleRetryIfNeeded(BOOL needed) {
    if (!needed || haoge_springtwelve_battery_retryTimer || haoge_springtwelve_battery_retryCount >= HAOGE_BATTERY_MAX_RETRIES) {
        if (!needed) haoge_springtwelve_battery_invalidateRetryTimer();
        return;
    }
    haoge_springtwelve_battery_retryTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:NO
        block:^(__unused NSTimer *timer) {
            NSTimer *firedTimer = haoge_springtwelve_battery_retryTimer;
            [firedTimer invalidate];
            haoge_springtwelve_battery_retryTimer = nil;
            if (!haoge_springtwelve_battery_hooksActive) return;
            haoge_springtwelve_battery_retryCount++;
            haoge_springtwelve_battery_installPass();
        }];
}
static void haoge_springtwelve_battery_installPass(void) {
    if (!haoge_springtwelve_battery_hooksActive || haoge_springtwelve_battery_installing) return;
    haoge_springtwelve_battery_installing = YES;
    BOOL pending = NO;
    for (NSUInteger i = 0; i < HAOGE_BATTERY_CLASS_COUNT; i++) {
        Class cls = objc_getClass(haoge_springtwelve_battery_viewNames[i].UTF8String);
        if (!cls || !haoge_springtwelve_battery_installOnClass(cls, i)) pending = YES;
    }
    haoge_springtwelve_battery_installing = NO;
    haoge_springtwelve_battery_scheduleRetryIfNeeded(pending);
}
static void haoge_springtwelve_battery_hooksBundleDidLoad(__unused NSNotification *note) {
    if (!haoge_springtwelve_battery_hooksActive) return;
    if (haoge_springtwelve_battery_retryCount >= HAOGE_BATTERY_MAX_RETRIES && !haoge_springtwelve_battery_retryTimer)
        haoge_springtwelve_battery_retryCount = 0;
    haoge_springtwelve_battery_installPass();
}
static void haoge_springtwelve_battery_removeObservers(void) {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    for (id token in haoge_springtwelve_battery_observerTokens) [center removeObserver:token];
    [haoge_springtwelve_battery_observerTokens removeAllObjects];
    haoge_springtwelve_battery_observerTokens = nil;
}
static void haoge_springtwelve_battery_installObservers(void) {
    if (haoge_springtwelve_battery_observerTokens) return;
    haoge_springtwelve_battery_observerTokens = [NSMutableArray array];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    id preferencesToken = [center addObserverForName:HaogeSpringTwelvePreferencesChanged object:nil
        queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            if (haoge_springtwelve_battery_hooksActive) HaogeSpringTwelveBatteryRefreshGestures();
        }];
    id bundleToken = [center addObserverForName:NSBundleDidLoadNotification object:nil
        queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            haoge_springtwelve_battery_hooksBundleDidLoad(note);
        }];
    if (preferencesToken) [haoge_springtwelve_battery_observerTokens addObject:preferencesToken];
    if (bundleToken) [haoge_springtwelve_battery_observerTokens addObject:bundleToken];
}

void HaogeSpringTwelveBatteryRefreshGestures(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ HaogeSpringTwelveBatteryRefreshGestures(); });
        return;
    }
    if (!haoge_springtwelve_battery_hooksActive) return;
    for (UIView *view in haoge_springtwelve_battery_views.keyEnumerator.allObjects) {
        HaogeSpringTwelveBatteryGestureKind kind = [[haoge_springtwelve_battery_views objectForKey:view] unsignedIntegerValue];
        haoge_springtwelve_battery_installGesture(view, kind);
    }
}
void HaogeSpringTwelveBatteryInstallHooks(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ HaogeSpringTwelveBatteryInstallHooks(); });
        return;
    }
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
        ![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
    if (haoge_springtwelve_battery_retryCount >= HAOGE_BATTERY_MAX_RETRIES && !haoge_springtwelve_battery_retryTimer)
        haoge_springtwelve_battery_retryCount = 0;
    haoge_springtwelve_battery_hooksActive = YES;
    haoge_springtwelve_battery_installObservers();
    haoge_springtwelve_battery_installPass();
    HaogeSpringTwelveBatteryRefreshGestures();
}
void HaogeSpringTwelveBatteryStopHooks(void) {
    if (!NSThread.isMainThread) {
        dispatch_sync(dispatch_get_main_queue(), ^{ HaogeSpringTwelveBatteryStopHooks(); });
        return;
    }
    haoge_springtwelve_battery_hooksActive = NO;
    haoge_springtwelve_battery_invalidateRetryTimer();
    haoge_springtwelve_battery_retryCount = 0;
    haoge_springtwelve_battery_removeObservers();
    for (UIView *view in haoge_springtwelve_battery_views.keyEnumerator.allObjects)
        haoge_springtwelve_battery_removeOwnedGestures(view);
    // Weak keys only: preserve known views for immediate Stop/Start restoration.
}
