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
// Shared normalization for Preferences and runtime; never writes defaults to disk.
static inline NSDictionary *haoge_springtwelve_touchflow_resolvedPreferences(NSDictionary *raw) {
    if (![raw isKindOfClass:NSDictionary.class]) raw=@{};
    NSMutableDictionary *values=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"enabled",@"allowLocked"]) values[key]=@([raw[key] isKindOfClass:NSNumber.class]&&[raw[key] boolValue]);
    double near=[raw[@"bottomDistance"] isKindOfClass:NSNumber.class]?[raw[@"bottomDistance"] doubleValue]:110;
    double far=[raw[@"bottomFarDistance"] isKindOfClass:NSNumber.class]?[raw[@"bottomFarDistance"] doubleValue]:200;
    haoge_springtwelve_touchflow_clampDistances(&near,&far);
    values[@"bottomDistance"]=@(near);values[@"bottomFarDistance"]=@(far);
    double side=[raw[@"sidePercent"] isKindOfClass:NSNumber.class]?[raw[@"sidePercent"] doubleValue]:15;
    values[@"sidePercent"]=@(haoge_springtwelve_touchflow_finiteClamp(side,15,10,33));
    double level=[raw[@"hapticLevelV2"] isKindOfClass:NSNumber.class]?[raw[@"hapticLevelV2"] doubleValue]:2;
    values[@"hapticLevelV2"]=@((NSInteger)haoge_springtwelve_touchflow_finiteClamp(level,2,0,3));
    NSMutableDictionary *bindings=[NSMutableDictionary dictionary];
    for (NSString *trigger in haoge_springtwelve_touchflow_triggerIDs()) bindings[trigger]=haoge_springtwelve_touchflow_binding(raw,trigger);
    values[HaogeSpringTwelveTouchFlowBindingsKey]=[bindings copy];return [values copy];
}
