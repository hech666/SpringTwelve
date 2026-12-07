/* Production selection/settle helpers. Model facts, NOT UIKit hitTest or device runtime. */
#include "../Addons/HaogeSpringTwelveAppCleaner/Sources/HaogeSpringTwelveAppCleanerPolicy.h"
#include <stdio.h>
#include <stdlib.h>
static unsigned assertions;
static void expect(bool actual, const char *name) {
    assertions++;
    if (!actual) { fprintf(stderr,"FAIL %s\n",name); exit(1); }
}
static bool legacy90(const bool safe[3], const unsigned order[3]) {
    bool any = false;
    for (unsigned i=0;i<3;i++) { if (!safe[order[i]]) return false; any = true; }
    return any;
}
int main(void) {
    /* Approximate screenshot rectangles are illustrative inputs, not measured private view frames. */
    expect(haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,296,632,1370),"front screenshot geometry eligible");
    expect(haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,28,310,632,1340),"overlapped neighbour also passes old width/y filter");
    const unsigned permutations[6][3]={{0,1,2},{0,2,1},{1,0,2},{1,2,0},{2,0,1},{2,1,0}};
    const bool safe[3]={false,true,false};
    for(unsigned p=0;p<6;p++) {
        expect(!legacy90(safe,permutations[p]),"old90 rejects overlapping neighbours in every order");
        bool selected=false;
        for(unsigned i=0;i<3;i++) selected=haoge_springtwelve_appcleaner_policyAccumulateFront(selected,true,safe[permutations[p][i]]);
        expect(selected,"one independently safe front card survives occluded neighbours");
    }
    for(unsigned mask=0;mask<8;mask++) {
        bool selected=false;
        for(unsigned i=0;i<3;i++) selected=haoge_springtwelve_appcleaner_policyAccumulateFront(selected,true,(mask & (1u<<i))!=0);
        expect(selected==(mask!=0),"at least one safe card required, never all-unsafe");
    }
    expect(!haoge_springtwelve_appcleaner_policyAccumulateFront(false,false,true),"non-overview safe geometry does not activate");
    const double bad[5]={0,-1,NAN,INFINITY,-INFINITY};
    for(unsigned i=0;i<5;i++) {
        expect(!haoge_springtwelve_appcleaner_policyOverviewCard(bad[i],2000,146,296,632,1370),"bad window width rejected");
        expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,bad[i],146,296,632,1370),"bad window height rejected");
        expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,296,bad[i],1370),"bad card width rejected");
        expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,296,632,bad[i]),"bad card height rejected");
    }
    expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,-800,296,632,1370),"offscreen sidecard rejected");
    expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,NAN,632,1370),"NaN frame rejected");
    expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,296,924,1370),"fullscreen card rejected");
    expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,-1000,632,1370),"entrance position rejected");
    expect(!haoge_springtwelve_appcleaner_policyOverviewCard(923,2000,146,1800,632,1370),"exit position rejected");
    for(unsigned active=0;active<2;active++) for(unsigned equal=0;equal<2;equal++) for(unsigned left=0;left<7;left++) {
        expect(haoge_springtwelve_appcleaner_policySettleCurrent(active,42,equal?42:43,left)==
            (active && equal && left>0 && left<=4),"settle is bounded and canceled by live OFF/epoch change");
    }
    bool exiting=true;
    for(unsigned i=0;i<20;i++) {
        exiting=haoge_springtwelve_appcleaner_policyLifecycle(exiting,false,false,false);
        expect(exiting,"settle/layout never grants missing lifecycle appearance");
    }
    printf("PASS AppCleaner overlap/settle: %u assertions; old90 counterexample reproduced; model only, not UIKit/device\n",assertions);
    return 0;
}
