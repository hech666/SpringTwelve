#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
/* Each row is @[original Chinese haoge_springtwelve_battery_label, measured/formatted value].
 * CPU frequency is an ORIGINAL STATIC CHIP-NAME TABLE, not live clock telemetry.
 * Call StartFPS when presenting, StopFPS when haoge_springtwelve_battery_dismissing. First CPU/network
 * samples and FPS before its first one-second window are "—".
 * Functions serialize on main; do not hold main waiting for a background caller.
 */
FOUNDATION_EXPORT NSArray<NSArray<NSString *> *> *HaogeSpringTwelveBatterySystemInfoRows(void);
FOUNDATION_EXPORT void HaogeSpringTwelveBatterySystemInfoStartFPS(void);
FOUNDATION_EXPORT void HaogeSpringTwelveBatterySystemInfoStopFPS(void);
NS_ASSUME_NONNULL_END
