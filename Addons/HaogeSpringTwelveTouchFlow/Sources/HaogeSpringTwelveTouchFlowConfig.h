#pragma once

#import <Foundation/Foundation.h>

@interface HaogeSpringTwelveTouchFlowConfig : NSObject
+ (instancetype)haoge_springtwelve_touchflow_shared;
- (BOOL)haoge_springtwelve_touchflow_isEnabled;
- (id)haoge_springtwelve_touchflow_valueForKey:(NSString *)key defaultValue:(id)defaultValue;
- (void)haoge_springtwelve_touchflow_reload;
- (NSDictionary *)haoge_springtwelve_touchflow_snapshot;
@end
