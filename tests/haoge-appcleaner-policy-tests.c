#include "../Addons/HaogeSpringTwelveAppCleaner/Sources/HaogeSpringTwelveAppCleanerPolicy.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

static unsigned haoge_springtwelve_appcleaner_testCount;
static void haoge_springtwelve_appcleaner_expect(bool condition, const char *label) {
    haoge_springtwelve_appcleaner_testCount++;
    if (!condition) { fprintf(stderr,"FAIL %s\n",label); exit(1); }
}
int main(void) {
    for (unsigned mask=0; mask<4; mask++) {
        bool number=(mask&1)!=0,value=(mask&2)!=0;
        haoge_springtwelve_appcleaner_expect(
            haoge_springtwelve_appcleaner_policyEnabled(number,value)==(mask==3),
            "only a typed true number enables");
    }
    for (unsigned mask=0; mask<8; mask++) {
        haoge_springtwelve_appcleaner_expect(
            haoge_springtwelve_appcleaner_policyCanActivate(mask&1,mask&2,mask&4)==(mask==7),
            "launch-ready enabled correct-process are all required");
    }
    const size_t counts[]={0,1,2,4096,SIZE_MAX};
    for (size_t i=0;i<sizeof(counts)/sizeof(counts[0]);i++) {
        for (unsigned mask=0;mask<8;mask++) {
            bool expected=counts[i]!=0 && mask==1;
            haoge_springtwelve_appcleaner_expect(
                haoge_springtwelve_appcleaner_policyMayClean(counts[i],mask&1,mask&2,mask&4)==expected,
                "unknown empty locked or SpringBoard layout stays protected");
        }
    }
    struct { double x,y; bool direction,pull; } cases[]={
        {0,0,false,false},{0,-100,false,false},{0,45,true,false},
        {0,45.00001,true,true},{0,44.99999,true,false},{0,100,true,true},
        {45,45,false,false},{-45,45,false,false},{46,45,false,false},
        {100,46,false,false},{-100,46,false,false},{44,46,true,true},
        {-44,46,true,true},{0,1,true,false},{NAN,100,false,false},
        {0,NAN,false,false},{INFINITY,100,false,false},
        {0,INFINITY,false,false},{-INFINITY,100,false,false},
        {0,-INFINITY,false,false}
    };
    for (size_t i=0;i<sizeof(cases)/sizeof(cases[0]);i++) {
        haoge_springtwelve_appcleaner_expect(
            haoge_springtwelve_appcleaner_policyDirection(cases[i].x,cases[i].y)==cases[i].direction,
            "direction and non-finite guard");
        haoge_springtwelve_appcleaner_expect(
            haoge_springtwelve_appcleaner_policyPull(cases[i].x,cases[i].y)==cases[i].pull,
            "45 point pull threshold");
        for (unsigned mask=0;mask<8;mask++) {
            bool expected=mask==3 && cases[i].pull;
            haoge_springtwelve_appcleaner_expect(
                haoge_springtwelve_appcleaner_policyShouldToggle(mask&1,mask&2,mask&4,
                    cases[i].x,cases[i].y)==expected,
                "cancelled unarmed or not-ended gestures cannot toggle");
        }
    }
    printf("PASS AppCleaner production C policy: %u checks; no UIKit/private-API runtime claimed\n",
           haoge_springtwelve_appcleaner_testCount);
    return 0;
}
