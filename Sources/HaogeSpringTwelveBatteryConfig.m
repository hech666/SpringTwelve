#import "HaogeSpringTwelveBatteryConfig.h"
#import "HaogeSpringTwelveBatteryPolicy.h"
#import "HaogeSpringTwelveConfig.h"
#import "HaogeSpringTwelvePreferences.h"

@interface HaogeSpringTwelveBatteryConfig ()
@property (nonatomic, readwrite) BOOL haoge_springtwelve_battery_enabled;
@property (nonatomic, readwrite) NSInteger haoge_springtwelve_battery_durationSeconds;
@property (nonatomic, readwrite) NSInteger haoge_springtwelve_battery_fastChargeWatts;
@end

static id haoge_springtwelve_battery_scalar(id value) {
    return ([value isKindOfClass:NSNumber.class] || [value isKindOfClass:NSString.class]) ? value : nil;
}

@implementation HaogeSpringTwelveBatteryConfig
+ (instancetype)haoge_springtwelve_battery_shared {
    static HaogeSpringTwelveBatteryConfig *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [self new];
        [[NSNotificationCenter defaultCenter] addObserver:instance
            selector:@selector(haoge_springtwelve_battery_preferencesChanged:)
            name:HaogeSpringTwelvePreferencesChanged object:nil];
        [instance haoge_springtwelve_battery_reload];
    });
    return instance;
}
- (void)haoge_springtwelve_battery_preferencesChanged:(NSNotification *)notification {
    (void)notification;
    dispatch_block_t reload = ^{ [self haoge_springtwelve_battery_reload]; };
    if (NSThread.isMainThread) reload();
    else dispatch_async(dispatch_get_main_queue(), reload);
}
- (void)haoge_springtwelve_battery_reload {
    HaogeSpringTwelveConfig *config = [HaogeSpringTwelveConfig haoge_springtwelve_shared];
    id enabled = haoge_springtwelve_battery_scalar([config haoge_springtwelve_valueForKey:@"batteryInfoEnabled" defaultValue:@NO]);
    id duration = haoge_springtwelve_battery_scalar([config haoge_springtwelve_valueForKey:@"batteryInfoDuration" defaultValue:@8]);
    id watts = haoge_springtwelve_battery_scalar([config haoge_springtwelve_valueForKey:@"batteryInfoFastChargeWatts" defaultValue:@20]);
    self.haoge_springtwelve_battery_enabled = enabled ? [enabled boolValue] : NO;
    self.haoge_springtwelve_battery_durationSeconds = HaogeSpringTwelveBatteryDurationSeconds(duration ? [duration longValue] : 8);
    self.haoge_springtwelve_battery_fastChargeWatts = HaogeSpringTwelveBatteryFastChargeThreshold(watts ? [watts longValue] : 20);
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
@end
