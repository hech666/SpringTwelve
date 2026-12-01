#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
/// Renders the black, two-column device-info overlay. The caller supplies
/// already formatted snapshot rows; this class performs no sampling, hooks,
/// preference access or licensing checks.
@interface HaogeSpringTwelveBatteryOverlay : NSObject
@property(nonatomic, readonly, getter=haoge_springtwelve_battery_isVisible) BOOL haoge_springtwelve_battery_visible;
/// Called on main after the owned window is hidden, also for deadline/tap close.
@property(nonatomic, copy, nullable) dispatch_block_t haoge_springtwelve_battery_didDismiss;
/// Rows are arrays of [label, value] (NSString/NSNumber); invalid cells render
/// as an em dash. Read `visible` on main. Mutations marshal to the main queue.
/// `duration` is in seconds: show with nil/<=0 has no automatic dismissal;
/// update with nil preserves the original deadline, nonnil replaces it.
- (void)haoge_springtwelve_battery_showWithLeftRows:(NSArray<NSArray *> *)leftRows
               rightRows:(NSArray<NSArray *> *)rightRows
                   title:(nullable NSString *)title
                  footer:(nullable NSString *)footer
                duration:(nullable NSNumber *)duration;
- (void)haoge_springtwelve_battery_updateWithLeftRows:(NSArray<NSArray *> *)leftRows
                 rightRows:(NSArray<NSArray *> *)rightRows
                     title:(nullable NSString *)title
                    footer:(nullable NSString *)footer
                  duration:(nullable NSNumber *)duration;
- (void)haoge_springtwelve_battery_dismiss;
@end
NS_ASSUME_NONNULL_END
