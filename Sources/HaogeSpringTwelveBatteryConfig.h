#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface HaogeSpringTwelveBatteryConfig : NSObject
@property (nonatomic, readonly) BOOL haoge_springtwelve_battery_enabled;
@property (nonatomic, readonly) NSInteger haoge_springtwelve_battery_durationSeconds;
@property (nonatomic, readonly) NSInteger haoge_springtwelve_battery_fastChargeWatts;
+ (instancetype)haoge_springtwelve_battery_shared;
- (void)haoge_springtwelve_battery_reload;
@end
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryInstallHooks(void);
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryRefreshGestures(void);
NS_ASSUME_NONNULL_END
