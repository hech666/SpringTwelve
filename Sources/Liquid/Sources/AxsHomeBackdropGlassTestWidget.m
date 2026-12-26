#import "AxsHomeBackdropGlassTestWidget.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>
#include <dlfcn.h>

/* HOST-ONLY EXPERIMENTAL / INCOMPLETE Liquidify restoration (e430/ee54-fdb8).
 * No WidgetRenderer, UIView/UIWindow, snapshot, scheme or label hooks. This does
 * NOT establish full widget/stack/search stability. 11130 owns ONE glass on ROOT;
 * 11618-24 updates with GLASS as host, then 11630-40 neutralizes selected bg.
 * Readiness/safety/journal checks below are deliberate fail-closed adaptations. */
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestWidgetArgument) {
    AxsHomeBackdropGlassTestWidgetNoArgument,
    AxsHomeBackdropGlassTestWidgetObjectArgument,
    AxsHomeBackdropGlassTestWidgetBoolArgument
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestWidgetArgument argument;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
    BOOL suppressWhenReady;
    BOOL integerReturn;
} AxsHomeBackdropGlassTestWidgetHook;
#define AXS_WIDGET_HOOK(c,s,a) {c,s,a,Nil,NULL,NULL,NULL,NO,NO,NO}
static AxsHomeBackdropGlassTestWidgetHook AxsHomeBackdropGlassTestWidgetHooks[] = {
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","_updateBackgroundMaterialAndColor",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","viewWillDisappear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","viewDidAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","_updateBackgroundMaterialAndColor",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","_updatePersistedSnapshotContent",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","_updatePersistedSnapshotContentIfNecessary",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","viewWillDisappear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","viewDidAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","viewWillDisappear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","viewDidAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","viewDidAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","viewDidAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument)
};
#undef AXS_WIDGET_HOOK
static char AxsHomeBackdropGlassTestWidgetStateKey;
static NSHashTable<UIViewController *> *AxsHomeBackdropGlassTestWidgetControllers;
static NSUInteger AxsHomeBackdropGlassTestWidgetInstallEvents;
static BOOL AxsHomeBackdropGlassTestWidgetBusy;
@class AxsHomeBackdropGlassTestWidgetState;
static NSHashTable<AxsHomeBackdropGlassTestWidgetState *> *AxsHomeBackdropGlassTestWidgetStates;
static id AxsHomeBackdropGlassTestWidgetPageObserver;
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestWidgetHelper) {
    AxsWidgetHelperNone, AxsWidgetHelperEffect12358,
    AxsWidgetHelperStack124b4, AxsWidgetHelperList12614
};

@interface AxsHomeBackdropGlassTestWidgetChange : NSObject
@property(nonatomic, weak) id target;
@property(nonatomic, weak) CALayer *pairedLayer;
@property(nonatomic, copy) NSString *key;
@property(nonatomic, copy) NSString *layerKey;
@property(nonatomic, strong) id original;
@property(nonatomic, strong) id applied;
@property(nonatomic, strong) id layerOriginal;
@property(nonatomic, strong) id layerApplied;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestWidgetChange
@end
@interface AxsHomeBackdropGlassTestWidgetState : NSObject
@property(nonatomic, weak) UIView *root;
@property(nonatomic, weak) UIView *background;
@property(nonatomic, weak) UIWindow *window;
@property(nonatomic, strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic, strong) NSMutableArray<AxsHomeBackdropGlassTestWidgetChange *> *changes;
@property(nonatomic, strong) NSHashTable<UIViewController *> *controllers;
@property(nonatomic, weak) UIView *helperBackground;
@property(nonatomic) AxsHomeBackdropGlassTestWidgetHelper helper;
@property(nonatomic) BOOL conflicted;
@property(nonatomic) BOOL retryScheduled;
@property(nonatomic) NSUInteger retryAttempts;
@property(nonatomic, weak) UIWindow *refreshWindow;
@property(nonatomic) NSUInteger refreshGeneration;
@property(nonatomic) NSUInteger visibilityGeneration;
@property(nonatomic, strong) UITraitCollection *renderedTraits;
@end

static BOOL AxsHomeBackdropGlassTestWidgetEqual(id a, id b) {
    return a == b || (a && b && [a isEqual:b]);
}
static BOOL AxsHomeBackdropGlassTestWidgetRead(id object, NSString *key, id *value) {
    @try { *value = [object valueForKey:key]; return object != nil; }
    @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestWidgetWrite(id object, NSString *key, id value) {
    @try { [object setValue:value forKey:key]; return object != nil; }
    @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestWidgetOwn(id object) {
    return object && [NSStringFromClass(object_getClass(object)) hasPrefix:@"AxsHomeBackdropGlassTest"];
}
static BOOL AxsHomeBackdropGlassTestWidgetIsKind(id object, NSString *name) {
    Class cls = NSClassFromString(name);
    return object && cls && [object isKindOfClass:cls];
}
static BOOL AxsHomeBackdropGlassTestWidgetLive(UIView *root, id object) {
    if (!root || !object) return NO;
    if ([object isKindOfClass:UIView.class])
        return object == root || [(UIView *)object isDescendantOfView:root];
    if ([object isKindOfClass:CALayer.class]) {
        for (CALayer *p = object; p; p = p.superlayer) if (p == root.layer) return YES;
    }
    return NO;
}

/* Compare-before-write paired journal: UIKit view setters and their backing
 * CALayer properties have separate baselines. Restore the view first and layer
 * last; if another owner changes either value, preserve that value. */
static BOOL AxsHomeBackdropGlassTestWidgetSet(AxsHomeBackdropGlassTestWidgetState *state,
        id target, NSString *key, id value, NSString *layerKey, id layerValue) {
    if (!AxsHomeBackdropGlassTestWidgetLive(state.root, target)) return NO;
    AxsHomeBackdropGlassTestWidgetChange *change = nil;
    for (AxsHomeBackdropGlassTestWidgetChange *item in state.changes)
        if (item.target == target && [item.key isEqual:key]) { change = item; break; }
    id current = nil, layerCurrent = nil;
    if (!AxsHomeBackdropGlassTestWidgetRead(target, key, &current)) return NO;
    CALayer *layer = layerKey ? [(UIView *)target layer] : nil;
    if (layerKey && (!layer || !AxsHomeBackdropGlassTestWidgetRead(layer, layerKey, &layerCurrent))) return NO;
    if (!change) {
        if (state.changes.count >= 48) return NO;
        change = [AxsHomeBackdropGlassTestWidgetChange new];
        change.target=target; change.key=key; change.original=current; change.applied=current;
        change.pairedLayer=layer; change.layerKey=layerKey;
        change.layerOriginal=layerCurrent; change.layerApplied=layerCurrent;
        [state.changes addObject:change];
    } else {
        if (!AxsHomeBackdropGlassTestWidgetEqual(current,change.applied)) change.original=current;
        if (layerKey && (change.pairedLayer!=layer || ![change.layerKey isEqual:layerKey] ||
            !AxsHomeBackdropGlassTestWidgetEqual(layerCurrent,change.layerApplied))) {
            change.pairedLayer=layer; change.layerKey=layerKey; change.layerOriginal=layerCurrent;
        }
    }
    change.applied=value; change.installed=YES;
    BOOL wrote=AxsHomeBackdropGlassTestWidgetEqual(current,value) || AxsHomeBackdropGlassTestWidgetWrite(target,key,value);
    if (layerKey && [(UIView *)target layer]==layer) {
        change.layerApplied=layerValue;
        wrote=AxsHomeBackdropGlassTestWidgetWrite(layer,layerKey,layerValue) && wrote;
    }
    id actual=nil;
    BOOL ok=wrote && AxsHomeBackdropGlassTestWidgetRead(target,key,&actual) &&
        AxsHomeBackdropGlassTestWidgetEqual(actual,value);
    if (layerKey) {
        id layerActual=nil;
        ok=ok && [(UIView *)target layer]==layer &&
            AxsHomeBackdropGlassTestWidgetRead(layer,layerKey,&layerActual) &&
            AxsHomeBackdropGlassTestWidgetEqual(layerActual,change.layerApplied);
    }
    return ok;
}
static BOOL AxsHomeBackdropGlassTestWidgetRestoreJournal(UIView *root,
        NSMutableArray<AxsHomeBackdropGlassTestWidgetChange *> *changes) {
    for (AxsHomeBackdropGlassTestWidgetChange *item in changes.reverseObjectEnumerator) {
        id target=item.target, current=nil;
        if (!item.installed) continue;
        if (!AxsHomeBackdropGlassTestWidgetLive(root,target)) { item.installed=NO; continue; }
        if (!AxsHomeBackdropGlassTestWidgetRead(target,item.key,&current)) continue;
        BOOL ownsValue=AxsHomeBackdropGlassTestWidgetEqual(current,item.applied);
        if (item.pairedLayer) {
            CALayer *layer=item.pairedLayer;
            if ([(UIView *)target layer]!=layer) { item.installed=NO; continue; }
            id layerCurrent=nil;
            if (!AxsHomeBackdropGlassTestWidgetRead(layer,item.layerKey,&layerCurrent)) continue;
            BOOL ownsLayer=AxsHomeBackdropGlassTestWidgetEqual(layerCurrent,item.layerApplied);
            id wanted=ownsValue ? item.original : current;
            id wantedLayer=ownsLayer ? item.layerOriginal : layerCurrent;
            if (ownsValue && !AxsHomeBackdropGlassTestWidgetEqual(current,wanted))
                (void)AxsHomeBackdropGlassTestWidgetWrite(target,item.key,wanted);
            if ([(UIView *)target layer]!=layer) { item.installed=NO; continue; }
            (void)AxsHomeBackdropGlassTestWidgetWrite(layer,item.layerKey,wantedLayer);
            id actual=nil, layerActual=nil;
            if (AxsHomeBackdropGlassTestWidgetRead(target,item.key,&actual) &&
                AxsHomeBackdropGlassTestWidgetRead(layer,item.layerKey,&layerActual) &&
                AxsHomeBackdropGlassTestWidgetEqual(actual,wanted) &&
                AxsHomeBackdropGlassTestWidgetEqual(layerActual,wantedLayer)) item.installed=NO;
        } else if (!ownsValue || AxsHomeBackdropGlassTestWidgetEqual(current,item.original)) {
            item.installed=NO;
        } else {
            (void)AxsHomeBackdropGlassTestWidgetWrite(target,item.key,item.original);
            id actual=nil;
            if (AxsHomeBackdropGlassTestWidgetRead(target,item.key,&actual) &&
                AxsHomeBackdropGlassTestWidgetEqual(actual,item.original)) item.installed=NO;
        }
    }
    for (NSInteger i=(NSInteger)changes.count-1;i>=0;--i)
        if (!changes[(NSUInteger)i].installed) [changes removeObjectAtIndex:(NSUInteger)i];
    return changes.count==0;
}
@implementation AxsHomeBackdropGlassTestWidgetState
- (void)dealloc {
    UIView *root = _root;
    AxsHomeBackdropGlassTestNativeView *glass = _glass;
    NSMutableArray *changes = _changes;
    void (^cleanup)(void) = ^{
        [glass removeFromSuperview];
        (void)AxsHomeBackdropGlassTestWidgetRestoreJournal(root, changes);
    };
    if (NSThread.isMainThread) cleanup(); else dispatch_async(dispatch_get_main_queue(), cleanup);
}
@end
static AxsHomeBackdropGlassTestWidgetState *AxsHomeBackdropGlassTestWidgetGetState(
        UIViewController *controller, BOOL create) {
    UIView *root=controller.isViewLoaded ? controller.view : nil;
    if (!root) return nil;
    AxsHomeBackdropGlassTestWidgetState *state=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestWidgetStateKey);
    if (!state && create) {
        state=[AxsHomeBackdropGlassTestWidgetState new]; state.root=root;
        state.changes=[NSMutableArray array]; state.controllers=[NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestWidgetStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!AxsHomeBackdropGlassTestWidgetStates) AxsHomeBackdropGlassTestWidgetStates=[NSHashTable weakObjectsHashTable];
        [AxsHomeBackdropGlassTestWidgetStates addObject:state];
    }
    return state;
}
static BOOL AxsHomeBackdropGlassTestWidgetRestore(AxsHomeBackdropGlassTestWidgetState *state) {
    if (!state) return YES;
    [state.glass removeFromSuperview];
    BOOL complete=AxsHomeBackdropGlassTestWidgetRestoreJournal(state.root,state.changes);
    if (complete) { state.glass=nil; state.background=nil; state.helperBackground=nil; state.window=nil; }
    return complete;
}

static void AxsHomeBackdropGlassTestWidgetBeforeSetView(UIViewController *controller, id newView) {
    if (!NSThread.isMainThread || !controller.isViewLoaded) return;
    UIView *oldRoot=controller.view;
    if (!oldRoot || oldRoot==newView) return;
    AxsHomeBackdropGlassTestWidgetState *state=objc_getAssociatedObject(oldRoot,&AxsHomeBackdropGlassTestWidgetStateKey);
    if (!state) return;
    [state.controllers removeObject:controller];
    if (state.controllers.count) state.conflicted=YES;
    BOOL restored=AxsHomeBackdropGlassTestWidgetRestore(state);
    if (restored && state.controllers.count==0)
        objc_setAssociatedObject(oldRoot,&AxsHomeBackdropGlassTestWidgetStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else state.conflicted=YES;
}

static void AxsHomeBackdropGlassTestWidgetAfter(UIViewController *controller);

// Only observe our own glass. A transition can reattach the same root before
// its controller receives an appearance or layout callback.
@interface AxsHomeBackdropGlassTestWidgetGlass : AxsHomeBackdropGlassTestNativeView
@property(nonatomic,weak) UIViewController *widgetOwner;
@end
@implementation AxsHomeBackdropGlassTestWidgetGlass
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window || !self.widgetOwner || AxsHomeBackdropGlassTestWidgetBusy) return;
    __weak AxsHomeBackdropGlassTestWidgetGlass *weakGlass=self;
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestWidgetGlass *glass=weakGlass;
        UIViewController *owner=glass.widgetOwner;
        if (!owner || !glass.window || owner.viewIfLoaded!=glass.superview ||
            AxsHomeBackdropGlassTestWidgetGetState(owner,NO).glass!=glass) return;
        AxsHomeBackdropGlassTestWidgetAfter(owner);
    });
}
@end

/* Native CA filters and mesh attachment can become ready one run-loop after
 * the host has laid out. Retry the host route without hiding its material
 * until the real glass view passes the same readiness check used by the
 * suppression hooks. */
static void AxsWidgetSchedulePass(UIViewController *controller,
        AxsHomeBackdropGlassTestWidgetState *state, double delay, BOOL retry) {
    NSUInteger generation = state.refreshGeneration;
    NSUInteger visibility = state.visibilityGeneration;
    __weak UIViewController *weakController = controller;
    __weak AxsHomeBackdropGlassTestWidgetState *weakState = state;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestWidgetState *current = weakState;
        UIViewController *host = weakController;
        if (!current || generation != current.refreshGeneration) return;
        if (!retry && visibility != current.visibilityGeneration) return;
        if (retry) current.retryScheduled = NO;
        if (!host || AxsHomeBackdropGlassTestWidgetGetState(host, NO) != current) return;
        AxsHomeBackdropGlassTestWidgetAfter(host);
    });
}

static void AxsHomeBackdropGlassTestWidgetScheduleRetry(UIViewController *controller,
        AxsHomeBackdropGlassTestWidgetState *state) {
    static const double delays[] = {0.01, 0.05, 0.15, 0.30, 0.60, 1.0, 2.0, 3.0};
    if (state.retryScheduled || state.retryAttempts >= sizeof(delays)/sizeof(delays[0])) return;
    state.retryScheduled = YES;
    AxsWidgetSchedulePass(controller, state, delays[state.retryAttempts++], YES);
}

static BOOL AxsHomeBackdropGlassTestWidgetContains(NSString *name, NSArray<NSString *> *parts) {
    for (NSString *part in parts) if ([name rangeOfString:part].location != NSNotFound) return YES;
    return NO;
}
static BOOL AxsHomeBackdropGlassTestWidgetExcluded(UIView *view) {
    NSArray *names = @[@"UIKB",@"UIKeyboard",@"UIInputSet",@"UITextEffects",@"UIRemoteKeyboard",@"UIPeripheralHost"];
    UIWindow *window = view.window;
    if (window && (AxsHomeBackdropGlassTestWidgetContains(NSStringFromClass(object_getClass(window)), names) ||
                   AxsHomeBackdropGlassTestWidgetContains(window.description, names))) return YES;
    UIView *cursor = view;
    for (NSUInteger n = 0; cursor && n < 20; ++n, cursor = cursor.superview)
        if (AxsHomeBackdropGlassTestWidgetContains(NSStringFromClass(object_getClass(cursor)), names)) return YES;
    for (UIView *p = view; p; p = p.superview)
        for (Class cls = object_getClass(p); cls; cls = class_getSuperclass(cls))
            if ([@[@"SBCoverSheetWindow",@"CSCoverSheetView",@"CSCoverSheetViewBase",@"CSQuickActionsView"]
                    containsObject:NSStringFromClass(cls)]) return YES;
    NSHashTable *seen = [NSHashTable weakObjectsHashTable];
    for (UIResponder *p = view; p && ![seen containsObject:p]; p = p.nextResponder) {
        [seen addObject:p];
        for (Class cls = object_getClass(p); cls; cls = class_getSuperclass(cls))
            if ([@[@"SBCoverSheetWindow",@"CSCoverSheetView",@"CSCoverSheetViewBase",@"CSQuickActionsView"]
                    containsObject:NSStringFromClass(cls)]) return YES;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestWidgetCandidate(UIView *view) {
    if (!view || AxsHomeBackdropGlassTestWidgetOwn(view) || AxsHomeBackdropGlassTestWidgetExcluded(view) ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"CCLiquidGlassView") ||
        [view isKindOfClass:UILabel.class] || [view isKindOfClass:UIImageView.class] ||
        [view isKindOfClass:UIControl.class]) return NO;
    return [view isKindOfClass:UIVisualEffectView.class] ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"MTMaterialView") ||
        AxsHomeBackdropGlassTestWidgetContains(NSStringFromClass(object_getClass(view)),
            @[@"MaterialView",@"Backdrop",@"Platter",@"BackgroundView"]);
}
static UIView *AxsHomeBackdropGlassTestWidgetDFS(UIView *root, NSUInteger depth) {
    if (!root || !depth || AxsHomeBackdropGlassTestWidgetOwn(root)) return nil;
    for (UIView *child in root.subviews.copy) {
        if (AxsHomeBackdropGlassTestWidgetCandidate(child)) return child;
        UIView *found = AxsHomeBackdropGlassTestWidgetDFS(child, depth - 1);
        if (found) return found;
    }
    return nil;
}
static UIView *AxsHomeBackdropGlassTestWidgetBackground(UIView *root) {
    UIView *first = root.subviews.firstObject;
    if (AxsHomeBackdropGlassTestWidgetOwn(first)) {
        for (UIView *child in root.subviews) if (!AxsHomeBackdropGlassTestWidgetOwn(child)) { first = child; break; }
    }
    if (AxsHomeBackdropGlassTestWidgetCandidate(first)) return first;
    UIView *second = first.subviews.firstObject;
    if (AxsHomeBackdropGlassTestWidgetCandidate(second)) return second;
    return AxsHomeBackdropGlassTestWidgetDFS(root, 5);
}
/* Safety is stricter than 1205c: a material-looking name alone is NOT proof
 * that alpha=0 will preserve content. Unknown/content/remote trees stay native. */
static BOOL AxsHomeBackdropGlassTestWidgetSafeBackground(UIView *root, UIView *background) {
    if (!background || background==root || !AxsHomeBackdropGlassTestWidgetLive(root,background) ||
        AxsHomeBackdropGlassTestWidgetExcluded(background) ||
        (![background isKindOfClass:UIVisualEffectView.class] &&
         !AxsHomeBackdropGlassTestWidgetIsKind(background,@"MTMaterialView"))) return NO;
    NSMutableArray<UIView *> *pending=[NSMutableArray arrayWithObject:background];
    NSUInteger count=0;
    while (pending.count) {
        UIView *view=pending.lastObject; [pending removeLastObject];
        if (++count>48 || AxsHomeBackdropGlassTestWidgetOwn(view) ||
            [view isKindOfClass:UILabel.class] || [view isKindOfClass:UIImageView.class] ||
            [view isKindOfClass:UIControl.class] || AxsHomeBackdropGlassTestWidgetExcluded(view)) return NO;
        NSString *name=NSStringFromClass(object_getClass(view));
        if (AxsHomeBackdropGlassTestWidgetContains(name,@[@"Hosting",@"Remote",@"Widget",@"Content"]) &&
            ![name hasPrefix:@"_UIVisualEffectContentView"]) return NO;
        if (view!=background && ![view isKindOfClass:UIVisualEffectView.class] &&
            !AxsHomeBackdropGlassTestWidgetIsKind(view,@"MTMaterialView") &&
            ![name hasPrefix:@"_UIVisualEffect"] && ![name hasPrefix:@"_UIBackdrop"] &&
            ![name hasPrefix:@"MTMaterial"] &&
            !(object_getClass(view)==UIView.class && view.subviews.count==0 && view.layer.sublayers.count==0)) return NO;
        for (UIView *child in view.subviews) [pending addObject:child];
    }
    return YES;
}
static BOOL AxsHomeBackdropGlassTestWidgetOptional(AxsHomeBackdropGlassTestWidgetState *state,
        id target, NSString *key, id value) {
    /* 11d44-11e3c catches unsupported private KVC setters. We may skip only
     * absent APIs; an advertised API that cannot be journaled/verified fails closed. */
    NSString *setter=[NSString stringWithFormat:@"set%@%@:",[[key substringToIndex:1] uppercaseString],[key substringFromIndex:1]];
    if (![target respondsToSelector:NSSelectorFromString(key)] &&
        ![target respondsToSelector:NSSelectorFromString(setter)]) return YES;
    return AxsHomeBackdropGlassTestWidgetSet(state,target,key,value,nil,nil);
}
static BOOL AxsHomeBackdropGlassTestWidgetShouldSuppressRWBHostUpdate(UIViewController *controller) {
    if (!controller.isViewLoaded ||
        !AxsHomeBackdropGlassTestWidgetIsKind(controller,@"CHUISWidgetHostViewController")) return NO;
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    return settings.enabled && settings.widgetEnabled &&
        !AxsHomeBackdropGlassTestWidgetExcluded(controller.view);
}
static BOOL AxsHomeBackdropGlassTestWidgetShouldSuppressBackgroundUpdate(UIViewController *controller) {
    if (!controller.isViewLoaded) return NO;
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    if (!settings.enabled || !settings.widgetEnabled) return NO;
    UIView *root=controller.view;
    AxsHomeBackdropGlassTestWidgetState *state=AxsHomeBackdropGlassTestWidgetGetState(controller,NO);
    if (!state || state.conflicted || !state.glass || state.glass.superview!=root ||
        !root.window || state.window!=root.window || ![state.glass axs_homeBackdropNativeReady]) return NO;
    CGRect b=root.bounds, gb=state.glass.bounds, gf=state.glass.frame;
    if (!isfinite(b.origin.x) || !isfinite(b.origin.y) || !isfinite(b.size.width) || !isfinite(b.size.height) ||
        b.size.width<=2.0 || b.size.height<=2.0 || MAX(b.size.width,b.size.height)/MIN(b.size.width,b.size.height)>=5.0 ||
        !isfinite(gf.origin.x) || !isfinite(gf.origin.y) || !isfinite(gf.size.width) || !isfinite(gf.size.height) ||
        !CGSizeEqualToSize(gb.size,b.size) || !CGSizeEqualToSize(gf.size,b.size) ||
        !CGPointEqualToPoint(gf.origin,b.origin)) return NO;
    UIView *background=AxsHomeBackdropGlassTestWidgetBackground(root);
    if (!background && state.background && AxsHomeBackdropGlassTestWidgetLive(root,state.background) &&
        AxsHomeBackdropGlassTestWidgetSafeBackground(root,state.background)) background=state.background;
    if (!background || background!=state.background || !AxsHomeBackdropGlassTestWidgetSafeBackground(root,background)) return NO;
    /* Suppression only while every journalled property still has our applied
     * value. Unknown API, detached targets or stale writes take original path. */
    for (AxsHomeBackdropGlassTestWidgetChange *change in state.changes) {
        if (!change.installed || !AxsHomeBackdropGlassTestWidgetLive(root,change.target)) return NO;
        id value=nil;
        if (!AxsHomeBackdropGlassTestWidgetRead(change.target,change.key,&value) ||
            !AxsHomeBackdropGlassTestWidgetEqual(value,change.applied)) return NO;
        if (change.pairedLayer) {
            id layerValue=nil;
            if ([(UIView *)change.target layer]!=change.pairedLayer ||
                !AxsHomeBackdropGlassTestWidgetRead(change.pairedLayer,change.layerKey,&layerValue) ||
                !AxsHomeBackdropGlassTestWidgetEqual(layerValue,change.layerApplied)) return NO;
        }
    }
    return YES;
}
static BOOL AxsHomeBackdropGlassTestWidgetNeutralize(AxsHomeBackdropGlassTestWidgetState *state, UIView *background) {
    if (!AxsHomeBackdropGlassTestWidgetSafeBackground(state.root,background)) return NO;
    id clear=(__bridge id)UIColor.clearColor.CGColor;
    /* Original 11be8 ONLY on the selected background, never on ROOT/content. */
    return AxsHomeBackdropGlassTestWidgetSet(state,background,@"alpha",@0,@"opacity",@0) &&
        AxsHomeBackdropGlassTestWidgetSet(state,background,@"opaque",@NO,nil,nil) &&
        AxsHomeBackdropGlassTestWidgetSet(state,background,@"userInteractionEnabled",@NO,nil,nil) &&
        AxsHomeBackdropGlassTestWidgetSet(state,background,@"backgroundColor",UIColor.clearColor,@"backgroundColor",clear) &&
        AxsHomeBackdropGlassTestWidgetOptional(state,background,@"effect",nil) &&
        AxsHomeBackdropGlassTestWidgetOptional(state,background,@"backgroundEffect",nil) &&
        AxsHomeBackdropGlassTestWidgetOptional(state,background,@"blurEnabled",@NO) &&
        AxsHomeBackdropGlassTestWidgetOptional(state,background,@"weighting",@0) &&
        AxsHomeBackdropGlassTestWidgetOptional(state,background.layer,@"filters",nil) &&
        AxsHomeBackdropGlassTestWidgetOptional(state,background.layer,@"backgroundFilters",nil);
}
static UIView *AxsHomeBackdropGlassTestWidgetFirstNative(UIView *root) {
    for (UIView *view in root.subviews) if (!AxsHomeBackdropGlassTestWidgetOwn(view)) return view;
    return nil;
}
static AxsHomeBackdropGlassTestWidgetHelper AxsHomeBackdropGlassTestWidgetHelperForController(UIViewController *controller) {
    if (AxsHomeBackdropGlassTestWidgetIsKind(controller,@"SBHWidgetStackViewController")) return AxsWidgetHelperStack124b4;
    if (AxsHomeBackdropGlassTestWidgetIsKind(controller,@"WGWidgetListItemViewController")) return AxsWidgetHelperList12614;
    if (AxsHomeBackdropGlassTestWidgetIsKind(controller,@"CHUISAvocadoHostViewController") ||
        AxsHomeBackdropGlassTestWidgetIsKind(controller,@"SBHWidgetViewController")) return AxsWidgetHelperEffect12358;
    return AxsWidgetHelperNone; // CHUISWidget: original -> 12450 only.
}
static UIView *AxsHomeBackdropGlassTestWidgetHelperBackground(UIView *root, AxsHomeBackdropGlassTestWidgetHelper helper) {
    UIView *first=AxsHomeBackdropGlassTestWidgetFirstNative(root);
    if (helper==AxsWidgetHelperEffect12358) return [first isKindOfClass:UIVisualEffectView.class] ? first : nil;
    UIView *candidate=helper==AxsWidgetHelperStack124b4 ? AxsHomeBackdropGlassTestWidgetFirstNative(first) : first;
    if (helper==AxsWidgetHelperStack124b4 || helper==AxsWidgetHelperList12614)
        return AxsHomeBackdropGlassTestWidgetIsKind(candidate,@"MTMaterialView") ? candidate : nil;
    return nil;
}
static void AxsHomeBackdropGlassTestWidgetApplyRWBMaterialMask(
        UIViewController *controller) {
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    if (!settings.enabled || !settings.widgetEnabled || !controller.isViewLoaded) return;
    UIView *root=controller.view;
    if (!root || AxsHomeBackdropGlassTestWidgetExcluded(root)) return;
    UIView *target=AxsHomeBackdropGlassTestWidgetHelperBackground(root,
        AxsHomeBackdropGlassTestWidgetHelperForController(controller));
    if (!AxsHomeBackdropGlassTestWidgetSafeBackground(root,target)) return;
    AxsHomeBackdropGlassTestWidgetState *state=AxsHomeBackdropGlassTestWidgetGetState(controller,NO);
    if (!state) return;
    if (!state.glass || state.glass.superview != root || ![state.glass axs_homeBackdropNativeReady])
        return;
    (void)AxsHomeBackdropGlassTestWidgetSet(state,target,@"alpha",@0,@"opacity",@0);
}

static BOOL AxsWidgetHostSurface(UIView *view) {
    return AxsHomeBackdropGlassTestWidgetIsKind(view,@"_UIRemoteView") ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"_UIHostingView") ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"_UISceneHostingView") ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"FBSceneHostView");
}

static BOOL AxsWidgetClearSurface(AxsHomeBackdropGlassTestWidgetState *state, UIView *view) {
    return AxsHomeBackdropGlassTestWidgetSet(state,view,@"opaque",@NO,@"opaque",@NO) &&
        AxsHomeBackdropGlassTestWidgetSet(state,view,@"backgroundColor",UIColor.clearColor,
                                         @"backgroundColor",(__bridge id)UIColor.clearColor.CGColor);
}

// A full-size surface can be nested inside a plain wrapper. Preserve content,
// including white text, images and small fills (e.g. a timestamp capsule).
static BOOL AxsWidgetClearCoveringFills(AxsHomeBackdropGlassTestWidgetState *state,
        CALayer *parent, NSUInteger depth, NSUInteger *budget, BOOL chronoHost) {
    if (!depth) return YES;
    CALayer *root=state.root.layer;
    CGRect bounds=root.bounds;
    for (CALayer *layer in parent.sublayers.copy) {
        if (!*budget) break;
        --(*budget);
        id owner=layer.delegate;
        if (layer.hidden || layer.opacity<=0 || layer==state.glass.layer ||
            AxsHomeBackdropGlassTestWidgetOwn(owner) ||
            [owner isKindOfClass:UIControl.class] || [owner isKindOfClass:UILabel.class] ||
            [owner isKindOfClass:UIImageView.class] || [owner isKindOfClass:UIVisualEffectView.class] ||
            AxsHomeBackdropGlassTestWidgetIsKind(owner,@"MTMaterialView") ||
            AxsHomeBackdropGlassTestWidgetIsKind(layer,@"CABackdropLayer")) continue;
        CGRect frame=[root convertRect:layer.bounds fromLayer:layer];
        if (!CGRectContainsRect(frame,CGRectInset(bounds,1.0,1.0)) ||
            frame.size.width>bounds.size.width+2 || frame.size.height>bounds.size.height+2) continue;
        UIView *view=[owner isKindOfClass:UIView.class] && [(UIView *)owner layer]==layer ? owner : nil;
        BOOL surface=chronoHost && view && AxsWidgetHostSurface(view);
        BOOL clearFill=NO;
        if (surface && parent!=root && !AxsWidgetClearSurface(state,view)) return NO;
        CGColorRef color=layer.backgroundColor;
        if (!surface && color && CGColorGetAlpha(color)>0.01) {
            CGFloat r=0,g=0,b=0,a=0;
            if ([[UIColor colorWithCGColor:color] getRed:&r green:&g blue:&b alpha:&a]) {
                BOOL plain=object_getClass(view)==UIView.class ||
                    (!owner && object_getClass(layer)==CALayer.class);
                CGFloat lightest=MAX(r,MAX(g,b)), darkest=MIN(r,MIN(g,b));
                clearFill=lightest<0.22 || (chronoHost && plain && !layer.contents &&
                    a>=0.90 && darkest>=0.93 && lightest-darkest<=0.035);
            }
        }
        if (clearFill) {
            id clear=(__bridge id)UIColor.clearColor.CGColor;
            if (view) {
                if (!AxsHomeBackdropGlassTestWidgetSet(state,view,@"backgroundColor",UIColor.clearColor,
                                                       @"backgroundColor",clear)) return NO;
            } else if (!AxsHomeBackdropGlassTestWidgetSet(state,layer,@"backgroundColor",clear,nil,nil)) return NO;
        }
        if (!AxsWidgetClearCoveringFills(state,layer,depth-1,budget,chronoHost)) return NO;
    }
    return YES;
}

static void AxsHomeBackdropGlassTestWidgetProcess(UIViewController *controller,
        AxsHomeBackdropGlassTestWidgetState *state, AxsHomeBackdropGlassTestSettings settings) {
    UIView *root=state.root;
    for (UIViewController *owner in state.controllers.allObjects)
        if (!owner.isViewLoaded || owner.view!=root) [state.controllers removeObject:owner];
    [state.controllers addObject:controller];
    /* Ambiguous shared root: one journal/one glass, but no guessed ownership. */
    if (state.controllers.count>1) state.conflicted=YES;
    if (state.conflicted) {
        /* A shared-root conflict is temporary once only one observed owner
         * remains; resume only after every old journal entry is restored. */
        BOOL restored=AxsHomeBackdropGlassTestWidgetRestore(state);
        if (!restored || state.controllers.count!=1) return;
        state.conflicted=NO;
    }
    CGRect bounds=root.bounds;
    CGFloat w=bounds.size.width,h=bounds.size.height;
    if (!isfinite(w) || !isfinite(h) || !isfinite(bounds.origin.x) || !isfinite(bounds.origin.y)) {
        (void)AxsHomeBackdropGlassTestWidgetRestore(state); return;
    }
    /* 111b4/111dc/111f8 defer, retaining an already-owned glass on SAME root. */
    if (!root.window || w<=2.0 || h<=2.0) return;
    BOOL sameRoot=state.glass && state.glass.superview==root && state.glass.layer.superlayer==root.layer;
    BOOL retainedGlass=sameRoot && !state.glass.layer.hidden && [state.glass axs_homeBackdropNativeReady];
    if (MAX(w,h)/MIN(w,h)>=5.0) {
        if (!retainedGlass) (void)AxsHomeBackdropGlassTestWidgetRestore(state);
        return;
    }
    UIView *background=AxsHomeBackdropGlassTestWidgetBackground(root);
    AxsHomeBackdropGlassTestWidgetHelper helper=AxsHomeBackdropGlassTestWidgetHelperForController(controller);
    UIView *helperBackground=AxsHomeBackdropGlassTestWidgetHelperBackground(root,helper);
    // A live Chrono host may present only the remote content surface.
    // No material is required for inserting glass below that surface.
    // Never hide an unverified background or walk into remote content.
    BOOL chronoHost=AxsHomeBackdropGlassTestWidgetIsKind(controller,@"CHUISWidgetHostViewController") ||
        AxsHomeBackdropGlassTestWidgetIsKind(controller,@"CHUISAvocadoHostViewController");
    if (chronoHost && !AxsHomeBackdropGlassTestWidgetSafeBackground(root,background))
        background=nil;
    if (!background && state.background && AxsHomeBackdropGlassTestWidgetLive(root,state.background) &&
        AxsHomeBackdropGlassTestWidgetSafeBackground(root,state.background)) background=state.background;
    // Non-Chrono hosts can lose the material for one transition layout.
    // Never start masking a new or unverified view in that interval.
    if (!chronoHost && !background && !helperBackground && retainedGlass &&
        state.helper==helper && state.window==root.window &&
        !AxsHomeBackdropGlassTestWidgetLive(root,state.background)) return;
    if ((!chronoHost && !AxsHomeBackdropGlassTestWidgetSafeBackground(root,background)) ||
        (helperBackground && !AxsHomeBackdropGlassTestWidgetSafeBackground(root,helperBackground))) {
        (void)AxsHomeBackdropGlassTestWidgetRestore(state); return;
    }
    BOOL changedWindow=state.window!=root.window;
    if (state.background!=background || state.helperBackground!=helperBackground ||
        state.helper!=helper || state.window!=root.window) {
        // UIKit can swap the material while returning from an app. Release
        // the old writes without detaching a working glass on the same host.
        if (sameRoot && state.helper==helper) {
            if (!AxsHomeBackdropGlassTestWidgetRestoreJournal(root,state.changes)) {
                (void)AxsHomeBackdropGlassTestWidgetRestore(state);
                return;
            }
        } else {
            retainedGlass=NO;
            if (!AxsHomeBackdropGlassTestWidgetRestore(state)) return;
        }
    }
    state.background=background; state.helperBackground=helperBackground; state.helper=helper; state.window=root.window;
    if (!state.glass) state.glass = [AxsHomeBackdropGlassTestWidgetGlass axs_homeBackdropCreateWithFrame:bounds];
    AxsHomeBackdropGlassTestNativeView *glass = state.glass;
    if (!glass) return;
    ((AxsHomeBackdropGlassTestWidgetGlass *)glass).widgetOwner=controller;
    CGFloat radius = (background ?: root).layer.cornerRadius;
    if (!isfinite(radius) || radius <= 0.0) {
        radius = root.layer.cornerRadius;
        /* Do not feed our previously clamped radius back into the next
         * layout. Use the native baseline only while we still own this value;
         * an external radius change remains the next layout's input. */
        for (AxsHomeBackdropGlassTestWidgetChange *change in state.changes) {
            if (change.installed && change.target==root.layer && [change.key isEqual:@"cornerRadius"] &&
                AxsHomeBackdropGlassTestWidgetEqual(@(radius),change.applied)) {
                radius=[change.original doubleValue]; break;
            }
        }
    }
    if (!isfinite(radius) || radius <= 0.0) radius = 22.0;
    radius = MIN(radius, MIN(w,h)*0.5);
    glass.userInteractionEnabled = NO; glass.opaque = NO;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    NSNumber *blur = @(([NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:
        (NSOperatingSystemVersion){17,0,0}] ? 4.0 : 12.0) * settings.blur);
    NSNumber *strength = @(40.0 * settings.dispersion);
    NSNumber *height = @(1.0 + 22.0 * settings.refractionThickness);
    BOOL reuse = retainedGlass && !changedWindow && CGRectEqualToRect(glass.frame,bounds) &&
        CGRectEqualToRect(glass.bounds,((CGRect){CGPointZero,bounds.size})) &&
        glass.layer.cornerRadius==radius && glass.layer.maskedCorners==(background ?: root).layer.maskedCorners &&
        [state.renderedTraits isEqual:root.traitCollection] &&
        [glass.blurRadiusOverride isEqual:blur] && [glass.refractionStrengthOverride isEqual:strength] &&
        [glass.refractionHeightOverride isEqual:height];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    BOOL ready = NO;
    @try {
        glass.blurRadiusOverride = blur;
        glass.refractionStrengthOverride = strength;
        glass.refractionHeightOverride = height;
        glass.frame = bounds; glass.bounds = (CGRect){CGPointZero,bounds.size};
        glass.layer.cornerRadius = radius; glass.layer.cornerCurve = kCACornerCurveContinuous;
        glass.layer.maskedCorners = (background ?: root).layer.maskedCorners;
        glass.clipsToBounds = YES;
        /* Original 115c0/11618: attach to ROOT, update using GLASS itself. */
        if (glass.superview!=root) [root insertSubview:glass atIndex:0];
        if (root.subviews.firstObject!=glass) [root sendSubviewToBack:glass];
        if (reuse) ready=YES;
        else {
            if (sameRoot && !glass.layer.hidden) {
                ready=[glass axs_updateAttachedHomeGlass];
            } else {
                [glass axs_homeBackdropUpdateForHost:glass style:1];
                ready = [glass axs_homeBackdropNativeReady];
            }
            if (!ready) ready = [glass axs_homeBackdropRebuildForHost:glass style:1];
            if (ready) state.renderedTraits=root.traitCollection;
        }
        if (ready) {
            if (glass.superview != root) [root insertSubview:glass atIndex:0];
            if (root.subviews.firstObject!=glass) [root sendSubviewToBack:glass];
            ready = AxsHomeBackdropGlassTestWidgetSet(state,root,@"opaque",@NO,nil,nil) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root,@"backgroundColor",UIColor.clearColor,
                                                   @"backgroundColor",(__bridge id)UIColor.clearColor.CGColor) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root,@"clipsToBounds",@YES,@"masksToBounds",@YES) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root.layer,@"cornerCurve",kCACornerCurveContinuous,nil,nil) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root.layer,@"cornerRadius",@(radius),nil,nil);
            /* Original host lifecycle helpers: 12358 partial effect cleanup,
             * 124b4/12614 full 11be8 on their verified MTMaterialView. */
            if (ready && helperBackground && helperBackground!=background) {
                if (helper==AxsWidgetHelperEffect12358)
                    ready=AxsHomeBackdropGlassTestWidgetSet(state,helperBackground,@"alpha",@0,@"opacity",@0) &&
                        AxsHomeBackdropGlassTestWidgetOptional(state,helperBackground,@"effect",nil);
                else ready=AxsHomeBackdropGlassTestWidgetNeutralize(state,helperBackground);
            }
            /* 11630-40 calls 11be8 on exact selected background only. */
            if (ready && background) ready=AxsHomeBackdropGlassTestWidgetNeutralize(state,background);
            // Prepare even a hidden direct surface before a snapshot gives way
            // to live content. Do this independently of the nested layer budget.
            if (ready && chronoHost) {
                for (UIView *surface in root.subviews.copy) {
                    if (surface==background || surface==helperBackground ||
                        !AxsWidgetHostSurface(surface)) continue;
                    CGRect frame=surface.frame;
                    if (!CGRectContainsRect(frame,CGRectInset(bounds,1.0,1.0)) ||
                        frame.size.width>w+2 || frame.size.height>h+2) continue;
                    ready=AxsWidgetClearSurface(state,surface);
                    if (!ready) break;
                }
            }
            if (ready) {
                NSUInteger budget=64;
                ready=AxsWidgetClearCoveringFills(state,root.layer,6,&budget,chronoHost);
            }
            ready = ready && root == (controller.isViewLoaded ? controller.view : nil) &&
                root.window == state.window && glass.superview == root && [glass axs_homeBackdropNativeReady];
        }
    } @catch (__unused NSException *exception) { ready = NO; }
    @finally { [CATransaction commit]; }
    if (!ready) (void)AxsHomeBackdropGlassTestWidgetRestore(state);
}
static void AxsHomeBackdropGlassTestWidgetAfter(UIViewController *controller) {
    if (!NSThread.isMainThread) {
        __weak UIViewController *weakController = controller;
        dispatch_async(dispatch_get_main_queue(), ^{ if (weakController) AxsHomeBackdropGlassTestWidgetAfter(weakController); });
        return;
    }
    if (AxsHomeBackdropGlassTestWidgetBusy || ![controller isKindOfClass:UIViewController.class]) return;
    if (!AxsHomeBackdropGlassTestWidgetControllers) AxsHomeBackdropGlassTestWidgetControllers = [NSHashTable weakObjectsHashTable];
    [AxsHomeBackdropGlassTestWidgetControllers addObject:controller];
    AxsHomeBackdropGlassTestWidgetBusy = YES;
    @try {
        UIView *root = controller.viewIfLoaded;
        if (!root) return;
        AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
        BOOL active = settings.enabled && settings.widgetEnabled &&
            !AxsHomeBackdropGlassTestWidgetExcluded(root);
        AxsHomeBackdropGlassTestWidgetState *state =
            AxsHomeBackdropGlassTestWidgetGetState(controller,active);
        if (!state) return;
        UIWindow *window = active ? root.window : nil;
        if (!active || state.refreshWindow != window) {
            state.refreshWindow = window;
            state.refreshGeneration++;
            state.retryAttempts = 0;
            state.retryScheduled = NO;
            if (window) {
                // Only once per activation/attachment. The remote surface can
                // arrive after the glass is ready and after the first layout.
                [root setNeedsLayout];
                AxsWidgetSchedulePass(controller, state, 0.12, NO);
                AxsWidgetSchedulePass(controller, state, 0.55, NO);
            }
        }
        if (!active) {
            (void)AxsHomeBackdropGlassTestWidgetRestore(state);
            return;
        }
        AxsHomeBackdropGlassTestWidgetProcess(controller, state, settings);
        BOOL ready = state && state.glass && state.glass.superview == controller.view &&
            [state.glass axs_homeBackdropNativeReady];
        if (ready) {
            state.retryAttempts = 0;
            AxsHomeBackdropGlassTestWidgetApplyRWBMaterialMask(controller);
        } else {
            /* Never leave a native material hidden behind an unready glass
             * layer. Re-enter after CA has completed its filter/mesh setup. */
            AxsHomeBackdropGlassTestWidgetScheduleRetry(controller,state);
        }
    }
    @catch (__unused NSException *exception) { (void)AxsHomeBackdropGlassTestWidgetRestore(AxsHomeBackdropGlassTestWidgetGetState(controller,NO)); }
    @finally { AxsHomeBackdropGlassTestWidgetBusy = NO; }
}

static void AxsHomeBackdropGlassTestWidgetRefreshVisibleHost(UIViewController *controller) {
    if (!NSThread.isMainThread || AxsHomeBackdropGlassTestWidgetBusy) {
        AxsHomeBackdropGlassTestWidgetAfter(controller);
        return;
    }
    UIView *root=controller.viewIfLoaded;
    AxsHomeBackdropGlassTestWidgetState *prior=AxsHomeBackdropGlassTestWidgetGetState(controller,NO);
    BOOL attached=root.window && prior.refreshWindow==root.window;
    AxsHomeBackdropGlassTestWidgetAfter(controller);
    AxsHomeBackdropGlassTestWidgetState *state=AxsHomeBackdropGlassTestWidgetGetState(controller,NO);
    // Newly attached hosts have already scheduled both passes in WidgetAfter.
    if (!attached || !state || state!=prior || !root.window || state.refreshWindow!=root.window) return;
    ++state.visibilityGeneration;
    [root setNeedsLayout];
    AxsWidgetSchedulePass(controller,state,0.12,NO);
    AxsWidgetSchedulePass(controller,state,0.55,NO);
}

static void AxsHomeBackdropGlassTestWidgetInstallPageObserver(void) {
    if (AxsHomeBackdropGlassTestWidgetPageObserver) return;
    void *symbol=dlsym(RTLD_DEFAULT,"SBFolderControllerCurrentPageIndexDidChangeNotification");
    if (!symbol) symbol=dlsym(RTLD_DEFAULT,"_SBFolderControllerCurrentPageIndexDidChangeNotification");
    NSString *name=symbol ? *(NSString * __unsafe_unretained const *)symbol :
        @"SBFolderControllerCurrentPageIndexDidChangeNotification";
    if (![name isKindOfClass:NSString.class] || !name.length) return;
    AxsHomeBackdropGlassTestWidgetPageObserver =
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil
            queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                static BOOL pending;
                if (pending) return;
                pending=YES;
                dispatch_async(dispatch_get_main_queue(), ^{
                    pending=NO;
                    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
                    if (!settings.enabled || !settings.widgetEnabled) return;
                    for (UIViewController *controller in AxsHomeBackdropGlassTestWidgetControllers.allObjects)
                        if (controller.viewIfLoaded.window) AxsHomeBackdropGlassTestWidgetRefreshVisibleHost(controller);
                });
            }];
}

static const char *AxsHomeBackdropGlassTestWidgetUnqualify(const char *type) {
    while (type && *type && strchr("rnNoORV",*type)) ++type;
    return type;
}
static BOOL AxsHomeBackdropGlassTestWidgetSignature(Method method, AxsHomeBackdropGlassTestWidgetArgument kind, BOOL integerReturn) {
    if (!method) return NO;
    NSMethodSignature *sig = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    const char *ret=AxsHomeBackdropGlassTestWidgetUnqualify(sig.methodReturnType);
    BOOL returnOK=ret && (integerReturn ? (!strcmp(ret,"q") || !strcmp(ret,"i")) : !strcmp(ret,"v"));
    if (!returnOK || sig.numberOfArguments != (kind == AxsHomeBackdropGlassTestWidgetNoArgument ? 2 : 3)) return NO;
    const char *selfType = AxsHomeBackdropGlassTestWidgetUnqualify([sig getArgumentTypeAtIndex:0]);
    const char *cmdType = AxsHomeBackdropGlassTestWidgetUnqualify([sig getArgumentTypeAtIndex:1]);
    if (!selfType || selfType[0] != '@' || !cmdType || cmdType[0] != ':') return NO;
    if (kind == AxsHomeBackdropGlassTestWidgetNoArgument) return YES;
    const char *arg = AxsHomeBackdropGlassTestWidgetUnqualify([sig getArgumentTypeAtIndex:2]);
    return arg && (kind == AxsHomeBackdropGlassTestWidgetObjectArgument ? arg[0] == '@' :
        (!strcmp(arg,"B") || !strcmp(arg,"c") || !strcmp(arg,"C")));
}
static void AxsHomeBackdropGlassTestWidgetInstall(AxsHomeBackdropGlassTestWidgetHook *slot) {
    if (slot->installed) return;
    Class cls = objc_getClass(slot->className);
    BOOL controllerClass = NO;
    for (Class p = cls; p; p = class_getSuperclass(p)) if (p == UIViewController.class) controllerClass = YES;
    if (!controllerClass) return;
    SEL selector = sel_registerName(slot->selectorName);
    Method method = class_getInstanceMethod(cls,selector);
    BOOL widgetHost = !strcmp(slot->className,"CHUISWidgetHostViewController");
    BOOL backgroundUpdate = !strcmp(slot->selectorName,"_updateBackgroundMaterialAndColor");
    BOOL persistedSnapshotUpdate = widgetHost &&
        (!strcmp(slot->selectorName,"_updatePersistedSnapshotContent") ||
         !strcmp(slot->selectorName,"_updatePersistedSnapshotContentIfNecessary"));
    slot->suppressWhenReady = backgroundUpdate &&
        (!strcmp(slot->className,"CHUISAvocadoHostViewController") || widgetHost);
    if (persistedSnapshotUpdate) slot->suppressWhenReady = YES;
    /* RWB 2.1.1 declares _updateBackgroundMaterialAndColor as void. Do not
     * reject the iOS 16 host hook by assuming the unrelated integer-return
     * path; the live method encoding is checked below. */
    slot->integerReturn=NO;
    if (!AxsHomeBackdropGlassTestWidgetSignature(method,slot->argument,slot->integerReturn)) return;
    IMP prior = method_getImplementation(method);
    if (!prior) return;
    slot->owner = cls; slot->selector = selector; slot->original = prior;
    IMP replacement = NULL;
    /* ef74 is void; f2f4 returns integer 2 when 11940 is allowed. */
    if (slot->argument == AxsHomeBackdropGlassTestWidgetNoArgument && slot->suppressWhenReady && slot->integerReturn) {
        replacement=imp_implementationWithBlock(^NSInteger(__unsafe_unretained UIViewController *object) {
            BOOL suppress=NO;
            @try { suppress=NSThread.isMainThread && !AxsHomeBackdropGlassTestWidgetExcluded(object.isViewLoaded ? object.view : nil) &&
                AxsHomeBackdropGlassTestWidgetShouldSuppressBackgroundUpdate(object); }
            @catch (__unused NSException *exception) { suppress=NO; }
            if (suppress) return 2;
            if (NSThread.isMainThread) (void)AxsHomeBackdropGlassTestWidgetRestore(AxsHomeBackdropGlassTestWidgetGetState(object,NO));
            NSInteger result=((NSInteger(*)(id,SEL))slot->original)(object,slot->selector);
            /* A stale journal/geometry takes the native path, not a permanent
             * teardown. Re-evaluate after UIKit has installed its new values. */
            AxsHomeBackdropGlassTestWidgetAfter(object);
            return result;
        });
    } else if (slot->argument == AxsHomeBackdropGlassTestWidgetNoArgument) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained UIViewController *object) {
            /* RWB directly suppresses these CHUISWidgetHost background and
             * persisted-snapshot updates for eligible widgets. Do not couple
             * this host path to the separate Liquid glass readiness journal. */
            BOOL directRWBHost=NO;
            @try { directRWBHost=slot->suppressWhenReady && NSThread.isMainThread &&
                AxsHomeBackdropGlassTestWidgetShouldSuppressRWBHostUpdate(object); }
            @catch (__unused NSException *exception) { directRWBHost=NO; }
            if (directRWBHost) {
                // A host update can be the only signal before the first live
                // frame. Keep the existing suppression and repair the glass.
                if (!AxsHomeBackdropGlassTestWidgetBusy && object.viewIfLoaded.window)
                    AxsHomeBackdropGlassTestWidgetAfter(object);
                return;
            }
            if (slot->suppressWhenReady) {
                BOOL suppress=NO;
                @try { suppress=NSThread.isMainThread && !AxsHomeBackdropGlassTestWidgetExcluded(object.isViewLoaded ? object.view : nil) &&
                    AxsHomeBackdropGlassTestWidgetShouldSuppressBackgroundUpdate(object); }
                @catch (__unused NSException *exception) { suppress=NO; }
                if (suppress) return;
                if (NSThread.isMainThread && !AxsHomeBackdropGlassTestWidgetBusy) {
                    AxsHomeBackdropGlassTestWidgetState *s=AxsHomeBackdropGlassTestWidgetGetState(object,NO);
                    AxsHomeBackdropGlassTestWidgetBusy=YES;
                    @try {
                        AxsHomeBackdropGlassTestSettings prefs=AxsHomeBackdropGlassTestCurrentSettings();
                        BOOL keep=s && prefs.enabled && prefs.widgetEnabled && !s.conflicted &&
                            !AxsHomeBackdropGlassTestWidgetExcluded(s.root) && s.glass.superview==s.root &&
                            [s.glass axs_homeBackdropNativeReady];
                        if (!keep || !AxsHomeBackdropGlassTestWidgetRestoreJournal(s.root,s.changes))
                            (void)AxsHomeBackdropGlassTestWidgetRestore(s);
                    } @catch (__unused NSException *exception) {
                        (void)AxsHomeBackdropGlassTestWidgetRestore(s);
                    } @finally { AxsHomeBackdropGlassTestWidgetBusy=NO; }
                }
                ((void(*)(id,SEL))slot->original)(object,slot->selector);
                AxsHomeBackdropGlassTestWidgetAfter(object);
                return;
            }
            ((void(*)(id,SEL))slot->original)(object,slot->selector);
            AxsHomeBackdropGlassTestWidgetAfter(object);
        });
    } else if (slot->argument == AxsHomeBackdropGlassTestWidgetObjectArgument) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained UIViewController *object,id value) {
            if (!strcmp(slot->selectorName,"setView:")) AxsHomeBackdropGlassTestWidgetBeforeSetView(object,value);
            ((void(*)(id,SEL,id))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestWidgetAfter(object);
        });
    } else {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained UIViewController *object,BOOL value) {
            BOOL leaving=!strcmp(slot->selectorName,"viewWillDisappear:");
            if (leaving && NSThread.isMainThread && object.viewIfLoaded.window &&
                AxsHomeBackdropGlassTestWidgetGetState(object,NO).glass)
                AxsHomeBackdropGlassTestWidgetAfter(object);
            ((void(*)(id,SEL,BOOL))slot->original)(object,slot->selector,value);
            if (leaving) return;
            if (!strcmp(slot->selectorName,"viewDidAppear:")) AxsHomeBackdropGlassTestWidgetRefreshVisibleHost(object);
            else AxsHomeBackdropGlassTestWidgetAfter(object);
        });
    }
    if (!replacement) return;
    slot->replacement = replacement;
    const char *types = method_getTypeEncoding(method);
    if (!class_addMethod(cls,selector,replacement,types)) {
        IMP actual = class_replaceMethod(cls,selector,replacement,types);
        if (actual && actual != replacement) slot->original = actual;
    }
    slot->installed = YES;
}
void AxsHomeBackdropGlassTestInstallWidgetHooks(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsHomeBackdropGlassTestInstallWidgetHooks(); }); return;
    }
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
        AxsHomeBackdropGlassTestWidgetInstallEvents >= 10) return;
    ++AxsHomeBackdropGlassTestWidgetInstallEvents;
    AxsHomeBackdropGlassTestWidgetInstallPageObserver();
    for (NSUInteger i = 0; i < sizeof(AxsHomeBackdropGlassTestWidgetHooks)/sizeof(AxsHomeBackdropGlassTestWidgetHooks[0]); ++i)
        AxsHomeBackdropGlassTestWidgetInstall(&AxsHomeBackdropGlassTestWidgetHooks[i]);
}
void AxsHomeBackdropGlassTestRefreshWidgets(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsHomeBackdropGlassTestRefreshWidgets(); }); return;
    }
    AxsHomeBackdropGlassTestInstallWidgetHooks();
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    for (UIViewController *controller in AxsHomeBackdropGlassTestWidgetControllers.allObjects)
        AxsHomeBackdropGlassTestWidgetAfter(controller);
}
