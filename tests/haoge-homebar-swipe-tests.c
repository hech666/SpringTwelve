#include <assert.h>
#include <math.h>
#include <stdio.h>
#include "../Sources/HaogeSpringTwelveHomeBarSwipePolicy.h"

int main(void) {
    const double values[] = {-1000.0, -20.0, -1.0, -0.001, -0.0,
                             0.0, 0.001, 1.0, 20.0, 1000.0};
    unsigned long cases = 0;
    for (unsigned a = 0; a < 10; a++) for (unsigned b = 0; b < 10; b++)
    for (unsigned c = 0; c < 10; c++) for (unsigned d = 0; d < 10; d++) {
        double dx = values[a], dy = values[b], vx = values[c], vy = values[d];
        double x = (dx != 0 || dy != 0) ? dx : vx;
        double y = (dx != 0 || dy != 0) ? dy : vy;
        // Independent oracle: either left/right interval, not fabs comparison.
        double bound = y < 0 ? -y : y;
        bool expected = x > bound || x < -bound;
        assert(haoge_springtwelve_homeBarRejectHorizontal(true, dx, dy, vx, vy) == expected);
        assert(!haoge_springtwelve_homeBarRejectHorizontal(false, dx, dy, vx, vy));
        cases += 2;
    }
    // Vertical intent survives even with misleading horizontal end velocity.
    assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 1, -20, 900, 0));
    assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 0, -20, -900, 0));
    assert(haoge_springtwelve_homeBarRejectHorizontal(true, 20, 1, 0, -900));
    assert(haoge_springtwelve_homeBarRejectHorizontal(true, -20, 1, 0, -900));
    assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 1, -1, 0, 0));
    assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 0, 0, 0, 0));
    double invalid[] = {NAN, INFINITY, -INFINITY};
    for (unsigned i = 0; i < 3; i++) {
        assert(!haoge_springtwelve_homeBarRejectHorizontal(true, invalid[i], 0, 100, 0));
        assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 0, invalid[i], 100, 0));
        assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 0, 0, invalid[i], 0));
        assert(!haoge_springtwelve_homeBarRejectHorizontal(true, 0, 0, 100, invalid[i]));
    }
    printf("PASS actual home-edge direction policy: %lu finite cases + vertical/diagonal/zero/nonfinite boundaries; not UIKit gesture/device tests\n", cases);
    return 0;
}
