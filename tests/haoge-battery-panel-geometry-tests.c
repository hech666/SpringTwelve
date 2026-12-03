#include "../Sources/HaogeSpringTwelveBatteryPanelGeometry.h"
#include <stdio.h>
#include <stdlib.h>
static unsigned long haoge_springtwelve_checks;
#define CHECK(x) do { ++haoge_springtwelve_checks; if (!(x)) { fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); return 1; } } while(0)
int main(void) {
    for (int w=240;w<=1200;w+=7) for (int h=400;h<=1800;h+=11) {
        HaogeSpringTwelveBatteryPanelGeometry g=HaogeSpringTwelveBatteryPanelGeometryMake(w,h);
        CHECK(isfinite(g.width)&&isfinite(g.height));
        CHECK(g.width>=216&&g.width<=390&&g.width<=w-24);
        CHECK(g.height>=152&&g.height<=250&&g.height<=h*0.38+0.001);
        CHECK(g.leading==g.trailing&&g.top==-2&&g.bottom<0);
        CHECK(fabs((g.leading+120)*2+(g.width-360))<0.00001);
        CHECK(fabs((g.bottom+33)+(g.height-64))<0.00001);
        for (unsigned rows=1;rows<=12;rows++) for (int footer=0;footer<=1;footer++) {
            HaogeSpringTwelveBatteryPanelContentGeometry c=HaogeSpringTwelveBatteryPanelContentMake(g.width,g.height,rows,footer);
            CHECK(c.bodyY>=28&&c.bodyY<=50);
            CHECK(c.rowHeight>0&&c.rowHeight*rows<=c.bodyHeight+0.00001);
            CHECK(c.bodyY+c.bodyHeight+6<=c.footerY+0.00001);
            CHECK(c.footerY+c.footerHeight<=g.height-15.99);
            CHECK(c.footerInset>=0&&2*c.footerInset<g.width);
        }
    }
    for (int w=216;w<=390;w+=3) {
        HaogeSpringTwelveBatteryPanelColumns c=HaogeSpringTwelveBatteryPanelColumnsMake(w,151,164);
        CHECK(c.leftX>=15.999&&c.rightX>=c.leftX+c.leftWidth);
        CHECK(fabs((c.leftX+c.rightX+c.rightWidth)*0.5-w*0.5)<0.00001);
        CHECK(c.rightX+c.rightWidth<=w-15.999);
        CHECK(c.leftWidth>0&&c.rightWidth>0);
    }
    const double bad[]={NAN,INFINITY,-INFINITY,0,-1};
    for (unsigned i=0;i<sizeof(bad)/sizeof(bad[0]);++i) {
        HaogeSpringTwelveBatteryPanelGeometry g=HaogeSpringTwelveBatteryPanelGeometryMake(bad[i],bad[i]);
        CHECK(g.width==296&&isfinite(g.height)&&g.height>0);
    }
    printf("PASS %lu same-source battery panel geometry checks; not UIKit/private-backend validation\n",haoge_springtwelve_checks);
    return 0;
}
