#!/usr/bin/env python3
"""Check startup integration structure; this does not execute private iOS hooks."""
from pathlib import Path
import hashlib, plistlib, re
R=Path(__file__).resolve().parent.parent
entry=(R/'Hooks/HaogeSpringTwelveMisc.xm').read_text()
assert entry.count('%ctor') == 1
assert 'HaogeSpringTwelveConfig' not in entry
assert 'haoge_springtwelve_readPreferences()' in entry
for bit, installer in [('HaogeSpringTwelveMiscIOS27','HaogeSpringTwelveInstallIOS27StatusBar'),
                       ('HaogeSpringTwelveMiscMotionX','HaogeSpringTwelveInstallMotionX')]:
    assert f'if (modules & {bit}) {installer}();' in entry
assert entry.index('haoge_springtwelve_readPreferences()') < entry.index('haoge_springtwelve_miscStartupModules(')
files=list((R/'Sources').glob('HaogeSpringTwelveI27*.mm'))
assert len(files)==4
motion=R/'Sources/HaogeSpringTwelveMotionX.mm'
for file in files+[motion]:
    source=file.read_text()
    assert not re.search(r'__attribute__\s*\(\(\s*constructor',source),file
    assert 'HaogeSpringTwelveConfig' not in source, file
hooks=(R/'Sources/HaogeSpringTwelveI27Hooks.mm').read_text()
assert 'extern "C" void HaogeSpringTwelveInstallIOS27StatusBar(void)' in hooks
assert 'dispatch_once(&installOnce' in hooks
assert 'else HaogeSpringTwelveI27SuppressNativeNetworkImage(view);' in hooks
mx=motion.read_text()
assert 'extern "C" void HaogeSpringTwelveInstallMotionX(void)' in mx
assert 'pthread_once(&HaogeSpringTwelveMotionXInstallOnce, HaogeSpringTwelveMotionXInitialize);' in mx
assert mx.index('HaogeSpringTwelveMotionXProcess("replayd")') < mx.index('HaogeSpringTwelveMotionXProcess("backboardd")')
for selector in ['systemRecording','setPreferredFrameRateRange:','RPMovieWriter','maximumFramesPerSecond']:
    assert selector in mx
mk=(R/'Makefile').read_text()
assert 'Sources/HaogeSpringTwelveMotionX.mm_CFLAGS += -fno-objc-arc' in mk
assert 'CoreMedia' in mk and 'HaogeSpringTwelve_LIBRARIES = substrate' in mk
assert re.findall(r'^TWEAK_NAME\s*=\s*(.+)',mk,re.M)==['HaogeSpringTwelve']
main=(R/'Hooks/HaogeSpringTwelveMain.xm').read_text()
for process in ['SpringBoard','MobilePhone','druid','pasted']:
    assert f'@"{process}"' in main
# Installation scripts must remain exactly the 45 baseline; no imported killall.
for rel, digest in {
    'layout/DEBIAN/postinst':'39835750365772a249603418baf4d6e4bbf7e5b90d2728b173fcdbb4e9998fc2',
    'layout/DEBIAN/postrm':'ABSENT',
}.items():
    p=R/rel
    if digest=='ABSENT': assert not p.exists(), rel
    else: assert hashlib.sha256(p.read_bytes()).hexdigest()==digest, rel
# v47: destructive action is downstream of successful persistence only.
prefs=(R/'HaogeSpringTwelvePrefs/HaogeSpringTwelveRootListController.m').read_text()
writer=prefs.index('if (!haoge_springtwelve_writePreference(key, value, &error))')
callback=prefs.index('[self haoge_springtwelve_didSavePreference:key', writer)
assert '[self reloadSpecifiers];\n        return;' in prefs[writer:callback]
page=(R/'HaogeSpringTwelvePrefs/HaogeSpringTwelveMiscListController.m').read_text()
assert 'haoge_springtwelve_motionXNeedsServiceRestart(key, previousValue, currentValue)' in page
assert '"restart-motionx-services"' in page and 'posix_spawn(&pid' in page
misc=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveMisc.plist').read_bytes())
root=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveRoot.plist').read_bytes())
assert root['items'][4] == {'cell':'PSLinkCell','label':'剪切板','detail':'HaogeSpringTwelveKayokoPrefsController'}
assert not any('Kayoko' in item.get('label','') or item.get('label') in ('剪贴板管理','剪切板') for item in misc['items'])
groups = [item for item in misc['items'] if item.get('cell') == 'PSGroupCell']
assert all(item.get('label') in ('电池设备信息','电源菜单') for item in groups if 'footerText' in item)
assert groups[-1].get('label') == '电源菜单'
assert misc['items'][-1].get('key') == 'lsPowerMenuOnDesktop'
assert groups[-1].get('footerText') == '菜单中的注销与重启操作具有风险；所有破坏性操作均要求二次确认。'
print('PASS Misc source integration: 2 startup-gated explicit installers; 1 dylib; MRC scoped; install scripts unchanged; v47 saved-only restart; Kayoko moved to dedicated root category; battery footer only (not hook/device tests)')
