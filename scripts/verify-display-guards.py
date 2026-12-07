#!/usr/bin/env python3
"""Source contract only; host and device tests are separate verification layers."""
from pathlib import Path
import json, plistlib, re
R=Path(__file__).resolve().parents[1]
entry=(R/'Hooks/HaogeSpringTwelveGuards.xm').read_text()
assert entry.count('%ctor')==1
for name in ('settingsguard','activation'):
    assert entry.count('haoge_springtwelve_'+name+'_start();')==1
mk=(R/'Makefile').read_text()
assert re.findall(r'^TWEAK_NAME\s*=\s*(.+)',mk,re.M)==['HaogeSpringTwelve']
assert '$(wildcard Hooks/*.xm Sources/*.m Sources/*.mm)' in mk
keys=('suppressBatteryServiceWarnings','suppressSoftwareUpdatePrompt','suppressActivationPrompt')
contract=json.loads((R/'scripts/preferences-contract.json').read_text())
resource_dir = R/'HaogeSpringTwelvePrefs/Resources'
source_items = [item for path in resource_dir.glob('*.plist')
                for item in plistlib.loads(path.read_bytes()).get('items', [])
                if item.get('key') and item.get('defaults') == 'com.haoge.springtwelve']
source_switches = {item['key'] for item in source_items if item.get('cell') == 'PSSwitchCell'}
contract_switches = {key for key, value in contract.items() if value.get('cell') == 'PSSwitchCell'}
assert source_switches == contract_switches
legacy_switches = source_switches - {'batteryInfoEnabled', 'appSwitcherCleanerEnabled'}
assert len(legacy_switches) == 37
assert len(source_switches) == len(legacy_switches) + 2
assert contract['appSwitcherCleanerEnabled']=={'cell':'PSSwitchCell','defaults':'com.haoge.springtwelve','default':False}
assert contract['batteryInfoEnabled']=={'cell':'PSSwitchCell','defaults':'com.haoge.springtwelve','default':False}
assert contract['batteryInfoDuration']=={'cell':'PSSliderCell','defaults':'com.haoge.springtwelve','default':8,'min':1,'max':30,'step':1}
assert 'batteryInfoFastChargeWatts' not in contract
assert contract['haoge_springtwelve_voipRecordingEnabled']=={'cell':'PSSwitchCell','defaults':'com.haoge.springtwelve','default':False}
for key in keys:
    assert contract[key]=={'cell':'PSSwitchCell','defaults':'com.haoge.springtwelve','default':False}
guard=(R/'Sources/HaogeSpringTwelveSettingsGuards.m').read_text()
activation=(R/'Sources/HaogeSpringTwelveActivation.m').read_text()
for code in (guard,activation):
    assert 'HaogeSpringTwelveSwitches.h' in code
    assert 'HaogeSpringTwelvePreferencesChanged' in code
    assert 'NSBundleDidLoadNotification' in code
    assert not re.search(r'__attribute__\s*\(\(\s*constructor',code)
    for forbidden in ('CFPreferencesSet','writePreference(', 'setPersistentDomain:', 'system(', 'killall', 'haoge_settingsshelf_'):
        assert forbidden not in code,forbidden
for marker in ('suppressBatteryServiceWarnings','suppressSoftwareUpdatePrompt','com.apple.Preferences',
               'Preferences','PSUIPrefsListController','PrefsListController','PSGGeneralController',
               'removeContiguousSpecifiers:animated:','reloadSpecifiers','specifiers',
               'genuineBatteryStatus','getBatteryHealthServiceState','getBatteryServiceSuggestion',
               'getBatteryServiceSuggestion:','getCurrentSystemHealthInfoSpecifiers',
               'isVaildCAA:','isValidCAA:','FLGroupViewModelImpl','addItem:',
               'softwareupdate','software_update','available','mutableCopy'):
    assert marker in guard,('missing settings guard edge',marker)
assert 'reloadData' not in guard
for marker in ('suppressActivationPrompt','BuddyUpdateFinishedController','BFFFlowStarter',
               'BuddyNavigationFlowController','controllerNeedsToRunForClass:',
               '_createConditionalFlowItemForClass:','UIAlertController','_dismissWithAction:',
               'viewIfLoaded','isBeingDismissed','dispatch_get_main_queue',
               'OBJC_ASSOCIATION_RETAIN_NONATOMIC','getprogname'):
    assert marker in activation,('missing activation edge',marker)
assert '/Library/Logs/ActivationSuppressor' not in activation
assert '/tmp/ActivationSuppressor.log' not in activation
filter=plistlib.loads((R/'HaogeSpringTwelve.plist').read_bytes())['Filter']
assert all(b in filter['Bundles'] for b in ('com.apple.Preferences','com.apple.purplebuddy','com.apple.springboard'))
print('PASS three display guard source contracts: default-OFF shared preferences; explicit single-dylib entries; selected-root list wiring and bundle retry; original private selectors; no OTA/activation-state service changes claimed (NOT device tests)')
