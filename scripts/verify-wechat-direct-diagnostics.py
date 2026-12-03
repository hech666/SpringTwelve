#!/usr/bin/env python3
from pathlib import Path
import plistlib

ROOT = Path(__file__).resolve().parents[1]
make = (ROOT / 'Makefile').read_text()
plist = plistlib.loads((ROOT / 'HaogeSpringTwelve.plist').read_bytes())
diag = (ROOT / 'Hooks/HaogeWeChatDirectDiagnostics.xm').read_text()
main = (ROOT / 'Hooks/HaogeSpringTwelveMain.xm').read_text()
misc = (ROOT / 'Hooks/HaogeSpringTwelveMisc.xm').read_text()
airdrop = (ROOT / 'Hooks/HaogeSpringTwelveAirDrop.xm').read_text()
assert 'WeChat' in make
bundles = plist['Filter']['Bundles']
assert 'com.tencent.xin' in bundles
assert 'HaogeCallRecorderVoIPPolicy.h' not in diag
assert 'haoge_callrecorder_startLocked' not in diag
assert 'HaogeCallRecorderSpawn' not in diag
assert 'objc_msgSend' not in diag
assert '%orig' in diag
assert 'com.tencent.xin' in misc and 'com.tencent.xin' in airdrop
assert 'WeChat' in main
assert 'NSHomeDirectory()' in diag
assert 'Documents/HaogeCallRecorder/Diagnostics/HaogeWeChat-direct-diagnostics.log' in diag
assert 'Library/Caches/HaogeCallRecorder/Diagnostics/HaogeWeChat-direct-diagnostics.log' in diag
assert 'bootstrap-v2 loaded' in diag
assert 'global-mirror writable=' in diag and 'local-write-failed' in diag
assert 'fileRead=%d dictionary=%d fileKeyPresent=%d effectiveKey=%@ enabled=%d' in diag
assert 'dataWithContentsOfFile:haoge_springtwelve_preferencesPath() options:0 error:&readError' in diag
assert 'HaogeWeChatDirectEmit(message, YES)' in diag
assert 'detail && !HaogeWeChatDirectEnabled()' in diag
assert 'NSFileManager.class' not in diag
assert 'pending.fetch_add(1)' in diag and 'pending.fetch_sub(1)' in diag
assert 'MIN(objc_getClassList(classes, capacity), capacity)' in diag
assert 'if (!NSThread.isMainThread)' in diag
assert '!result && error && *error' in diag
ctor = diag.split('%ctor {', 1)[1]
assert 'if (!HaogeWeChatDirectEnabled()) return;' not in ctor
assert ctor.index('bootstrap-v2 loaded') < ctor.index('%init(')
assert 'addObserverForName:HaogeSpringTwelvePreferencesChanged' in ctor
assert 'generation != scheduledGeneration' in diag
for forbidden in ('posix_spawn', 'AVAudioEngine', 'installTap', 'sandbox_extension', 'performSelector', 'methodForSelector'):
    assert forbidden not in diag, forbidden
workflow = (ROOT / '.github/workflows/build.yml').read_text()
assert 'python3 scripts/verify-wechat-direct-diagnostics.py' in workflow
print('PASS WeChat container log, ungated health markers, opt-in detail, bounded writer and observation-only contract')
