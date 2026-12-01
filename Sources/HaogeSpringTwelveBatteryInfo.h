#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/** Static reconstruction of MUtool arm64 2.2.50 read-only battery overlay data.
 * No daemon launch, charging control, authorization alteration, or Mach-O execution.
 * Absent/invalid values are NSNull, not invented zeroes.
 * See mutool-battery/evidence/DATA-REPORT.md and the integration info-review.md.
 */
@interface HaogeSpringTwelveBatteryInfoSnapshot : NSObject
@property(nonatomic,copy) NSDictionary<NSString *,id> *raw;
/** Normalized values; every documented key exists, missing/invalid = NSNull.
 * designCapacityMAh/fullChargeCapacityMAh/nominalChargeCapacityMAh: positive mAh;
 * currentCapacityMAh: nonnegative mAh, never CurrentCapacity (a percentage).
 * currentMA and instantAmperage: identical selected SIGNED mA, preserving
 * InstantAmperage -> Amperage -> BatteryData.amperage fallback; the alias does
 * not guarantee instantaneous sampling. Zero is a valid explicitly read sample.
 * voltageV: positive V; temperatureC: signed Celsius (raw /100, including zero).
 * batteryPowerW: signed battery-side voltageV * currentMA /1000 estimate, NOT
 * measured USB input. Missing either operand/overflow = NSNull. Negative stays
 * negative; never fabs it. Fast-charge eligibility requires independently known
 * Charging state AND currentMA >0 AND batteryPowerW >0, then threshold comparison.
 * adapterWatts: positive adapter NAMEPLATE rating, never fast-charge evidence.
 * batteryPercent: finite [0,100]; cycleCount: nonnegative integral count.
 * healthPercent: positive reported/derived ratio (may exceed 100), with each
 * capacity normalized before division. batteryBrand/chargingType: nonempty text.
 * batteryStateFull: explicit 0/1 NSNumber only; not a live UIDevice charge state.
 */
@property(nonatomic,copy) NSDictionary<NSString *,id> *values;
/** Original left-column battery rows, [haoge_springtwelve_battery_label, formatted value]. */
@property(nonatomic,copy) NSArray<NSArray<NSString *> *> *batteryRows;
@property(nonatomic,copy) NSArray<NSString *> *limitations;
@end
FOUNDATION_EXPORT HaogeSpringTwelveBatteryInfoSnapshot *HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(NSDictionary * _Nullable raw);
/** Reads a fixed whitelist of local registry properties only, filtering nested
 * BatteryData/AdapterDetails to known scalar keys. No entry dump, serial/UDID,
 * opaque data, or local health-file read. healthPath is retained for ABI/source
 * compatibility but is ignored. The permission helper owns fixed-path health
 * access; this partial fallback is not equivalent to the original helper. */
FOUNDATION_EXPORT HaogeSpringTwelveBatteryInfoSnapshot *HaogeSpringTwelveBatteryInfoCollectLocal(NSString * _Nullable healthPath);
/** Parses already captured UTF-8 output of MUtoolSIMHelper `battery`. Does not run it. */
FOUNDATION_EXPORT HaogeSpringTwelveBatteryInfoSnapshot * _Nullable HaogeSpringTwelveBatteryInfoSnapshotFromJSON(NSData *data, NSError **error);
NS_ASSUME_NONNULL_END
