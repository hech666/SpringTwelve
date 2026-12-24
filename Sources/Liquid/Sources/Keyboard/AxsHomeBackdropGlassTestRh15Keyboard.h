#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
// Idempotent; marshals to the main queue when called from another thread.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15KeyboardInstall(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15KeyboardRefresh(void);
// Main-thread snapshot (synchronously collected on main when called elsewhere).
// Readiness is structural CA attachment/readback, never pixel/compositing proof.
FOUNDATION_EXPORT NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh15KeyboardStatus(void);
NS_ASSUME_NONNULL_END
