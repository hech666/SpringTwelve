#pragma once
#import <UIKit/UIKit.h>
// Installs UIKit layout callbacks on the factory-validated plugin-owned class
// before element initialization/registration (the ObjC class is already registered).
// ABI mismatch returns NO; no global base hook.
BOOL HaogeSpringTwelveBatteryApertureInstallLayout(Class base, id provider);
@protocol HaogeSpringTwelveBatteryApertureLayoutProviding <NSObject>
- (UIView *)providedView;
- (void)haoge_springtwelve_battery_layoutInHost:(id)host;
- (NSDirectionalEdgeInsets)haoge_springtwelve_battery_expandedOutsets;
@end
