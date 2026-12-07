#import "HaogeSpringTwelveTouchFlowStorage.h"
// The PreferenceBundle can write only the master switch. Legacy keys stay inert.
BOOL haoge_springtwelve_touchflow_writePreference(NSString *key, id value, NSError **error) {
    if (![key isEqual:@"enabled"] || ![value isKindOfClass:NSNumber.class]) {
        if (error) *error=[NSError errorWithDomain:HaogeSpringTwelveTouchFlowPreferencesDomain code:3
            userInfo:@{NSLocalizedDescriptionKey:@"Only the enabled switch can be changed"}];
        return NO;
    }
    value=@([value boolValue]);
    NSString *path = haoge_springtwelve_touchflow_preferencesPath();
    if (key.length == 0 || path.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:HaogeSpringTwelveTouchFlowPreferencesDomain code:1
                                    userInfo:@{NSLocalizedDescriptionKey: @"Invalid preference path or key"}];
        }
        return NO;
    }
    NSFileManager *manager = [NSFileManager defaultManager];
    NSMutableDictionary *values;
    if ([manager fileExistsAtPath:path]) {
        NSData *existing = [NSData dataWithContentsOfFile:path options:0 error:error];
        id decoded = existing ? [NSPropertyListSerialization propertyListWithData:existing
                         options:NSPropertyListMutableContainers format:NULL error:error] : nil;
        if (![decoded isKindOfClass:[NSDictionary class]]) {
            if (error && !*error) {
                *error = [NSError errorWithDomain:HaogeSpringTwelveTouchFlowPreferencesDomain code:2
                                        userInfo:@{NSLocalizedDescriptionKey: @"Preferences are not a dictionary"}];
            }
            return NO;
        }
        values = [decoded mutableCopy];
    } else {
        values = [haoge_springtwelve_touchflow_readPreferences() mutableCopy];
    }
    values[@"enabled"] = value;
    if (![manager createDirectoryAtPath:[path stringByDeletingLastPathComponent]
            withIntermediateDirectories:YES attributes:nil error:error]) {
        return NO;
    }
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:values
                         format:NSPropertyListBinaryFormat_v1_0 options:0 error:error];
    if (!data || ![data writeToFile:path options:NSDataWritingAtomic error:error]) {
        return NO;
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:HaogeSpringTwelveTouchFlowPreferencesDomain];
    // Mirror the whole snapshot so cfprefsd cannot flush stale unrelated keys.
    [defaults setPersistentDomain:values forName:HaogeSpringTwelveTouchFlowPreferencesDomain];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)HaogeSpringTwelveTouchFlowPreferencesChanged, NULL, NULL, true);
    return YES;
}
