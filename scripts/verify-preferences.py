#!/usr/bin/env python3
"""Check all four navigation pages against the integrated preference contract."""
from pathlib import Path
import json, plistlib, sys
project = Path(__file__).resolve().parent.parent
resources = Path(sys.argv[1]) if len(sys.argv) > 1 else project/'HaogeSpringTwelvePrefs/Resources'
contract = json.loads((project/'scripts/preferences-contract.json').read_text())
root = plistlib.loads((resources/'HaogeSpringTwelveRoot.plist').read_bytes())
pages = [('Phone','电话设置'),('DisableHide','禁用和隐藏'),('General','常规设置'),('Misc','杂七杂八')]
assert len(root['items']) == 7
# Existing primary pages plus screenshot/clipboard/misc are preserved; AppData has one Misc toggle.
# The original 39 primary-domain keys remain unchanged; TouchFlow is separate.
seen = {}
touchflow_items = []
for link,(name,title) in zip(root['items'][:3], pages[:3]):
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
# The screenshot page and dedicated Kayoko clipboard category belong to the shared preference bundle.
assert root['items'][3] == {'cell':'PSLinkCell','label':'区域截图','detail':'Snapper4RootListController'}
assert root['items'][4] == {'cell':'PSLinkCell','label':'剪切板','detail':'HaogeSpringTwelveKayokoPrefsController'}
assert root['items'][5] == {'cell':'PSLinkCell','label':'杂七杂八','detail':'HaogeSpringTwelveMiscListController'}
assert root['items'][6] == {'cell':'PSLinkCell','label':'液态玻璃','detail':'HaogeSpringTwelveLiquidGlassListController'}
liquid = plistlib.loads((resources/'HaogeSpringTwelveLiquidGlass.plist').read_bytes())
assert liquid['title'] == '液态玻璃'
liquid_keys = [item.get('key') for item in liquid['items'] if 'key' in item]
assert liquid_keys == ['enabled','dockEnabled','quickActionsEnabled','notificationEnabled','searchPillEnabled',
    'widgetEnabled','folderEnabled','dynamicIslandEnabled','dynamicIslandGlowEnabled','volumeHUDEnabled',
    'keyboardEnabled','switchEnabled','sliderEnabled','touchFlowPanelEnabled','appDataPanelEnabled',
    'refractionThickness','dispersion','blur'], liquid_keys
liquid_header = (project/'HaogeSpringTwelvePrefs/HaogeSpringTwelveLiquidGlassListController.h').read_text()
assert '@interface HaogeSpringTwelveLiquidGlassListController : HaogeSpringTwelveRootListController' in liquid_header
liquid_controller = (project/'HaogeSpringTwelvePrefs/HaogeSpringTwelveLiquidGlassListController.m').read_text()
assert '@"HaogeSpringTwelveLiquidGlass"' in liquid_controller
assert 'com.axs.home-backdrop-glass-test' in liquid_controller
kayoko = plistlib.loads((project/'Addons/HaogeSpringTwelveKayoko/Preferences/Resources/Kayoko.plist').read_bytes())
kayoko_keys = [item.get('key') for item in kayoko['items'] if 'key' in item]
assert kayoko_keys == ['Enabled', 'MaximumHistoryAmount', 'ActivationMethod'], kayoko_keys
assert kayoko['title'] == '剪贴板管理'
name, title = 'Misc', '杂七杂八'
cls = 'HaogeSpringTwelveMiscListController'; resource='HaogeSpringTwelveMisc'
page = plistlib.loads((resources/(resource+'.plist')).read_bytes())
assert page['title'] == title
values=[d for d in page['items'] if 'key' in d]
assert values
for item in values:
    if item.get('defaults') == 'com.fouadraheb.appdata':
        assert item == {'cell':'PSSwitchCell', 'label':'上滑图标打开应用数据', 'key':'SwipeUpEnabled', 'defaults':'com.fouadraheb.appdata', 'default':True, 'PostNotification':'com.fouadraheb.appdata.swipeup-preferences-changed'}
        continue
    if item.get('defaults') == 'com.haoge.springtwelve.touchflow':
        assert item == {'cell':'PSSwitchCell', 'label':'启用右侧上滑手势', 'key':'enabled', 'defaults':'com.haoge.springtwelve.touchflow', 'default':False}
        touchflow_items.append(item); continue
    key=item['key']
    if key == 'lsPowerMenuOnDesktop':
        continue  # This option is intentionally owned by the Misc page now.
    assert key not in seen, ('Duplicate key',key)
    seen[key]={k:item[k] for k in ['cell','defaults','default','PostNotification','min','max','step'] if k in item}
controller=(project/'HaogeSpringTwelvePrefs'/(cls+'.m')).read_text()
assert '@interface '+cls+' : HaogeSpringTwelveRootListController' in controller
assert '@"'+resource+'"' in controller
assert seen == {key:value for key,value in contract.items() if key != 'lsPowerMenuOnDesktop'}, ('Lost/added/changed keys', set(contract)-set(seen)-{'lsPowerMenuOnDesktop'},set(seen)-set(contract))
for path in resources.glob('*.plist'):
    plistlib.loads(path.read_bytes())
misc = plistlib.loads((resources/'HaogeSpringTwelveMisc.plist').read_bytes())
assert len(touchflow_items) == 1
assert [(x.get('key'), x.get('label'), x.get('defaults')) for x in misc['items'] if x.get('defaults') == 'com.fouadraheb.appdata'] == [('SwipeUpEnabled', '上滑图标打开应用数据', 'com.fouadraheb.appdata')]
assert [(x['key'], x['label']) for x in misc['items'] if 'key' in x and x.get('defaults') not in {'com.haoge.springtwelve.touchflow','com.fouadraheb.appdata'}] == [
    ('ios27StatusBarEnabled', 'iOS27 状态栏'),
    ('motionX120HzRecordingEnabled', '120hz加120hz 录屏'),
    ('weTypeVoiceNoJump', '微信输入法语音免跳转'),
    ('suppressBatteryServiceWarnings', '屏蔽部件与维修记录'),
    ('suppressSoftwareUpdatePrompt', '屏蔽系统更新提示'),
    ('suppressActivationPrompt', '屏蔽激活提示'),
    ('batteryInfoEnabled', '长按电池显示设备信息'),
    ('batteryInfoDuration', '显示时长'),
    ('lsPowerMenuOnDesktop', '桌面空白处长按显示电源菜单'),
]
battery_group = [x for x in misc['items'] if x.get('cell') == 'PSGroupCell' and x.get('label') == '电池设备信息']
power_group = [x for x in misc['items'] if x.get('cell') == 'PSGroupCell' and x.get('label') == '电源菜单']
assert len(battery_group) == len(power_group) == 1 and misc['items'][-2] is power_group[0] and misc['items'][-1].get('key') == 'lsPowerMenuOnDesktop'
assert battery_group[0].get('footerText') == '长按 0.4 秒显示；未取得数据以“—”显示；CPU 频率为型号静态值。'
counts = {cell: sum(1 for value in seen.values() if value['cell'] == cell)
          for cell in sorted({value['cell'] for value in seen.values()})}
primary_contract = {key:value for key,value in contract.items() if key != 'lsPowerMenuOnDesktop'}
assert counts.get('PSSwitchCell') == sum(1 for value in primary_contract.values() if value['cell'] == 'PSSwitchCell')
assert counts.get('PSSliderCell') == sum(1 for value in primary_contract.values() if value['cell'] == 'PSSliderCell')
hidden = plistlib.loads((resources/'HaogeSpringTwelveDisableHide.plist').read_bytes())
assert [(x['label'], x['default']) for x in hidden['items'] if x.get('key') == 'hideAirDrop'] == [('隐藏隔空投送', False)]
for key,label in [('suppressBatteryServiceWarnings','屏蔽部件与维修记录'),
                  ('suppressSoftwareUpdatePrompt','屏蔽系统更新提示'),
                  ('suppressActivationPrompt','屏蔽激活提示')]:
    assert [(x['label'],x['default']) for x in misc['items'] if x.get('key')==key] == [(label,False)]
    assert not any(x.get('key')==key for x in hidden['items']), ('guard left in old category',key)
print(f'Preferences PASS: AppData has exactly one independent-domain Misc switch; Kayoko has exactly three controls; per-cell setting counts={counts}; all {len(seen)} unique collection keys match contract; remaining plist checks PASS')
