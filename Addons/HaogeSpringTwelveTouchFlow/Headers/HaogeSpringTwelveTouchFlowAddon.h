#pragma once
#import <Foundation/Foundation.h>
#ifdef __cplusplus
extern "C" {
#endif
// Host calls this once from its SpringBoard startup. Safe to call repeatedly or off-main.
// Other injected processes return before Config, UIKit hooks, or managers are created.
BOOL haoge_springtwelve_touchflow_isSpringBoardProcess(void);
void haoge_springtwelve_touchflow_bootstrap(void);
#ifdef __cplusplus
}
#endif
