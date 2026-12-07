#!/usr/bin/env python3
"""Check all four navigation pages against the integrated preference contract."""
from pathlib import Path
import json, plistlib, sys
project = Path(__file__).resolve().parent.parent
resources = Path(sys.argv[1]) if len(sys.argv) > 1 else project/'HaogeSpringTwelvePrefs/Resources'
contract = json.loads((project/'scripts/preferences-contract.json').read_text())
root = plistlib.loads((resources/'HaogeSpringTwelveRoot.plist').read_bytes())
pages = [('Phone','电话设置'),('DisableHide','禁用和隐藏'),('General','常规设置'),('Misc','杂七杂八')]
assert len(root['items']) == 4
# The original 39 primary-domain keys plus one default-ON GlassAlerts switch; TouchFlow is separate.
seen = {}
touchflow_items = []
for link,(name,title) in zip(root['items'], pages):
    cls = 'HaogeSpringTwelve'+name+'ListController'
    assert link == {'cell':'PSLinkCell','label':title,'detail':cls}, link
    resource = 'HaogeSpringTwelve'+name
    page = plistlib.loads((resources/(resource+'.plist')).read_bytes())
    assert page['title'] == title
    values = [d for d in page['items'] if 'key' in d]
    assert values, (title, 'page has no setting keys')
    for item in values:
        if item.get('defaults') == 'com.haoge.springtwelve.touchflow':
            assert name == 'Misc' and item == {'cell':'PSSwitchCell', 'label':'启用右侧上滑手势', 'key':'enabled', 'defaults':'com.haoge.springtwelve.touchflow', 'default':False}
            touchflow_items.append(item)
            continue
        key = item['key']; assert key not in seen, ('Duplicate key',key)
        seen[key] = {k:item[k] for k in ['cell','defaults','default','PostNotification','min','max','step'] if k in item}
    controller = (project/'HaogeSpringTwelvePrefs'/(cls+'.m')).read_text()
    assert '@interface '+cls+' : HaogeSpringTwelveRootListController' in controller
    assert '@"'+resource+'"' in controller
assert seen == contract, ('Lost/added/changed keys', set(contract)-set(seen),set(seen)-set(contract))
for path in resources.glob('*.plist'):
    plistlib.loads(path.read_bytes())
misc = plistlib.loads((resources/'HaogeSpringTwelveMisc.plist').read_bytes())
assert len(touchflow_items) == 1
assert [(x['key'], x['label']) for x in misc['items'] if 'key' in x and x.get('defaults') != 'com.haoge.springtwelve.touchflow'] == [
    ('ios27StatusBarEnabled', 'iOS27 状态栏'),
    ('motionX120HzRecordingEnabled', '120hz加120hz 录屏'),
    ('weTypeVoiceNoJump', '微信输入法语音免跳转'),
    ('suppressBatteryServiceWarnings', '屏蔽部件与维修记录'),
    ('suppressSoftwareUpdatePrompt', '屏蔽系统更新提示'),
    ('suppressActivationPrompt', '屏蔽激活提示'),
    ('glassAlertsEnabled', '启用玻璃弹窗'),
    ('batteryInfoEnabled', '长按电池显示设备信息'),
    ('batteryInfoDuration', '显示时长'),
]
battery_group = [x for x in misc['items'] if x.get('cell') == 'PSGroupCell' and x.get('label') == '电池设备信息']
assert len(battery_group) == 1 and misc['items'][-3] is battery_group[0]
assert battery_group[0].get('footerText') == '长按 0.4 秒显示；未取得数据以“—”显示；CPU 频率为型号静态值。'
counts = {cell: sum(1 for value in seen.values() if value['cell'] == cell)
          for cell in sorted({value['cell'] for value in seen.values()})}
assert counts.get('PSSwitchCell') == sum(1 for value in contract.values() if value['cell'] == 'PSSwitchCell')
assert counts.get('PSSliderCell') == sum(1 for value in contract.values() if value['cell'] == 'PSSliderCell')
hidden = plistlib.loads((resources/'HaogeSpringTwelveDisableHide.plist').read_bytes())
assert [(x['label'], x['default']) for x in hidden['items'] if x.get('key') == 'hideAirDrop'] == [('隐藏隔空投送', False)]
for key,label in [('suppressBatteryServiceWarnings','屏蔽部件与维修记录'),
                  ('suppressSoftwareUpdatePrompt','屏蔽系统更新提示'),
                  ('suppressActivationPrompt','屏蔽激活提示')]:
    assert [(x['label'],x['default']) for x in misc['items'] if x.get('key')==key] == [(label,False)]
    assert not any(x.get('key')==key for x in hidden['items']), ('guard left in old category',key)
print(f'Preferences PASS: root=4 original links; Misc retains independent-domain TouchFlow switch and adds default-ON glassAlertsEnabled; per-cell setting counts={counts}; all {len(seen)} unique keys match contract; legacy Misc switch order/defaults retained; battery group is bottom-most with documented footer; plist parse PASS')
