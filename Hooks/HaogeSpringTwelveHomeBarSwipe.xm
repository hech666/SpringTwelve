// Block horizontal home-edge recognition before a card transition can begin.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <string.h>
#import "HaogeSpringTwelveSwitches.h"
#import "HaogeSpringTwelveHomeBarSwipePolicy.h"

static BOOL HaogeSpringTwelveHomeBarSwipeMethodMatches(Class target) {
    if (!target || sizeof(NSInteger) != 8 || sizeof(void *) != 8) return NO;
    Method method = class_getInstanceMethod(target, NSSelectorFromString(@"currentFinalDestination"));
    // Only self and _cmd: never install against an argument-bearing or changed ABI.
    if (!method || method_getNumberOfArguments(method) != 2) return NO;
    char returnType[8] = {0};
    method_getReturnType(method, returnType, sizeof(returnType));
    BOOL signed64 = (strcmp(returnType, "q") == 0 && sizeof(long long) == 8) ||
                    (strcmp(returnType, "l") == 0 && sizeof(long) == 8);
    if (!signed64) return NO;
    char selfType[8] = {0}, selectorType[8] = {0};
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, selectorType, sizeof(selectorType));
    return strcmp(selfType, "@") == 0 && strcmp(selectorType, ":") == 0;
}

static BOOL HaogeSpringTwelveHomeBarPanMethodMatches(Class target) {
    if (!target || ![target isSubclassOfClass:UIPanGestureRecognizer.class]) return NO;
    Method method = class_getInstanceMethod(target, NSSelectorFromString(@"_shouldBegin"));
    if (!method || method_getNumberOfArguments(method) != 2) return NO;
    char result[8] = {0}, selfType[8] = {0}, selectorType[8] = {0};
    method_getReturnType(method, result, sizeof(result));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, selectorType, sizeof(selectorType));
    return (strcmp(result, "B") == 0 || strcmp(result, "c") == 0) &&
        strcmp(selfType, "@") == 0 && strcmp(selectorType, ":") == 0;
}

%group HaogeSpringTwelveHomeBarPan
%hook SBHomeGesturePanGestureRecognizer

- (BOOL)_shouldBegin {
    BOOL allowed = %orig;
    if (!allowed || !HaogeSpringTwelveOn(@"disableBottomHomeBarSwipe")) return allowed;
    UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)self;
    CGPoint movement = [pan translationInView:pan.view];
    CGPoint velocity = [pan velocityInView:pan.view];
    // Do not start and then cancel the gesture: that would still animate a bounce.
    if (haoge_springtwelve_homeBarRejectHorizontal(true, movement.x, movement.y,
                                                  velocity.x, velocity.y)) return NO;
    return allowed;
}

%end
%end

%group HaogeSpringTwelveHomeBarSwipe
%hook SBHomeGestureFinalDestinationSwitcherModifier

- (NSInteger)currentFinalDestination {
    NSInteger destination = %orig;
    if (HaogeSpringTwelveOn(@"disableBottomHomeBarSwipe") &&
        (destination == 1 || destination == 2)) {
        return 0;
    }
    return destination;
}

%end
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
            ![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
        // Each compatibility guard is independent. A changed private API must
        // not disable the other, already-supported protection.
        Class pan = NSClassFromString(@"SBHomeGesturePanGestureRecognizer");
        if (HaogeSpringTwelveHomeBarPanMethodMatches(pan)) {
            %init(HaogeSpringTwelveHomeBarPan);
        }
        Class target = NSClassFromString(@"SBHomeGestureFinalDestinationSwitcherModifier");
        if (HaogeSpringTwelveHomeBarSwipeMethodMatches(target)) {
            // Registration stays independent of the current setting snapshot.
            %init(HaogeSpringTwelveHomeBarSwipe);
        }
    }
}
