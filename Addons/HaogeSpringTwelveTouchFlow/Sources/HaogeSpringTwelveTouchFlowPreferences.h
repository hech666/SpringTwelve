#pragma once
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import "HaogeSpringTwelveTouchFlowPaths.h"
static NSString * const HaogeSpringTwelveTouchFlowPreferencesDomain=@"com.haoge.springtwelve.touchflow";
static NSString * const HaogeSpringTwelveTouchFlowPreferencesChanged=@"com.haoge.springtwelve.touchflow.preferences-changed";
// Read-only in the injected runtime. No setters, default registration, or migration.
static inline NSDictionary *haoge_springtwelve_touchflow_readPreferences(void) {
    NSString *path=haoge_springtwelve_touchflow_preferencesPath();
    NSDictionary *values=[NSDictionary dictionaryWithContentsOfFile:path];
    if ([values isKindOfClass:NSDictionary.class]) return values;
    NSUserDefaults *defaults=[[NSUserDefaults alloc] initWithSuiteName:HaogeSpringTwelveTouchFlowPreferencesDomain];
    id saved=[defaults persistentDomainForName:HaogeSpringTwelveTouchFlowPreferencesDomain];
    return [saved isKindOfClass:NSDictionary.class]?saved:@{};
}
