#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <math.h>
/* Foundation performs the NSNumber check; a truthy NSString is never accepted. */
static inline bool haoge_springtwelve_appcleaner_policyEnabled(bool number, bool value) {
    return number && value;
}
static inline bool haoge_springtwelve_appcleaner_policyMayClean(size_t count, bool known,
                                                               bool locked, bool springboard) {
    return count > 0 && known && !locked && !springboard;
}
static inline bool haoge_springtwelve_appcleaner_policyCanActivate(bool launchReady, bool enabled,
                                                                  bool processMatches) {
    return launchReady && enabled && processMatches;
}
static inline bool haoge_springtwelve_appcleaner_policyDirection(double x, double y) {
    return isfinite(x) && isfinite(y) && y > 0 && y > fabs(x);
}
static inline bool haoge_springtwelve_appcleaner_policyPull(double x, double y) {
    return haoge_springtwelve_appcleaner_policyDirection(x, y) && y > 45.0;
}
static inline bool haoge_springtwelve_appcleaner_policyShouldToggle(bool armed, bool ended,
                                                                   bool cancelled, double x, double y) {
    return armed && ended && !cancelled && haoge_springtwelve_appcleaner_policyPull(x, y);
}

/* The Objective-C boundary supplies real type facts. Never discard invalid state entries. */
static inline bool haoge_springtwelve_appcleaner_policyStateHealthy(bool header, size_t count, size_t valid) {
    return header && count == valid;
}
static inline bool haoge_springtwelve_appcleaner_policyIdentifier(bool stringType, const char *text, size_t length) {
    if (!stringType || !text || !length || length > 512) return false;
    for (size_t i = 0; i < length; i++) {
        unsigned char c = (unsigned char)text[i];
        if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
              (c >= '0' && c <= '9') || c == '.' || c == '_' || c == '-')) return false;
    }
    return true;
}
static inline bool haoge_springtwelve_appcleaner_policySameGeneration(unsigned long long began,
                                                                     unsigned long long current) {
    return began == current;
}
static inline bool haoge_springtwelve_appcleaner_policyInteraction(bool known, bool visible, bool stable,
    bool lifecycle, bool busyScroll, bool busyGesture, bool transition, double area, double visibleArea) {
    return known && visible && stable && lifecycle && !busyScroll && !busyGesture && !transition &&
        isfinite(area) && isfinite(visibleArea) && area > 0 && visibleArea > 0 &&
        visibleArea >= area * 0.95;
}
static inline bool haoge_springtwelve_appcleaner_policyLifecycle(bool exiting, bool willAppear,
                                                               bool willDisappear, bool didAppear) {
    if (willAppear || willDisappear) return true;
    return didAppear ? false : exiting;
}
