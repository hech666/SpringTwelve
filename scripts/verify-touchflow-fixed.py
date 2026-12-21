#!/usr/bin/env python3
"""Fixed TouchFlow policy: source checks and actual Foundation code on Darwin."""
from pathlib import Path
import argparse, platform, plistlib, re, subprocess, tempfile
R=Path(__file__).resolve().parent.parent
A=R/'Addons/HaogeSpringTwelveTouchFlow'
S=A/'Sources'
p=argparse.ArgumentParser();p.add_argument('--emit-fixture',type=Path);args=p.parse_args()
resources=R/'HaogeSpringTwelvePrefs/Resources'
root=plistlib.loads((resources/'HaogeSpringTwelveRoot.plist').read_bytes())
assert len(root['items'])==7 and root['items'][3]=={'cell':'PSLinkCell','label':'区域截图','detail':'Snapper4RootListController'} and root['items'][4]=={'cell':'PSLinkCell','label':'剪切板','detail':'HaogeSpringTwelveKayokoPrefsController'} and root['items'][5]=={'cell':'PSLinkCell','label':'应用数据','detail':'ADPreferencesController'} and root['items'][6]=={'cell':'PSLinkCell','label':'杂七杂八','detail':'HaogeSpringTwelveMiscListController'}
misc=plistlib.loads((resources/'HaogeSpringTwelveMisc.plist').read_bytes())['items']
switches=[x for x in misc if x.get('defaults')=='com.haoge.springtwelve.touchflow']
assert switches==[{'cell':'PSSwitchCell','label':'启用右侧上滑手势','key':'enabled','defaults':'com.haoge.springtwelve.touchflow','default':False}]
ui=(R/'HaogeSpringTwelvePrefs/HaogeSpringTwelveMiscListController.m').read_text()
assert ui.count('isEqual:HaogeSpringTwelveTouchFlowPreferencesDomain]')==2
assert 'return [super readPreferenceValue:specifier];' in ui
setter=ui.split('- (void)setPreferenceValue:',1)[1].split('if ([key isEqualToString:@"batteryInfoDuration"])',1)[0]
assert 'haoge_springtwelve_touchflow_writePreference(@"enabled",value,&error)' in setter
assert '[self reloadSpecifier:specifier];\n        return;' in setter and '[super ' not in setter
assert '[value isKindOfClass:NSNumber.class]&&[value boolValue]' in ui
mk=(A/'HaogeSpringTwelveTouchFlowAddon.mk').read_text()
prefs=mk.split('HaogeSpringTwelveTouchFlow_PREFERENCES_FILES :=',1)[1].split('HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS',1)[0]
assert set(re.findall(r'/Preferences/([^\s]+\.m)',prefs))=={'HaogeSpringTwelveTouchFlowStorage.m'}
assert 'SHARED_FILES' not in prefs
for name in ('RootListController.m','RootListController.h','BindingController.m','PanelSettings.m','PanelSettings.h','ActionPickerController.m'):
    assert not (A/'Preferences'/('HaogeSpringTwelveTouchFlow'+name)).exists()
storage=(A/'Preferences/HaogeSpringTwelveTouchFlowStorage.m').read_text()
assert 'if (![key isEqual:@"enabled"] || ![value isKindOfClass:NSNumber.class])' in storage
assert 'values[@"enabled"] = value;' in storage
assert 'setPersistentDomain:values' in storage and 'NSDataWritingAtomic' in storage and 'CFNotificationCenterPostNotification' in storage
resolved=(S/'HaogeSpringTwelveTouchFlowShared.h').read_text().split('static inline NSDictionary *haoge_springtwelve_touchflow_resolvedPreferences',1)[1]
assert set(re.findall(r'raw\[@"([^\"]+)"\]',resolved))=={'enabled'}
print('PASS fixed TouchFlow source: one switch, no editors, runtime reads only saved enabled; NOT native execution')
FIXTURE=r'''#import <Foundation/Foundation.h>
#import "HaogeSpringTwelveTouchFlowShared.h"
#include <stdio.h>
#include <stdlib.h>
static void check(BOOL ok,const char *what) {if(!ok){fprintf(stderr,"FAIL %s\n",what);exit(2);}}
int main(void) {@autoreleasepool {
    NSArray *actions=@[@"respring",@"screenshot",@"screenRecording",@"kayokoClipboard",@"wechatPay",@"alipayPay",@"wechatScan",@"alipayScan"];
    NSArray *enabledValues=@[@NO,@YES,@0,@1,@2,@"YES",NSNull.null,@[],@{}];
    NSMutableArray *cases=[NSMutableArray arrayWithObjects:@{},@[],NSNull.null,nil];
    for (id enabled in enabledValues) for (id old in @[@{},@[],NSNull.null,@"invalid"]) {
        [cases addObject:@{@"enabled":enabled,@"allowLocked":@YES,@"hapticLevelV2":@0,
            @"bottomDistance":@60,@"bottomFarDistance":@280,@"sidePercent":@33,@"bindings":old,
            @"panelHeight":@999,@"panelCornerRadius":@1}];
    }
    [cases addObject:@{@"enabled":@YES,@"bindings":@{
        @"bottomRight":@{@"enabled":@NO,@"mode":@"direct",@"action":@"respring"},
        @"bottomRightFar":@{@"enabled":@NO,@"mode":@"direct",@"action":@"wechatPay",@"panelItems":@[]}},
        @"hapticLevelV2":@3,@"allowLocked":@YES,@"bottomDistance":@200,@"bottomFarDistance":@200}];
    for (id raw in cases) {
        id before=[raw copy];
        NSDictionary *v=haoge_springtwelve_touchflow_resolvedPreferences((NSDictionary *)raw);
        BOOL enabled=[raw isKindOfClass:NSDictionary.class]&&[raw[@"enabled"] isKindOfClass:NSNumber.class]&&[raw[@"enabled"] boolValue];
        check([v[@"enabled"] boolValue]==enabled,"master switch type/default");
        check([v[@"allowLocked"] isEqual:@NO],"locked disabled");
        check([v[@"hapticLevelV2"] isEqual:@2],"medium haptic");
        check([v[@"bottomDistance"] isEqual:@110]&&[v[@"bottomFarDistance"] isEqual:@200],"fixed distances");
        check([v[@"sidePercent"] isEqual:@15],"right edge width");
        NSDictionary *near=haoge_springtwelve_touchflow_binding(v,@"bottomRight");
        NSDictionary *far=haoge_springtwelve_touchflow_binding(v,@"bottomRightFar");
        check(haoge_springtwelve_touchflow_bindingEnabled(near)&&[near[@"mode"] isEqual:@"direct"]&&[near[@"action"] isEqual:@"screenshot"],"near screenshot");
        check(haoge_springtwelve_touchflow_bindingEnabled(far)&&haoge_springtwelve_touchflow_hasPanelMode(far),"far panel");
        NSArray *items=haoge_springtwelve_touchflow_panelItems(far[@"panelItems"]);
        check([[items valueForKey:@"action"] isEqual:actions],"eight panel actions and order");
        check([NSSet setWithArray:[items valueForKey:@"id"]].count==8,"unique item ids");
        check(haoge_springtwelve_touchflow_panelNumber(v,@"panelHeight")==220&&haoge_springtwelve_touchflow_panelNumber(v,@"panelCornerRadius")==40,"appearance 220/40");
        check(haoge_springtwelve_touchflow_rightSide(86,100,[v[@"sidePercent"] doubleValue])&&!haoge_springtwelve_touchflow_rightSide(85,100,15),"right boundary");
        check(haoge_springtwelve_touchflow_bottomBand(0,-110,110,200)==HaogeSpringTwelveTouchFlowBottomNear,"near band");
        check(haoge_springtwelve_touchflow_bottomBand(0,-200,110,200)==HaogeSpringTwelveTouchFlowBottomFar,"far band");
        check([raw isEqual:before],"input unchanged");
    }
    printf("PASS fixed TouchFlow Foundation: %lu legacy/malformed cases; 110/200,15,medium,lockOFF,8 actions,220/40\n",(unsigned long)cases.count);
    return 0;
}}
'''
if args.emit_fixture:
    args.emit_fixture.write_text(FIXTURE);print('Emitted fixture only; no native execution');raise SystemExit(0)
if platform.system()!='Darwin':
    print('NOT_RUN fixed TouchFlow Foundation: Darwin required');raise SystemExit(0)
sdk=subprocess.check_output(['xcrun','--sdk','macosx','--show-sdk-path'],text=True).strip()
clang=subprocess.check_output(['xcrun','--sdk','macosx','--find','clang'],text=True).strip()
with tempfile.TemporaryDirectory(prefix='springtwelve-touchflow-fixed-') as tmp:
    src=Path(tmp)/'fixed-host.m';src.write_text(FIXTURE);binary=Path(tmp)/'fixed-host'
    cmd=[clang,'-isysroot',sdk,'-fobjc-arc','-fblocks','-Wall','-Wextra','-Werror','-I',str(S),str(src),str(S/'HaogeSpringTwelveTouchFlowPanelModel.m'),str(S/'HaogeSpringTwelveTouchFlowActionCatalog.m'),'-framework','Foundation','-o',str(binary)]
    subprocess.run(cmd,check=True,timeout=120)
    subprocess.run([str(binary)],check=True,timeout=30)
