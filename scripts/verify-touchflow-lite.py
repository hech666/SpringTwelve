#!/usr/bin/env python3
"""TouchFlow source integration contract only; not a compiler or device test."""
from pathlib import Path
import re, plistlib, subprocess

R=Path(__file__).resolve().parent.parent
A=R/'Addons/HaogeSpringTwelveTouchFlow'
listed=subprocess.check_output(['rg','--files','-uuu',str(A)],text=True).splitlines()
files=sorted(Path(x) for x in listed)
assert len(files)==23 and sum(f.suffix in {'.m','.h'} for f in files)==22
texts={f:f.read_text() for f in files if f.suffix in {'.m','.h'}}
alltext='\n'.join(texts.values())
for token in ('HaogeTouchFlow','haoge_touchflow_','com.haoge.touchflow','bottomLeft','statusLeft','statusRight','desktopLongPress','statusDistance','longPressDuration','SBRootFolderView','_handleStatusBarPullDownGesture:','AVFoundation','MediaRemote','runShortcut','openApp','needsValue','actionNeedsValue'):
    assert token not in alltext, token
for action in ('controlCenter','lock','appSwitcher','flashlight','playPause','nextTrack','previousTrack','openURL'):
    assert '@"'+action+'"' not in alltext, action
catalog=(A/'Sources/HaogeSpringTwelveTouchFlowActionCatalog.m').read_text()
expected=['respring','screenshot','screenRecording','kayokoClipboard','wechatPay','alipayPay','wechatScan','alipayScan']
assert re.findall(r'@"identifier"\s*:\s*@"([^"]+)"',catalog)==expected
shared=(A/'Sources/HaogeSpringTwelveTouchFlowShared.h').read_text()
assert 'return @[@"bottomRight",@"bottomRightFar"];' in shared
for f,text in texts.items():
    for inc in re.findall(r'^\s*#(?:import|include)\s+"([^"]+)"',text,re.M):
        assert any((A/d/inc).is_file() for d in ('Sources','Headers','Preferences','Hooks')), (f,inc)
    t=re.sub(r'//[^\n]*|/\*[\s\S]*?\*/|@?"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', '',text)
    stack=[]
    for c in t:
        if c in '{[(': stack.append(c)
        elif c in '}])': assert stack and stack.pop()=={'}':'{',']':'[',')':'('}[c],f
    assert not stack, f
    assert len(re.findall(r'@(interface|implementation)\b',t))==len(re.findall(r'@end\b',t)),f
    if f.parent.name in {'Sources','Hooks'}:
        assert not any(x in text for x in ('writePreference(','setPersistentDomain:','writeToFile:','registerDefaults:')),(f,'runtime writer')
mk=(A/'HaogeSpringTwelveTouchFlowAddon.mk').read_text()
manifest=set(re.findall(r'\$\(HaogeSpringTwelveTouchFlow_ADDON_DIR\)/([^\s]+\.m)',mk))
assert manifest=={str(f.relative_to(A)) for f in files if f.suffix=='.m'}
main=(R/'Makefile').read_text()
prefs=(R/'HaogeSpringTwelvePrefs/Makefile').read_text()
assert main.index('include Addons/HaogeSpringTwelveTouchFlow/HaogeSpringTwelveTouchFlowAddon.mk') < main.index('include $(THEOS_MAKE_PATH)/tweak.mk')
assert 'HaogeSpringTwelve_FILES += $(HaogeSpringTwelveTouchFlow_RUNTIME_FILES)' in main
assert 'HaogeSpringTwelve_CFLAGS += $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)' in main
assert prefs.index('include ../Addons/HaogeSpringTwelveTouchFlow/HaogeSpringTwelveTouchFlowAddon.mk') < prefs.index('include $(THEOS_MAKE_PATH)/bundle.mk')
assert 'HaogeSpringTwelvePrefs_FILES += $(HaogeSpringTwelveTouchFlow_PREFERENCES_FILES)' in prefs
assert 'HaogeSpringTwelvePrefs_CFLAGS += $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)' in prefs
assert re.findall(r'^TWEAK_NAME\s*=\s*(.+)',main,re.M)==['HaogeSpringTwelve']
assert 'SUBPROJECTS += HaogeSpringTwelvePrefs PowerHelper HaogeRealtimeHelper HaogeWeChatDirect' in main
entry=(R/'Hooks/HaogeSpringTwelveMain.xm').read_text()
assert '#import "HaogeSpringTwelveTouchFlowAddon.h"' in entry
assert 'if ([process isEqualToString:@"SpringBoard"])\n            haoge_springtwelve_touchflow_bootstrap();' in entry
bootstrap=(A/'Hooks/HaogeSpringTwelveTouchFlowBootstrap.m').read_text()
assert all(s in bootstrap for s in ('com.apple.springboard','processName','dispatch_get_main_queue','dispatch_once','installHooks'))
assert not re.search(r'__attribute__\s*\(\(\s*constructor|^\s*%ctor',bootstrap,re.M)
links=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveRoot.plist').read_bytes())['items']
assert len(links)==7 and links[3]=={'cell':'PSLinkCell','label':'区域截图','detail':'Snapper4RootListController'} and links[4]=={'cell':'PSLinkCell','label':'剪切板','detail':'HaogeSpringTwelveKayokoPrefsController'} and links[5]=={'cell':'PSLinkCell','label':'应用数据','detail':'ADPreferencesController'} and links[6]=={'cell':'PSLinkCell','label':'杂七杂八','detail':'HaogeSpringTwelveMiscListController'}
geometry=(A/'Sources/HaogeSpringTwelveTouchFlowGeometry.h').read_text()
assert '*farDistance=*nearDistance+1' not in geometry
assert geometry.index('upward(dx,dy,farDistance)')<geometry.index('upward(dx,dy,nearDistance)')
assert (R/'HaogeWeChatDirect/HaogeWeChatDirect.xm').is_file()
assert (R/'Sources/HaogeCallRecorderWeChatNamingContext.h').is_file()
assert 'RecordingIndicator' not in (R/'Hooks/HaogeCallRecording.xm').read_text()
print('TouchFlow PASS: exact 2 triggers/8 actions, 22 .h/.m, imports/lexical structure, read-only runtime, explicit launch-gated startup, legacy WeChat direct/naming + no recording overlay retained, single-dylib integration and Misc-only master switch; source contract only, NOT compilation/device tests.')
