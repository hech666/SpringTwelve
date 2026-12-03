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
print('PASS WeChat filter and observation-only diagnostics contract')
