#import "AxsHomeBackdropGlassTestRh15Keyboard.h"
#import "../UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.h"
#import "AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <string.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

static const void *AxsHomeBackdropGlassTestRh15KeyboardStateKey=&AxsHomeBackdropGlassTestRh15KeyboardStateKey;
static NSString * const AxsHomeBackdropGlassTestRh15KeyboardClassBackdrop=@"UIKBInputBackdropView";
static NSString * const AxsHomeBackdropGlassTestRh15KeyboardClassHost=@"UIInputSetHostView";
static NSString * const AxsHomeBackdropGlassTestRh15KeyboardClassStock=@"UIKBBackdropView";

typedef NS_OPTIONS(NSUInteger,AxsHomeBackdropGlassTestRh15KeyboardRole) {
    AxsHomeBackdropGlassTestRh15KeyboardRoleBackdrop=1,
    AxsHomeBackdropGlassTestRh15KeyboardRoleStock=2,
    AxsHomeBackdropGlassTestRh15KeyboardRoleHost=4
};

@interface AxsHomeBackdropGlassTestRh15KeyboardLayerJournal : NSObject
@property(nonatomic,weak) CALayer *layer;
@property(nonatomic,strong) NSArray *filters;
@property(nonatomic) BOOL hidden;
@property(nonatomic) BOOL suppressed;
@end
@implementation AxsHomeBackdropGlassTestRh15KeyboardLayerJournal
@end

@interface AxsHomeBackdropGlassTestRh15KeyboardViewState : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic) AxsHomeBackdropGlassTestRh15KeyboardRole role;
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *glass;
@property(nonatomic) BOOL ready;
@property(nonatomic) BOOL shapeOwned;
@property(nonatomic) CGFloat originalRadius;
@property(nonatomic,copy) NSString *originalCurve;
@property(nonatomic) CGFloat appliedRadius;
@property(nonatomic) BOOL originalMasks;
@property(nonatomic) BOOL appliedMasks;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestRh15KeyboardLayerJournal *> *journal;
@end
@implementation AxsHomeBackdropGlassTestRh15KeyboardViewState
- (instancetype)init { if ((self=[super init])) _journal=[NSMutableArray array]; return self; }
@end

static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15KeyboardObserved;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15KeyboardMatchedBackdrops;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15KeyboardMatchedHosts;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15KeyboardMatchedStock;
static NSUInteger AxsHomeBackdropGlassTestRh15KeyboardHookCount;
static NSUInteger AxsHomeBackdropGlassTestRh15KeyboardCreatedCount;
static NSUInteger AxsHomeBackdropGlassTestRh15KeyboardReadyCount;
static NSUInteger AxsHomeBackdropGlassTestRh15KeyboardFailureCount;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardBusy;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardDeferred;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardDeferredScheduled;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardDeferredRunning;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardObserversInstalled;

static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigBackdropMove;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigBackdropLayout;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigHostMove;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigHostLayout;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigStockMove;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigStockLayout;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigLightKeyboard;
static IMP AxsHomeBackdropGlassTestRh15KeyboardOrigCandidateArrow;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledBackdropMove;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledBackdropLayout;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledHostMove;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledHostLayout;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledStockMove;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledStockLayout;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledLightKeyboard;
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstalledCandidateArrow;

static void AxsHomeBackdropGlassTestRh15KeyboardEnsureState(void) {
    if (!AxsHomeBackdropGlassTestRh15KeyboardObserved) AxsHomeBackdropGlassTestRh15KeyboardObserved=[NSHashTable weakObjectsHashTable];
    if (!AxsHomeBackdropGlassTestRh15KeyboardMatchedBackdrops) AxsHomeBackdropGlassTestRh15KeyboardMatchedBackdrops=[NSHashTable weakObjectsHashTable];
    if (!AxsHomeBackdropGlassTestRh15KeyboardMatchedHosts) AxsHomeBackdropGlassTestRh15KeyboardMatchedHosts=[NSHashTable weakObjectsHashTable];
    if (!AxsHomeBackdropGlassTestRh15KeyboardMatchedStock) AxsHomeBackdropGlassTestRh15KeyboardMatchedStock=[NSHashTable weakObjectsHashTable];
}
static BOOL AxsHomeBackdropGlassTestRh15KeyboardIsClass(UIView *view,NSString *name) {
    for (Class cls=view.class;cls;cls=class_getSuperclass(cls)) if ([NSStringFromClass(cls) isEqualToString:name]) return YES;
    return NO;
}
static AxsHomeBackdropGlassTestRh15KeyboardViewState *AxsHomeBackdropGlassTestRh15KeyboardGetState(UIView *view,AxsHomeBackdropGlassTestRh15KeyboardRole role) {
    if (!view) return nil;
    AxsHomeBackdropGlassTestRh15KeyboardEnsureState();
    AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
    if (!state) {
        state=[AxsHomeBackdropGlassTestRh15KeyboardViewState new]; state.view=view;
        objc_setAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestRh15KeyboardObserved addObject:view];
    }
    state.role|=role;
    return state;
}
static BOOL AxsHomeBackdropGlassTestRh15KeyboardEnabled(void) {
    return AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"keyboardEnabled");
}
static CGFloat AxsHomeBackdropGlassTestRh15KeyboardRadius(void) {
    // Keyboard glass shape is intentionally fixed; there is no user-facing
    // radius preference. Keep the original RH15 value at exactly 30 points.
    return 30.0;
}
static void AxsHomeBackdropGlassTestRh15KeyboardRestoreJournal(AxsHomeBackdropGlassTestRh15KeyboardViewState *state) {
    for (AxsHomeBackdropGlassTestRh15KeyboardLayerJournal *entry in state.journal.copy) {
        CALayer *layer=entry.layer;
        if (!layer) { [state.journal removeObject:entry]; continue; }
        BOOL restored=YES;
        if (entry.suppressed) {
            if ((!layer.filters || !layer.filters.count) && ![layer.filters isEqual:entry.filters]) {
                @try { layer.filters=entry.filters; } @catch (__unused NSException *e) { restored=NO; }
            }
            if (layer.hidden) { @try { layer.hidden=entry.hidden; } @catch (__unused NSException *e) { restored=NO; } }
        }
        if (restored) { entry.suppressed=NO; [state.journal removeObject:entry]; }
    }
}
static void AxsHomeBackdropGlassTestRh15KeyboardRestoreShape(UIView *view,AxsHomeBackdropGlassTestRh15KeyboardViewState *state) {
    // RH15 rounds only its own glass view. Never rewrite UIKit's parent host
    // layer or masksToBounds; the stored preference belongs to the glass.
    (void)view;
    state.shapeOwned=NO;
}
static void AxsHomeBackdropGlassTestRh15KeyboardRestore(UIView *view,AxsHomeBackdropGlassTestRh15KeyboardViewState *state) {
    if (state.glass) {
        [state.glass removeFromSuperview]; state.glass=nil;
    }
    state.ready=NO;
    AxsHomeBackdropGlassTestRh15KeyboardRestoreShape(view,state);
}
static void AxsHomeBackdropGlassTestRh15KeyboardApplyShape(UIView *view,AxsHomeBackdropGlassTestRh15KeyboardViewState *state) {
    (void)view;
    state.appliedRadius=AxsHomeBackdropGlassTestRh15KeyboardRadius();
}
static void AxsHomeBackdropGlassTestRh15KeyboardProcessBackdrop(UIView *view) {
    AxsHomeBackdropGlassTestRh15KeyboardViewState *state=AxsHomeBackdropGlassTestRh15KeyboardGetState(view,AxsHomeBackdropGlassTestRh15KeyboardRoleBackdrop);
    if (!AxsHomeBackdropGlassTestRh15KeyboardEnabled() || !view.window || !NSThread.isMainThread) {
        AxsHomeBackdropGlassTestRh15KeyboardRestore(view,state); return;
    }
    AxsHomeBackdropGlassTestRh15KeyboardApplyShape(view,state);
    CGRect bounds=view.bounds;
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) || !isfinite(bounds.size.width) || !isfinite(bounds.size.height) || bounds.size.width<2 || bounds.size.height<2) {
        AxsHomeBackdropGlassTestRh15KeyboardRestore(view,state); return;
    }
    AxsHomeBackdropGlassTestUIKitNativeView *glass=state.glass;
    if (![glass isKindOfClass:AxsHomeBackdropGlassTestUIKitNativeView.class] || glass.superview!=view) {
        if (glass) [glass removeFromSuperview];
        state.glass=nil;
        glass=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:bounds];
        if (!glass) { state.ready=NO; AxsHomeBackdropGlassTestRh15KeyboardFailureCount++; AxsHomeBackdropGlassTestRh15KeyboardRestoreShape(view,state); return; }
        AxsHomeBackdropGlassTestRh15KeyboardCreatedCount++;
        glass.userInteractionEnabled=NO;
        glass.accessibilityIdentifier=@"AxsHomeBackdropGlassTestRh15Keyboard.BackdropGlass";
        glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        state.glass=glass;
    }
    NSDictionary *configuration=AxsHomeBackdropGlassTestUIKitGlassConfiguration();
    if (![glass.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers isEqualToDictionary:configuration])
        glass.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=configuration;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        if (!CGRectEqualToRect(glass.frame,bounds)) glass.frame=bounds;
        if (glass.superview!=view || [view.subviews indexOfObject:glass]!=0) [view insertSubview:glass atIndex:0];
        glass.overrideUserInterfaceStyle=view.traitCollection.userInterfaceStyle;
        glass.semanticContentAttribute=view.semanticContentAttribute;
        glass.layer.cornerRadius=state.appliedRadius;
        glass.layer.cornerCurve=view.layer.cornerCurve ?: kCACornerCurveCircular;
        glass.layer.maskedCorners=view.layer.maskedCorners;
        [glass axs_homeBackdropUpdateForHost:glass style:1];
        BOOL ready=[glass axs_homeBackdropNativeReady];
        if (!ready) ready=[glass axs_homeBackdropRebuildForHost:glass style:1];
        if (ready) {
            if (!state.ready) AxsHomeBackdropGlassTestRh15KeyboardReadyCount++;
            state.ready=YES; glass.hidden=NO;
        } else {
            AxsHomeBackdropGlassTestRh15KeyboardFailureCount++;
            state.ready=NO; glass.hidden=YES;
            AxsHomeBackdropGlassTestRh15KeyboardRestoreShape(view,state);
        }
    } @catch (__unused NSException *exception) {
        AxsHomeBackdropGlassTestRh15KeyboardFailureCount++;
        state.ready=NO; glass.hidden=YES;
        AxsHomeBackdropGlassTestRh15KeyboardRestoreShape(view,state);
    } @finally { [CATransaction commit]; }
}
static BOOL AxsHomeBackdropGlassTestRh15KeyboardHasReadyReplacement(UIView *stock) {
    if (!stock.window) return NO;
    for (UIView *p=stock;p;p=p.superview) {
        if (!AxsHomeBackdropGlassTestRh15KeyboardIsClass(p,AxsHomeBackdropGlassTestRh15KeyboardClassBackdrop)) continue;
        AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(p,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
        AxsHomeBackdropGlassTestUIKitNativeView *glass=state.glass;
        if (!state.ready || glass.superview!=p || glass.hidden || glass.layer.hidden || ![glass axs_homeBackdropNativeReady]) return NO;
        CGRect replacement=[glass convertRect:glass.bounds toView:stock];
        CGRect target=stock.bounds;
        if (!isfinite(replacement.origin.x) || !isfinite(replacement.origin.y) || !isfinite(replacement.size.width) || !isfinite(replacement.size.height) || CGRectIsEmpty(target)) return NO;
        return CGRectContainsRect(CGRectInset(replacement,-0.5,-0.5),target);
    }
    // Deliberately do not suppress an unrelated sibling keyboard material.
    return NO;
}
static void AxsHomeBackdropGlassTestRh15KeyboardRestoreStock(UIView *view,AxsHomeBackdropGlassTestRh15KeyboardViewState *state) {
    AxsHomeBackdropGlassTestRh15KeyboardRestoreJournal(state);
    (void)view;
}
static void AxsHomeBackdropGlassTestRh15KeyboardProcessStock(UIView *view) {
    AxsHomeBackdropGlassTestRh15KeyboardViewState *state=AxsHomeBackdropGlassTestRh15KeyboardGetState(view,AxsHomeBackdropGlassTestRh15KeyboardRoleStock);
    if (!AxsHomeBackdropGlassTestRh15KeyboardEnabled() || !view.window || !AxsHomeBackdropGlassTestRh15KeyboardHasReadyReplacement(view)) {
        AxsHomeBackdropGlassTestRh15KeyboardRestoreStock(view,state); return;
    }
    // Recovered route: only immediate child layers whose runtime class contains "Backdrop".
    for (UIView *child in view.subviews.copy) {
        CALayer *layer=child.layer;
        if ([child isKindOfClass:AxsHomeBackdropGlassTestUIKitNativeView.class] ||
            [child isKindOfClass:UIControl.class] || [child isKindOfClass:UILabel.class] ||
            [child isKindOfClass:UITextView.class] ||
            [NSStringFromClass(layer.class) rangeOfString:@"Backdrop"].location==NSNotFound) continue;
        AxsHomeBackdropGlassTestRh15KeyboardLayerJournal *entry=nil;
        for (AxsHomeBackdropGlassTestRh15KeyboardLayerJournal *candidate in state.journal) if (candidate.layer==layer) { entry=candidate; break; }
        if (!entry) {
            entry=[AxsHomeBackdropGlassTestRh15KeyboardLayerJournal new]; entry.layer=layer;
            entry.filters=layer.filters; entry.hidden=layer.hidden; [state.journal addObject:entry];
        }
        entry.suppressed=YES;
        @try { layer.filters=nil; } @catch (__unused NSException *exception) {}
        @try { layer.hidden=YES; } @catch (__unused NSException *exception) {}
    }
}
static void AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks(void);
static void AxsHomeBackdropGlassTestRh15KeyboardScanWindows(void);
static void AxsHomeBackdropGlassTestRh15KeyboardRefreshMain(BOOL discover);
static void AxsHomeBackdropGlassTestRh15KeyboardRefreshRun(BOOL discover);
static void AxsHomeBackdropGlassTestRh15KeyboardScheduleDeferred(void);
static void AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook(UIView *view);
static void AxsHomeBackdropGlassTestRh15KeyboardSyncStockStates(void);

static void AxsHomeBackdropGlassTestRh15KeyboardScan(UIView *root,NSUInteger depth,NSUInteger *budget) {
    if (!root || depth==0 || !budget || !*budget || [root isKindOfClass:AxsHomeBackdropGlassTestUIKitNativeView.class] || [NSStringFromClass(root.class) hasPrefix:@"AxsHomeBackdropGlassTestRh15Keyboard"]) return;
    --(*budget);
    if (AxsHomeBackdropGlassTestRh15KeyboardIsClass(root,AxsHomeBackdropGlassTestRh15KeyboardClassBackdrop)) {
        [AxsHomeBackdropGlassTestRh15KeyboardMatchedBackdrops addObject:root];
        (void)AxsHomeBackdropGlassTestRh15KeyboardGetState(root,AxsHomeBackdropGlassTestRh15KeyboardRoleBackdrop);
    }
    if (AxsHomeBackdropGlassTestRh15KeyboardIsClass(root,AxsHomeBackdropGlassTestRh15KeyboardClassStock)) {
        [AxsHomeBackdropGlassTestRh15KeyboardMatchedStock addObject:root];
        (void)AxsHomeBackdropGlassTestRh15KeyboardGetState(root,AxsHomeBackdropGlassTestRh15KeyboardRoleStock);
    }
    if (AxsHomeBackdropGlassTestRh15KeyboardIsClass(root,AxsHomeBackdropGlassTestRh15KeyboardClassHost)) {
        [AxsHomeBackdropGlassTestRh15KeyboardMatchedHosts addObject:root];
        (void)AxsHomeBackdropGlassTestRh15KeyboardGetState(root,AxsHomeBackdropGlassTestRh15KeyboardRoleHost);
    }
    for (UIView *child in root.subviews.copy) {
        if (!*budget) break;
        AxsHomeBackdropGlassTestRh15KeyboardScan(child,depth-1,budget);
    }
}
static void AxsHomeBackdropGlassTestRh15KeyboardScanWindows(void) {
    NSUInteger budget=512;
    UIApplication *app=UIApplication.sharedApplication;
    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (!budget) return;
            AxsHomeBackdropGlassTestRh15KeyboardScan(window,24,&budget);
        }
    }
}
static void AxsHomeBackdropGlassTestRh15KeyboardSyncStockStates(void) {
    for (UIView *view in AxsHomeBackdropGlassTestRh15KeyboardObserved.allObjects) {
        AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
        if (state.role&AxsHomeBackdropGlassTestRh15KeyboardRoleStock) AxsHomeBackdropGlassTestRh15KeyboardProcessStock(view);
    }
}
static void AxsHomeBackdropGlassTestRh15KeyboardRefreshMain(BOOL discover) {
    AxsHomeBackdropGlassTestRh15KeyboardEnsureState();
    BOOL enabled=AxsHomeBackdropGlassTestRh15KeyboardEnabled();
    NSArray<UIView *> *views=AxsHomeBackdropGlassTestRh15KeyboardObserved.allObjects;
    if (!enabled) {
        for (UIView *view in views) {
            AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
            if (state.role&(AxsHomeBackdropGlassTestRh15KeyboardRoleBackdrop|AxsHomeBackdropGlassTestRh15KeyboardRoleHost)) AxsHomeBackdropGlassTestRh15KeyboardRestore(view,state);
            if (state.role&AxsHomeBackdropGlassTestRh15KeyboardRoleStock) AxsHomeBackdropGlassTestRh15KeyboardRestoreStock(view,state);
        }
        return;
    }
    if (discover) AxsHomeBackdropGlassTestRh15KeyboardScanWindows();
    views=AxsHomeBackdropGlassTestRh15KeyboardObserved.allObjects;
    for (UIView *view in views) {
        AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
        if (state.role&AxsHomeBackdropGlassTestRh15KeyboardRoleHost) {
            if (view.window) AxsHomeBackdropGlassTestRh15KeyboardApplyShape(view,state);
            else AxsHomeBackdropGlassTestRh15KeyboardRestore(view,state);
        }
    }
    for (UIView *view in views) {
        AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
        if (state.role&AxsHomeBackdropGlassTestRh15KeyboardRoleBackdrop) AxsHomeBackdropGlassTestRh15KeyboardProcessBackdrop(view);
    }
    for (UIView *view in views) {
        AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
        if (state.role&AxsHomeBackdropGlassTestRh15KeyboardRoleStock) AxsHomeBackdropGlassTestRh15KeyboardProcessStock(view);
    }
}
static void AxsHomeBackdropGlassTestRh15KeyboardScheduleDeferred(void) {
    if (AxsHomeBackdropGlassTestRh15KeyboardDeferredScheduled) return;
    AxsHomeBackdropGlassTestRh15KeyboardDeferredScheduled=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        AxsHomeBackdropGlassTestRh15KeyboardDeferredScheduled=NO;
        if (!AxsHomeBackdropGlassTestRh15KeyboardDeferred) return;
        AxsHomeBackdropGlassTestRh15KeyboardDeferred=NO;
        AxsHomeBackdropGlassTestRh15KeyboardDeferredRunning=YES;
        @try { AxsHomeBackdropGlassTestRh15KeyboardRefreshRun(NO); }
        @finally {
            AxsHomeBackdropGlassTestRh15KeyboardDeferredRunning=NO;
            AxsHomeBackdropGlassTestRh15KeyboardDeferred=NO;
        }
    });
}
static void AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook(UIView *view) {
    if (!view || !NSThread.isMainThread || !AxsHomeBackdropGlassTestRh15KeyboardEnabled()) return;
    if (AxsHomeBackdropGlassTestRh15KeyboardBusy) { if (!AxsHomeBackdropGlassTestRh15KeyboardDeferredRunning) AxsHomeBackdropGlassTestRh15KeyboardDeferred=YES; return; }
    AxsHomeBackdropGlassTestRh15KeyboardBusy=YES;
    @try {
        NSUInteger budget=256;
        AxsHomeBackdropGlassTestRh15KeyboardScan(view,24,&budget);
        if (AxsHomeBackdropGlassTestRh15KeyboardIsClass(view,AxsHomeBackdropGlassTestRh15KeyboardClassHost)) {
            (void)AxsHomeBackdropGlassTestRh15KeyboardGetState(view,AxsHomeBackdropGlassTestRh15KeyboardRoleHost);
            AxsHomeBackdropGlassTestRh15KeyboardRefreshMain(NO);
        } else {
            if (AxsHomeBackdropGlassTestRh15KeyboardIsClass(view,AxsHomeBackdropGlassTestRh15KeyboardClassBackdrop)) {
                (void)AxsHomeBackdropGlassTestRh15KeyboardGetState(view,AxsHomeBackdropGlassTestRh15KeyboardRoleBackdrop);
                AxsHomeBackdropGlassTestRh15KeyboardProcessBackdrop(view);
            }
            if (AxsHomeBackdropGlassTestRh15KeyboardIsClass(view,AxsHomeBackdropGlassTestRh15KeyboardClassStock)) {
                (void)AxsHomeBackdropGlassTestRh15KeyboardGetState(view,AxsHomeBackdropGlassTestRh15KeyboardRoleStock);
                AxsHomeBackdropGlassTestRh15KeyboardProcessStock(view);
            }
            AxsHomeBackdropGlassTestRh15KeyboardSyncStockStates();
        }
    } @finally {
        AxsHomeBackdropGlassTestRh15KeyboardBusy=NO;
        if (AxsHomeBackdropGlassTestRh15KeyboardDeferred) AxsHomeBackdropGlassTestRh15KeyboardScheduleDeferred();
    }
}

static void AxsHomeBackdropGlassTestRh15KeyboardBackdropMove(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigBackdropMove)(self,cmd);
    AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook((UIView *)self);
}
static void AxsHomeBackdropGlassTestRh15KeyboardBackdropLayout(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigBackdropLayout)(self,cmd);
    AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook((UIView *)self);
}
static void AxsHomeBackdropGlassTestRh15KeyboardHostMove(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigHostMove)(self,cmd);
    AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook((UIView *)self);
}
static void AxsHomeBackdropGlassTestRh15KeyboardHostLayout(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigHostLayout)(self,cmd);
    AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook((UIView *)self);
}
static void AxsHomeBackdropGlassTestRh15KeyboardStockMove(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigStockMove)(self,cmd);
    AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook((UIView *)self);
}
static void AxsHomeBackdropGlassTestRh15KeyboardStockLayout(id self,SEL cmd) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigStockLayout)(self,cmd);
    AxsHomeBackdropGlassTestRh15KeyboardObserveFromHook((UIView *)self);
}
static BOOL AxsHomeBackdropGlassTestRh15KeyboardLightKeyboard(id self,SEL cmd) {
    if (AxsHomeBackdropGlassTestRh15KeyboardEnabled()) return NO;
    return ((BOOL(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigLightKeyboard)(self,cmd);
}
static BOOL AxsHomeBackdropGlassTestRh15KeyboardCandidateArrow(id self,SEL cmd) {
    if (AxsHomeBackdropGlassTestRh15KeyboardEnabled()) return YES;
    return ((BOOL(*)(id,SEL))AxsHomeBackdropGlassTestRh15KeyboardOrigCandidateArrow)(self,cmd);
}
static BOOL AxsHomeBackdropGlassTestRh15KeyboardInstallOne(NSString *className,SEL selector,IMP replacement,IMP *original,BOOL *installed) {
    if (*installed) return YES;
    Class cls=objc_getClass(className.UTF8String);
    Method method=cls ? class_getInstanceMethod(cls,selector) : NULL;
    if (!method || method_getNumberOfArguments(method)!=2) return NO;
    char type[32]={0},arg0[32]={0},arg1[32]={0};
    method_getReturnType(method,type,sizeof(type));
    method_getArgumentType(method,0,arg0,sizeof(arg0));
    method_getArgumentType(method,1,arg1,sizeof(arg1));
    BOOL expectsBool=selector==@selector(lightKeyboard) || selector==@selector(arrowButtonBackgroundHidden);
    if (strcmp(type,expectsBool ? @encode(BOOL) : @encode(void))!=0 || strcmp(arg0,@encode(id))!=0 || strcmp(arg1,@encode(SEL))!=0) return NO;
    // Keep a real fallback even if a hook provider fails to fill its out slot.
    IMP before=method_getImplementation(method),saved=NULL;
    if (!before || before==replacement) return NO;
    *original=before;
    MSHookMessageEx(cls,selector,replacement,&saved);
    if (saved && saved!=replacement) *original=saved;
    *installed=saved!=NULL && saved!=replacement;
    if (*installed) AxsHomeBackdropGlassTestRh15KeyboardHookCount++;
    return *installed;
}
static void AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks(void) {
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(AxsHomeBackdropGlassTestRh15KeyboardClassBackdrop,@selector(didMoveToSuperview),(IMP)AxsHomeBackdropGlassTestRh15KeyboardBackdropMove,&AxsHomeBackdropGlassTestRh15KeyboardOrigBackdropMove,&AxsHomeBackdropGlassTestRh15KeyboardInstalledBackdropMove);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(AxsHomeBackdropGlassTestRh15KeyboardClassBackdrop,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestRh15KeyboardBackdropLayout,&AxsHomeBackdropGlassTestRh15KeyboardOrigBackdropLayout,&AxsHomeBackdropGlassTestRh15KeyboardInstalledBackdropLayout);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(AxsHomeBackdropGlassTestRh15KeyboardClassHost,@selector(didMoveToSuperview),(IMP)AxsHomeBackdropGlassTestRh15KeyboardHostMove,&AxsHomeBackdropGlassTestRh15KeyboardOrigHostMove,&AxsHomeBackdropGlassTestRh15KeyboardInstalledHostMove);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(AxsHomeBackdropGlassTestRh15KeyboardClassHost,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestRh15KeyboardHostLayout,&AxsHomeBackdropGlassTestRh15KeyboardOrigHostLayout,&AxsHomeBackdropGlassTestRh15KeyboardInstalledHostLayout);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(AxsHomeBackdropGlassTestRh15KeyboardClassStock,@selector(didMoveToSuperview),(IMP)AxsHomeBackdropGlassTestRh15KeyboardStockMove,&AxsHomeBackdropGlassTestRh15KeyboardOrigStockMove,&AxsHomeBackdropGlassTestRh15KeyboardInstalledStockMove);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(AxsHomeBackdropGlassTestRh15KeyboardClassStock,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestRh15KeyboardStockLayout,&AxsHomeBackdropGlassTestRh15KeyboardOrigStockLayout,&AxsHomeBackdropGlassTestRh15KeyboardInstalledStockLayout);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(@"UIKBRenderConfig",@selector(lightKeyboard),(IMP)AxsHomeBackdropGlassTestRh15KeyboardLightKeyboard,&AxsHomeBackdropGlassTestRh15KeyboardOrigLightKeyboard,&AxsHomeBackdropGlassTestRh15KeyboardInstalledLightKeyboard);
    AxsHomeBackdropGlassTestRh15KeyboardInstallOne(@"UIKeyboardCandidateViewStyle",@selector(arrowButtonBackgroundHidden),(IMP)AxsHomeBackdropGlassTestRh15KeyboardCandidateArrow,&AxsHomeBackdropGlassTestRh15KeyboardOrigCandidateArrow,&AxsHomeBackdropGlassTestRh15KeyboardInstalledCandidateArrow);
}
static void AxsHomeBackdropGlassTestRh15KeyboardRefreshRun(BOOL discover) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestRh15KeyboardRefreshRun(discover); }); return; }
    if (AxsHomeBackdropGlassTestRh15KeyboardBusy) { if (!AxsHomeBackdropGlassTestRh15KeyboardDeferredRunning) AxsHomeBackdropGlassTestRh15KeyboardDeferred=YES; return; }
    AxsHomeBackdropGlassTestRh15KeyboardBusy=YES;
    @try { AxsHomeBackdropGlassTestRh15KeyboardRefreshMain(discover); }
    @finally {
        AxsHomeBackdropGlassTestRh15KeyboardBusy=NO;
        if (AxsHomeBackdropGlassTestRh15KeyboardDeferred) AxsHomeBackdropGlassTestRh15KeyboardScheduleDeferred();
    }
}
void AxsHomeBackdropGlassTestRh15KeyboardRefresh(void) { AxsHomeBackdropGlassTestRh15KeyboardRefreshRun(YES); }

static void AxsHomeBackdropGlassTestRh15KeyboardInstallMain(void) {
    AxsHomeBackdropGlassTestUIKitStartPreferences();
    AxsHomeBackdropGlassTestRh15KeyboardEnsureState();
    AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks();
    if (!AxsHomeBackdropGlassTestRh15KeyboardObserversInstalled) {
        AxsHomeBackdropGlassTestRh15KeyboardObserversInstalled=YES;
        NSNotificationCenter *center=NSNotificationCenter.defaultCenter;
        [center addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n) {
            AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks();
            AxsHomeBackdropGlassTestRh15KeyboardRefresh();
        }];
        [center addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n) {
            AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks();
            AxsHomeBackdropGlassTestRh15KeyboardRefresh();
        }];
        [center addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n) {
            AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks();
            AxsHomeBackdropGlassTestRh15KeyboardRefresh();
        }];
        [center addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *n) {
            dispatch_async(dispatch_get_main_queue(),^{
                AxsHomeBackdropGlassTestRh15KeyboardTryInstallHooks();
                AxsHomeBackdropGlassTestRh15KeyboardRefresh();
            });
        }];
    }
    AxsHomeBackdropGlassTestRh15KeyboardRefresh();
}
void AxsHomeBackdropGlassTestRh15KeyboardInstall(void) {
    if (NSThread.isMainThread) AxsHomeBackdropGlassTestRh15KeyboardInstallMain();
    else dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestRh15KeyboardInstallMain(); });
}
static NSDictionary *AxsHomeBackdropGlassTestRh15KeyboardStatusMain(void) {
    AxsHomeBackdropGlassTestRh15KeyboardEnsureState();
    NSUInteger ready=0,suppressed=0;
    for (UIView *view in AxsHomeBackdropGlassTestRh15KeyboardObserved.allObjects) {
        AxsHomeBackdropGlassTestRh15KeyboardViewState *state=objc_getAssociatedObject(view,AxsHomeBackdropGlassTestRh15KeyboardStateKey);
        if (state.ready && state.glass.superview==view && [state.glass axs_homeBackdropNativeReady]) ready++;
        for (AxsHomeBackdropGlassTestRh15KeyboardLayerJournal *entry in state.journal)
            if (entry.suppressed && entry.layer.hidden) suppressed++;
    }
    return @{
        @"installedHookCount":@(AxsHomeBackdropGlassTestRh15KeyboardHookCount),
        @"matchedBackdropViews":@(AxsHomeBackdropGlassTestRh15KeyboardMatchedBackdrops.count),
        @"matchedInputSetHosts":@(AxsHomeBackdropGlassTestRh15KeyboardMatchedHosts.count),
        @"matchedStockBackdropViews":@(AxsHomeBackdropGlassTestRh15KeyboardMatchedStock.count),
        @"createdGlassCount":@(AxsHomeBackdropGlassTestRh15KeyboardCreatedCount),
        @"readyTransitionCount":@(AxsHomeBackdropGlassTestRh15KeyboardReadyCount),
        @"failureAttemptCount":@(AxsHomeBackdropGlassTestRh15KeyboardFailureCount),
        @"currentlyReadyGlassCount":@(ready),
        @"currentlySuppressedBackdropLayerCount":@(suppressed),
        @"keyboardEnabled":@(AxsHomeBackdropGlassTestRh15KeyboardEnabled()),
        @"glassEnabled":@YES
    };
}
NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh15KeyboardStatus(void) {
    if (NSThread.isMainThread) return AxsHomeBackdropGlassTestRh15KeyboardStatusMain();
    __block NSDictionary *result=nil;
    dispatch_sync(dispatch_get_main_queue(),^{ result=AxsHomeBackdropGlassTestRh15KeyboardStatusMain(); });
    return result ?: @{};
}
