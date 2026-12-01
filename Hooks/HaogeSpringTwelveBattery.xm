#import <Foundation/Foundation.h>
#import "HaogeSpringTwelveBatteryFeature.h"

// Hooks are installed permanently only in SpringBoard. Initialization is
// deferred to main to keep constructor-time work free of preference/helper IO.
__attribute__((constructor)) static void haoge_springtwelve_battery_ctor(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        @autoreleasepool {
            if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
                ![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
            HaogeSpringTwelveBatteryStart();
        }
    });
}
