#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface HaogeSpringTwelveBatteryInfoSnapshot : NSObject
/** currentMA, batteryPowerW, batteryPercent; missing/invalid values are NSNull.
 * Power is signed battery-side voltage times current, not measured USB input. */
@property(nonatomic,copy) NSDictionary<NSString *,id> *values;
@property(nonatomic,copy) NSArray<NSArray<NSString *> *> *batteryRows;
@end
/** Pure helper-dictionary parser. No local registry or file access. */
FOUNDATION_EXPORT HaogeSpringTwelveBatteryInfoSnapshot *HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(NSDictionary * _Nullable raw);
NS_ASSUME_NONNULL_END
