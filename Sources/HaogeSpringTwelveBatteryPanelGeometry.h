#pragma once
#include <math.h>
// Battery-specific size policy. Reference coordinate calibration: the verified
// notification's 360x64 view requests (-2,-120,-33,-120). These are not claims
// about the private backend's actual capsule size or maximum-outsets semantics.
typedef struct { double bodyY, bodyHeight, rowHeight, footerY, footerHeight, footerInset; } HaogeSpringTwelveBatteryPanelContentGeometry;
static inline HaogeSpringTwelveBatteryPanelContentGeometry HaogeSpringTwelveBatteryPanelContentMake(double width, double height, unsigned rows, int footer) {
    double bodyY=fmin(50,fmax(0,height*0.33));
    double footerHeight=footer?fmin(26,fmax(0,height*0.18)):0;
    double footerY=fmax(bodyY,height-footerHeight-16);
    double bodyHeight=fmax(0,footerY-6-bodyY);
    double rowHeight=fmin(16.5,bodyHeight/(rows?rows:1));
    return (HaogeSpringTwelveBatteryPanelContentGeometry){bodyY,bodyHeight,rowHeight,footerY,footerHeight,fmin(32,fmax(0,width*0.12))};
}
typedef struct { double leftX, leftWidth, rightX, rightWidth; } HaogeSpringTwelveBatteryPanelColumns;
// Center the measured label/value block as a unit, not each text cell.
static inline HaogeSpringTwelveBatteryPanelColumns HaogeSpringTwelveBatteryPanelColumnsMake(double width, double left, double right) {
    width=isfinite(width)?fmax(0,width):0;
    left=isfinite(left)?fmax(1,left):1;
    right=isfinite(right)?fmax(1,right):1;
    double available=width-2*fmin(16,width*0.25);
    double gap=fmin(28,available*0.1);
    double scale=fmin(1,(available-gap)/(left+right));
    left*=scale; right*=scale;
    double x=(width-left-gap-right)*0.5;
    return (HaogeSpringTwelveBatteryPanelColumns){x,left,x+left+gap,right};
}
typedef struct { double width, height, top, leading, bottom, trailing; } HaogeSpringTwelveBatteryPanelGeometry;
static inline HaogeSpringTwelveBatteryPanelGeometry HaogeSpringTwelveBatteryPanelGeometryMake(double screenWidth, double screenHeight) {
    if (!isfinite(screenWidth) || screenWidth < 240) screenWidth=320;
    if (!isfinite(screenHeight) || screenHeight < 400) screenHeight=568;
    double width=fmin(390,screenWidth-24);
    double height=fmin(250,screenHeight*0.38);
    double side=-120-(width-360)*0.5;
    return (HaogeSpringTwelveBatteryPanelGeometry){width,height,-2,side,-33-(height-64),side};
}
