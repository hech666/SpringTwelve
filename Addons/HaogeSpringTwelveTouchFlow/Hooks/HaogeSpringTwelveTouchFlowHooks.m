#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <substrate.h>
#import "HaogeSpringTwelveTouchFlowAddon.h"
#import "HaogeSpringTwelveTouchFlowGestures.h"
#import "HaogeSpringTwelveTouchFlowConfig.h"
#import "HaogeSpringTwelveTouchFlowPanel.h"

static void (*haoge_springtwelve_touchflow_origWindow)(id,SEL);
static void (*haoge_springtwelve_touchflow_origAdd)(id,SEL,id,NSInteger);
static BOOL (*haoge_springtwelve_touchflow_origLockDelegate)(id,SEL,id,id);
static UIView *(*haoge_springtwelve_touchflow_origHitTest)(id,SEL,CGPoint,id);
// Original code proves sender=x2, gesture=x3 and two floating arguments=d0/d1.
typedef void (*HaogeSpringTwelveTouchFlowFluidIMP)(id,SEL,id,double,double,id);
static HaogeSpringTwelveTouchFlowFluidIMP haoge_springtwelve_touchflow_origBegan,haoge_springtwelve_touchflow_origUpdated,haoge_springtwelve_touchflow_origEnded,haoge_springtwelve_touchflow_origCancelled;

static void haoge_springtwelve_touchflow_attachManagerWindow(id manager) {
    if (!NSThread.isMainThread || ![[HaogeSpringTwelveTouchFlowConfig haoge_springtwelve_touchflow_shared] haoge_springtwelve_touchflow_isEnabled]) return;
    SEL selector = NSSelectorFromString(@"windowForSystemGestures");
    if ([manager respondsToSelector:selector]) {
        id window = ((id (*)(id,SEL))objc_msgSend)(manager,selector);
        if ([window isKindOfClass:[UIWindow class]])
            [[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_attachSystemWindow:window];
    }
}
static void haoge_springtwelve_touchflow_windowHook(id self,SEL cmd) {
    haoge_springtwelve_touchflow_origWindow(self,cmd); haoge_springtwelve_touchflow_attachManagerWindow(self);
}
static void haoge_springtwelve_touchflow_addHook(id self,SEL cmd,id recognizer,NSInteger type) {
    haoge_springtwelve_touchflow_origAdd(self,cmd,recognizer,type); haoge_springtwelve_touchflow_attachManagerWindow(self);
}
static BOOL haoge_springtwelve_touchflow_lockDelegateHook(id self,SEL cmd,id gesture,id touch) {
    if ([[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_shouldReserveLockBottom:gesture touch:touch]) return NO;
    return haoge_springtwelve_touchflow_origLockDelegate(self,cmd,gesture,touch);
}
// SquidGesturePro-style outside-tap dismissal. When the panel is open, the window
// that actually receives the touch (the foreground app's key window) decides
// whether a tap lands outside the sheet. Returning nil hands the tap back to the
// app instead of letting it activate UI underneath the panel.
static UIView *haoge_springtwelve_touchflow_hitTestHook(id self,SEL cmd,CGPoint point,id event) {
    UIView *result = haoge_springtwelve_touchflow_origHitTest(self,cmd,point,event);
    if (!NSThread.isMainThread || ![self isKindOfClass:[UIWindow class]]) return result;
    HaogeSpringTwelveTouchFlowPanel *panel = [HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_existing];
    if (!panel || ![panel haoge_springtwelve_touchflow_isVisible] ||
        ![[HaogeSpringTwelveTouchFlowConfig haoge_springtwelve_touchflow_shared] haoge_springtwelve_touchflow_isEnabled]) return result;
    UIWindow *window = (UIWindow *)self;
    if ([panel haoge_springtwelve_touchflow_isVisible] && window != [panel haoge_springtwelve_touchflow_panelWindow]) {
        if ([panel haoge_springtwelve_touchflow_handleOutsideTapInWindow:window point:point]) return nil;
    }
    return result;
}
static void haoge_springtwelve_touchflow_beganHook(id self,SEL cmd,id sender,double distance,double velocity,id gesture) {
    if ([[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_claimBottomFromManager:self gesture:gesture]) return;
    haoge_springtwelve_touchflow_origBegan(self,cmd,sender,distance,velocity,gesture);
}
static void haoge_springtwelve_touchflow_updatedHook(id self,SEL cmd,id sender,double distance,double velocity,id gesture) {
    if ([[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_updateClaimedBottom:gesture ended:NO cancelled:NO]) return;
    haoge_springtwelve_touchflow_origUpdated(self,cmd,sender,distance,velocity,gesture);
}
static void haoge_springtwelve_touchflow_endedHook(id self,SEL cmd,id sender,double distance,double velocity,id gesture) {
    if ([[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_updateClaimedBottom:gesture ended:YES cancelled:NO]) return;
    haoge_springtwelve_touchflow_origEnded(self,cmd,sender,distance,velocity,gesture);
}
static void haoge_springtwelve_touchflow_cancelledHook(id self,SEL cmd,id sender,double distance,double velocity,id gesture) {
    if ([[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_updateClaimedBottom:gesture ended:NO cancelled:YES]) return;
    haoge_springtwelve_touchflow_origCancelled(self,cmd,sender,distance,velocity,gesture);
}
static BOOL haoge_springtwelve_touchflow_hook(NSString *className,NSString *name,IMP replacement,IMP *original,BOOL fluid) {
    Class cls = NSClassFromString(className); SEL selector = NSSelectorFromString(name);
    Method method = cls ? class_getInstanceMethod(cls,selector) : NULL;
    if (!method) { NSLog(@"[SpringTwelveTouchFlow] Missing %@ %@",className,name); return NO; }
    if (fluid) {
        // Decline an ABI changed by another OS. Struct/float encodings are not interchangeable.
        if (method_getNumberOfArguments(method) != 6) return NO;
        char type[32] = {0}; method_getArgumentType(method,3,type,sizeof(type)); if (type[0] != 'd') return NO;
        method_getArgumentType(method,4,type,sizeof(type)); if (type[0] != 'd') return NO;
        method_getArgumentType(method,5,type,sizeof(type)); if (type[0] != '@') return NO;
    }
    MSHookMessageEx(cls,selector,replacement,original); return YES;
}
void haoge_springtwelve_touchflow_installHooks(void) {
    if (!NSThread.isMainThread || !haoge_springtwelve_touchflow_isSpringBoardProcess()) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        haoge_springtwelve_touchflow_hook(@"SBSystemGestureManager",@"_configureForNewSystemGestureWindowIfNecessary",(IMP)haoge_springtwelve_touchflow_windowHook,(IMP *)&haoge_springtwelve_touchflow_origWindow,NO);
        haoge_springtwelve_touchflow_hook(@"SBSystemGestureManager",@"addGestureRecognizer:withType:",(IMP)haoge_springtwelve_touchflow_addHook,(IMP *)&haoge_springtwelve_touchflow_origAdd,NO);
        haoge_springtwelve_touchflow_hook(@"SBCoverSheetSystemGesturesDelegate",@"gestureRecognizer:shouldReceiveTouch:",(IMP)haoge_springtwelve_touchflow_lockDelegateHook,(IMP *)&haoge_springtwelve_touchflow_origLockDelegate,NO);
        haoge_springtwelve_touchflow_hook(@"UIWindow",@"hitTest:withEvent:",(IMP)haoge_springtwelve_touchflow_hitTestHook,(IMP *)&haoge_springtwelve_touchflow_origHitTest,NO);
        NSArray *names = @[@"grabberTongueBeganPulling:withDistance:andVelocity:andGesture:",@"grabberTongueUpdatedPulling:withDistance:andVelocity:andGesture:",@"grabberTongueEndedPulling:withDistance:andVelocity:andGesture:",@"grabberTongueCanceledPulling:withDistance:andVelocity:andGesture:"];
        Class manager = NSClassFromString(@"SBFluidSwitcherGestureManager");
        BOOL complete = manager != Nil;
        for (NSString *name in names) {
            Method method = manager ? class_getInstanceMethod(manager,NSSelectorFromString(name)) : NULL;
            if (!method || method_getNumberOfArguments(method)!=6) { complete = NO; break; }
            char type[32] = {0};
            method_getArgumentType(method,3,type,sizeof(type)); if (type[0]!='d') complete=NO;
            method_getArgumentType(method,4,type,sizeof(type)); if (type[0]!='d') complete=NO;
            method_getArgumentType(method,5,type,sizeof(type)); if (type[0]!='@') complete=NO;
        }
        // Intercept an entire lifecycle or none; never suppress began without a matching end hook.
        if (complete) {
            haoge_springtwelve_touchflow_hook(@"SBFluidSwitcherGestureManager",names[0],(IMP)haoge_springtwelve_touchflow_beganHook,(IMP *)&haoge_springtwelve_touchflow_origBegan,YES);
            haoge_springtwelve_touchflow_hook(@"SBFluidSwitcherGestureManager",names[1],(IMP)haoge_springtwelve_touchflow_updatedHook,(IMP *)&haoge_springtwelve_touchflow_origUpdated,YES);
            haoge_springtwelve_touchflow_hook(@"SBFluidSwitcherGestureManager",names[2],(IMP)haoge_springtwelve_touchflow_endedHook,(IMP *)&haoge_springtwelve_touchflow_origEnded,YES);
            haoge_springtwelve_touchflow_hook(@"SBFluidSwitcherGestureManager",names[3],(IMP)haoge_springtwelve_touchflow_cancelledHook,(IMP *)&haoge_springtwelve_touchflow_origCancelled,YES);
        } else NSLog(@"[SpringTwelveTouchFlow] Bottom lifecycle ABI unavailable; unlocked bottom hooks skipped.");
    });
}
