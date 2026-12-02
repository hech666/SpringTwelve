#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Foundation/Objective-C runtime only. Returns nil on any unsupported contract.
/// The provider must not retain its owner/element. No registration is performed.
FOUNDATION_EXPORT id _Nullable HaogeSpringTwelveBatteryApertureCreate(
    Class _Nullable base, id _Nullable provider, NSTimeInterval duration);

/// Prepares only the validated owned subclass, without creating/initializing an element.
/// UIKit layout callbacks must be installed before the system initializer can query them.
FOUNDATION_EXPORT Class _Nullable HaogeSpringTwelveBatteryAperturePrepareClass(Class _Nullable base);

/// Call immediately before registration; does not catch private-framework exceptions.
FOUNDATION_EXPORT BOOL HaogeSpringTwelveBatteryApertureValidate(id _Nullable element);

NS_ASSUME_NONNULL_END
