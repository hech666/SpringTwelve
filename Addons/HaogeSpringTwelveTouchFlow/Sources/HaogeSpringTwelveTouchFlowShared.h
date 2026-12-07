#pragma once
#import <Foundation/Foundation.h>
#import "HaogeSpringTwelveTouchFlowPanelModel.h"
#import "HaogeSpringTwelveTouchFlowGeometry.h"
static NSString * const HaogeSpringTwelveTouchFlowBindingsKey=@"bindings";
static inline NSArray<NSString *> *haoge_springtwelve_touchflow_triggerIDs(void) {return @[@"bottomRight",@"bottomRightFar"];}
static inline NSArray<NSString *> *haoge_springtwelve_touchflow_triggerTitles(void) {return @[@"底部右侧上滑",@"右侧上滑 · 第二档"];}
static inline NSDictionary *haoge_springtwelve_touchflow_defaultBinding(NSString *trigger) {
    if ([trigger isEqual:@"bottomRight"]) return @{@"enabled":@YES,@"mode":@"direct",@"action":@"screenshot",@"panelItems":@[]};
    if ([trigger isEqual:@"bottomRightFar"]) return @{@"enabled":@YES,@"mode":@"panel",@"action":@"screenshot",@"panelItems":haoge_springtwelve_touchflow_defaultPanelItems()};
    return @{};
}
// Defaults fill absent keys only. Malformed present values fail closed, never resurrect actions.
static inline NSDictionary *haoge_springtwelve_touchflow_binding(NSDictionary *snapshot,NSString *trigger) {
    if (![haoge_springtwelve_touchflow_triggerIDs() containsObject:trigger]) return @{};
    id all=snapshot[HaogeSpringTwelveTouchFlowBindingsKey];
    NSDictionary *disabled=@{@"enabled":@NO,@"mode":@"direct",@"action":@"",@"panelItems":@[]};
    if (all && ![all isKindOfClass:NSDictionary.class]) return disabled;
    id row=all[trigger];
    if (!row) return haoge_springtwelve_touchflow_defaultBinding(trigger);
    if (![row isKindOfClass:NSDictionary.class]) return disabled;
    NSMutableDictionary *binding=[haoge_springtwelve_touchflow_defaultBinding(trigger) mutableCopy];
    for (NSString *key in @[@"enabled",@"mode",@"action",@"panelItems"]) if (row[key]) binding[key]=row[key];
    binding[@"enabled"]=@([binding[@"enabled"] isKindOfClass:NSNumber.class]&&[binding[@"enabled"] boolValue]);
    id mode=binding[@"mode"];
    BOOL validMode=[mode isEqual:@"direct"]||[mode isEqual:@"panel"];
    if (!validMode) {binding[@"mode"]=@"direct";binding[@"enabled"]=@NO;}
    if (!haoge_springtwelve_touchflow_actionSupported(binding[@"action"])) binding[@"action"]=@"";
    binding[@"panelItems"]=haoge_springtwelve_touchflow_panelItems(binding[@"panelItems"]);
    return [binding copy];
}
static inline BOOL haoge_springtwelve_touchflow_bindingEnabled(NSDictionary *binding) {
    if (![binding isKindOfClass:NSDictionary.class]||![binding[@"enabled"] isKindOfClass:NSNumber.class]||![binding[@"enabled"] boolValue]) return NO;
    if (haoge_springtwelve_touchflow_hasPanelMode(binding)) return haoge_springtwelve_touchflow_panelItems(binding[@"panelItems"]).count>0;
    return haoge_springtwelve_touchflow_actionSupported(binding[@"action"]);
}
// Only the master switch is persisted. Legacy tunables and bindings are ignored,
// not migrated or written by the injected runtime.
static inline NSDictionary *haoge_springtwelve_touchflow_resolvedPreferences(NSDictionary *raw) {
    if (![raw isKindOfClass:NSDictionary.class]) raw=@{};
    BOOL enabled=[raw[@"enabled"] isKindOfClass:NSNumber.class]&&[raw[@"enabled"] boolValue];
    return @{@"enabled":@(enabled),@"allowLocked":@NO,@"bottomDistance":@110,
        @"bottomFarDistance":@200,@"sidePercent":@15,@"hapticLevelV2":@2,
        HaogeSpringTwelveTouchFlowBindingsKey:@{
            @"bottomRight":haoge_springtwelve_touchflow_defaultBinding(@"bottomRight"),
            @"bottomRightFar":haoge_springtwelve_touchflow_defaultBinding(@"bottomRightFar")}};
}
