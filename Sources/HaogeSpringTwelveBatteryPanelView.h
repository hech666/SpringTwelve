#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
/** Content only: the native aperture provider owns and mounts this view. */
@interface HaogeSpringTwelveBatteryPanelView : UIView
- (void)haoge_springtwelve_battery_updateLeftRows:(NSArray *)left
    rightRows:(NSArray *)right title:(NSString *)title footer:(NSString *)footer;
@end
NS_ASSUME_NONNULL_END
