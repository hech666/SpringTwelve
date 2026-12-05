#import "HaogeSpringTwelveTouchFlowActions.h"
NSArray<NSDictionary *> *haoge_springtwelve_touchflow_actionCatalog(void) {
    static NSArray *catalog;static dispatch_once_t once;
    dispatch_once(&once,^{catalog=@[
        @{@"identifier":@"respring",@"title":@"注销 SpringBoard",@"detail":@"重新载入桌面，不重启手机"},
        @{@"identifier":@"screenshot",@"title":@"系统截图",@"detail":@"使用系统截图入口"},
        @{@"identifier":@"screenRecording",@"title":@"开始／停止录屏",@"detail":@"再次执行停止系统录屏并保存到照片"},
        @{@"identifier":@"kayokoClipboard",@"title":@"Kayoko 剪切板",@"detail":@"需要另行安装并启用 Kayoko"},
        @{@"identifier":@"wechatPay",@"title":@"微信付款码",@"detail":@"打开微信付款码页面",@"url":@"weixin://widget/pay"},
        @{@"identifier":@"alipayPay",@"title":@"支付宝付款码",@"detail":@"打开支付宝付款码页面",@"url":@"alipay://platformapi/startapp?appId=20000056"},
        @{@"identifier":@"wechatScan",@"title":@"微信扫一扫",@"detail":@"打开微信扫码页面",@"url":@"weixin://scanqrcode"},
        @{@"identifier":@"alipayScan",@"title":@"支付宝扫一扫",@"detail":@"打开支付宝扫码页面",@"url":@"alipay://platformapi/startapp?saId=10000007"}
    ];});return catalog;
}
BOOL haoge_springtwelve_touchflow_actionSupported(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class]) return NO;
    for (NSDictionary *entry in haoge_springtwelve_touchflow_actionCatalog())
        if ([entry[@"identifier"] isEqual:identifier]) return YES;
    return NO;
}
NSString *haoge_springtwelve_touchflow_actionTitle(NSString *identifier) {
    for (NSDictionary *entry in haoge_springtwelve_touchflow_actionCatalog())
        if ([entry[@"identifier"] isEqual:identifier]) return entry[@"title"];
    return @"未选择有效动作";
}
NSURL *haoge_springtwelve_touchflow_actionURL(NSString *identifier) {
    // Only fixed upstream entry points. No configured URL or query interpolation.
    for (NSDictionary *entry in haoge_springtwelve_touchflow_actionCatalog()) {
        if (![entry[@"identifier"] isEqual:identifier]) continue;
        NSString *url=entry[@"url"];return url.length?[NSURL URLWithString:url]:nil;
    }
    return nil;
}
