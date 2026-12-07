#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

NS_ASSUME_NONNULL_BEGIN
// Fixed original fallbacks. No preference file, UI, notification or persistence.
FOUNDATION_EXPORT CGFloat HaogeSpringTwelveGlassAlertsDefaultNumber(NSString *key);
FOUNDATION_EXPORT UIColor *HaogeSpringTwelveGlassAlertsDefaultColor(NSString *key);
FOUNDATION_EXPORT id _Nullable HaogeSpringTwelveGlassAlertsSafeValue(id _Nullable object, NSString *key);
FOUNDATION_EXPORT BOOL HaogeSpringTwelveGlassAlertsIsSpringBoard(void);
FOUNDATION_EXPORT void HaogeSpringTwelveGlassAlertsConfigureMaterial(UIVisualEffectView * _Nullable effectView,
    UIView * _Nullable tintView, UITraitCollection * _Nullable traits, CGFloat radius);
// Pass this pointer itself, not its address, to associated-object APIs.
FOUNDATION_EXPORT const void *HaogeSpringTwelveGlassAlertsHandlerKey;
NS_ASSUME_NONNULL_END
