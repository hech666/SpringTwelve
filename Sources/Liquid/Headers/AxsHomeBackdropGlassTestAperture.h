#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Called by the parent on launch/bundle-load opportunities (at most ten times).
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallApertureHooks(void);
// Install the GainMap hooks synchronously during dylib construction, before
// dispatching the ordinary route setup to the main queue. This is needed so
// UIView.layerClass is replaced before SpringBoard creates the first live layer.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallApertureGainMapHooksEarly(void);
// Recovered _SBGainMapView and transition-shadow hooks; active only for Dynamic Island.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallApertureGainMapHooks(void);
// Called by the parent after preference changes/activation; no timer is created.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAperture(void);

NS_ASSUME_NONNULL_END
