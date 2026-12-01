#include "../Sources/HaogeSpringTwelveBatteryPolicy.h"
#include <assert.h>
#include <float.h>
#include <stdio.h>

static unsigned haoge_springtwelve_battery_checks;
#define HAOGE_CHECK(condition) do { ++haoge_springtwelve_battery_checks; assert(condition); } while (0)
static int haoge_springtwelve_battery_close(double a, double b) {
    return isfinite(a) && isfinite(b) && fabs(a-b) <= 1e-10 * fmax(1.0, fabs(b));
}
int main(void) {
    const double missing[] = {NAN, INFINITY, -INFINITY};
    for (unsigned i=0; i<sizeof(missing)/sizeof(missing[0]); ++i) {
        double x=missing[i];
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryFiniteValue(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPositiveValue(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryCapacityMAh(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPositiveCapacityMAh(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPercent(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryCycleCount(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryVoltageV(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryTemperatureC(x)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPowerW(x,2000)));
        HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPowerW(4,x)));
        HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForWatts(x,20)==0);
    }
    HAOGE_CHECK(HaogeSpringTwelveBatteryCapacityMAh(1000000)==1000000);
    HAOGE_CHECK(haoge_springtwelve_battery_close(HaogeSpringTwelveBatteryCapacityMAh(1000001),1000.001));
    HAOGE_CHECK(HaogeSpringTwelveBatteryCapacityMAh(4500000)==4500);
    HAOGE_CHECK(HaogeSpringTwelveBatteryCapacityMAh(4500)==4500);
    HAOGE_CHECK(HaogeSpringTwelveBatteryCapacityMAh(0)==0);
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryCapacityMAh(-1)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPositiveCapacityMAh(0)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPositiveCapacityMAh(-1)));
    HAOGE_CHECK(haoge_springtwelve_battery_close(HaogeSpringTwelveBatteryCapacityMAh(4000000)/HaogeSpringTwelveBatteryCapacityMAh(5000)*100,80));
    for (int i=-1000;i<=2000;++i) {
        double raw=i/10.0, value=HaogeSpringTwelveBatteryPercent(raw);
        HAOGE_CHECK((i>=0 && i<=1000) ? value==raw : isnan(value));
    }
    HAOGE_CHECK(HaogeSpringTwelveBatteryCycleCount(0)==0);
    HAOGE_CHECK(HaogeSpringTwelveBatteryCycleCount(99)==99);
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryCycleCount(-1)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryCycleCount(0.5)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryVoltageV(0)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryVoltageV(-4000)));
    HAOGE_CHECK(HaogeSpringTwelveBatteryVoltageV(100)==100);
    HAOGE_CHECK(HaogeSpringTwelveBatteryVoltageV(4000)==4);
    HAOGE_CHECK(HaogeSpringTwelveBatteryVoltageV(4)==4);
    HAOGE_CHECK(haoge_springtwelve_battery_close(HaogeSpringTwelveBatteryTemperatureC(2534),25.34));
    HAOGE_CHECK(HaogeSpringTwelveBatteryTemperatureC(0)==0);
    HAOGE_CHECK(HaogeSpringTwelveBatteryTemperatureC(-500)==-5);
    HAOGE_CHECK(HaogeSpringTwelveBatteryTemperatureC(25)==0.25);
    HAOGE_CHECK(HaogeSpringTwelveBatteryPowerW(4,5000)==20);
    HAOGE_CHECK(HaogeSpringTwelveBatteryPowerW(4,-5000)==-20);
    HAOGE_CHECK(HaogeSpringTwelveBatteryPowerW(4,0)==0);
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPowerW(0,5000)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPowerW(-4,5000)));
    HAOGE_CHECK(isnan(HaogeSpringTwelveBatteryPowerW(DBL_MAX,DBL_MAX)));
    for (int mA=-10000;mA<=10000;mA+=10) {
        double power=HaogeSpringTwelveBatteryPowerW(4,mA);
        HAOGE_CHECK(haoge_springtwelve_battery_close(power,4.0*mA/1000.0));
        HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForBatteryWatts(power,0,20)==0);
        HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForBatteryWatts(power,1,20)==(mA<=0?0:(mA<5000?1:2)));
    }
    HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForWatts(-20,20)==0);
    HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForWatts(0,20)==0);
    HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForWatts(19.999,20)==1);
    HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForWatts(20,20)==2);
    HAOGE_CHECK(HaogeSpringTwelveBatteryChargeModeForWatts(20,101)==2);
    HAOGE_CHECK(HaogeSpringTwelveBatteryFastChargeThreshold(4)==20);
    HAOGE_CHECK(HaogeSpringTwelveBatteryFastChargeThreshold(5)==5);
    HAOGE_CHECK(HaogeSpringTwelveBatteryFastChargeThreshold(100)==100);
    HAOGE_CHECK(HaogeSpringTwelveBatteryFastChargeThreshold(101)==20);
    HAOGE_CHECK(HaogeSpringTwelveBatteryDurationSeconds(0)==8);
    HAOGE_CHECK(HaogeSpringTwelveBatteryDurationSeconds(1)==1);
    HAOGE_CHECK(HaogeSpringTwelveBatteryDurationSeconds(30)==30);
    HAOGE_CHECK(HaogeSpringTwelveBatteryDurationSeconds(31)==8);
    printf("PASS battery Info/Policy: %u production-header checks\n",haoge_springtwelve_battery_checks);
    return 0;
}
