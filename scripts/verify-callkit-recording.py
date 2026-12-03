#!/usr/bin/env python3
"""Structural contract for the opt-in CallKit recording path."""
from pathlib import Path
import json, plistlib
R=Path(__file__).resolve().parent.parent
key='haoge_springtwelve_voipRecordingEnabled'
page=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelvePhone.plist').read_bytes())
items={x['key']:x for x in page['items'] if 'key' in x}
assert key in items and items[key]['default'] is False and items[key]['defaults']=='com.haoge.springtwelve'
assert json.loads((R/'scripts/preferences-contract.json').read_text())[key]['default'] is False
hook=(R/'Hooks/HaogeCallRecording.xm').read_text()
policy=(R/'Sources/HaogeCallRecorderVoIPPolicy.h').read_text()
assert '#import <CallKit/CallKit.h>' in hook
assert '<CXCallObserverDelegate>' in hook and 'callObserver:(CXCallObserver *)observer callChanged:(CXCall *)call' in hook
assert '_haoge_callrecorder_voipObserver.calls' in hook
assert 'haoge_callrecorder_updateConnectedUUIDs:active' in hook
assert 'haoge_callrecorder_reconcileActiveUUIDs:active' in hook
assert 'haoge_callrecorder_pendingUUID' in hook and 'sessionStartedForUUID:_haoge_callrecorder_voipPolicy.haoge_callrecorder_pendingUUID' in hook
assert 'sessionStoppedForUUID:self->_haoge_callrecorder_voipPolicy.haoge_callrecorder_ownerUUID' in hook
assert '_haoge_callrecorder_snapshotTimer' in hook and '5*NSEC_PER_SEC' in hook
assert 'reconcileSnapshotLocked:@"observer-installed"' in hook and 'reconcileSnapshotLocked:@"preference-enabled"' in hook
assert 'if (!calls.count) return;' in hook
start_body=hook[hook.index('- (void)haoge_callrecorder_startLocked {'):]
assert start_body.index('haoge_callrecorder_markPendingAttempt') < start_body.index('HaogeCallRecorderResolveHelper(@"HaogeCallRecorderRealtime")')
assert 'haoge_callrecorder_attemptedUUIDs' in policy and 'haoge_callrecorder_markPendingAttempt' in policy
assert 'haoge_callrecorder_resetAttempts' in policy and 'haoge_callrecorder_resetAttempts' in hook
assert 'callRecordingEnabled' in hook and key in policy
assert 'onHold:' not in hook and 'secondaryAudioShouldBeSilencedHint' not in hook
assert 'MUtoolRecord' not in hook and 'MUtoolMixer' not in hook
assert 'HaogeCallRecorderRealtime' in hook
for marker in ('voipEnabled=%d cellularActive=%d ctCalls=%ld', 'phoneEnabled=%d voipEnabled=%d ctCalls=%ld cxActive=%lu', 'source=%ld voipEnabled=%d phoneEnabled=%d'):
    assert marker in hook,('missing runtime gate diagnostic',marker)
pcm=(R/'HaogeRealtimeHelper/HaogeCallRecorderPCM.cpp').read_text()
assert 'kind=sample' in pcm and 'kind=host-drift' in pcm
call_browser=(R/'Hooks/HaogeRecordings.xm').read_text()
playback=(R/'Sources/HaogeCallRecorderPlaybackSession.h').read_text()
assert 'CallIdentification' not in hook and 'kCTCallIdentificationChangeNotification' not in hook
assert 'RecordingStateChanged' not in hook+call_browser and 'call-recording-state' not in hook+call_browser
assert 'postNotificationName:HaogeCallRecorderRecordingStateChanged' not in hook
assert '#import <dlfcn.h>' not in call_browser and 'AVAudioPlayerClass' not in call_browser
assert 'dlopen("/System/Library/Frameworks/AVFoundation.framework/AVFoundation"' not in call_browser
assert '[[AVAudioPlayer alloc] initWithContentsOfURL:snapshot error:&playerError]' in call_browser
assert '#import <dlfcn.h>' not in playback and 'dlopen("/System/Library/Frameworks/CallKit.framework/CallKit"' not in playback
policy_text=policy
assert policy_text.count('defined(HAOGE_CALLRECORDER_VOIP_POLICY_TESTS)')==4
pcm_header=(R/'HaogeRealtimeHelper/HaogeCallRecorderPCM.h').read_text()
assert pcm.count('HAOGE_CALLRECORDER_PCM_TEST_OBSERVER')==1 and pcm_header.count('HAOGE_CALLRECORDER_PCM_TEST_OBSERVER')==3
assert 'uint64_t prefix=0' not in pcm and 'PairObserver' not in pcm.replace('HAOGE_CALLRECORDER_PCM_TEST_OBSERVER','')
print('PASS A1-A4/B1 source cleanup and test-only compile boundaries')
print('PASS default-off CallKit key, connected-call snapshot, UUID ownership, gate diagnostics and existing MP3 helper integration')
