#!/usr/bin/env python3
"""Contract/readiness checks for the battery information Preferences panel.

This is deliberately host-only: it does not execute SpringBoard or private battery APIs.
"""
from pathlib import Path
import json, plistlib, re, sys

R = Path(__file__).resolve().parents[1]
resources = R / 'HaogeSpringTwelvePrefs' / 'Resources'
plist_path = resources / 'HaogeSpringTwelveMisc.plist'
contract_path = R / 'scripts' / 'preferences-contract.json'
controller_path = R / 'HaogeSpringTwelvePrefs' / 'HaogeSpringTwelveMiscListController.m'
DOMAIN = 'com.haoge.springtwelve'

misc = plistlib.loads(plist_path.read_bytes())
contract = json.loads(contract_path.read_text())
items = misc['items']
keyed = {item['key']: item for item in items if 'key' in item}
expected = {
    'batteryInfoEnabled': {
        'cell': 'PSSwitchCell', 'label': '长按电池显示设备信息',
        'default': False, 'defaults': DOMAIN,
    },
    'batteryInfoDuration': {
        'cell': 'PSSliderCell', 'label': '显示时长', 'default': 8,
        'defaults': DOMAIN, 'min': 1, 'max': 30, 'step': 1,
    },
}
for key, fields in expected.items():
    assert key in keyed, f'missing battery key: {key}'
    for field, value in fields.items():
        assert keyed[key].get(field) == value, (key, field, keyed[key].get(field), value)
    assert contract[key] == {k: fields[k] for k in ('cell', 'defaults', 'default', 'min', 'max', 'step') if k in fields}

assert keyed['batteryInfoEnabled']['default'] is False
assert isinstance(keyed['batteryInfoDuration']['default'], int)
assert 'batteryInfoFastChargeWatts' not in keyed and 'batteryInfoFastChargeWatts' not in contract
config = (R/'Sources/HaogeSpringTwelveBatteryConfig.m').read_text()
assert 'batteryInfoFastChargeWatts' not in config
assert 'self.haoge_springtwelve_battery_fastChargeWatts = 20;' in config
for key in ('batteryInfoDuration',):
    item = keyed[key]
    assert item['min'] <= item['default'] <= item['max']
    assert (item['default'] - item['min']) % item['step'] == 0
    assert item.get('showValue') is True

battery_group_indexes = [i for i, item in enumerate(items)
                         if item.get('cell') == 'PSGroupCell' and item.get('label') == '电池设备信息']
assert battery_group_indexes == [len(items) - 3]
assert items[battery_group_indexes[0]].get('footerText') == \
    '长按 0.4 秒显示；未取得数据以“—”显示；CPU 频率为型号静态值。'
assert [item.get('key') for item in items[-2:]] == [
    'batteryInfoEnabled', 'batteryInfoDuration']

source = controller_path.read_text()
for marker in (
    '- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier',
    '[super setPreferenceValue:@(snapped) specifier:specifier]',
    'isfinite(raw)', 'fmin(maximum, fmax(minimum, raw))',
    'floor((raw - minimum) / step + 0.5)',
):
    assert marker in source, f'missing normalization/readiness marker: {marker}'
assert source.count('[super setPreferenceValue:') == 2
assert not re.search(r'CFPreferencesSet|setPersistentDomain:|writePreference\s*\(', source)
# The legacy MotionX callback remains present and unchanged in purpose.
assert 'haoge_springtwelve_motionXNeedsServiceRestart(key, previousValue, currentValue)' in source

legacy_order = [
    'ios27StatusBarEnabled', 'motionX120HzRecordingEnabled', 'weTypeVoiceNoJump',
    'suppressBatteryServiceWarnings', 'suppressSoftwareUpdatePrompt',
    'suppressActivationPrompt',
]
assert [item['key'] for item in items if item.get('key')][:6] == legacy_order
print('Battery info PASS: plist parses; domain/defaults/labels/order/footer match; switch is OFF; integer slider defaults and ranges/steps/showValue match; controller clamps/snaps and routes duration writes through RootListController; fixed 20W threshold; readiness-only (no iOS/private API execution)')
