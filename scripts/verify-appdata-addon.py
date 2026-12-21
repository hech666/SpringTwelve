#!/usr/bin/env python3
"""Static source contract for AppData compiled into the collection dylib."""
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
make=(R/'Makefile').read_text()
assert 'HaogeSpringTwelve_FILES +=' in addon and 'AppData/AppData.xm' in addon and 'HAOGE_APPDATA_FILES' in addon
assert 'HaogeSpringTwelve_FRAMEWORKS += CoreLocation PhotosUI ImageIO' in addon
assert 'HaogeSpringTwelve_PRIVATE_FRAMEWORKS += CoreServices' in addon
assert 'HaogeSpringTwelveAppData_RUNTIME_SUBPROJECTS' not in addon and '$(HaogeSpringTwelveAppData_RUNTIME_SUBPROJECTS)' not in make
assert 'SUBPROJECTS += HaogeSpringTwelvePrefs PowerHelper HaogeRealtimeHelper HaogeWeChatDirect Addons/HaogeSpringTwelveKayoko/Daemon\n' in make
assert 'after-HaogeSpringTwelve-stage::' in addon and 'Resources.bundle' in addon
runtime=(A/'AppData/AppData.xm').read_text()
assert 'if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;' in runtime
assert 'CFPreferencesAppSynchronize(CFSTR("com.fouadraheb.appdata"))' in runtime and 'dispatch_get_main_queue()' in runtime
assert 'CFNotificationCenterAddObserver' in runtime
for p in [A/'AppData/Classes/Tools/ADTCC.m', A/'AppData/Classes/Tools/ADTerminator.m', A/'AppData/Classes/Icons/ADIconRenderHooks.m']:
    text=p.read_text()
    assert 'com.apple.springboard' in text, ('AppData constructor must be SpringBoard guarded', p)
settings=(A/'AppData/Classes/Helpers/ADSettings.m').read_text()
assert 'initWithSuiteName:@"com.fouadraheb.appdata"' in settings
assert 'com.fouadraheb.appdata' in (R/'control').read_text()
assert not any((R/'Addons/HaogeSpringTwelveAppData').rglob('*.dylib'))
print('PASS AppData source contract: runtime sources join main dylib; all constructors are SpringBoard-gated; resources staged once; one Misc toggle; no AppData target/filter.')
