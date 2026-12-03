#ifndef HAOGE_CALLRECORDER_VOIP_POLICY_TESTS
#error "Compile policy tests with HAOGE_CALLRECORDER_VOIP_POLICY_TESTS"
#endif
#import <Foundation/Foundation.h>
#import "../Sources/HaogeCallRecorderVoIPPolicy.h"
#include <stdio.h>
#include <stdlib.h>

static unsigned haoge_voip_test_count;
static void check(BOOL value) { ++haoge_voip_test_count; if (!value) abort(); }
static NSUUID *u(NSString *value) { return [[NSUUID alloc] initWithUUIDString:value]; }

int main(void) { @autoreleasepool {
    check([HaogeCallRecorderVoIPRecordingEnabledKey hasPrefix:@"haoge_springtwelve_"]);
    NSUUID *owner=u(@"00000000-0000-0000-0000-000000000001");
    NSUUID *other=u(@"00000000-0000-0000-0000-000000000002");
    HaogeCallRecorderVoIPPolicy *p=[HaogeCallRecorderVoIPPolicy new];

    check([p haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:NO]==HaogeCallRecorderVoIPActionNone);
    check([p haoge_callrecorder_observeUUID:owner connected:NO ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionNone);
    check([p haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:YES enabled:YES]==HaogeCallRecorderVoIPActionNone);

    check([p haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStart);
    check([p.haoge_callrecorder_pendingUUID isEqual:owner]);
    check(p.haoge_callrecorder_ownerUUID==nil && !p.haoge_callrecorder_sessionStarted);
    [p haoge_callrecorder_sessionStartedForUUID:owner];
    check([p haoge_callrecorder_ownsUUID:owner]);
    check([p haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionKeep);
    check([p haoge_callrecorder_observeUUID:other connected:NO ended:YES cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionKeep);
    check([p haoge_callrecorder_observeUUID:other connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStop);
    check([p haoge_callrecorder_observeUUID:other connected:YES ended:YES cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionKeep);
    check([p haoge_callrecorder_preferenceEnabled:NO]==HaogeCallRecorderVoIPActionStop);
    check([p haoge_callrecorder_observeCellularActive:YES]==HaogeCallRecorderVoIPActionStop);
    check([p haoge_callrecorder_observeUUID:owner connected:NO ended:YES cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStop);
    [p haoge_callrecorder_sessionStoppedForUUID:owner];
    check(!p.haoge_callrecorder_sessionStarted && ![p haoge_callrecorder_ownsUUID:owner]);

    HaogeCallRecorderVoIPPolicy *q=[HaogeCallRecorderVoIPPolicy new];
    [q haoge_callrecorder_updateConnectedUUIDs:[NSSet setWithObjects:owner,other,nil]];
    check([q haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionNone);
    [q haoge_callrecorder_updateConnectedUUIDs:[NSSet setWithObject:owner]];
    check([q haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStart);
    [q haoge_callrecorder_sessionStartedForUUID:other];
    check(q.haoge_callrecorder_ownerUUID==nil && !q.haoge_callrecorder_sessionStarted);
    [q haoge_callrecorder_sessionStartedForUUID:owner];
    check([q haoge_callrecorder_ownsUUID:owner]);
    check([q haoge_callrecorder_reconcileActiveUUIDs:[NSSet setWithObject:owner] cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionNone);
    check([q haoge_callrecorder_reconcileActiveUUIDs:[NSSet setWithObject:other] cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStop);
    [q haoge_callrecorder_sessionStoppedForUUID:owner];
    check([q haoge_callrecorder_reconcileActiveUUIDs:[NSSet setWithObject:other] cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionNone);

    HaogeCallRecorderVoIPPolicy *r=[HaogeCallRecorderVoIPPolicy new];
    check([r haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStart);
    [r haoge_callrecorder_markPendingAttempt];
    [r haoge_callrecorder_clearPendingSession];
    check(r.haoge_callrecorder_pendingUUID==nil && r.haoge_callrecorder_ownerUUID==nil);
    check([r haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionNone);
    [r haoge_callrecorder_resetAttempts];
    check([r haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStart);
    [r haoge_callrecorder_clearPendingSession];
    [r haoge_callrecorder_updateConnectedUUIDs:[NSSet set]];
    check([r haoge_callrecorder_observeUUID:owner connected:YES ended:YES cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionNone);
    check([r haoge_callrecorder_observeUUID:owner connected:YES ended:NO cellular:NO enabled:YES]==HaogeCallRecorderVoIPActionStart);
    printf("PASS %u CallKit default-off, pending/owner, multi-call, reconcile and missed-event retry checks\n",haoge_voip_test_count);
    return 0;
}}
