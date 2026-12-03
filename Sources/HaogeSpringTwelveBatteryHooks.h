#import <Foundation/Foundation.h>

/// Start (or resume) SpringBoard-only battery/status-bar hooks and observers.
/// Idempotent: existing original IMPs remain installed across Stop/Start.
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryInstallHooks(void);

/// Reconcile known, weakly tracked views with HaogeSpringTwelveBatteryCanPresent.
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryRefreshGestures(void);

