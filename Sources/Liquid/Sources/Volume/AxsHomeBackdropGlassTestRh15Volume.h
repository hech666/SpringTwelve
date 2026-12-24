#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
// Idempotent; main-queue marshalled. Refresh applies the shared settings snapshot.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15VolumeInstall(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15VolumeRefresh(void);
// Restores owned material state and removes glass; hooks remain installed and inert.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRh15VolumeUninstall(void);
// Read-only, main-thread snapshot; NativeReady is CA structure, not pixel proof.
FOUNDATION_EXPORT NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh15VolumeStatus(void);
NS_ASSUME_NONNULL_END
