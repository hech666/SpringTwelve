#import "HaogeSpringTwelveTouchFlowAddon.h"
#import "HaogeSpringTwelveTouchFlowGestures.h"
#import "HaogeSpringTwelveTouchFlowConfig.h"
void haoge_springtwelve_touchflow_installHooks(void);
BOOL haoge_springtwelve_touchflow_isSpringBoardProcess(void) {
    NSString *identifier=NSBundle.mainBundle.bundleIdentifier;
    if (![identifier isEqualToString:@"com.apple.springboard"]) return NO;
    NSString *process=NSProcessInfo.processInfo.processName;
    return !process.length||[process isEqualToString:@"SpringBoard"];
}
void haoge_springtwelve_touchflow_bootstrap(void) {
    if (!haoge_springtwelve_touchflow_isSpringBoardProcess()) return;
    void (^start)(void)=^{
        if (!haoge_springtwelve_touchflow_isSpringBoardProcess()) return;
        static dispatch_once_t once;
        dispatch_once(&once,^{
            [HaogeSpringTwelveTouchFlowConfig haoge_springtwelve_touchflow_shared];
            haoge_springtwelve_touchflow_installHooks();
            [[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_shared] haoge_springtwelve_touchflow_start];
        });
    };
    if (NSThread.isMainThread) start();else dispatch_async(dispatch_get_main_queue(),start);
}
// No ctor, %hook SpringBoard, PreferenceLoader entry, or autonomous installation.
