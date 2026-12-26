#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestOriginalRoutes.h"
#import "AxsHomeBackdropGlassTestAperture.h"
#import "AxsHomeBackdropGlassTestAperturePackageLayers.h"
#import "AxsHomeBackdropGlassTestWidget.h"
#import "AxsHomeBackdropGlassTestFolder.h"
#import "../Sources/Volume/AxsHomeBackdropGlassTestRh15Volume.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

/* Exact route entry points recovered from the Liquidify registration table.
   No guessed selected/highlight/private update hooks and no generic effect-view hooks. */
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestOriginalArgKind) {
    AxsHomeBackdropGlassTestOriginalArgNone,
    AxsHomeBackdropGlassTestOriginalArgObject,
    AxsHomeBackdropGlassTestOriginalArgBoolean,
    AxsHomeBackdropGlassTestOriginalArgFloat,
    AxsHomeBackdropGlassTestOriginalArgDouble
};
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestOriginalHookAction) {
    AxsHomeBackdropGlassTestOriginalActionMaterial,
    AxsHomeBackdropGlassTestOriginalActionSearchRoot,
    AxsHomeBackdropGlassTestOriginalActionDockRoot,
    AxsHomeBackdropGlassTestOriginalActionFloatingDockRoot,
    AxsHomeBackdropGlassTestOriginalActionQuickRoot,
    AxsHomeBackdropGlassTestOriginalActionNotificationRoot,
    AxsHomeBackdropGlassTestOriginalActionNotificationController
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestOriginalArgKind argKind;
    AxsHomeBackdropGlassTestOriginalHookAction action;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
} AxsHomeBackdropGlassTestOriginalHookSlot;
@interface AxsHomeBackdropGlassTestOriginalRecheck : NSObject
@property(nonatomic,weak) id object;
@property(nonatomic) AxsHomeBackdropGlassTestOriginalHookAction action;
@end
@implementation AxsHomeBackdropGlassTestOriginalRecheck
@end
#define OH(cls,sel,arg,act) {cls,sel,arg,act,Nil,NULL,NULL,NULL,NO}
static AxsHomeBackdropGlassTestOriginalHookSlot AxsHomeBackdropGlassTestOriginalHookSlots[] = {
    /* Liquidify Dock route: 0x5df0, 0x5e14, 0x5e3c–0x5e9c, 0x5ea0–0x5ef0. */
    OH("MTMaterialView","setBackgroundColor:",AxsHomeBackdropGlassTestOriginalArgObject,AxsHomeBackdropGlassTestOriginalActionMaterial),
    OH("MTMaterialView","traitCollectionDidChange:",AxsHomeBackdropGlassTestOriginalArgObject,AxsHomeBackdropGlassTestOriginalActionMaterial),
    OH("SBDockView","setBackgroundView:",AxsHomeBackdropGlassTestOriginalArgObject,AxsHomeBackdropGlassTestOriginalActionDockRoot),
    OH("SBDockView","layoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionDockRoot),
    OH("SBFloatingDockPlatterView","setBackgroundView:",AxsHomeBackdropGlassTestOriginalArgObject,AxsHomeBackdropGlassTestOriginalActionFloatingDockRoot),
    OH("SBFloatingDockPlatterView","layoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionFloatingDockRoot),
    /* Liquidify notification route: MTMaterialView setters/layout, then the real short-look roots. */
    OH("MTMaterialView","setWeighting:",AxsHomeBackdropGlassTestOriginalArgFloat,AxsHomeBackdropGlassTestOriginalActionMaterial),
    OH("MTMaterialView","setBlurEnabled:",AxsHomeBackdropGlassTestOriginalArgBoolean,AxsHomeBackdropGlassTestOriginalActionMaterial),
    OH("MTMaterialView","layoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionMaterial),
    OH("NCNotificationShortLookViewController","viewDidAppear:",AxsHomeBackdropGlassTestOriginalArgBoolean,AxsHomeBackdropGlassTestOriginalActionNotificationController),
    OH("NCNotificationShortLookViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionNotificationController),
    OH("NCNotificationShortLookView","didMoveToWindow",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionNotificationRoot),
    OH("NCNotificationShortLookView","layoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionNotificationRoot),
    /* Search route: real MTMaterialView window/layout callbacks. */
    OH("MTMaterialView","didMoveToWindow",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionMaterial),
    OH("SBFolderScrollAccessoryView","layoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionSearchRoot),
    OH("SBFolderScrollAccessoryView","didMoveToWindow",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionSearchRoot),
    /* Quick route: the only Quick root selector in original Liquidify. */
    OH("CSQuickActionsButton","layoutSubviews",AxsHomeBackdropGlassTestOriginalArgNone,AxsHomeBackdropGlassTestOriginalActionQuickRoot)
};
#undef OH
static const NSUInteger AxsHomeBackdropGlassTestOriginalHookCount =
    sizeof(AxsHomeBackdropGlassTestOriginalHookSlots)/sizeof(AxsHomeBackdropGlassTestOriginalHookSlots[0]);
static const NSUInteger AxsHomeBackdropGlassTestOriginalMaximumInstallEvents = 10;
static NSUInteger AxsHomeBackdropGlassTestOriginalInstallEvents;
static BOOL AxsHomeBackdropGlassTestOriginalDidInitialScan;
static __thread BOOL AxsHomeBackdropGlassTestOriginalInReconcile;
static NSMutableArray *AxsHomeBackdropGlassTestOriginalObserverTokens;
static NSMapTable<UIView *,UIView *> *AxsHomeBackdropGlassTestOriginalRootHosts;
static NSMutableArray<AxsHomeBackdropGlassTestOriginalRecheck *> *AxsHomeBackdropGlassTestOriginalRechecks;
static BOOL AxsHomeBackdropGlassTestOriginalRecheckScheduled;
static BOOL AxsHomeBackdropGlassTestOriginalDrainingRechecks;

static BOOL AxsHomeBackdropGlassTestOriginalIsUIViewClass(Class cls) {
    for (Class c=cls;c;c=class_getSuperclass(c)) if (c==UIView.class) return YES;
    return NO;
}
static IMP AxsHomeBackdropGlassTestOriginalUnwrapIMP(IMP candidate,SEL selector) {
    for (NSUInteger depth=0;depth<AxsHomeBackdropGlassTestOriginalHookCount;++depth) {
        BOOL changed=NO;
        for (NSUInteger i=0;i<AxsHomeBackdropGlassTestOriginalHookCount;++i) {
            AxsHomeBackdropGlassTestOriginalHookSlot *p=&AxsHomeBackdropGlassTestOriginalHookSlots[i];
            if (p->installed && p->selector==selector && p->replacement==candidate) {
                candidate=p->original; changed=YES; break;
            }
        }
        if (!changed) return candidate;
    }
    return NULL;
}
static void AxsHomeBackdropGlassTestOriginalAfter(id object,
                                                   AxsHomeBackdropGlassTestOriginalHookSlot *slot);

static BOOL AxsHomeBackdropGlassTestOriginalSignature(Method method,
    AxsHomeBackdropGlassTestOriginalArgKind expected, AxsHomeBackdropGlassTestOriginalArgKind *actual) {
    char ret[16]={0},arg[16]={0};
    method_getReturnType(method,ret,sizeof(ret));
    if (ret[0]!='v' || method_getNumberOfArguments(method)!=(expected==AxsHomeBackdropGlassTestOriginalArgNone?2:3)) return NO;
    if (expected==AxsHomeBackdropGlassTestOriginalArgNone) { *actual=expected; return YES; }
    method_getArgumentType(method,2,arg,sizeof(arg));
    if (expected==AxsHomeBackdropGlassTestOriginalArgObject) {
        if (arg[0]!='@') return NO;
        *actual=expected; return YES;
    }
    if (expected==AxsHomeBackdropGlassTestOriginalArgBoolean) {
        if (arg[0]!='B' && arg[0]!='c' && arg[0]!='C') return NO;
        *actual=expected; return YES;
    }
    if (expected==AxsHomeBackdropGlassTestOriginalArgFloat) {
        if (arg[0]=='f') { *actual=expected; return YES; }
        if (arg[0]=='d') { *actual=AxsHomeBackdropGlassTestOriginalArgDouble; return YES; }
        return NO;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestOriginalInstall(AxsHomeBackdropGlassTestOriginalHookSlot *slot) {
    if (slot->installed) return YES;
    Class cls=objc_getClass(slot->className);
    if (!cls || (!AxsHomeBackdropGlassTestOriginalIsUIViewClass(cls) &&
        ![NSStringFromClass(cls) isEqualToString:@"NCNotificationShortLookViewController"])) return NO;
    SEL selector=sel_registerName(slot->selectorName);
    Method method=class_getInstanceMethod(cls,selector);
    AxsHomeBackdropGlassTestOriginalArgKind kind;
    if (!method || !AxsHomeBackdropGlassTestOriginalSignature(method,slot->argKind,&kind)) return NO;
    IMP prior=AxsHomeBackdropGlassTestOriginalUnwrapIMP(method_getImplementation(method),selector);
    const char *types=method_getTypeEncoding(method);
    if (!prior || !types) return NO;
    slot->owner=cls; slot->selector=selector; slot->original=prior;
    IMP replacement=NULL;
    if (kind==AxsHomeBackdropGlassTestOriginalArgNone) {
        replacement=imp_implementationWithBlock(^(__unsafe_unretained id object) {
            ((void(*)(id,SEL))slot->original)(object,slot->selector);
            AxsHomeBackdropGlassTestOriginalAfter(object,slot);
        });
    } else if (kind==AxsHomeBackdropGlassTestOriginalArgObject) {
        replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,id value) {
            ((void(*)(id,SEL,id))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestOriginalAfter(object,slot);
        });
    } else if (kind==AxsHomeBackdropGlassTestOriginalArgBoolean) {
        replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,BOOL value) {
            ((void(*)(id,SEL,BOOL))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestOriginalAfter(object,slot);
        });
    } else if (kind==AxsHomeBackdropGlassTestOriginalArgFloat) {
        replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,float value) {
            ((void(*)(id,SEL,float))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestOriginalAfter(object,slot);
        });
    } else if (kind==AxsHomeBackdropGlassTestOriginalArgDouble) {
        replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,double value) {
            ((void(*)(id,SEL,double))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestOriginalAfter(object,slot);
        });
    }
    if (!replacement) return NO;
    slot->replacement=replacement;
    /* Materialize inherited methods on the requested runtime class only. */
    if (!class_addMethod(cls,selector,replacement,types)) {
        IMP actual=class_replaceMethod(cls,selector,replacement,types);
        if (actual && actual!=replacement) slot->original=AxsHomeBackdropGlassTestOriginalUnwrapIMP(actual,selector) ?: prior;
    }
    slot->installed=YES;
    return YES;
}

static BOOL AxsHomeBackdropGlassTestOriginalRouteEnabled(AxsHomeBackdropGlassTestOriginalRoute route,
                                                         AxsHomeBackdropGlassTestSettings settings) {
    if (!settings.enabled) return NO;
    switch (route) {
        case AxsHomeBackdropGlassTestOriginalRouteDock: return settings.dockEnabled;
        case AxsHomeBackdropGlassTestOriginalRouteNotification: return settings.bannerEnabled;
        case AxsHomeBackdropGlassTestOriginalRouteQuick: return settings.quickActionsEnabled;
        case AxsHomeBackdropGlassTestOriginalRouteSearch: return settings.searchPillEnabled;
        default: return NO;
    }
}
static void AxsHomeBackdropGlassTestOriginalReplaceRootHost(UIView *root,UIView *host,
    AxsHomeBackdropGlassTestOriginalRoute route,AxsHomeBackdropGlassTestSettings settings) {
    if (!AxsHomeBackdropGlassTestOriginalRootHosts)
        AxsHomeBackdropGlassTestOriginalRootHosts=[NSMapTable weakToWeakObjectsMapTable];
    UIView *previous=[AxsHomeBackdropGlassTestOriginalRootHosts objectForKey:root];
    if (!host && previous && route==AxsHomeBackdropGlassTestOriginalRouteQuick && root.window &&
        AxsHomeBackdropGlassTestOriginalRouteEnabled(route,settings)) {
        /* A real button layout can straddle a native container rebuild. Retain
         * the last live, exact Quick host only while it remains under the
         * current original _containerView; a later original layout will select
         * and replace it when the new effect host exists. */
        UIView *container=AxsHomeBackdropGlassTestOriginalQuickContainer(root);
        if (container && previous.window==root.window && [previous isDescendantOfView:container])
            return;
    }
    if (previous && previous!=host) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(previous);
    if (!host || !root.window || !AxsHomeBackdropGlassTestOriginalRouteEnabled(route,settings)) {
        if (host) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);
        if (previous) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(previous);
        [AxsHomeBackdropGlassTestOriginalRootHosts removeObjectForKey:root];
        return;
    }
    /* A native setter can replace the current effect synchronously. Rediscover
     * through the same original resolver, at most twice in this real event. */
    for (NSUInteger attempt=0;attempt<2;++attempt) {
        [AxsHomeBackdropGlassTestOriginalRootHosts setObject:host forKey:root];
        AxsHomeBackdropGlassTestReconcileDockMaterial(host);
        UIView *current=route==AxsHomeBackdropGlassTestOriginalRouteQuick ?
            AxsHomeBackdropGlassTestOriginalQuickHost(root) :
            AxsHomeBackdropGlassTestOriginalDockHostForRoot(root);
        if (current==host) return;
        AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);
        [AxsHomeBackdropGlassTestOriginalRootHosts removeObjectForKey:root];
        if (!current || !root.window) return;
        host=current;
    }
}
// Search can move its entire accessory without laying out its material.
// Inspect only that accessory, with the original route and depth checks.
static void AxsSearchRefreshMaterials(UIView *root, NSUInteger depth, NSUInteger *budget) {
    if (!depth || !*budget) return;
    for (UIView *child in root.subviews.copy) {
        if (!*budget) break;
        --*budget;
        if (child.superview!=root || !child.window) continue;
        if (object_getClass(child)==NSClassFromString(@"MTMaterialView") &&
            AxsHomeBackdropGlassTestOriginalRouteForHost(child)==AxsHomeBackdropGlassTestOriginalRouteSearch) {
            AxsHomeBackdropGlassTestReconcileDockMaterial(child);
            continue;
        }
        AxsSearchRefreshMaterials(child,depth-1,budget);
    }
}
static void AxsHomeBackdropGlassTestOriginalProcess(id object,
    AxsHomeBackdropGlassTestOriginalHookAction action) {
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    UIView *view=[object isKindOfClass:UIView.class] ? object : nil;
    switch (action) {
        case AxsHomeBackdropGlassTestOriginalActionSearchRoot: {
            if (!settings.enabled || !settings.searchPillEnabled || !view.window ||
                !AxsHomeBackdropGlassTestOriginalIsKind(view,@"SBFolderScrollAccessoryView")) return;
            NSUInteger budget=48;
            AxsSearchRefreshMaterials(view,8,&budget);
            break;
        }
        case AxsHomeBackdropGlassTestOriginalActionDockRoot:
        case AxsHomeBackdropGlassTestOriginalActionFloatingDockRoot:
            if (!view) return;
            AxsHomeBackdropGlassTestOriginalReplaceRootHost(view,
                AxsHomeBackdropGlassTestOriginalDockHostForRoot(view),
                AxsHomeBackdropGlassTestOriginalRouteDock,settings);
            break;
        case AxsHomeBackdropGlassTestOriginalActionQuickRoot:
            if (!view) return;
            /* 0x56e0 always re-reads _containerView/current effect after native layout. */
            AxsHomeBackdropGlassTestOriginalReplaceRootHost(view,
                AxsHomeBackdropGlassTestOriginalQuickHost(view),
                AxsHomeBackdropGlassTestOriginalRouteQuick,settings);
            break;
        case AxsHomeBackdropGlassTestOriginalActionMaterial: {
            if (!view) return;
            AxsHomeBackdropGlassTestOriginalRoute route=AxsHomeBackdropGlassTestOriginalRouteForHost(view);
            /* Original notification gates simply return on a transient missing
             * route/window. Do not tear down a known-good attachment here; the
             * next original layout/window event will reuse and reconcile it. */
            BOOL notificationRouteMiss=route==AxsHomeBackdropGlassTestOriginalRouteNone || !view.window;
            if (notificationRouteMiss && AxsHomeBackdropGlassTestCanRetainNotificationMaterial(view)) return;
            // A detached but still correctly parented search material can
            // travel with the accessory. A different parent must requalify.
            if (!view.window && route==AxsHomeBackdropGlassTestOriginalRouteSearch &&
                settings.enabled && settings.searchPillEnabled) {
                AxsHomeBackdropGlassTestReconcileDockMaterial(view);
                return;
            }
            if (!view.window || !AxsHomeBackdropGlassTestOriginalRouteEnabled(route,settings))
                AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(view);
            else AxsHomeBackdropGlassTestReconcileDockMaterial(view);
            if (route==AxsHomeBackdropGlassTestOriginalRouteNotification) {
                UIView *root=view.superview;
                for (NSUInteger n=0;root && n<8;++n,root=root.superview)
                    if (AxsHomeBackdropGlassTestOriginalIsKind(root,@"NCNotificationShortLookView")) {
                        AxsHomeBackdropGlassTestReconcileNotificationRoot(root); break;
                    }
            }
            break;
        }
        case AxsHomeBackdropGlassTestOriginalActionNotificationController:
            /* Original 0xbb78 prefers viewForPreview; never force-load a controller view. */
            view=AxsHomeBackdropGlassTestOriginalNotificationViewForController(object);
            if (!view) return;
            /* Fall through to the exact short-look scope, not a global scan. */
            if (!AxsHomeBackdropGlassTestOriginalIsKind(view,@"NCNotificationShortLookView")) return;
            /* FALLTHROUGH */
        case AxsHomeBackdropGlassTestOriginalActionNotificationRoot:
            if (!view || !AxsHomeBackdropGlassTestOriginalIsKind(view,@"NCNotificationShortLookView")) return;
            /* c098 is an auxiliary native dimming path, not a new glass host.
               Material layouts remain the original 71a4 glass entry. This bounded
               discovery catches a pre-existing material in this known short-look root. */
            AxsHomeBackdropGlassTestReconcileSubtree(view,256);
            AxsHomeBackdropGlassTestReconcileNotificationRoot(view);
            break;
    }
}
static BOOL AxsHomeBackdropGlassTestOriginalRecheckEvent(id object,
    AxsHomeBackdropGlassTestOriginalHookSlot *slot) {
    if (!object || !slot) return NO;
    SEL selector=slot->selector;
    UIView *view=[object isKindOfClass:UIView.class] ? object : nil;
    switch (slot->action) {
        case AxsHomeBackdropGlassTestOriginalActionSearchRoot:
            return view.window && AxsHomeBackdropGlassTestOriginalIsKind(view,@"SBFolderScrollAccessoryView");
        case AxsHomeBackdropGlassTestOriginalActionQuickRoot:
            return selector==@selector(layoutSubviews) &&
                AxsHomeBackdropGlassTestOriginalIsKind(view,@"CSQuickActionsButton");
        case AxsHomeBackdropGlassTestOriginalActionMaterial: {
            if (!view || (selector!=@selector(layoutSubviews) && selector!=@selector(didMoveToWindow))) return NO;
            AxsHomeBackdropGlassTestOriginalRoute route=AxsHomeBackdropGlassTestOriginalRouteForHost(view);
            return route==AxsHomeBackdropGlassTestOriginalRouteQuick ||
                route==AxsHomeBackdropGlassTestOriginalRouteSearch ||
                route==AxsHomeBackdropGlassTestOriginalRouteNotification;
        }
        case AxsHomeBackdropGlassTestOriginalActionNotificationRoot:
            return (selector==@selector(layoutSubviews) || selector==@selector(didMoveToWindow)) &&
                AxsHomeBackdropGlassTestOriginalIsKind(view,@"NCNotificationShortLookView");
        case AxsHomeBackdropGlassTestOriginalActionNotificationController:
            return (selector==@selector(viewDidAppear:) || selector==@selector(viewDidLayoutSubviews)) &&
                slot->owner && [object isKindOfClass:slot->owner];
        default:
            return NO; /* Deliberately leave both Dock routes out of this queue. */
    }
}
static void AxsHomeBackdropGlassTestOriginalDrainRechecks(void);
static void AxsHomeBackdropGlassTestOriginalQueueRecheck(id object,
    AxsHomeBackdropGlassTestOriginalHookSlot *slot) {
    if (!NSThread.isMainThread ||
        !AxsHomeBackdropGlassTestOriginalRecheckEvent(object,slot)) return;
    if (!AxsHomeBackdropGlassTestOriginalRechecks)
        AxsHomeBackdropGlassTestOriginalRechecks=[NSMutableArray array];
    for (AxsHomeBackdropGlassTestOriginalRecheck *pending in AxsHomeBackdropGlassTestOriginalRechecks)
        if (pending.object==object && pending.action==slot->action) return;
    if (AxsHomeBackdropGlassTestOriginalRechecks.count>=32) return;
    AxsHomeBackdropGlassTestOriginalRecheck *pending=[AxsHomeBackdropGlassTestOriginalRecheck new];
    pending.object=object; pending.action=slot->action;
    [AxsHomeBackdropGlassTestOriginalRechecks addObject:pending];
    if (AxsHomeBackdropGlassTestOriginalRecheckScheduled ||
        AxsHomeBackdropGlassTestOriginalDrainingRechecks) return;
    AxsHomeBackdropGlassTestOriginalRecheckScheduled=YES;
    dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestOriginalDrainRechecks(); });
}
static void AxsHomeBackdropGlassTestOriginalDrainRechecks(void) {
    NSCAssert(NSThread.isMainThread,@"Drain original lifecycle rechecks on main thread");
    AxsHomeBackdropGlassTestOriginalRecheckScheduled=NO;
    if (AxsHomeBackdropGlassTestOriginalDrainingRechecks) return;
    AxsHomeBackdropGlassTestOriginalDrainingRechecks=YES;
    @try {
        /* Keep processed records until this batch ends: identity dedup permits
         * a newly rebuilt OTHER host, but never re-enters the same object.
         * Count includes appended events and is capped at 32 by QueueRecheck. */
        NSUInteger processed=0;
        while (processed<AxsHomeBackdropGlassTestOriginalRechecks.count && processed<32) {
            AxsHomeBackdropGlassTestOriginalRecheck *pending=AxsHomeBackdropGlassTestOriginalRechecks[processed++];
            id object=pending.object;
            if (!object) continue;
            AxsHomeBackdropGlassTestOriginalInReconcile=YES;
            @try { AxsHomeBackdropGlassTestOriginalProcess(object,pending.action); }
            @catch (__unused NSException *exception) { /* Keep native state and journal ownership intact. */ }
            @finally { AxsHomeBackdropGlassTestOriginalInReconcile=NO; }
        }
    } @finally {
        /* Dedup and the limit belong to this drain, not SpringBoard's lifetime.
         * Keep records while draining to break nested cycles, then release them
         * so the next real lifecycle event can enqueue the same object again. */
        [AxsHomeBackdropGlassTestOriginalRechecks removeAllObjects];
        AxsHomeBackdropGlassTestOriginalDrainingRechecks=NO;
    }
}
static void AxsHomeBackdropGlassTestOriginalAfter(id object,
    AxsHomeBackdropGlassTestOriginalHookSlot *slot) {
    if (!object || !slot) return;
    if (!NSThread.isMainThread) {
        __weak id weakObject=object;
        dispatch_async(dispatch_get_main_queue(),^{
            id strongObject=weakObject;
            if (strongObject) AxsHomeBackdropGlassTestOriginalAfter(strongObject,slot);
        });
        return;
    }
    if (slot->owner && ![object isKindOfClass:slot->owner]) return;
    if (AxsHomeBackdropGlassTestOriginalInReconcile ||
        AxsHomeBackdropGlassTestNativeTransactionActive()) {
        /* Never run Process recursively. Queue only original layout/window/
         * ShortLook events; setter callbacks remain excluded. During a drain,
         * unique replacement hosts append to the bounded current batch. */
        AxsHomeBackdropGlassTestOriginalQueueRecheck(object,slot);
        return;
    }
    AxsHomeBackdropGlassTestOriginalInReconcile=YES;
    @try { AxsHomeBackdropGlassTestOriginalProcess(object,slot->action); }
    @catch (__unused NSException *exception) { /* Native method already ran; leave it intact. */ }
    @finally { AxsHomeBackdropGlassTestOriginalInReconcile=NO; }
    /* A single weak, coalesced next-main-queue pass catches replacements which
     * occur just after UIKit's original layout. The drain never schedules itself. */
    if (!AxsHomeBackdropGlassTestOriginalDrainingRechecks)
        AxsHomeBackdropGlassTestOriginalQueueRecheck(object,slot);
}

static void AxsHomeBackdropGlassTestOriginalScanKnownRoots(UIView *view,NSUInteger *budget) {
    if (!view || !*budget || [NSStringFromClass(object_getClass(view)) hasPrefix:@"AxsHomeBackdropGlassTest"]) return;
    --*budget;
    AxsHomeBackdropGlassTestOriginalHookAction action;
    BOOL matched=YES;
    if (AxsHomeBackdropGlassTestOriginalIsKind(view,@"SBDockView")) action=AxsHomeBackdropGlassTestOriginalActionDockRoot;
    else if (AxsHomeBackdropGlassTestOriginalIsKind(view,@"SBFloatingDockPlatterView")) action=AxsHomeBackdropGlassTestOriginalActionFloatingDockRoot;
    else if (AxsHomeBackdropGlassTestOriginalIsKind(view,@"CSQuickActionsButton")) action=AxsHomeBackdropGlassTestOriginalActionQuickRoot;
    else if (AxsHomeBackdropGlassTestOriginalIsKind(view,@"NCNotificationShortLookView")) action=AxsHomeBackdropGlassTestOriginalActionNotificationRoot;
    else if (AxsHomeBackdropGlassTestOriginalIsKind(view,@"MTMaterialView")) action=AxsHomeBackdropGlassTestOriginalActionMaterial;
    else matched=NO;
    if (matched) AxsHomeBackdropGlassTestOriginalProcess(view,action);
    for (UIView *child in view.subviews.copy) {
        if (!*budget) break;
        AxsHomeBackdropGlassTestOriginalScanKnownRoots(child,budget);
    }
}
static BOOL AxsHomeBackdropGlassTestOriginalScanWindows(void) {
    if (AxsHomeBackdropGlassTestOriginalInReconcile) return NO;
    BOOL hasWindow=NO;
    NSUInteger budget=3000;
    AxsHomeBackdropGlassTestOriginalInReconcile=YES;
    @try {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
                hasWindow=YES;
                AxsHomeBackdropGlassTestOriginalScanKnownRoots(window,&budget);
                if (!budget) break;
            }
            if (!budget) break;
        }
    } @catch (__unused NSException *exception) { }
    @finally { AxsHomeBackdropGlassTestOriginalInReconcile=NO; }
    return hasWindow;
}

static void AxsHomeBackdropGlassTestOriginalTryInstall(void) {
    NSCAssert(NSThread.isMainThread,@"Install original-route hooks on main thread");
    BOOL complete=YES;
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestOriginalHookCount;++i)
        if (!AxsHomeBackdropGlassTestOriginalHookSlots[i].installed) complete=NO;
    if (!complete && AxsHomeBackdropGlassTestOriginalInstallEvents<AxsHomeBackdropGlassTestOriginalMaximumInstallEvents) {
        ++AxsHomeBackdropGlassTestOriginalInstallEvents;
        for (NSUInteger i=0;i<AxsHomeBackdropGlassTestOriginalHookCount;++i)
            (void)AxsHomeBackdropGlassTestOriginalInstall(&AxsHomeBackdropGlassTestOriginalHookSlots[i]);
    }
    if (!AxsHomeBackdropGlassTestOriginalDidInitialScan)
        AxsHomeBackdropGlassTestOriginalDidInitialScan=AxsHomeBackdropGlassTestOriginalScanWindows();
    AxsHomeBackdropGlassTestInstallApertureHooks();
    AxsHomeBackdropGlassTestInstallAperturePackageLayerHooks();
    AxsHomeBackdropGlassTestInstallWidgetHooks();
    AxsHomeBackdropGlassTestInstallFolderHooks();
}
__attribute__((constructor)) static void AxsHomeBackdropGlassTestOriginalInitialize(void) {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    // Match Liquidify's eager GainMap class-method hook: UIKit asks layerClass
    // while the view constructs its backing layer, so main-queue deferral can
    // leave an already-created CAGainMapLayer untouched.
    @autoreleasepool {
        AxsHomeBackdropGlassTestInstallApertureGainMapHooksEarly();
    }
    dispatch_async(dispatch_get_main_queue(),^{
        AxsHomeBackdropGlassTestStartPreferenceObserver();
        AxsHomeBackdropGlassTestRh15VolumeInstall();
        AxsHomeBackdropGlassTestOriginalRootHosts=[NSMapTable weakToWeakObjectsMapTable];
        AxsHomeBackdropGlassTestOriginalObserverTokens=[NSMutableArray array];
        for (NSNotificationName name in @[UIApplicationDidFinishLaunchingNotification,
                                          UIApplicationDidBecomeActiveNotification,
                                          NSBundleDidLoadNotification]) {
            id token=[NSNotificationCenter.defaultCenter addObserverForName:name object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    AxsHomeBackdropGlassTestOriginalTryInstall();
                    AxsHomeBackdropGlassTestRh15VolumeRefresh();
                    if ([name isEqualToString:UIApplicationDidBecomeActiveNotification])
                        AxsHomeBackdropGlassTestRefreshAllHosts();
                }];
            if (token) [AxsHomeBackdropGlassTestOriginalObserverTokens addObject:token];
        }
        AxsHomeBackdropGlassTestOriginalTryInstall();
    });
}
