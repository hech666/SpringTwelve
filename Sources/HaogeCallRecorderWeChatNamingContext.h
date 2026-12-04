#pragma once
#import <CallKit/CallKit.h>
#import "HaogeCallRecorderNamingContext.h"

// Metadata only. Uses the already-visible system call, not WeChat databases or hooks.
// Private getters are checked by the existing ABI guards and exact UUID equality.
@interface HaogeCallRecorderWeChatNamingContext : NSObject
- (instancetype)initWithCalls:(NSArray<CXCall *> *)calls owner:(NSUUID *)owner;
- (void)haoge_callrecorder_sampleCalls:(NSArray<CXCall *> *)calls;
- (NSDictionary *)haoge_callrecorder_finish;
@end
@implementation HaogeCallRecorderWeChatNamingContext {
    NSUUID *_haoge_callrecorder_uuid;
    NSString *_haoge_callrecorder_displayName;
    BOOL _haoge_callrecorder_confirmed, _haoge_callrecorder_closed, _haoge_callrecorder_ambiguous;
    NSUInteger _haoge_callrecorder_revision;
}
- (instancetype)initWithCalls:(NSArray<CXCall *> *)calls owner:(NSUUID *)owner {
    if ((self = [super init])) {
        NSMutableArray<CXCall *> *live = [NSMutableArray array];
        for (CXCall *call in calls) if ([call isKindOfClass:CXCall.class] && !call.hasEnded) [live addObject:call];
        if (live.count == 1 && live.firstObject.hasConnected &&
            [live.firstObject.UUID isKindOfClass:NSUUID.class] && (!owner || [owner isEqual:live.firstObject.UUID]))
            _haoge_callrecorder_uuid = [live.firstObject.UUID copy];
        // Never bind a later, unrelated call when metadata was absent at recording start.
        else _haoge_callrecorder_ambiguous = YES;
    }
    return self;
}
- (void)haoge_callrecorder_sampleCalls:(NSArray<CXCall *> *)calls {
    NSMutableSet<NSUUID *> *live = [NSMutableSet set];
    for (CXCall *call in calls) if ([call isKindOfClass:CXCall.class] && !call.hasEnded &&
        [call.UUID isKindOfClass:NSUUID.class]) [live addObject:call.UUID];
    NSUInteger revision;
    @synchronized (self) {
        if (_haoge_callrecorder_closed || _haoge_callrecorder_ambiguous || !_haoge_callrecorder_uuid) return;
        revision = ++_haoge_callrecorder_revision;
        if (!live.count) return; // Keep previously verified metadata when this call ends.
        if (live.count != 1 || ![live containsObject:_haoge_callrecorder_uuid]) {
            _haoge_callrecorder_ambiguous = YES; return;
        }
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            @synchronized (self) {
                if (self->_haoge_callrecorder_closed || self->_haoge_callrecorder_ambiguous ||
                    revision != self->_haoge_callrecorder_revision) return;
            }
            static void *framework; static dispatch_once_t once;
            dispatch_once(&once, ^{ framework = dlopen("/System/Library/PrivateFrameworks/TelephonyUtilities.framework/TelephonyUtilities", RTLD_LAZY | RTLD_LOCAL); });
            if (!framework) return;
            id center = HaogeCallRecorderNamingObject(NSClassFromString(@"TUCallCenter"), @"sharedInstance");
            id current = HaogeCallRecorderNamingObject(center, @"currentCalls");
            if (![current isKindOfClass:NSArray.class] || [current count] != 1) return;
            id call = [current firstObject];
            if (![call isKindOfClass:NSClassFromString(@"TUCall")]) return;
            BOOL connected = NO, conference = YES, telephony = YES;
            if (!HaogeCallRecorderNamingBool(call, @"isConnected", &connected) || !connected ||
                !HaogeCallRecorderNamingBool(call, @"isConferenced", &conference) || conference) return;
            id proxyUUID = HaogeCallRecorderNamingObject(call, @"uniqueProxyIdentifierUUID");
            id value = HaogeCallRecorderNamingObject(call, @"callUUID");
            NSUUID *callUUID = [value isKindOfClass:NSString.class] && [value length] <= 256 ?
                [[NSUUID alloc] initWithUUIDString:value] : nil;
            // No unique-call-only fallback: require an exact, typed UUID match.
            BOOL matched = [proxyUUID isKindOfClass:NSUUID.class] ?
                [proxyUUID isEqual:self->_haoge_callrecorder_uuid] : [callUUID isEqual:self->_haoge_callrecorder_uuid];
            if (!matched) return;
            id provider = HaogeCallRecorderNamingObject(call, @"provider");
            if (![provider isKindOfClass:NSClassFromString(@"TUCallProvider")] ||
                !HaogeCallRecorderNamingBool(provider, @"isTelephonyProvider", &telephony) || telephony) return;
            id bundle = HaogeCallRecorderNamingObject(provider, @"bundleIdentifier");
            if (![bundle isKindOfClass:NSString.class] || ![bundle isEqualToString:@"com.tencent.xin"]) return;
            NSString *person = HaogeCallRecorderSafeContactComponent(HaogeCallRecorderNamingObject(call, @"displayName"));
            @synchronized (self) {
                if (self->_haoge_callrecorder_closed || self->_haoge_callrecorder_ambiguous ||
                    revision != self->_haoge_callrecorder_revision) return;
                self->_haoge_callrecorder_confirmed = YES;
                if (person.length) self->_haoge_callrecorder_displayName = person;
            }
        } @catch (__unused NSException *exception) {
            // Private metadata availability must not change recording lifecycle or success.
        }
    });
}
- (NSDictionary *)haoge_callrecorder_finish {
    @synchronized (self) {
        _haoge_callrecorder_closed = YES;
        ++_haoge_callrecorder_revision;
        return _haoge_callrecorder_confirmed && !_haoge_callrecorder_ambiguous ?
            @{@"wechat":@YES, @"displayName":_haoge_callrecorder_displayName ?: @""} : @{};
    }
}
@end
