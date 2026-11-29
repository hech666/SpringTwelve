#pragma once
#include <math.h>
#include <stdbool.h>

// Only consulted by SpringBoard's home-edge pan before recognition begins.
// Use the accumulated movement first so a last-moment velocity reversal does
// not change the initial axis. Zero displacement may use the initial velocity.
static inline bool haoge_springtwelve_homeBarRejectHorizontal(
    bool enabled, double dx, double dy, double vx, double vy) {
    if (!enabled || !isfinite(dx) || !isfinite(dy)) return false;
    if (dx != 0.0 || dy != 0.0) return fabs(dx) > fabs(dy);
    if (!isfinite(vx) || !isfinite(vy)) return false;
    return fabs(vx) > fabs(vy);
}
