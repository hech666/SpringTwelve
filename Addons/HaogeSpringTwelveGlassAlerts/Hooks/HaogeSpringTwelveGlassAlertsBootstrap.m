#import <UIKit/UIKit.h>
#import "HaogeSpringTwelveGlassAlertsAddon.h"
#import "HaogeSpringTwelveConfig.h"

static BOOL haoge_springtwelve_glassalerts_applicationReady;

static BOOL haoge_springtwelve_glassalerts_isSpringBoard(void) {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return NO;
    NSString *process = NSProcessInfo.processInfo.processName;
    return !process.length || [process isEqualToString:@"SpringBoard"];
}

static void haoge_springtwelve_glassalerts_requestInstall(BOOL applicationReady) {
    // Always leave both the loader/notification stack and any early UIKit work.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!haoge_springtwelve_glassalerts_isSpringBoard()) return;
        if (applicationReady) haoge_springtwelve_glassalerts_applicationReady = YES;
        if (!haoge_springtwelve_glassalerts_applicationReady) return;
        static dispatch_once_t installOnce;
        dispatch_once(&installOnce, ^{
            // Latch for this SpringBoard lifetime. Changing this switch requires
            // a respring; do not partially unhook an alert already on screen.
            id value = [[HaogeSpringTwelveConfig haoge_springtwelve_shared]
                haoge_springtwelve_valueForKey:@"glassAlertsEnabled" defaultValue:@YES];
            BOOL enabled = ![value isKindOfClass:NSNumber.class] || [value boolValue];
            if (!enabled) return;
            HaogeSpringTwelveGlassAlertsInstallHooks();
        });
    });
}

void haoge_springtwelve_glassalerts_bootstrap(void) {
    if (!haoge_springtwelve_glassalerts_isSpringBoard()) return;
    static dispatch_once_t observerOnce;
    dispatch_once(&observerOnce, ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        // Install Foundation observers only; no UIApplication/window/screen
        // access or method swizzling is performed on the constructor stack.
        for (NSString *name in @[UIApplicationDidFinishLaunchingNotification,
                                  UIApplicationDidBecomeActiveNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(__unused NSNotification *note) {
                haoge_springtwelve_glassalerts_requestInstall(YES);
            }];
        }
    });
}
// No module constructor, configuration read, or UIKit method Hook is installed
// until SpringBoard has posted its application-ready notification.
