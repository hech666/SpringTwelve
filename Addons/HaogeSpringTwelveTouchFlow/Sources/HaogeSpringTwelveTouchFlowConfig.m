#import "HaogeSpringTwelveTouchFlowConfig.h"
#import "HaogeSpringTwelveTouchFlowPreferences.h"
#import "HaogeSpringTwelveTouchFlowShared.h"

@interface HaogeSpringTwelveTouchFlowConfig ()
@property (atomic, copy) NSDictionary *haoge_springtwelve_touchflow_values;
@property (nonatomic, strong) dispatch_queue_t haoge_springtwelve_touchflow_reloadQueue;
@end

static void haoge_springtwelve_touchflow_preferencesDidChange(CFNotificationCenterRef center, void *observer,
                                          CFStringRef name, const void *object, CFDictionaryRef info) {
    (void)center; (void)name; (void)object; (void)info;
    HaogeSpringTwelveTouchFlowConfig *config = (__bridge HaogeSpringTwelveTouchFlowConfig *)observer;
    dispatch_async(config.haoge_springtwelve_touchflow_reloadQueue, ^{
        [config haoge_springtwelve_touchflow_reload];
    });
}

@implementation HaogeSpringTwelveTouchFlowConfig

+ (instancetype)haoge_springtwelve_touchflow_shared {
    static HaogeSpringTwelveTouchFlowConfig *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _haoge_springtwelve_touchflow_reloadQueue = dispatch_queue_create("com.haoge.springtwelve.touchflow.preferences", DISPATCH_QUEUE_SERIAL);
        [self haoge_springtwelve_touchflow_reload];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge const void *)self, haoge_springtwelve_touchflow_preferencesDidChange,
            (__bridge CFStringRef)HaogeSpringTwelveTouchFlowPreferencesChanged, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
        // Close the window between the first read and observer registration.
        dispatch_async(_haoge_springtwelve_touchflow_reloadQueue, ^{ [self haoge_springtwelve_touchflow_reload]; });
    }
    return self;
}

- (void)haoge_springtwelve_touchflow_reload {
    self.haoge_springtwelve_touchflow_values = haoge_springtwelve_touchflow_resolvedPreferences(haoge_springtwelve_touchflow_readPreferences());
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:HaogeSpringTwelveTouchFlowPreferencesChanged object:self];
    });
}

- (id)haoge_springtwelve_touchflow_valueForKey:(NSString *)key defaultValue:(id)defaultValue {
    return self.haoge_springtwelve_touchflow_values[key] ?: defaultValue;
}

- (NSDictionary *)haoge_springtwelve_touchflow_snapshot { return self.haoge_springtwelve_touchflow_values ?: @{}; }

- (BOOL)haoge_springtwelve_touchflow_isEnabled {
    id value = [self haoge_springtwelve_touchflow_valueForKey:@"enabled" defaultValue:@(NO)];
    return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

- (void)dealloc {
    CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                            (__bridge const void *)self);
}

@end
