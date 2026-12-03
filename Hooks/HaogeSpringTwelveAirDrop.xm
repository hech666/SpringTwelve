// Semantic reconstruction of user-supplied HideAirDrop 1.1.0, not author source.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <string.h>
#import "HaogeSpringTwelveSwitches.h"
#import "HaogeSpringTwelveAirDropPolicy.h"

@interface UISUIActivityViewControllerConfiguration : NSObject
- (void)setShouldSkipPeopleSuggestions:(BOOL)skip;
@end

static BOOL HaogeSpringTwelveAirDropTypeMatches(const char *actual, char expected) {
    while (*actual && strchr("rnNoORV", *actual)) actual++;
    if (expected == '@') return actual[0] == '@';
    if (expected == 'b') return (actual[0] == 'B' || actual[0] == 'c') && !actual[1];
    return actual[0] == expected && !actual[1];
}

static BOOL HaogeSpringTwelveAirDropMethodMatches(
    Class cls, const char *name, char result, const char *arguments) {
    Method method = cls ? class_getInstanceMethod(cls, sel_registerName(name)) : NULL;
    if (!method || method_getNumberOfArguments(method) != strlen(arguments) + 2) return NO;
    char type[64] = {0};
    method_getReturnType(method, type, sizeof(type));
    if (!HaogeSpringTwelveAirDropTypeMatches(type, result)) return NO;
    method_getArgumentType(method, 0, type, sizeof(type));
    if (strcmp(type, "@")) return NO;
    method_getArgumentType(method, 1, type, sizeof(type));
    if (strcmp(type, ":")) return NO;
    for (unsigned int i = 0; i < strlen(arguments); i++) {
        method_getArgumentType(method, i + 2, type, sizeof(type));
        if (!HaogeSpringTwelveAirDropTypeMatches(type, arguments[i])) return NO;
    }
    return YES;
}

static BOOL HaogeSpringTwelveAirDropEnabled(void) {
    return HaogeSpringTwelveOn(@"hideAirDrop");
}

static void HaogeSpringTwelveAirDropApply(UIActivityViewController *controller) {
    if (!controller || !HaogeSpringTwelveAirDropEnabled()) return;
    controller.excludedActivityTypes = haoge_springtwelve_airDropExclusions(
        controller.excludedActivityTypes, UIActivityTypeAirDrop, YES);
}

%group HaogeSpringTwelveAirDropActivity
%hook UIActivityViewController

- (id)initWithActivityItems:(NSArray *)items applicationActivities:(NSArray *)activities {
    id controller = %orig;
    HaogeSpringTwelveAirDropApply(controller);
    return controller;
}

- (id)initWithActivityItemsConfiguration:(id<UIActivityItemsConfigurationReading>)configuration {
    id controller = %orig;
    HaogeSpringTwelveAirDropApply(controller);
    return controller;
}

- (id)initWithCoder:(NSCoder *)coder {
    id controller = %orig;
    HaogeSpringTwelveAirDropApply(controller);
    return controller;
}

- (void)viewWillAppear:(BOOL)animated {
    if (HaogeSpringTwelveAirDropEnabled() &&
        ![self.excludedActivityTypes containsObject:UIActivityTypeAirDrop]) {
        HaogeSpringTwelveAirDropApply(self);
    }
    %orig;
}

- (void)setExcludedActivityTypes:(NSArray *)types {
    NSArray *effective = haoge_springtwelve_airDropExclusions(
        types, UIActivityTypeAirDrop, HaogeSpringTwelveAirDropEnabled());
    %orig(effective);
}

- (void)viewDidLoad {
    HaogeSpringTwelveAirDropApply(self);
    %orig;
}

%end
%end

%group HaogeSpringTwelveAirDropPeople
%hook UISUIActivityViewControllerConfiguration

- (id)init {
    UISUIActivityViewControllerConfiguration *configuration = %orig;
    if (HaogeSpringTwelveAirDropEnabled()) [configuration setShouldSkipPeopleSuggestions:YES];
    return configuration;
}

- (id)initWithCoder:(NSCoder *)coder {
    UISUIActivityViewControllerConfiguration *configuration = %orig;
    if (HaogeSpringTwelveAirDropEnabled()) [configuration setShouldSkipPeopleSuggestions:YES];
    return configuration;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    if (HaogeSpringTwelveAirDropEnabled()) [self setShouldSkipPeopleSuggestions:YES];
    %orig;
}

- (BOOL)shouldSkipPeopleSuggestions {
    if (HaogeSpringTwelveAirDropEnabled()) return YES;
    return %orig;
}

- (void)setShouldSkipPeopleSuggestions:(BOOL)skip {
    %orig(HaogeSpringTwelveAirDropEnabled() ? YES : skip);
}

%end
%end

%ctor {
    @autoreleasepool {
        if (@available(iOS 16.0, *)) {
            NSString *process = NSProcessInfo.processInfo.processName;
            NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
            if ([bundleID isEqualToString:@"com.tencent.xin"] ||
                [process isEqualToString:@"WeChat"] ||
                [process isEqualToString:@"MicroMessenger"]) return;
            if ([process isEqualToString:@"replayd"] || [process isEqualToString:@"backboardd"] ||
                [process isEqualToString:@"druid"] || [process isEqualToString:@"pasted"]) return;
            // Load the shared sheet first, then gate each class independently.
            // A missing activity controller must not suppress the people hook.
            dlopen("/System/Library/PrivateFrameworks/ShareSheet.framework/ShareSheet", RTLD_LAZY);
            Class activity = NSClassFromString(@"UIActivityViewController");
            if (activity && HaogeSpringTwelveAirDropMethodMatches(activity, "initWithActivityItems:applicationActivities:", '@', "@@") &&
                HaogeSpringTwelveAirDropMethodMatches(activity, "initWithActivityItemsConfiguration:", '@', "@") &&
                HaogeSpringTwelveAirDropMethodMatches(activity, "initWithCoder:", '@', "@") &&
                HaogeSpringTwelveAirDropMethodMatches(activity, "viewWillAppear:", 'v', "b") &&
                HaogeSpringTwelveAirDropMethodMatches(activity, "setExcludedActivityTypes:", 'v', "@") &&
                HaogeSpringTwelveAirDropMethodMatches(activity, "excludedActivityTypes", '@', "") &&
                HaogeSpringTwelveAirDropMethodMatches(activity, "viewDidLoad", 'v', "")) {
                %init(HaogeSpringTwelveAirDropActivity);
            }
            Class people = NSClassFromString(@"UISUIActivityViewControllerConfiguration");
            if (HaogeSpringTwelveAirDropMethodMatches(people, "init", '@', "") &&
                HaogeSpringTwelveAirDropMethodMatches(people, "initWithCoder:", '@', "@") &&
                HaogeSpringTwelveAirDropMethodMatches(people, "encodeWithCoder:", 'v', "@") &&
                HaogeSpringTwelveAirDropMethodMatches(people, "shouldSkipPeopleSuggestions", 'b', "") &&
                HaogeSpringTwelveAirDropMethodMatches(people, "setShouldSkipPeopleSuggestions:", 'v', "b")) {
                %init(HaogeSpringTwelveAirDropPeople);
            }
        }
    }
}
