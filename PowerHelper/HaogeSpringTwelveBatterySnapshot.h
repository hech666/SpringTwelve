#ifndef HAOGE_SPRINGTWELVE_BATTERY_SNAPSHOT_H
#define HAOGE_SPRINGTWELVE_BATTERY_SNAPSHOT_H
#ifdef __cplusplus
extern "C" {
#endif
/* Battery action only: 78 also denotes elevation failure in the old dispatcher.
 * No existing exit-code assignment is changed. Failure emits no JSON. */
enum { HaogeSpringTwelvePowerHelperBatteryError = 78 };
int haoge_springtwelve_battery_writeSnapshot(void);
#ifdef __cplusplus
}
#endif
#endif
