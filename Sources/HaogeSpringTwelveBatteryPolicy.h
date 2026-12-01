#ifndef HAOGE_SPRINGTWELVE_BATTERY_POLICY_H
#define HAOGE_SPRINGTWELVE_BATTERY_POLICY_H
#include <math.h>
/* Values and boundary comparisons recovered from arm64 0xf8d0..0xf958. */
static inline long HaogeSpringTwelveBatteryDurationSeconds(long value) {
    return value >= 1 && value <= 30 ? value : 8;
}
static inline long HaogeSpringTwelveBatteryFastChargeThreshold(long value) {
    return value >= 5 && value <= 100 ? value : 20;
}
/* Numeric policies shared by the dictionary parser and host C tests.
 * NAN means unavailable/invalid, never a fabricated zero. */
static inline double HaogeSpringTwelveBatteryFiniteValue(double raw) {
    return isfinite(raw) ? raw : NAN;
}
static inline double HaogeSpringTwelveBatteryPositiveValue(double raw) {
    return isfinite(raw) && raw > 0.0 ? raw : NAN;
}
static inline double HaogeSpringTwelveBatteryCapacityMAh(double raw) {
    if (!isfinite(raw) || raw < 0.0) return NAN;
    /* Preserve the evidenced strict >1,000,000 conversion, not a unit guess. */
    return raw > 1000000.0 ? raw / 1000.0 : raw;
}
static inline double HaogeSpringTwelveBatteryPositiveCapacityMAh(double raw) {
    return HaogeSpringTwelveBatteryPositiveValue(HaogeSpringTwelveBatteryCapacityMAh(raw));
}
static inline double HaogeSpringTwelveBatteryPercent(double raw) {
    return isfinite(raw) && raw >= 0.0 && raw <= 100.0 ? raw : NAN;
}
static inline double HaogeSpringTwelveBatteryCycleCount(double raw) {
    return isfinite(raw) && raw >= 0.0 && trunc(raw) == raw ? raw : NAN;
}
static inline double HaogeSpringTwelveBatteryVoltageV(double raw) {
    if (!isfinite(raw) || raw <= 0.0) return NAN;
    return raw > 100.0 ? raw / 1000.0 : raw;
}
static inline double HaogeSpringTwelveBatteryTemperatureC(double raw) {
    /* Both evidenced Temperature/temperature sources are hundredths Celsius.
     * Zero and subzero samples are valid; do not guess Kelvin or whole Celsius. */
    return isfinite(raw) ? raw / 100.0 : NAN;
}
static inline double HaogeSpringTwelveBatteryPowerW(double voltageV, double signedCurrentMA) {
    if (!isfinite(voltageV) || voltageV <= 0.0 || !isfinite(signedCurrentMA)) return NAN;
    return HaogeSpringTwelveBatteryFiniteValue(voltageV * (signedCurrentMA / 1000.0));
}
/* 0=unavailable/nonpositive, 1=below threshold, 2=at/above threshold.
 * Only a positive battery-side estimate is eligible: never pass fabs(discharge)
 * or adapterWatts (a nameplate rating). Caller must also confirm charging state. */
static inline int HaogeSpringTwelveBatteryChargeModeForWatts(double watts, long threshold) {
    if (!isfinite(watts) || watts <= 0) return 0;
    return watts >= HaogeSpringTwelveBatteryFastChargeThreshold(threshold) ? 2 : 1;
}
static inline int HaogeSpringTwelveBatteryChargeModeForBatteryWatts(double watts, int isCharging, long threshold) {
    return isCharging ? HaogeSpringTwelveBatteryChargeModeForWatts(watts, threshold) : 0;
}
#endif
