#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Installs only the recovered CAPackage-view callbacks in SpringBoard. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallAperturePackageLayerHooks(void);
/* Reconcile tracked package-layer mutations after preference/state changes. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAperturePackageLayers(void);

NS_ASSUME_NONNULL_END
