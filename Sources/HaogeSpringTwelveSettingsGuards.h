#pragma once
#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

// Host constructor calls this; it is a no-op outside the real Settings process.
void haoge_springtwelve_settingsguard_start(void);
// Pure, nonmutating filter. Flags belong to the host, not a second preference domain.
NSArray *haoge_springtwelve_settingsguard_filterRows(NSArray *rows, BOOL repair, BOOL update);

#ifdef __cplusplus
}
#endif
