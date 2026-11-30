#import "HaogeSpringTwelveSettingsGuards.h"
#import "HaogeSpringTwelveActivation.h"

// Both modules enforce their own narrow process gates before observing settings.
// They share the existing collection preference snapshot and single tweak dylib.
%ctor {
    @autoreleasepool {
        haoge_springtwelve_settingsguard_start();
        haoge_springtwelve_activation_start();
    }
}
