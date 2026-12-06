#pragma once
#import <UIKit/UIKit.h>
@interface HaogeSpringTwelveTouchFlowPanel : NSObject
+ (instancetype)haoge_springtwelve_touchflow_shared;
+ (instancetype)haoge_springtwelve_touchflow_existing;
- (void)haoge_springtwelve_touchflow_showBinding:(NSDictionary *)binding trigger:(NSString *)trigger scene:(UIWindowScene *)scene sourceWindow:(UIWindow *)sourceWindow;
- (BOOL)haoge_springtwelve_touchflow_isVisible;
- (UIWindow *)haoge_springtwelve_touchflow_panelWindow;
- (void)haoge_springtwelve_touchflow_dismiss;
// Point in `window`'s coordinate space. Returns YES when the tap was outside the
// panel sheet and the panel was closed because of it.
- (BOOL)haoge_springtwelve_touchflow_handleOutsideTapInWindow:(UIWindow *)window point:(CGPoint)point;
@end
