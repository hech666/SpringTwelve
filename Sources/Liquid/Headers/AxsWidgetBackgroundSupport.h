#pragma once
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <string.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

// SpringBoard and the renderer use the same domain. A renderer can see an
// empty container suite even though the mobile preferences file exists.
static inline NSDictionary *AxsWidgetPreferences(BOOL renderer) {
    NSString *domain = @"com.axs.home-backdrop-glass-test";
    NSString *path = @"/var/mobile/Library/Preferences/com.axs.home-backdrop-glass-test.plist";
    if (renderer) {
        NSUserDefaults *mobile = [[NSUserDefaults alloc] initWithSuiteName:path];
        [mobile synchronize];
        NSDictionary *values = mobile.dictionaryRepresentation;
        if (values[@"widgetEnabled"]) return values;
        values = [NSDictionary dictionaryWithContentsOfFile:path];
        if (values[@"widgetEnabled"]) return values;
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:domain];
    [defaults synchronize];
    return [defaults persistentDomainForName:domain] ?: @{};
}

static inline NSSet<NSString *> *AxsWidgetExclusions(NSDictionary *values) {
    id excluded = values[@"widgetExcludedBundleIdentifiers"];
    return [excluded isKindOfClass:NSArray.class] ? [NSSet setWithArray:excluded] : [NSSet set];
}

// Keep SpringTwelve's opt-out behavior. An anonymous scene must not change
// the appearance of unrelated windows in a shared renderer.
static inline NSString *AxsWidgetIdentifier(id owner) {
    if (![owner respondsToSelector:NSSelectorFromString(@"widget")]) return nil;
    @try {
        id widget = [owner valueForKey:@"widget"];
        if (![widget respondsToSelector:NSSelectorFromString(@"extensionBundleIdentifier")]) return nil;
        id value = [widget valueForKey:@"extensionBundleIdentifier"];
        if ([value isKindOfClass:NSString.class] && [value length]) return value;
    } @catch (__unused NSException *exception) {}
    return nil;
}

// Only install a hook when the private method has the expected ABI.
static inline BOOL AxsWidgetMethodMatches(Class cls, SEL sel, const char *result, const char *arg) {
    Method method = cls ? class_getInstanceMethod(cls, sel) : NULL;
    if (!method || !method_getImplementation(method)) return NO;
    NSMethodSignature *sig = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    if (sig.numberOfArguments != (arg ? 3u : 2u) || strcmp(sig.methodReturnType, result)) return NO;
    return !arg || !strcmp([sig getArgumentTypeAtIndex:2], arg);
}
