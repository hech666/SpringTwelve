#import <Foundation/Foundation.h>

/// Start (or resume) SpringBoard-only battery/status-bar hooks and observers.
/// Idempotent: existing original IMPs remain installed across Stop/Start.
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryInstallHooks(void);

/// Reconcile known, weakly tracked views with HaogeSpringTwelveBatteryCanPresent.
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryRefreshGestures(void);

/// Remove only this module's recognizers, restore its interaction changes,
/// invalidate retries and unsubscribe saved notification tokens. Does not unhook.
/// Main-thread calls finish immediately; off-main calls synchronously hop to main.
FOUNDATION_EXPORT void HaogeSpringTwelveBatteryStopHooks(void);
