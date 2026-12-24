#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Parent-owned launch/bundle/activation opportunities; no constructor or timer. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallFolderHooks(void);
/* Call after the cached preference snapshot changes and on activation. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshFolders(void);

NS_ASSUME_NONNULL_END
