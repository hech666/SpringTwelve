#import "HaogeSpringTwelveTouchFlowActions.h"
#import "HaogeSpringTwelveTouchFlowShared.h"
#import "HaogeSpringTwelveTouchFlowExtendedActions.h"
#import <UIKit/UIKit.h>
#import <objc/message.h>
static BOOL haoge_springtwelve_touchflow_callVoid(id target,NSString *name) {
    SEL selector=NSSelectorFromString(name);
    if (![target respondsToSelector:selector]) return NO;
    ((void (*)(id,SEL))objc_msgSend)(target,selector);return YES;
}
static BOOL haoge_springtwelve_touchflow_openBuiltInURL(NSString *action) {
    NSURL *url=haoge_springtwelve_touchflow_actionURL(action);
    if (!url.scheme.length) return NO;
    UIApplication *app=UIApplication.sharedApplication;
    SEL selector=NSSelectorFromString(@"applicationOpenURL:");
    if ([app respondsToSelector:selector]) {
        ((void (*)(id,SEL,id))objc_msgSend)(app,selector,url);return YES;
    }
    [app openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success) NSLog(@"[SpringTwelveTouchFlow] Built-in entry unavailable: %@",action);
    }];return YES;
}
static BOOL haoge_springtwelve_touchflow_perform(NSString *action) {
    if (haoge_springtwelve_touchflow_actionURL(action)) return haoge_springtwelve_touchflow_openBuiltInURL(action);
    if ([action isEqual:@"respring"]||[action isEqual:@"screenRecording"]||[action isEqual:@"kayokoClipboard"])
        return haoge_springtwelve_touchflow_performExtendedAction(action);
    if ([action isEqual:@"screenshot"]) {
        UIApplication *app=UIApplication.sharedApplication;
        if (haoge_springtwelve_touchflow_callVoid(app,@"takeScreenshot")) return YES;
        SEL selector=NSSelectorFromString(@"_takeScreenshotAndEdit:");
        if (![app respondsToSelector:selector]) return NO;
        ((void (*)(id,SEL,BOOL))objc_msgSend)(app,selector,NO);return YES;
    }
    return NO;
}
void haoge_springtwelve_touchflow_executeBinding(NSDictionary *binding) {
    if (!NSThread.isMainThread) {
        NSDictionary *copy=[binding copy];dispatch_async(dispatch_get_main_queue(),^{haoge_springtwelve_touchflow_executeBinding(copy);});return;
    }
    if (![binding isKindOfClass:NSDictionary.class]||!haoge_springtwelve_touchflow_bindingEnabled(binding)||haoge_springtwelve_touchflow_hasPanelMode(binding)) return;
    NSString *action=binding[@"action"];
    if (!haoge_springtwelve_touchflow_actionSupported(action)) return;
    @try {
        if (!haoge_springtwelve_touchflow_perform(action)) NSLog(@"[SpringTwelveTouchFlow] Action unavailable: %@",action);
    } @catch (NSException *exception) {NSLog(@"[SpringTwelveTouchFlow] Action %@ failed: %@",action,exception.name);}
}
