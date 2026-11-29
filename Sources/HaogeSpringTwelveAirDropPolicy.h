#pragma once
#import <Foundation/Foundation.h>

// Reconstructed from HideAirDrop 1.1.0's shared exclusion helper. Keep the
// caller's list unchanged, preserving identity if AirDrop is already excluded.
static inline NSArray *haoge_springtwelve_airDropExclusions(
    NSArray *types, NSString *airDropType, BOOL enabled) {
    if (!enabled || [types containsObject:airDropType]) return types;
    NSMutableArray *result = types ? [types mutableCopy] : [NSMutableArray array];
    [result addObject:airDropType];
    return [result copy];
}
