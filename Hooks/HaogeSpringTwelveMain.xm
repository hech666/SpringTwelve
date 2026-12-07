#import "HaogeSpringTwelveConfig.h"
#import "HaogeSpringTwelveTouchFlowAddon.h"
#import "HaogeSpringTwelveAppCleanerAddon.h"

// Only preload the shared observer in the original hosts. Misc modules use a
// separate read-only startup snapshot, independent of constructor ordering.
%ctor {
    @autoreleasepool {
        NSString *process = NSProcessInfo.processInfo.processName;
        if (![process isEqualToString:@"SpringBoard"] &&
            ![process isEqualToString:@"MobilePhone"] &&
            ![process isEqualToString:@"druid"] &&
            ![process isEqualToString:@"pasted"]) return;
        [HaogeSpringTwelveConfig haoge_springtwelve_shared];
        if ([process isEqualToString:@"SpringBoard"])
            haoge_springtwelve_touchflow_bootstrap();
        if ([process isEqualToString:@"SpringBoard"])
            haoge_springtwelve_appcleaner_bootstrap();
    }
}
