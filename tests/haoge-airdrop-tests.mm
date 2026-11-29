#import <Foundation/Foundation.h>
#import "../Sources/HaogeSpringTwelveAirDropPolicy.h"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        NSString *airDrop = @"com.apple.UIKit.activity.AirDrop";
        NSArray *samples = @[@[], @[@"print"], @[@"copy", @"save"], @[airDrop],
            @[@"copy", airDrop, @"print"], @[airDrop, airDrop],
            [@[@"print"] mutableCopy], [@[airDrop] mutableCopy]];
        unsigned cases = 0;
        for (NSArray *types in samples) {
            NSArray *before = [types copy];
            assert(haoge_springtwelve_airDropExclusions(types, airDrop, NO) == types);
            NSArray *effective = haoge_springtwelve_airDropExclusions(types, airDrop, YES);
            assert([types isEqual:before]); // Never edit the app's original list.
            if ([before containsObject:airDrop]) {
                assert(effective == types); // Preserve identity and preexisting duplicates.
            } else {
                assert([effective isEqual:[before arrayByAddingObject:airDrop]]);
                assert(![effective isKindOfClass:NSMutableArray.class]);
            }
            assert(haoge_springtwelve_airDropExclusions(effective, airDrop, YES) == effective);
            cases += 3;
        }
        assert(haoge_springtwelve_airDropExclusions(nil, airDrop, NO) == nil);
        assert([haoge_springtwelve_airDropExclusions(nil, airDrop, YES) isEqual:@[airDrop]]);
        cases += 2;
        printf("PASS actual AirDrop exclusion helper: %u nil/order/copy/identity/idempotence checks; no UIKit/device execution\n", cases);
    }
    return 0;
}
