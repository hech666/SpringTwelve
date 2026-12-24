#ifndef AXS_HOME_BACKDROP_GLASS_TEST_WIDGET_LIQUIDIFY_RECT_POLICY_H
#define AXS_HOME_BACKDROP_GLASS_TEST_WIDGET_LIQUIDIFY_RECT_POLICY_H

#include <math.h>
#include <stdbool.h>

/* >150pt policy uses the renderer ordinal sequence from RWB 2.1.1, which
 * has direct user-observed effectiveness in this setup. The rest of our
 * gating remains Liquidify-scoped to eligible per-window widget rendering. */
static inline bool AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(
        double width, double height) {
    return isfinite(width) && isfinite(height) && width > 150.0 && height > 150.0;
}

static inline bool AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(
        int majorVersion, unsigned ordinal) {
    if (ordinal == 0) return false;
    if (majorVersion >= 17) return ordinal == 2 || ordinal >= 4;
    if (majorVersion >= 16) return ordinal >= 2;
    return true;
}

#endif
