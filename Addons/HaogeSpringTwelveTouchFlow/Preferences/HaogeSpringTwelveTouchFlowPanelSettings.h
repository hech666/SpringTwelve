#pragma once
#import <UIKit/UIKit.h>
@interface HaogeSpringTwelveTouchFlowPanelItemsController : UITableViewController
+ (instancetype)haoge_springtwelve_touchflow_controllerWithTrigger:(NSString *)trigger;
@end
@interface HaogeSpringTwelveTouchFlowPanelActionPickerController : UITableViewController
+ (instancetype)haoge_springtwelve_touchflow_controllerForTrigger:(NSString *)trigger existingItems:(NSArray<NSDictionary *> *)items;
@end
