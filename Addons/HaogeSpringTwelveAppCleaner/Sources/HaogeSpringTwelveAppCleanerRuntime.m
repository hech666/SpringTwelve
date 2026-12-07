#import "HaogeSpringTwelveAppCleanerAddon.h"
#import "HaogeSpringTwelveAppCleanerInternal.h"
#import "HaogeSpringTwelveConfig.h"
#import "HaogeSpringTwelvePaths.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <string.h>
#import <stdlib.h>
#import "HaogeSpringTwelveAppCleanerEpoch.h"
extern void MSHookMessageEx(Class, SEL, IMP, IMP *);

static BOOL haoge_springtwelve_appcleaner_ready;
static HaogeSpringTwelveAppCleanerEpoch haoge_springtwelve_appcleaner_epoch;
static NSHashTable<HaogeSpringTwelveAppCleanerCard *> *haoge_springtwelve_appcleaner_cards;
static NSHashTable<HaogeSpringTwelveAppCleanerController *> *haoge_springtwelve_appcleaner_controllers;
static char haoge_springtwelve_appcleaner_cardKey, haoge_springtwelve_appcleaner_controllerKey;
static void (*haoge_springtwelve_appcleaner_originalCardLayout)(id, SEL);
static void (*haoge_springtwelve_appcleaner_originalSetLayout)(id, SEL, id);
static void (*haoge_springtwelve_appcleaner_originalControllerLayout)(id, SEL);
static void (*haoge_springtwelve_appcleaner_originalDisappear)(id, SEL, BOOL);
static void (*haoge_springtwelve_appcleaner_originalWillAppear)(id, SEL, BOOL);
static void (*haoge_springtwelve_appcleaner_originalDidAppear)(id, SEL, BOOL);

static BOOL haoge_springtwelve_appcleaner_diagnosticsAllowed;
void haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagnostic code) {
    // Fixed counters only: no bundle IDs, contact names, paths, images or raw exceptions.
    // Hooks update memory; serialization/writes happen on a serial background queue,
    // at most once per two seconds of event activity, never a recurring timer.
    if (!NSThread.isMainThread || !haoge_springtwelve_appcleaner_diagnosticsAllowed ||
        code >= HaogeSpringTwelveAppCleanerDiagCount) return;
    static unsigned long long counts[HaogeSpringTwelveAppCleanerDiagCount];
    if (counts[code] < 0xffffffffULL) counts[code]++;
    static BOOL pending;
    if (pending) return;
    pending = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2000000000LL), dispatch_get_main_queue(), ^{
        pending = NO;
        if (!haoge_springtwelve_appcleaner_diagnosticsAllowed) return;
        @try {
            NSArray<NSString *> *names = @[@"enabled_request", @"card_layout", @"controller_layout",
                @"will_appear", @"did_appear", @"will_disappear", @"missing_lifecycle_hook", @"not_appeared",
                @"scroll_busy", @"other_gesture_busy", @"layer_unstable", @"occluded_or_clipped",
                @"no_safe_front_card", @"safe_front_card", @"pan_rejected", @"button_visible"];
            NSMutableDictionary *values = [NSMutableDictionary dictionary];
            for (NSUInteger i = 0; i < names.count; i++) values[names[i]] = @(counts[i]);
            NSDictionary *snapshot = @{@"schema":@1, @"candidate":@"fix90-local", @"counters":values,
                @"hooks":@{@"card_layout":@(haoge_springtwelve_appcleaner_originalCardLayout != NULL),
                    @"set_layout":@(haoge_springtwelve_appcleaner_originalSetLayout != NULL),
                    @"controller_layout":@(haoge_springtwelve_appcleaner_originalControllerLayout != NULL),
                    @"will_appear":@(haoge_springtwelve_appcleaner_originalWillAppear != NULL),
                    @"did_appear":@(haoge_springtwelve_appcleaner_originalDidAppear != NULL),
                    @"will_disappear":@(haoge_springtwelve_appcleaner_originalDisappear != NULL)}};
            NSString *preferences = haoge_springtwelve_preferencesPath();
            if (!preferences.isAbsolutePath) return;
            NSString *path = [[preferences stringByDeletingLastPathComponent]
                stringByAppendingPathComponent:@"com.haoge.springtwelve.appcleaner-diagnostics.plist"];
            static dispatch_queue_t writer;
            static dispatch_once_t once;
            dispatch_once(&once, ^{ writer = dispatch_queue_create("com.haoge.springtwelve.appcleaner.diagnostics", DISPATCH_QUEUE_SERIAL); });
            dispatch_async(writer, ^{
                @try {
                    NSData *data = [NSPropertyListSerialization dataWithPropertyList:snapshot
                        format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
                    if (data) [data writeToFile:path options:NSDataWritingAtomic error:NULL];
                } @catch (__unused NSException *exception) { }
            });
        } @catch (__unused NSException *exception) { }
    });
}

static BOOL haoge_springtwelve_appcleaner_process(void) {
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] &&
           [NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"];
}
BOOL haoge_springtwelve_appcleaner_active(void) {
    if (!NSThread.isMainThread || !haoge_springtwelve_appcleaner_ready || !haoge_springtwelve_appcleaner_process()) return NO;
    @try {
        id value = [[HaogeSpringTwelveConfig haoge_springtwelve_shared]
            haoge_springtwelve_valueForKey:@"appSwitcherCleanerEnabled" defaultValue:@NO];
        return haoge_springtwelve_appcleaner_policyCanActivate(haoge_springtwelve_appcleaner_ready,
            haoge_springtwelve_appcleaner_policyEnabled([value isKindOfClass:NSNumber.class],
                [value isKindOfClass:NSNumber.class] ? [value boolValue] : NO),
            haoge_springtwelve_appcleaner_process());
    } @catch (__unused NSException *exception) { return NO; }
}
NSUInteger haoge_springtwelve_appcleaner_generation(void) {
    return (NSUInteger)haoge_springtwelve_appcleaner_epochRead(&haoge_springtwelve_appcleaner_epoch);
}

static const char *haoge_springtwelve_appcleaner_unqualified(const char *type) {
    while (type && *type && strchr("rnNoORV", *type)) type++;
    return type;
}
static BOOL haoge_springtwelve_appcleaner_type(Method method, unsigned index, const char *expected, BOOL result) {
    char *raw = result ? method_copyReturnType(method) : method_copyArgumentType(method, index);
    const char *type = haoge_springtwelve_appcleaner_unqualified(raw);
    BOOL matches = type && (expected[0] == '@' ? (type[0] == '@' && type[1] != '?') : strcmp(type, expected) == 0);
    free(raw);
    return matches;
}
static BOOL haoge_springtwelve_appcleaner_signature(Method method, const char *result,
                                                   unsigned count, const char *argument, const char *last) {
    if (!method || method_getNumberOfArguments(method) != count ||
        !haoge_springtwelve_appcleaner_type(method, 0, result, YES) ||
        !haoge_springtwelve_appcleaner_type(method, 0, "@", NO) ||
        !haoge_springtwelve_appcleaner_type(method, 1, ":", NO)) return NO;
    return (count < 3 || haoge_springtwelve_appcleaner_type(method, 2, argument, NO)) &&
           (count < 4 || haoge_springtwelve_appcleaner_type(method, 3, last, NO));
}
static BOOL haoge_springtwelve_appcleaner_method(id target, const char *name, const char *result,
                                                unsigned count, const char *arg, const char *last) {
    return target && haoge_springtwelve_appcleaner_signature(
        class_getInstanceMethod(object_getClass(target), sel_registerName(name)), result, count, arg, last);
}
id haoge_springtwelve_appcleaner_object(id object, const char *name) {
    if (!haoge_springtwelve_appcleaner_method(object, name, "@", 2, NULL, NULL)) return nil;
    @try { return ((id (*)(id, SEL))objc_msgSend)(object, sel_registerName(name)); }
    @catch (__unused NSException *exception) { return nil; }
}
NSArray *haoge_springtwelve_appcleaner_snapshot(id value) {
    @try {
        NSArray *source = nil;
        if ([value isKindOfClass:NSArray.class]) source = value;
        else if ([value isKindOfClass:NSSet.class]) source = [value allObjects];
        else if ([value isKindOfClass:NSOrderedSet.class]) source = [value array];
        if (!source || source.count > 4096) return nil;
        // Separate storage: never enumerate a mutable private appLayouts/allItems in-place.
        return [[NSArray alloc] initWithArray:source copyItems:NO];
    } @catch (__unused NSException *exception) { return nil; }
}
NSArray<NSString *> *haoge_springtwelve_appcleaner_identifiers(id layout) {
    NSArray *items = haoge_springtwelve_appcleaner_snapshot(haoge_springtwelve_appcleaner_object(layout, "allItems"));
    if (!items.count) return nil;
    NSMutableSet<NSString *> *identifiers = [NSMutableSet set];
    for (id item in items) {
        id identifier = haoge_springtwelve_appcleaner_object(item, "bundleIdentifier");
        if (!haoge_springtwelve_appcleaner_validIdentifier(identifier) ||
            [identifier caseInsensitiveCompare:@"com.apple.springboard"] == NSOrderedSame) return nil;
        [identifiers addObject:[identifier copy]];
    }
    return [identifiers.allObjects sortedArrayUsingSelector:@selector(compare:)];
}
BOOL haoge_springtwelve_appcleaner_canClean(id owner) {
    return haoge_springtwelve_appcleaner_method(owner, "appLayouts", "@", 2, NULL, NULL) &&
        haoge_springtwelve_appcleaner_method(owner, "_itemContainerForAppLayoutIfExists:", "@", 3, "@", NULL) &&
        haoge_springtwelve_appcleaner_method(owner, "killContainer:forReason:", "v", 4, "@", @encode(NSInteger));
}
static BOOL haoge_springtwelve_appcleaner_unlocked(NSArray<NSString *> *identifiers) {
    if (!identifiers.count) return NO;
    HaogeSpringTwelveAppCleanerLockStore *store = [HaogeSpringTwelveAppCleanerLockStore haoge_springtwelve_appcleaner_shared];
    if (![store haoge_springtwelve_appcleaner_ready]) return NO;
    BOOL anyLocked = NO;
    for (NSString *identifier in identifiers) if ([store haoge_springtwelve_appcleaner_locked:identifier]) anyLocked = YES;
    return haoge_springtwelve_appcleaner_policyMayClean(identifiers.count, identifiers != nil, anyLocked, false);
}
void haoge_springtwelve_appcleaner_clean(id owner) {
    if (!haoge_springtwelve_appcleaner_active() || !haoge_springtwelve_appcleaner_canClean(owner) ||
        !haoge_springtwelve_appcleaner_ownerSafe(owner)) return;
    NSArray *layouts = haoge_springtwelve_appcleaner_snapshot(haoge_springtwelve_appcleaner_object(owner, "appLayouts"));
    NSHashTable *seen = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality | NSPointerFunctionsStrongMemory];
    NSUInteger epoch = haoge_springtwelve_appcleaner_generation();
    for (id layout in layouts) {
        if (!haoge_springtwelve_appcleaner_active() || epoch != haoge_springtwelve_appcleaner_generation()) break;
        @try {
            NSArray *identifiers = haoge_springtwelve_appcleaner_identifiers(layout);
            if (!haoge_springtwelve_appcleaner_unlocked(identifiers)) continue;
            if (!haoge_springtwelve_appcleaner_canClean(owner)) break;
            id container = ((id (*)(id, SEL, id))objc_msgSend)(owner,
                sel_registerName("_itemContainerForAppLayoutIfExists:"), layout);
            Class containerClass = NSClassFromString(@"SBFluidSwitcherItemContainer");
            if (!containerClass || ![container isKindOfClass:containerClass] ||
                ![container isKindOfClass:UIView.class] || [seen containsObject:container]) continue;
            // Reject stale/reused containers and changed multi-item layouts before committing.
            if (haoge_springtwelve_appcleaner_object(container, "appLayout") != layout ||
                ![identifiers isEqualToArray:haoge_springtwelve_appcleaner_identifiers(layout)] ||
                !haoge_springtwelve_appcleaner_unlocked(identifiers) || !haoge_springtwelve_appcleaner_active() ||
                !haoge_springtwelve_appcleaner_ownerSafe(owner) ||
                epoch != haoge_springtwelve_appcleaner_generation()) continue;
            [seen addObject:container];
            ((void (*)(id, SEL, id, NSInteger))objc_msgSend)(owner,
                sel_registerName("killContainer:forReason:"), container, (NSInteger)1);
        } @catch (NSException *exception) {
            NSLog(@"[com.haoge.springtwelve.appcleaner] Skipped incompatible layout (%@)", exception.name);
        }
    }
}

void haoge_springtwelve_appcleaner_trackCard(UIView *view) {
    if (!haoge_springtwelve_appcleaner_active() || ![view isKindOfClass:UIView.class]) return;
    haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagCardLayout);
    HaogeSpringTwelveAppCleanerCard *state = objc_getAssociatedObject(view, &haoge_springtwelve_appcleaner_cardKey);
    if (!state) {
        state = [[HaogeSpringTwelveAppCleanerCard alloc] init];
        state->haoge_springtwelve_appcleaner_view = view;
        objc_setAssociatedObject(view, &haoge_springtwelve_appcleaner_cardKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [haoge_springtwelve_appcleaner_cards addObject:state];
    }
    [state haoge_springtwelve_appcleaner_refresh];
}
static HaogeSpringTwelveAppCleanerController *haoge_springtwelve_appcleaner_controllerState(UIViewController *controller) {
    if (!NSThread.isMainThread || ![controller isKindOfClass:UIViewController.class]) return nil;
    HaogeSpringTwelveAppCleanerController *state = objc_getAssociatedObject(controller, &haoge_springtwelve_appcleaner_controllerKey);
    if (!state) {
        state = [[HaogeSpringTwelveAppCleanerController alloc] init];
        // Unknown appearance is unsafe: only an observed viewDidAppear may unlock.
        state->haoge_springtwelve_appcleaner_exiting = YES;
        state->haoge_springtwelve_appcleaner_controller = controller;
        objc_setAssociatedObject(controller, &haoge_springtwelve_appcleaner_controllerKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [haoge_springtwelve_appcleaner_controllers addObject:state];
    }
    return state;
}
BOOL haoge_springtwelve_appcleaner_lifecycleAllows(UIViewController *controller) {
    if (!NSThread.isMainThread) return NO;
    if (!haoge_springtwelve_appcleaner_originalDisappear || !haoge_springtwelve_appcleaner_originalWillAppear ||
        !haoge_springtwelve_appcleaner_originalDidAppear) {
        haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagMissingLifecycle);
        return NO;
    }
    HaogeSpringTwelveAppCleanerController *state = objc_getAssociatedObject(controller, &haoge_springtwelve_appcleaner_controllerKey);
    BOOL allowed = state && !state->haoge_springtwelve_appcleaner_exiting;
    if (!allowed) haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagNotAppeared);
    return allowed;
}
void haoge_springtwelve_appcleaner_trackController(UIViewController *controller) {
    if (!haoge_springtwelve_appcleaner_active()) return;
    haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagControllerLayout);
    HaogeSpringTwelveAppCleanerController *state = haoge_springtwelve_appcleaner_controllerState(controller);
    [state haoge_springtwelve_appcleaner_refresh];
}
void haoge_springtwelve_appcleaner_refreshTracked(void) {
    if (!NSThread.isMainThread || !haoge_springtwelve_appcleaner_ready) return;
    for (HaogeSpringTwelveAppCleanerCard *state in haoge_springtwelve_appcleaner_cards.allObjects) {
        @try { [state haoge_springtwelve_appcleaner_refresh]; }
        @catch (__unused NSException *exception) {
            state->haoge_springtwelve_appcleaner_pan.enabled = NO;
            state->haoge_springtwelve_appcleaner_icon.hidden = YES;
        }
    }
    for (HaogeSpringTwelveAppCleanerController *state in haoge_springtwelve_appcleaner_controllers.allObjects) {
        @try { [state haoge_springtwelve_appcleaner_refresh]; }
        @catch (__unused NSException *exception) { [state haoge_springtwelve_appcleaner_hide]; }
    }
}
// Bounded settle refresh only from enable/didAppear events, never from our own
// layout writes. No display-link/timer and no implicit lifecycle unlocking.
static NSUInteger haoge_springtwelve_appcleaner_settleToken;
static void haoge_springtwelve_appcleaner_settleStep(NSUInteger token, NSUInteger epoch, unsigned remaining) {
    if (!haoge_springtwelve_appcleaner_policySettleCurrent(haoge_springtwelve_appcleaner_active(),
            epoch, haoge_springtwelve_appcleaner_generation(), remaining)) return;
    int64_t delay = (int64_t)(5 - remaining) * 80000000;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, delay), dispatch_get_main_queue(), ^{
        if (token != haoge_springtwelve_appcleaner_settleToken ||
            !haoge_springtwelve_appcleaner_policySettleCurrent(haoge_springtwelve_appcleaner_active(),
                epoch, haoge_springtwelve_appcleaner_generation(), remaining)) return;
        haoge_springtwelve_appcleaner_refreshTracked(); // Cards AND controller after animations settle.
        haoge_springtwelve_appcleaner_settleStep(token, epoch, remaining - 1);
    });
}
static void haoge_springtwelve_appcleaner_scheduleSettle(void) {
    if (!NSThread.isMainThread || !haoge_springtwelve_appcleaner_active()) return;
    haoge_springtwelve_appcleaner_settleStep(++haoge_springtwelve_appcleaner_settleToken,
        haoge_springtwelve_appcleaner_generation(), 4);
}
static void haoge_springtwelve_appcleaner_cardLayout(id self, SEL cmd) {
    haoge_springtwelve_appcleaner_originalCardLayout(self, cmd);
    if (!haoge_springtwelve_appcleaner_active()) return;
    @try { haoge_springtwelve_appcleaner_trackCard(self); }
    @catch (__unused NSException *exception) { }
}
static void haoge_springtwelve_appcleaner_setLayout(id self, SEL cmd, id layout) {
    haoge_springtwelve_appcleaner_originalSetLayout(self, cmd, layout);
    if (!haoge_springtwelve_appcleaner_active()) return;
    @try { haoge_springtwelve_appcleaner_trackCard(self); }
    @catch (__unused NSException *exception) { }
}
static void haoge_springtwelve_appcleaner_controllerLayout(id self, SEL cmd) {
    haoge_springtwelve_appcleaner_originalControllerLayout(self, cmd);
    if (!haoge_springtwelve_appcleaner_active()) return;
    @try { haoge_springtwelve_appcleaner_trackController(self); }
    @catch (__unused NSException *exception) { }
}
static void haoge_springtwelve_appcleaner_lifecycle(id self, BOOL willAppear, BOOL willDisappear, BOOL didAppear) {
    if (!NSThread.isMainThread) return;
    if (willAppear) haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagWillAppear);
    if (willDisappear) haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagWillDisappear);
    if (didAppear) haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagDidAppear);
    @try {
        HaogeSpringTwelveAppCleanerController *state = haoge_springtwelve_appcleaner_controllerState(self);
        if (!state) return;
        state->haoge_springtwelve_appcleaner_exiting = haoge_springtwelve_appcleaner_policyLifecycle(
            state->haoge_springtwelve_appcleaner_exiting, willAppear, willDisappear, didAppear);
        if (willAppear || willDisappear) {
            haoge_springtwelve_appcleaner_epochInvalidate(&haoge_springtwelve_appcleaner_epoch);
            [state haoge_springtwelve_appcleaner_hide];
        } else if (haoge_springtwelve_appcleaner_active()) {
            haoge_springtwelve_appcleaner_refreshTracked();
            haoge_springtwelve_appcleaner_scheduleSettle();
        }
    } @catch (__unused NSException *exception) { }
}
static void haoge_springtwelve_appcleaner_disappear(id self, SEL cmd, BOOL animated) {
    haoge_springtwelve_appcleaner_lifecycle(self, NO, YES, NO);
    haoge_springtwelve_appcleaner_originalDisappear(self, cmd, animated);
}
static void haoge_springtwelve_appcleaner_willAppear(id self, SEL cmd, BOOL animated) {
    haoge_springtwelve_appcleaner_lifecycle(self, YES, NO, NO);
    haoge_springtwelve_appcleaner_originalWillAppear(self, cmd, animated);
}
static void haoge_springtwelve_appcleaner_didAppear(id self, SEL cmd, BOOL animated) {
    haoge_springtwelve_appcleaner_originalDidAppear(self, cmd, animated);
    haoge_springtwelve_appcleaner_lifecycle(self, NO, NO, YES);
}
static BOOL haoge_springtwelve_appcleaner_subclass(Class cls, Class parent) {
    if (!parent) return NO;
    for (Class current = cls; current; current = class_getSuperclass(current)) if (current == parent) return YES;
    return NO;
}
static void haoge_springtwelve_appcleaner_hook(Class cls, const char *name, IMP replacement,
                                             IMP *original, unsigned count, const char *arg) {
    if (!cls || *original) return;
    Method method = class_getInstanceMethod(cls, sel_registerName(name));
    if (!haoge_springtwelve_appcleaner_signature(method, "v", count, arg, NULL) || !method_getImplementation(method)) return;
    MSHookMessageEx(cls, sel_registerName(name), replacement, original);
}
static void haoge_springtwelve_appcleaner_install(void) {
    // Runtime superclass validation: a same-named non-UI class is never hooked.
    Class card = NSClassFromString(@"SBFluidSwitcherItemContainer");
    if (haoge_springtwelve_appcleaner_subclass(card, NSClassFromString(@"UIView"))) {
        haoge_springtwelve_appcleaner_hook(card, "layoutSubviews", (IMP)haoge_springtwelve_appcleaner_cardLayout,
            (IMP *)&haoge_springtwelve_appcleaner_originalCardLayout, 2, NULL);
        haoge_springtwelve_appcleaner_hook(card, "setAppLayout:", (IMP)haoge_springtwelve_appcleaner_setLayout,
            (IMP *)&haoge_springtwelve_appcleaner_originalSetLayout, 3, "@");
    }
    Class controller = NSClassFromString(@"SBFluidSwitcherViewController");
    if (haoge_springtwelve_appcleaner_subclass(controller, NSClassFromString(@"UIViewController"))) {
        haoge_springtwelve_appcleaner_hook(controller, "viewDidLayoutSubviews", (IMP)haoge_springtwelve_appcleaner_controllerLayout,
            (IMP *)&haoge_springtwelve_appcleaner_originalControllerLayout, 2, NULL);
        haoge_springtwelve_appcleaner_hook(controller, "viewWillAppear:", (IMP)haoge_springtwelve_appcleaner_willAppear,
            (IMP *)&haoge_springtwelve_appcleaner_originalWillAppear, 3, @encode(BOOL));
        haoge_springtwelve_appcleaner_hook(controller, "viewDidAppear:", (IMP)haoge_springtwelve_appcleaner_didAppear,
            (IMP *)&haoge_springtwelve_appcleaner_originalDidAppear, 3, @encode(BOOL));
        haoge_springtwelve_appcleaner_hook(controller, "viewWillDisappear:", (IMP)haoge_springtwelve_appcleaner_disappear,
            (IMP *)&haoge_springtwelve_appcleaner_originalDisappear, 3, @encode(BOOL));
    }
}
static void haoge_springtwelve_appcleaner_request(BOOL ready) {
    // Foundation notification callbacks may come from any thread. Invalidate immediately,
    // even if OFF/ON is coalesced before the queued UI refresh can run.
    haoge_springtwelve_appcleaner_epochInvalidate(&haoge_springtwelve_appcleaner_epoch);
    // Always escape loader/notification stack, even when called on main.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!haoge_springtwelve_appcleaner_process()) return;
        if (ready) haoge_springtwelve_appcleaner_ready = YES;
        BOOL enabled = haoge_springtwelve_appcleaner_active();
        haoge_springtwelve_appcleaner_diagnosticsAllowed = enabled;
        if (enabled) {
            haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagEnabled);
            if (!haoge_springtwelve_appcleaner_cards) haoge_springtwelve_appcleaner_cards = [NSHashTable weakObjectsHashTable];
            if (!haoge_springtwelve_appcleaner_controllers) haoge_springtwelve_appcleaner_controllers = [NSHashTable weakObjectsHashTable];
            haoge_springtwelve_appcleaner_install();
        }
        haoge_springtwelve_appcleaner_refreshTracked();
        if (enabled) haoge_springtwelve_appcleaner_scheduleSettle();
    });
}
void haoge_springtwelve_appcleaner_bootstrap(void) {
    if (!haoge_springtwelve_appcleaner_process()) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        for (NSString *name in @[@"UIApplicationDidFinishLaunchingNotification", @"UIApplicationDidBecomeActiveNotification"]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(__unused NSNotification *note) {
                haoge_springtwelve_appcleaner_request(YES);
            }];
        }
        [center addObserverForName:@"com.haoge.springtwelve.preferences-changed" object:nil queue:nil
            usingBlock:^(__unused NSNotification *note) { haoge_springtwelve_appcleaner_request(NO); }];
        [center addObserverForName:haoge_springtwelve_appcleaner_stateChanged object:nil queue:nil
            usingBlock:^(__unused NSNotification *note) {
                dispatch_async(dispatch_get_main_queue(), ^{ haoge_springtwelve_appcleaner_refreshTracked(); });
            }];
        haoge_springtwelve_appcleaner_request(NO);
    });
}
