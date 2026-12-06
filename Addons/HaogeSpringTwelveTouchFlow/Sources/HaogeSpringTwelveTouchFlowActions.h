#pragma once
#import <Foundation/Foundation.h>
// Shared Foundation-only catalog: exactly eight fixed built-in actions.
NSArray<NSDictionary *> *haoge_springtwelve_touchflow_actionCatalog(void);
BOOL haoge_springtwelve_touchflow_actionSupported(NSString *identifier);
NSString *haoge_springtwelve_touchflow_actionTitle(NSString *identifier);
NSURL *haoge_springtwelve_touchflow_actionURL(NSString *identifier);
// Runtime only; never compiled into the future host's Preferences bundle.
void haoge_springtwelve_touchflow_executeBinding(NSDictionary *binding);
