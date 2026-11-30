// Adapted from the uploaded ActivationSuppressor 1.1.5 semantic reconstruction.
// UI-flow handling only: never changes activation state, accounts, or licensing.
#define HAOGE_SPRINGTWELVE_ACTIVATION_INTERNAL 1
#import "HaogeSpringTwelveActivation.h"
#import "HaogeSpringTwelveSwitches.h"
#import "HaogeSpringTwelvePreferences.h"
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <substrate.h>
#import <stdlib.h>

static IMP haoge_springtwelve_activation_original_decision;
static IMP haoge_springtwelve_activation_original_conditional;
static IMP haoge_springtwelve_activation_original_appear;
static IMP haoge_springtwelve_activation_original_disappear;
static char haoge_springtwelve_activation_pending_key;
static BOOL haoge_springtwelve_activation_started;
static id haoge_springtwelve_activation_bundle_observer;
static id haoge_springtwelve_activation_preferences_observer;
static enum HaogeSpringTwelveActivationProcess haoge_springtwelve_activation_process;

static BOOL haoge_springtwelve_activation_enabled(void) {
    return HaogeSpringTwelveOn(@"suppressActivationPrompt");
}

static BOOL haoge_springtwelve_activation_signature_matches(
    NSMethodSignature *signature, const char *result, const char *argument) {
    if (!signature || signature.numberOfArguments != 3) return NO;
    return haoge_springtwelve_activation_signature_parts_match(
        signature.numberOfArguments, signature.methodReturnType,
        [signature getArgumentTypeAtIndex:0], [signature getArgumentTypeAtIndex:1],
        [signature getArgumentTypeAtIndex:2], result, argument);
}

static BOOL haoge_springtwelve_activation_method_matches(
    Class cls, SEL selector, const char *result, const char *argument) {
    if (!cls || !selector) return NO;
    Method method = class_getInstanceMethod(cls, selector);
    const char *types = method ? method_getTypeEncoding(method) : NULL;
    if (!types) return NO;
    @try {
        return haoge_springtwelve_activation_signature_matches(
            [NSMethodSignature signatureWithObjCTypes:types], result, argument);
    } @catch (NSException *exception) {
        (void)exception;
        return NO;
    }
}

// Substrate handles inherited methods without replacing the superclass method.
// All callers and all mutations of these saved IMPs are on the main queue.
static BOOL haoge_springtwelve_activation_install_method(
    Class cls, SEL selector, IMP replacement, IMP *original,
    const char *result, const char *argument) {
    if (*original) return YES;
    if (!haoge_springtwelve_activation_method_matches(cls, selector, result, argument))
        return NO;
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || method_getImplementation(method) == replacement) return NO;
    MSHookMessageEx(cls, selector, replacement, original);
    if (!*original) {
        NSLog(@"[HaogeSpringTwelveActivation] no original IMP for %@; retry deferred",
              NSStringFromSelector(selector));
        return NO;
    }
    return YES;
}

static BOOL haoge_springtwelve_activation_hook_decision(
    id receiver, SEL command, Class requestedClass) {
    Class target = objc_lookUpClass("BuddyUpdateFinishedController");
    if (haoge_springtwelve_activation_should_skip_setup(
            haoge_springtwelve_activation_enabled(), (__bridge const void *)requestedClass,
            (__bridge const void *)target)) return NO;
    typedef BOOL (*HaogeSpringTwelveActivationOriginal)(id, SEL, Class);
    return ((HaogeSpringTwelveActivationOriginal)
        haoge_springtwelve_activation_original_decision)(receiver, command, requestedClass);
}

static id haoge_springtwelve_activation_hook_conditional(
    id receiver, SEL command, Class requestedClass) {
    Class target = objc_lookUpClass("BuddyUpdateFinishedController");
    if (haoge_springtwelve_activation_should_skip_setup(
            haoge_springtwelve_activation_enabled(), (__bridge const void *)requestedClass,
            (__bridge const void *)target)) return nil;
    typedef id (*HaogeSpringTwelveActivationOriginal)(id, SEL, Class);
    return ((HaogeSpringTwelveActivationOriginal)
        haoge_springtwelve_activation_original_conditional)(receiver, command, requestedClass);
}

static void haoge_springtwelve_activation_install_setup(void) {
    // Select exactly one path. A successfully installed fallback remains selected.
    if (haoge_springtwelve_activation_original_decision ||
        haoge_springtwelve_activation_original_conditional) return;
    if (!objc_lookUpClass("BuddyUpdateFinishedController")) return;
    if (haoge_springtwelve_activation_install_method(
            objc_lookUpClass("BFFFlowStarter"),
            sel_registerName("controllerNeedsToRunForClass:"),
            (IMP)haoge_springtwelve_activation_hook_decision,
            &haoge_springtwelve_activation_original_decision, "B", "#")) return;
    (void)haoge_springtwelve_activation_install_method(
        objc_lookUpClass("BuddyNavigationFlowController"),
        sel_registerName("_createConditionalFlowItemForClass:"),
        (IMP)haoge_springtwelve_activation_hook_conditional,
        &haoge_springtwelve_activation_original_conditional, "@", "#");
}

static BOOL haoge_springtwelve_activation_matches_text(id candidate) {
    if (![candidate isKindOfClass:[NSString class]]) return NO;
    NSString *normalized = [[(NSString *)candidate stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet] lowercaseString];
    NSString *localized = [[[NSBundle mainBundle]
        localizedStringForKey:@"ACTIVATION_REQUIRED" value:@"" table:@"SpringBoard"]
        lowercaseString];
    return haoge_springtwelve_activation_text_matches(
        normalized.UTF8String, localized.UTF8String);
}

static BOOL haoge_springtwelve_activation_dismiss_signature(UIAlertController *alert,
                                                            SEL selector) {
    if (![alert respondsToSelector:selector] ||
        !haoge_springtwelve_activation_method_matches(object_getClass(alert),
                                                     selector, "v", "@")) return NO;
    @try {
        return haoge_springtwelve_activation_signature_matches(
            [alert methodSignatureForSelector:selector], "v", "@");
    } @catch (NSException *exception) {
        (void)exception;
        return NO;
    }
}

static void haoge_springtwelve_activation_inspect_alert(UIAlertController *alert) {
    // Re-read the shared snapshot at execution, not just when work was queued.
    if (!haoge_springtwelve_activation_enabled() ||
        ![alert isKindOfClass:[UIAlertController class]]) return;
    NSArray<UIAlertAction *> *actions = alert.actions;
    if (actions.count != 1) return;
    BOOL textMatched = haoge_springtwelve_activation_matches_text(alert.title) ||
                       haoge_springtwelve_activation_matches_text(alert.message);
    if (!textMatched) return;
    // viewIfLoaded must not cause an unloaded alert view to be loaded.
    BOOL visible = alert.viewIfLoaded.window != nil;
    BOOL dismissing = alert.isBeingDismissed;
    BOOL pending = [objc_getAssociatedObject(alert,
        &haoge_springtwelve_activation_pending_key) boolValue];
    if (!visible || dismissing || pending) return;
    UIAlertAction *action = actions.firstObject;
    BOOL closeTitle = haoge_springtwelve_activation_close_title_matches(
        action.title.lowercaseString.UTF8String);
    if (!closeTitle || !action.enabled) return;
    SEL selector = sel_registerName("_dismissWithAction:");
    BOOL signature = haoge_springtwelve_activation_dismiss_signature(alert, selector);
    if (!haoge_springtwelve_activation_should_dismiss(
            haoge_springtwelve_activation_enabled(), actions.count, textMatched,
            visible, dismissing, pending, closeTitle, action.enabled, signature)) return;
    objc_setAssociatedObject(alert, &haoge_springtwelve_activation_pending_key,
                             @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    typedef void (*HaogeSpringTwelveActivationDismiss)(id, SEL, id);
    // Deliver the exact action owned by the alert; no handler calls or forced hide.
    ((HaogeSpringTwelveActivationDismiss)objc_msgSend)(alert, selector, action);
}

static void haoge_springtwelve_activation_hook_appear(id receiver, SEL command,
                                                    BOOL animated) {
    typedef void (*HaogeSpringTwelveActivationOriginal)(id, SEL, BOOL);
    ((HaogeSpringTwelveActivationOriginal)haoge_springtwelve_activation_original_appear)(
        receiver, command, animated);
    if (!haoge_springtwelve_activation_enabled()) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        haoge_springtwelve_activation_inspect_alert((UIAlertController *)receiver);
    });
}

static void haoge_springtwelve_activation_hook_disappear(id receiver, SEL command,
                                                       BOOL animated) {
    typedef void (*HaogeSpringTwelveActivationOriginal)(id, SEL, BOOL);
    ((HaogeSpringTwelveActivationOriginal)haoge_springtwelve_activation_original_disappear)(
        receiver, command, animated);
    // Purely our own bookkeeping, even if OFF since the close was requested.
    // This does not dismiss anything and permits later reuse of the same alert.
    if (objc_getAssociatedObject(receiver, &haoge_springtwelve_activation_pending_key))
        objc_setAssociatedObject(receiver, &haoge_springtwelve_activation_pending_key,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void haoge_springtwelve_activation_install_springboard(void) {
    Class cls = objc_lookUpClass("UIAlertController");
    SEL appear = sel_registerName("viewDidAppear:");
    SEL disappear = sel_registerName("viewDidDisappear:");
    // Do not install either lifecycle hook against an unrecognized ABI.
    if (!haoge_springtwelve_activation_method_matches(cls, appear, "v", @encode(BOOL)) ||
        !haoge_springtwelve_activation_method_matches(cls, disappear, "v", @encode(BOOL)))
        return;
    if (!haoge_springtwelve_activation_install_method(
            cls, disappear, (IMP)haoge_springtwelve_activation_hook_disappear,
            &haoge_springtwelve_activation_original_disappear, "v", @encode(BOOL))) return;
    (void)haoge_springtwelve_activation_install_method(
        cls, appear, (IMP)haoge_springtwelve_activation_hook_appear,
        &haoge_springtwelve_activation_original_appear, "v", @encode(BOOL));
}

static void haoge_springtwelve_activation_retry_install(void) {
    // Config's notification and bundle notifications are delivered onto mainQueue.
    if (![NSThread isMainThread] || !haoge_springtwelve_activation_enabled()) return;
    @autoreleasepool {
        if (haoge_springtwelve_activation_process == HaogeSpringTwelveActivationProcessSetup)
            haoge_springtwelve_activation_install_setup();
        else if (haoge_springtwelve_activation_process ==
                 HaogeSpringTwelveActivationProcessSpringBoard)
            haoge_springtwelve_activation_install_springboard();
    }
}

void haoge_springtwelve_activation_start(void) {
    // No Objective-C/config/observer work occurs in any non-target process.
    enum HaogeSpringTwelveActivationProcess process =
        haoge_springtwelve_activation_process_kind(getprogname());
    if (process == HaogeSpringTwelveActivationProcessNone) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        @autoreleasepool {
            if (!haoge_springtwelve_activation_started) {
                haoge_springtwelve_activation_started = YES;
                haoge_springtwelve_activation_process = process;
                (void)[HaogeSpringTwelveConfig haoge_springtwelve_shared];
                NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
                haoge_springtwelve_activation_bundle_observer = [center
                    addObserverForName:NSBundleDidLoadNotification object:nil
                    queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                        (void)note;
                        haoge_springtwelve_activation_retry_install();
                    }];
                haoge_springtwelve_activation_preferences_observer = [center
                    addObserverForName:HaogeSpringTwelvePreferencesChanged object:nil
                    queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                        (void)note;
                        haoge_springtwelve_activation_retry_install();
                    }];
            }
            // Deliberately not dispatch_once: unavailable classes can arrive later.
            haoge_springtwelve_activation_retry_install();
        }
    });
}
