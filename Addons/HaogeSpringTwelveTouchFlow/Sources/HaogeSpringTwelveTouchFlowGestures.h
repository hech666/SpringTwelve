#pragma once
#import <UIKit/UIKit.h>
@interface HaogeSpringTwelveTouchFlowGestures : NSObject
+ (instancetype)haoge_springtwelve_touchflow_shared;
- (void)haoge_springtwelve_touchflow_start;
- (void)haoge_springtwelve_touchflow_attachSystemWindow:(UIWindow *)window;
- (BOOL)haoge_springtwelve_touchflow_claimBottomFromManager:(id)manager gesture:(UIGestureRecognizer *)gesture;
- (BOOL)haoge_springtwelve_touchflow_updateClaimedBottom:(UIGestureRecognizer *)gesture ended:(BOOL)ended cancelled:(BOOL)cancelled;
- (BOOL)haoge_springtwelve_touchflow_shouldReserveLockBottom:(UIGestureRecognizer *)gesture touch:(UITouch *)touch;
@end
