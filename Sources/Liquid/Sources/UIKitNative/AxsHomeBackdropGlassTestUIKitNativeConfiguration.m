// Standalone adapter. No CFPreferences, filesystem, RootHide, Darwin observers or auth.
#import "AxsHomeBackdropGlassTestUIKitNativeBackend.h"
#include <math.h>
double AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(NSDictionary *configuration,NSString *key,double suppliedDefault) {
    id value=configuration[key];
    return [value isKindOfClass:NSNumber.class] && isfinite([value doubleValue]) ? [value doubleValue] : suppliedDefault;
}
BOOL AxsHomeBackdropGlassTestUIKitNativeIsOperatingSystemAtLeast(uint32_t platform,uint32_t major,uint32_t minor,uint32_t patch) {
    if (platform!=2) return NO; // This port is iOS only; other platforms unsupported.
    NSOperatingSystemVersion version={(NSInteger)major,(NSInteger)minor,(NSInteger)patch};
    return [[NSProcessInfo processInfo] isOperatingSystemAtLeastVersion:version];
}
