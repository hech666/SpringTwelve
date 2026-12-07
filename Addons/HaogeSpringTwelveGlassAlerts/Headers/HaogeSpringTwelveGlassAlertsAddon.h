#pragma once

#ifdef __cplusplus
extern "C" {
#endif
// Registration only. The implementation waits for SpringBoard's launch event
// before using UIApplication-dependent UIKit or installing alert methods.
void haoge_springtwelve_glassalerts_bootstrap(void);
void HaogeSpringTwelveGlassAlertsInstallHooks(void);
#ifdef __cplusplus
}
#endif
