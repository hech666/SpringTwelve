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
/* Select at least one genuinely frontmost overview card. Occluded neighbours are
 * normal in the switcher and cannot veto an otherwise safe foreground card. */
static inline bool haoge_springtwelve_appcleaner_policyOverviewCard(double windowWidth, double windowHeight,
    double x, double y, double width, double height) {
    if (!isfinite(windowWidth) || !isfinite(windowHeight) || !isfinite(x) || !isfinite(y) ||
        !isfinite(width) || !isfinite(height) || windowWidth <= 0 || windowHeight <= 0 ||
        width <= 0 || height <= 0) return false;
    double ratio = width / windowWidth, middleX = x + width * 0.5, middleY = y + height * 0.5;
    return isfinite(middleX) && isfinite(middleY) && ratio >= 0.4 && ratio <= 0.73 &&
        middleX > 0 && middleX < windowWidth && middleY > windowHeight * 0.35 && middleY < windowHeight * 0.65;
}
static inline bool haoge_springtwelve_appcleaner_policyAccumulateFront(bool alreadySafe,
    bool overviewGeometry, bool interactionSafe) {
    return alreadySafe || (overviewGeometry && interactionSafe);
}
static inline bool haoge_springtwelve_appcleaner_policySettleCurrent(bool active,
    unsigned long long expected, unsigned long long current, unsigned remaining) {
    return active && expected == current && remaining > 0 && remaining <= 4;
}
static inline bool haoge_springtwelve_appcleaner_policyLifecycle(bool exiting, bool willAppear,
                                                               bool willDisappear, bool didAppear) {
    if (willAppear || willDisappear) return true;
    return didAppear ? false : exiting;
}
