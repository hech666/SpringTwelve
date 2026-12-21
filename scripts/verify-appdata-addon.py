#!/usr/bin/env python3
"""Static source contract for AppData integration into Settings Collection."""
from pathlib import Path
import plistlib
R=Path(__file__).resolve().parent.parent
A=R/'Addons/HaogeSpringTwelveAppData'
root=plistlib.loads((R/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveRoot.plist').read_bytes())
assert {'cell':'PSLinkCell','label':'应用数据','detail':'ADPreferencesController'} in root['items']
assert root['items'][-1] == {'cell':'PSLinkCell','label':'杂七杂八','detail':'HaogeSpringTwelveMiscListController'}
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
assert 'ADPreferencesController.m' in prefs and 'ADSettings.m' in prefs and 'ADAppearance.m' in prefs and 'ADHelper.m' in prefs
assert 'APPDATA_PREF_CLASSES' in prefs and 'AppData@2x.png' in prefs and 'AppData@3x.png' in prefs
assert 'after-AppData-stage::' in make and 'Resources.bundle' in make
controller=(A/'AppDataPrefs/ADPreferencesController.m').read_text()
assert 'self.title = @"应用数据"' in controller
assert 'case 1: return 1;' in controller and 'kForceTouchMenuEnabled' not in controller
settings=(A/'AppData/Classes/Helpers/ADSettings.m').read_text()
assert 'initWithSuiteName:@"com.fouadraheb.appdata"' in settings
assert 'return YES;' in settings[settings.index('+ (BOOL)forceTouchMenuEnabled'):settings.index('#pragma mark - Appearance')]
assert 'com.fouadraheb.appdata' in (R/'control').read_text()
assert not any((R/'Addons/HaogeSpringTwelveAppData').rglob('*.dylib'))
print('PASS AppData integration: SpringBoard-only independent runtime target, assets, shared prefs page/domain, no duplicate prefs bundle or binaries; static source contract only.')
