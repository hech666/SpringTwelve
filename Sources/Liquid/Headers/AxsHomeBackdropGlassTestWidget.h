#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// SpringBoard controller route only. Parent supplies launch/bundle-load opportunities.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallWidgetHooks(void);
// Main-queue refresh of weakly tracked controllers; creates no timer or global view hook.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshWidgets(void);

NS_ASSUME_NONNULL_END
