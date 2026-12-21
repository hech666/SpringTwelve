#!/usr/bin/env python3
"""Static source contract for AppData's single Misc toggle integration."""
from pathlib import Path
import plistlib
R=Path(__file__).resolve().parent.parent
A=R/'Addons/HaogeSpringTwelveAppData'
root=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveRoot.plist').read_bytes())
misc=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveMisc.plist').read_bytes())
assert not any(x.get('label') == '应用数据' for x in root['items'])
assert root['items'][-1] == {'cell':'PSLinkCell','label':'杂七杂八','detail':'HaogeSpringTwelveMiscListController'}
appdata=[x for x in misc['items'] if x.get('defaults') == 'com.fouadraheb.appdata']
assert appdata == [{'cell':'PSSwitchCell','label':'上滑图标打开应用数据','key':'SwipeUpEnabled','defaults':'com.fouadraheb.appdata','default':True,'PostNotification':'com.fouadraheb.appdata.swipeup-preferences-changed'}]
addon=(A/'HaogeSpringTwelveAppDataAddon.mk').read_text()
make=(A/'Tweak/Makefile').read_text()
main=(R/'Makefile').read_text()
prefs=(R/'HaogeSpringTwelvePrefs/Makefile').read_text()
assert 'HaogeSpringTwelveAppData_RUNTIME_SUBPROJECTS = Addons/HaogeSpringTwelveAppData/Tweak' in addon
assert '$(HaogeSpringTwelveAppData_RUNTIME_SUBPROJECTS)' in main
assert 'TWEAK_NAME = AppData' in make and '$(AD_APPDATA_FILES)' in make
assert 'AppData_PRIVATE_FRAMEWORKS = CoreServices' in make and 'AppData_LIBRARIES = z' in make
filter_path=A/'Tweak/AppData.plist'
assert plistlib.loads(filter_path.read_bytes()) == {'Filter':{'Bundles':['com.apple.springboard']}}
layout_filter=A/'layout/Library/MobileSubstrate/DynamicLibraries/AppData.plist'
assert plistlib.loads(layout_filter.read_bytes()) == plistlib.loads(filter_path.read_bytes())
res=A/'layout/Library/Application Support/AppData/Resources.bundle'
assert res.is_dir() and len(list(res.iterdir())) >= 20
assert 'AppDataPrefs' not in prefs and 'ADPreferencesController' not in prefs and 'AppData@2x.png' not in prefs
assert 'after-AppData-stage::' in make and 'Resources.bundle' in make
runtime=(A/'AppData/AppData.xm').read_text()
assert 'CFNotificationCenterAddObserver' in runtime and 'ADAppDataSwipeUpDarwinNotification' in runtime
settings=(A/'AppData/Classes/Helpers/ADSettings.m').read_text()
assert 'initWithSuiteName:@"com.fouadraheb.appdata"' in settings
assert 'return YES;' in settings[settings.index('+ (BOOL)forceTouchMenuEnabled'):settings.index('#pragma mark - Appearance')]
assert 'com.fouadraheb.appdata' in (R/'control').read_text()
assert not any((R/'Addons/HaogeSpringTwelveAppData').rglob('*.dylib'))
print('PASS AppData integration: independent SpringBoard runtime, one Misc swipe toggle, Darwin live-reload bridge, no dedicated settings controller/assets; static source contract only.')
