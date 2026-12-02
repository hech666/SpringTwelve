#pragma once
#include <math.h>
// Battery-specific size policy. Reference coordinate calibration: the verified
// notification's 360x64 view requests (-2,-120,-33,-120). These are not claims
// about the private backend's actual capsule size or maximum-outsets semantics.
typedef struct { double width, height, top, leading, bottom, trailing; } HaogeSpringTwelveBatteryPanelGeometry;
static inline HaogeSpringTwelveBatteryPanelGeometry HaogeSpringTwelveBatteryPanelGeometryMake(double screenWidth, double screenHeight) {
    if (!isfinite(screenWidth) || screenWidth < 240) screenWidth=320;
    if (!isfinite(screenHeight) || screenHeight < 400) screenHeight=568;
    double width=fmin(390,screenWidth-24);
    double height=fmin(280,screenHeight*0.38);
    double side=-120-(width-360)*0.5;
    return (HaogeSpringTwelveBatteryPanelGeometry){width,height,-2,side,-33-(height-64),side};
}
