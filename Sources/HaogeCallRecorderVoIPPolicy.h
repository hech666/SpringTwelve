#pragma once
#import <Foundation/Foundation.h>

// Independent, default-OFF preference. The PreferenceBundle owns persistence.
static NSString * const HaogeCallRecorderVoIPRecordingEnabledKey = @"haoge_springtwelve_voipRecordingEnabled";

typedef NS_ENUM(NSInteger, HaogeCallRecorderVoIPAction) {
    HaogeCallRecorderVoIPActionNone = 0,
    HaogeCallRecorderVoIPActionStart = 1,
    HaogeCallRecorderVoIPActionKeep = 2,
    HaogeCallRecorderVoIPActionStop = 3,
};

// Serial-queue state machine. It deliberately has no CallKit/telephony dependency,
// so host tests can exercise ownership and callback ordering without private APIs.
@interface HaogeCallRecorderVoIPPolicy : NSObject
@property(nonatomic, copy, readonly) NSUUID *haoge_callrecorder_ownerUUID;
@property(nonatomic, copy, readonly) NSUUID *haoge_callrecorder_pendingUUID;
@property(nonatomic, readonly) BOOL haoge_callrecorder_sessionStarted;
- (HaogeCallRecorderVoIPAction)haoge_callrecorder_observeUUID:(NSUUID *)uuid
                                                     connected:(BOOL)connected
                                                        ended:(BOOL)ended
                                                     cellular:(BOOL)cellularActive
                                                      enabled:(BOOL)enabled;
- (void)haoge_callrecorder_updateConnectedUUIDs:(NSSet<NSUUID *> *)activeUUIDs;
- (void)haoge_callrecorder_resetAttempts;
#if defined(HAOGE_CALLRECORDER_VOIP_POLICY_TESTS)
- (HaogeCallRecorderVoIPAction)haoge_callrecorder_observeCellularActive:(BOOL)cellularActive;
- (HaogeCallRecorderVoIPAction)haoge_callrecorder_preferenceEnabled:(BOOL)enabled;
#endif
- (void)haoge_callrecorder_sessionStartedForUUID:(NSUUID *)uuid;
- (void)haoge_callrecorder_markPendingAttempt;
- (void)haoge_callrecorder_clearPendingSession;
- (void)haoge_callrecorder_sessionStoppedForUUID:(NSUUID *)uuid;
#if defined(HAOGE_CALLRECORDER_VOIP_POLICY_TESTS)
- (BOOL)haoge_callrecorder_ownsUUID:(NSUUID *)uuid;
#endif
- (HaogeCallRecorderVoIPAction)haoge_callrecorder_reconcileActiveUUIDs:(NSSet<NSUUID *> *)activeUUIDs
                                                             cellular:(BOOL)cellularActive
                                                              enabled:(BOOL)enabled;
@end

@implementation HaogeCallRecorderVoIPPolicy {
    NSMutableDictionary<NSUUID *, NSDictionary *> *_haoge_callrecorder_calls;
    NSMutableSet<NSUUID *> *_haoge_callrecorder_attemptedUUIDs;
    NSUUID *_haoge_callrecorder_ownerUUID;
    NSUUID *_haoge_callrecorder_pendingUUID;
    BOOL _haoge_callrecorder_sessionStarted;
}
@synthesize haoge_callrecorder_ownerUUID = _haoge_callrecorder_ownerUUID;
@synthesize haoge_callrecorder_pendingUUID = _haoge_callrecorder_pendingUUID;
@synthesize haoge_callrecorder_sessionStarted = _haoge_callrecorder_sessionStarted;

- (instancetype)init {
    if ((self = [super init])) {
        _haoge_callrecorder_calls = [NSMutableDictionary dictionary];
        _haoge_callrecorder_attemptedUUIDs = [NSMutableSet set];
    }
    return self;
}

- (HaogeCallRecorderVoIPAction)haoge_callrecorder_observeUUID:(NSUUID *)uuid
                                                     connected:(BOOL)connected
                                                        ended:(BOOL)ended
                                                     cellular:(BOOL)cellularActive
                                                      enabled:(BOOL)enabled {
    if (![uuid isKindOfClass:NSUUID.class]) return HaogeCallRecorderVoIPActionNone;
    if (!enabled) [_haoge_callrecorder_attemptedUUIDs removeAllObjects];
    if (ended) {
        [_haoge_callrecorder_calls removeObjectForKey:uuid];
        [_haoge_callrecorder_attemptedUUIDs removeObject:uuid];
    } else _haoge_callrecorder_calls[uuid] = @{ @"connected": @(connected) };
    NSUInteger active = 0;
    for (NSDictionary *state in _haoge_callrecorder_calls.allValues)
        if ([state[@"connected"] boolValue]) active++;
    if (_haoge_callrecorder_ownerUUID) {
        BOOL ownerActive=[_haoge_callrecorder_calls[_haoge_callrecorder_ownerUUID][@"connected"] boolValue];
        if (!enabled || cellularActive || !ownerActive || active != 1)
            return _haoge_callrecorder_sessionStarted ? HaogeCallRecorderVoIPActionStop : HaogeCallRecorderVoIPActionNone;
        return HaogeCallRecorderVoIPActionKeep;
    }
    if (_haoge_callrecorder_pendingUUID) return HaogeCallRecorderVoIPActionNone;
    if (!enabled || cellularActive || active != 1 || !connected || ended ||
        [_haoge_callrecorder_attemptedUUIDs containsObject:uuid]) return HaogeCallRecorderVoIPActionNone;
    _haoge_callrecorder_pendingUUID = [uuid copy];
    return HaogeCallRecorderVoIPActionStart;
}

- (void)haoge_callrecorder_resetAttempts {
    [_haoge_callrecorder_attemptedUUIDs removeAllObjects];
}

- (void)haoge_callrecorder_updateConnectedUUIDs:(NSSet<NSUUID *> *)activeUUIDs {
    NSMutableDictionary *snapshot=[NSMutableDictionary dictionary];
    for (NSUUID *uuid in activeUUIDs) {
        if ([uuid isKindOfClass:NSUUID.class]) snapshot[uuid]=@{@"connected":@YES};
    }
    _haoge_callrecorder_calls=snapshot;
    [_haoge_callrecorder_attemptedUUIDs intersectSet:[NSSet setWithArray:snapshot.allKeys]];
}

#if defined(HAOGE_CALLRECORDER_VOIP_POLICY_TESTS)
- (HaogeCallRecorderVoIPAction)haoge_callrecorder_observeCellularActive:(BOOL)cellularActive {
    return cellularActive && _haoge_callrecorder_ownerUUID && _haoge_callrecorder_sessionStarted
        ? HaogeCallRecorderVoIPActionStop : HaogeCallRecorderVoIPActionNone;
}

- (HaogeCallRecorderVoIPAction)haoge_callrecorder_preferenceEnabled:(BOOL)enabled {
    return !enabled && _haoge_callrecorder_ownerUUID && _haoge_callrecorder_sessionStarted
        ? HaogeCallRecorderVoIPActionStop : HaogeCallRecorderVoIPActionNone;
}
#endif

- (void)haoge_callrecorder_sessionStartedForUUID:(NSUUID *)uuid {
    if (!uuid) uuid = _haoge_callrecorder_pendingUUID;
    if (![uuid isKindOfClass:NSUUID.class] || _haoge_callrecorder_ownerUUID || !_haoge_callrecorder_pendingUUID || ![_haoge_callrecorder_pendingUUID isEqual:uuid] || ![_haoge_callrecorder_calls[uuid][@"connected"] boolValue]) return;
    [_haoge_callrecorder_attemptedUUIDs addObject:uuid];
    _haoge_callrecorder_ownerUUID = [uuid copy];
    _haoge_callrecorder_pendingUUID = nil;
    _haoge_callrecorder_sessionStarted = YES;
}
- (void)haoge_callrecorder_markPendingAttempt {
    if (_haoge_callrecorder_pendingUUID)
        [_haoge_callrecorder_attemptedUUIDs addObject:_haoge_callrecorder_pendingUUID];
}
- (void)haoge_callrecorder_clearPendingSession {
    _haoge_callrecorder_pendingUUID = nil;
}

- (void)haoge_callrecorder_sessionStoppedForUUID:(NSUUID *)uuid {
    if (_haoge_callrecorder_ownerUUID && [_haoge_callrecorder_ownerUUID isEqual:uuid]) {
        _haoge_callrecorder_ownerUUID = nil;
        _haoge_callrecorder_sessionStarted = NO;
    }
}

#if defined(HAOGE_CALLRECORDER_VOIP_POLICY_TESTS)
- (BOOL)haoge_callrecorder_ownsUUID:(NSUUID *)uuid {
    return _haoge_callrecorder_sessionStarted && [_haoge_callrecorder_ownerUUID isEqual:uuid];
}
#endif
- (HaogeCallRecorderVoIPAction)haoge_callrecorder_reconcileActiveUUIDs:(NSSet<NSUUID *> *)activeUUIDs
                                                             cellular:(BOOL)cellularActive
                                                              enabled:(BOOL)enabled {
    if (!enabled) [_haoge_callrecorder_attemptedUUIDs removeAllObjects];
    if (_haoge_callrecorder_ownerUUID && _haoge_callrecorder_sessionStarted &&
        (!enabled || cellularActive || activeUUIDs.count != 1 || ![activeUUIDs containsObject:_haoge_callrecorder_ownerUUID]))
        return HaogeCallRecorderVoIPActionStop;
    return HaogeCallRecorderVoIPActionNone;
}
@end
