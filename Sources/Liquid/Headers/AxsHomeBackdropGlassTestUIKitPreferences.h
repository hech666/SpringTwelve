#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
FOUNDATION_EXPORT NSString * const AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification;
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestUIKitStartPreferences(void);
FOUNDATION_EXPORT id _Nullable AxsHomeBackdropGlassTestUIKitPreference(NSString *key);
FOUNDATION_EXPORT BOOL AxsHomeBackdropGlassTestUIKitFeatureEnabled(NSString *key);
FOUNDATION_EXPORT NSDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestUIKitGlassConfiguration(void);
NS_ASSUME_NONNULL_END
