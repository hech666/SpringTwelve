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
assert 'callRecordingEnabled' in hook and key in policy
assert 'onHold:' not in hook and 'secondaryAudioShouldBeSilencedHint' not in hook
assert 'MUtoolRecord' not in hook and 'MUtoolMixer' not in hook
assert 'HaogeCallRecorderRealtime' in hook
for marker in ('voipEnabled=%d cellularActive=%d ctCalls=%ld', 'phoneEnabled=%d voipEnabled=%d ctCalls=%ld cxActive=%lu', 'source=%ld voipEnabled=%d phoneEnabled=%d'):
    assert marker in hook,('missing runtime gate diagnostic',marker)
pcm=(R/'HaogeRealtimeHelper/HaogeCallRecorderPCM.cpp').read_text()
assert 'kind=sample' in pcm and 'kind=host-drift' in pcm
print('PASS default-off CallKit key, connected-call snapshot, UUID ownership, gate diagnostics and existing MP3 helper integration')
