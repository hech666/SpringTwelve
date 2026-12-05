#pragma once
#include <math.h>
enum {
    HaogeSpringTwelveTouchFlowBottomNearMin=60, HaogeSpringTwelveTouchFlowBottomNearDefault=110,
    HaogeSpringTwelveTouchFlowBottomNearMax=200, HaogeSpringTwelveTouchFlowBottomFarMin=200,
    HaogeSpringTwelveTouchFlowBottomFarDefault=200, HaogeSpringTwelveTouchFlowBottomFarMax=280
};
static inline double haoge_springtwelve_touchflow_finiteClamp(double value,double fallback,double lo,double hi) {
    return fmax(lo,fmin(isfinite(value)?value:fallback,hi));
}
// Only the right-hand edge is ours; left and middle are always system-owned.
static inline int haoge_springtwelve_touchflow_rightSide(double x,double width,double percent) {
    if (!isfinite(x)||!isfinite(width)||width<=0||x<0||x>width) return 0;
    percent=haoge_springtwelve_touchflow_finiteClamp(percent,15,10,33);
    return x>width-width*percent/100.0;
}
static inline int haoge_springtwelve_touchflow_upward(double dx,double dy,double distance) {
    return isfinite(dx)&&isfinite(dy)&&isfinite(distance)&&distance>0&&-dy>=distance&&-dy>fabs(dx)*1.15;
}
// Preserve upstream ranges: if both thresholds equal 200, the far band wins.
static inline void haoge_springtwelve_touchflow_clampDistances(double *nearDistance,double *farDistance) {
    *nearDistance=haoge_springtwelve_touchflow_finiteClamp(*nearDistance,110,60,200);
    *farDistance=haoge_springtwelve_touchflow_finiteClamp(*farDistance,200,200,280);
}
typedef enum {
    HaogeSpringTwelveTouchFlowBottomNone=0,HaogeSpringTwelveTouchFlowBottomNear,HaogeSpringTwelveTouchFlowBottomFar
} HaogeSpringTwelveTouchFlowBottomBand;
static inline HaogeSpringTwelveTouchFlowBottomBand haoge_springtwelve_touchflow_bottomBand(double dx,double dy,double nearDistance,double farDistance) {
    if (haoge_springtwelve_touchflow_upward(dx,dy,farDistance)) return HaogeSpringTwelveTouchFlowBottomFar;
    if (haoge_springtwelve_touchflow_upward(dx,dy,nearDistance)) return HaogeSpringTwelveTouchFlowBottomNear;
    return HaogeSpringTwelveTouchFlowBottomNone;
}
static inline int haoge_springtwelve_touchflow_bottomEnterBand(HaogeSpringTwelveTouchFlowBottomBand *previous,HaogeSpringTwelveTouchFlowBottomBand current) {
    int changed=*previous!=current;*previous=current;
    return changed&&current!=HaogeSpringTwelveTouchFlowBottomNone;
}
static inline double haoge_springtwelve_touchflow_hapticIntensityForLevel(int level) {
    return level<=0?0:(level==1?0.8:1.0);
}
