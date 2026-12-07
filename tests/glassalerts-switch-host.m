// Test doubles only: real Bootstrap.m is compiled as a separate translation unit.
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <stdio.h>
#import <stdlib.h>
#import "HaogeSpringTwelveGlassAlertsAddon.h"
#import "HaogeSpringTwelveConfig.h"

NSString * const UIApplicationDidFinishLaunchingNotification = @"fixture.launch";
NSString * const UIApplicationDidBecomeActiveNotification = @"fixture.active";
static NSString *bundleID = @"com.apple.springboard";
static NSString *processName = @"SpringBoard";
static id snapshot;
static BOOL returnNil, posting;
static unsigned sharedCalls, reads, installs;
static char mainKey;

static void check(BOOL condition, const char *message) {
    if (!condition) { fprintf(stderr, "FAIL %s\n", message); exit(1); }
}
static void boundary(void) {
    check(dispatch_get_specific(&mainKey) == &mainKey, "not on main queue");
    check(!posting, "read/install on notification stack");
}
@interface HGAHostBundle : NSObject
+ (instancetype)mainBundle;
@property (readonly, copy) NSString *bundleIdentifier;
@end
@implementation HGAHostBundle
+ (instancetype)mainBundle { return [self new]; }
- (NSString *)bundleIdentifier { return bundleID; }
@end
@interface HGAHostProcessInfo : NSObject
+ (instancetype)processInfo;
@property (readonly, copy) NSString *processName;
@end
@implementation HGAHostProcessInfo
+ (instancetype)processInfo { return [self new]; }
- (NSString *)processName { return processName; }
@end
@implementation HaogeSpringTwelveConfig
+ (instancetype)haoge_springtwelve_shared {
    boundary();
    sharedCalls++;
    static HaogeSpringTwelveConfig *config;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ config = [self new]; });
    return config;
}
- (id)haoge_springtwelve_valueForKey:(NSString *)key defaultValue:(id)fallback {
    boundary();
    reads++;
    check([key isEqual:@"glassAlertsEnabled"], "wrong key");
    check([fallback isKindOfClass:NSNumber.class] && [fallback boolValue], "default must be YES");
    return returnNil ? nil : (snapshot ?: fallback);
}
- (void)haoge_springtwelve_reload { check(NO, "bootstrap must not reload config"); }
@end
void HaogeSpringTwelveGlassAlertsInstallHooks(void) { boundary(); installs++; }

static void post(NSString *name) {
    unsigned oldReads = reads, oldInstalls = installs, oldShared = sharedCalls;
    posting = YES;
    [NSNotificationCenter.defaultCenter postNotificationName:name object:nil];
    posting = NO;
    check(reads == oldReads && installs == oldInstalls && sharedCalls == oldShared,
          "synchronous notification work");
}
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        check(argc == 2, "one scenario argument required");
        NSString *scenario = [NSString stringWithUTF8String:argv[1]];
        unsigned expected = 1;
        BOOL wrong = NO;
        if ([scenario isEqual:@"missing"]) snapshot = nil;
        else if ([scenario isEqual:@"yes"]) snapshot = @YES;
        else if ([scenario isEqual:@"no"]) { snapshot = @NO; expected = 0; }
        else if ([scenario isEqual:@"number0"]) { snapshot = @0; expected = 0; }
        else if ([scenario isEqual:@"number1"]) snapshot = @1;
        else if ([scenario isEqual:@"string-zero"]) snapshot = @"0";
        else if ([scenario isEqual:@"string-no"]) snapshot = @"NO";
        else if ([scenario isEqual:@"array"]) snapshot = @[];
        else if ([scenario isEqual:@"dictionary"]) snapshot = @{};
        else if ([scenario isEqual:@"null"]) snapshot = NSNull.null;
        else if ([scenario isEqual:@"nil-result"]) returnNil = YES;
        else if ([scenario isEqual:@"off-on"]) { snapshot = @NO; expected = 0; }
        else if ([scenario isEqual:@"on-off"]) snapshot = @YES;
        else if ([scenario isEqual:@"before-ready"]) snapshot = @NO;
        else if ([scenario isEqual:@"active-first"]) snapshot = @YES;
        else if ([scenario isEqual:@"empty-process"]) processName = @"";
        else if ([scenario isEqual:@"wrong-bundle"]) { bundleID = @"com.example.app"; wrong = YES; }
        else if ([scenario isEqual:@"wrong-process"]) { processName = @"Other"; wrong = YES; }
        else if ([scenario isEqual:@"late-wrong-bundle"]) { /* Change after registration below. */ }
        else { check(NO, "unknown scenario"); }
        check(sharedCalls == 0 && reads == 0 && installs == 0, "work before bootstrap");
        dispatch_queue_set_specific(dispatch_get_main_queue(), &mainKey, &mainKey, NULL);
        for (unsigned i = 0; i < 3; i++) haoge_springtwelve_glassalerts_bootstrap();
        check(sharedCalls == 0 && reads == 0 && installs == 0, "work during bootstrap");
        if ([scenario isEqual:@"late-wrong-bundle"]) { bundleID = @"com.example.app"; wrong = YES; }
        unsigned expectedReads = wrong ? 0 : 1;
        if (wrong) expected = 0;
        dispatch_async(dispatch_get_main_queue(), ^{
            @autoreleasepool {
                check(sharedCalls == 0 && reads == 0 && installs == 0, "work before launch-ready");
                post(@"fixture.unrelated");
                check(reads == 0 && installs == 0, "unrelated notification installed");
                if ([scenario isEqual:@"before-ready"]) snapshot = @YES;
                post([scenario isEqual:@"active-first"] ? UIApplicationDidBecomeActiveNotification : UIApplicationDidFinishLaunchingNotification);
                post(UIApplicationDidFinishLaunchingNotification);
                post(UIApplicationDidBecomeActiveNotification);
                dispatch_async(dispatch_get_main_queue(), ^{
                    @autoreleasepool {
                        check(reads == expectedReads && sharedCalls == expectedReads && installs == expected,
                              "first ready batch read/install count");
                        // Flip both ON->OFF and OFF->ON; dispatch_once must be consumed even on OFF.
                        if ([scenario isEqual:@"off-on"]) snapshot = @YES;
                        else snapshot = @NO;
                        returnNil = NO;
                        haoge_springtwelve_glassalerts_bootstrap();
                        for (unsigned i = 0; i < 3; i++) {
                            post(UIApplicationDidBecomeActiveNotification);
                            post(UIApplicationDidFinishLaunchingNotification);
                        }
                        dispatch_async(dispatch_get_main_queue(), ^{
                            check(reads == expectedReads && sharedCalls == expectedReads && installs == expected,
                                  "switch changed decision or repeated work in same lifetime");
                            printf("PASS %s reads=%u installs=%u\n", argv[1], reads, installs);
                            exit(0);
                        });
                    }
                });
            }
        });
    }
    dispatch_main();
}
