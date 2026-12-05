#pragma once
#import <Foundation/Foundation.h>
#import "HaogeSpringTwelveTouchFlowActions.h"
// Each item accepts only {id,action}; all user-supplied parameters are discarded.
NSArray<NSDictionary *> *haoge_springtwelve_touchflow_panelItems(id input);
NSArray<NSDictionary *> *haoge_springtwelve_touchflow_defaultPanelItems(void);
BOOL haoge_springtwelve_touchflow_hasPanelMode(NSDictionary *binding);
NSString *haoge_springtwelve_touchflow_bindingSummary(NSDictionary *binding);
NSString *haoge_springtwelve_touchflow_actionSymbol(NSString *action);
NSString *haoge_springtwelve_touchflow_panelItemTitle(NSDictionary *item);
// Frozen upstream appearance; `values` is deliberately ignored.
double haoge_springtwelve_touchflow_panelNumber(NSDictionary *values,NSString *key);
