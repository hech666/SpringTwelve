#import "HaogeSpringTwelveTouchFlowPanelModel.h"
BOOL haoge_springtwelve_touchflow_hasPanelMode(NSDictionary *binding) {
    return [binding isKindOfClass:NSDictionary.class]&&[binding[@"mode"] isEqual:@"panel"];
}
NSArray<NSDictionary *> *haoge_springtwelve_touchflow_panelItems(id input) {
    if (![input isKindOfClass:NSArray.class]) return @[];
    NSMutableArray *out=[NSMutableArray array];NSMutableSet *ids=[NSMutableSet set],*actions=[NSMutableSet set];
    for (id row in input) {
        if (![row isKindOfClass:NSDictionary.class]) continue;
        NSString *action=row[@"action"];
        if (!haoge_springtwelve_touchflow_actionSupported(action)||[actions containsObject:action]) continue;
        NSString *identity=[row[@"id"] isKindOfClass:NSString.class]?row[@"id"]:nil;
        if (identity.length>128) identity=[identity substringToIndex:128];
        if (!identity.length||[ids containsObject:identity]) identity=[@"springtwelve-touchflow-" stringByAppendingString:action];
        while ([ids containsObject:identity]) identity=[identity stringByAppendingString:@"-"];
        [ids addObject:identity];[actions addObject:action];
        [out addObject:@{@"id":identity,@"action":action}];
        if (out.count==8) break;
    }
    return [out copy];
}
NSArray<NSDictionary *> *haoge_springtwelve_touchflow_defaultPanelItems(void) {
    NSMutableArray *items=[NSMutableArray array];
    for (NSDictionary *entry in haoge_springtwelve_touchflow_actionCatalog()) {
        NSString *action=entry[@"identifier"];
        [items addObject:@{@"id":[@"springtwelve-touchflow-" stringByAppendingString:action],@"action":action}];
    }
    return [items copy];
}
NSString *haoge_springtwelve_touchflow_bindingSummary(NSDictionary *binding) {
    if (haoge_springtwelve_touchflow_hasPanelMode(binding)) return [NSString stringWithFormat:@"快捷面板 · %lu 项",(unsigned long)haoge_springtwelve_touchflow_panelItems(binding[@"panelItems"]).count];
    return haoge_springtwelve_touchflow_actionTitle(binding[@"action"]);
}
NSString *haoge_springtwelve_touchflow_panelItemTitle(NSDictionary *item) {return haoge_springtwelve_touchflow_actionTitle(item[@"action"]);}
NSString *haoge_springtwelve_touchflow_actionSymbol(NSString *action) {
    NSDictionary *symbols=@{@"respring":@"arrow.clockwise",@"screenshot":@"camera.viewfinder",@"screenRecording":@"record.circle",@"kayokoClipboard":@"doc.on.clipboard.fill",@"wechatPay":@"creditcard.fill",@"alipayPay":@"creditcard",@"wechatScan":@"qrcode.viewfinder",@"alipayScan":@"qrcode.viewfinder"};
    return symbols[action]?:@"square.grid.2x2.fill";
}
double haoge_springtwelve_touchflow_panelNumber(NSDictionary *values,NSString *key) {
    (void)values;
    NSDictionary *defaults=@{@"panelHeight":@220,@"panelColumns":@4,@"panelIconSize":@40,@"panelTextSize":@11,@"panelRowHeight":@88,@"panelCornerRadius":@40,@"panelDimAlpha":@0.18,@"panelOpenDuration":@0.28,@"panelCloseDuration":@0.18};
    return [defaults[key] doubleValue];
}
