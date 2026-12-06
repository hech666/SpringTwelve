#import "HaogeSpringTwelveTouchFlowAddon.h"
#import "HaogeSpringTwelveTouchFlowGestures.h"
#import "HaogeSpringTwelveTouchFlowConfig.h"
#import "HaogeSpringTwelveTouchFlowPreferences.h"
void haoge_springtwelve_touchflow_installHooks(void);
BOOL haoge_springtwelve_touchflow_isSpringBoardProcess(void) {
    NSString *identifier=NSBundle.mainBundle.bundleIdentifier;
    if (![identifier isEqualToString:@"com.apple.springboard"]) return NO;
    NSString *process=NSProcessInfo.processInfo.processName;
    return !process.length||[process isEqualToString:@"SpringBoard"];
}
// Register Foundation notifications in the loader, but do not instantiate UIKit
// objects there. Being on the main thread does NOT mean UIScreen is ready.
static BOOL haoge_springtwelve_touchflow_applicationReady;
static void haoge_springtwelve_touchflow_requestStart(BOOL applicationReady) {
    // Always leave the initializer/notification stack, including main-thread calls.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!haoge_springtwelve_touchflow_isSpringBoardProcess()) return;
        if (applicationReady) haoge_springtwelve_touchflow_applicationReady = YES;
        if (!haoge_springtwelve_touchflow_applicationReady) return;
        HaogeSpringTwelveTouchFlowConfig *config = [HaogeSpringTwelveTouchFlowConfig haoge_springtwelve_touchflow_shared];
        if (![config haoge_springtwelve_touchflow_isEnabled]) return;
        static dispatch_once_t runtimeOnce;
        dispatch_once(&runtimeOnce, ^{
            HaogeSpringTwelveTouchFlowGestures *gestures = [HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_shared];
            haoge_springtwelve_touchflow_installHooks();
            [gestures haoge_springtwelve_touchflow_start];
        });
    });
}
void haoge_springtwelve_touchflow_bootstrap(void) {
    if (!haoge_springtwelve_touchflow_isSpringBoardProcess()) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        // Observe before returning from the ctor so the launch event cannot be
        // missed. The blocks only enqueue; no screen/window/haptic access here.
        for (NSString *name in @[UIApplicationDidFinishLaunchingNotification, UIApplicationDidBecomeActiveNotification]) {
            [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
                (void)note;
                haoge_springtwelve_touchflow_requestStart(YES);
            }];
        }
        [center addObserverForName:HaogeSpringTwelveTouchFlowPreferencesChanged object:nil queue:nil usingBlock:^(NSNotification *note) {
            (void)note;
            haoge_springtwelve_touchflow_requestStart(NO);
        }];
        // Config is Foundation-only; keep its first disk read off the loader stack.
        dispatch_async(dispatch_get_main_queue(), ^{
            if (haoge_springtwelve_touchflow_isSpringBoardProcess())
                [HaogeSpringTwelveTouchFlowConfig haoge_springtwelve_touchflow_shared];
        });
    });
}
// No independent ctor, %hook SpringBoard, PreferenceLoader entry, or UIKit startup before launch.
