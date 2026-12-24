#import "AxsHomeBackdropGlassTestAperture.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import "AxsHomeBackdropGlassTestAperturePackageLayers.h"
#import "AxsHomeBackdropGlassTestApertureGlow.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

// Original-registration-only aperture adapter. It owns no media, timers,
// authorization, gain-map/package-layer blacking, or whole-island visibility changes.
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestApertureArgKind) {
    AxsHomeBackdropGlassTestApertureArgNone,
    AxsHomeBackdropGlassTestApertureArgBool,
    AxsHomeBackdropGlassTestApertureArgCGFloat
};
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestApertureEvent) {
    AxsHomeBackdropGlassTestApertureControllerEvent,
    AxsHomeBackdropGlassTestApertureContainerEvent,
    AxsHomeBackdropGlassTestApertureCurtainEvent
};
typedef void (*AxsHomeBackdropGlassTestApertureVoidIMP)(id, SEL);
typedef void (*AxsHomeBackdropGlassTestApertureBoolIMP)(id, SEL, BOOL);
typedef void (*AxsHomeBackdropGlassTestApertureCGFloatIMP)(id, SEL, CGFloat);

typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestApertureArgKind argumentKind;
    AxsHomeBackdropGlassTestApertureEvent event;
    IMP original;
    IMP replacement;
    Class owner;
    SEL selector;
    BOOL installed;
} AxsHomeBackdropGlassTestApertureHookSlot;

#define AXS_AP_HOOK(c,s,k,e) { c, s, k, e, NULL, NULL, Nil, NULL, NO }
static AxsHomeBackdropGlassTestApertureHookSlot AxsHomeBackdropGlassTestApertureHooks[] = {
    AXS_AP_HOOK("SBSystemApertureViewController", "viewDidLayoutSubviews",
        AxsHomeBackdropGlassTestApertureArgNone, AxsHomeBackdropGlassTestApertureControllerEvent),
    AXS_AP_HOOK("SBSystemApertureContainerView", "didMoveToWindow",
        AxsHomeBackdropGlassTestApertureArgNone, AxsHomeBackdropGlassTestApertureContainerEvent),
    AXS_AP_HOOK("SBSystemApertureContainerView", "layoutSubviews",
        AxsHomeBackdropGlassTestApertureArgNone, AxsHomeBackdropGlassTestApertureContainerEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "didMoveToWindow",
        AxsHomeBackdropGlassTestApertureArgNone, AxsHomeBackdropGlassTestApertureCurtainEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "layoutSubviews",
        AxsHomeBackdropGlassTestApertureArgNone, AxsHomeBackdropGlassTestApertureCurtainEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "setHidden:",
        AxsHomeBackdropGlassTestApertureArgBool, AxsHomeBackdropGlassTestApertureCurtainEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "setAlpha:",
        AxsHomeBackdropGlassTestApertureArgCGFloat, AxsHomeBackdropGlassTestApertureCurtainEvent)
};
#undef AXS_AP_HOOK
static const NSUInteger AxsHomeBackdropGlassTestApertureHookCount =
    sizeof(AxsHomeBackdropGlassTestApertureHooks) / sizeof(AxsHomeBackdropGlassTestApertureHooks[0]);
static const NSUInteger AxsHomeBackdropGlassTestApertureMaximumInstallEvents = 10;
static NSUInteger AxsHomeBackdropGlassTestApertureInstallEvents;
static char AxsHomeBackdropGlassTestApertureStateKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestApertureContainers;
static BOOL AxsHomeBackdropGlassTestApertureReconciling;
static BOOL AxsHomeBackdropGlassTestApertureDraining;
static BOOL AxsHomeBackdropGlassTestApertureDrainScheduled;
static NSMutableArray *AxsHomeBackdropGlassTestApertureFollowups;
static const NSUInteger AxsHomeBackdropGlassTestApertureFollowupCapacity = 32;
static const NSUInteger AxsHomeBackdropGlassTestApertureDrainLimit = 32;

typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestApertureWorkKind) {
    AxsHomeBackdropGlassTestApertureDispatchWork,
    AxsHomeBackdropGlassTestApertureApplyWork
};
@interface AxsHomeBackdropGlassTestApertureWork : NSObject
@property(nonatomic) AxsHomeBackdropGlassTestApertureWorkKind kind;
@property(nonatomic, weak) id object;
@property(nonatomic, weak) UIView *container;
@property(nonatomic, weak) UIView *root;
@property(nonatomic, weak) UIView *background;
@property(nonatomic, weak) UIView *subbackground;
@property(nonatomic) AxsHomeBackdropGlassTestApertureEvent event;
@end
@implementation AxsHomeBackdropGlassTestApertureWork
@end

static void AxsHomeBackdropGlassTestApertureApplySafe(
    UIView *container, UIView *root, UIView *background, UIView *subbackground);
static void AxsHomeBackdropGlassTestApertureDispatchNow(
    id object, AxsHomeBackdropGlassTestApertureEvent event);
static void AxsHomeBackdropGlassTestApertureScheduleDrain(void);

typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestApertureChangeKind) {
    AxsHomeBackdropGlassTestApertureChangeHidden,
    AxsHomeBackdropGlassTestApertureChangeNeutralization,
    AxsHomeBackdropGlassTestApertureChangeHostAppearance
};

@interface AxsHomeBackdropGlassTestApertureChange : NSObject
@property(nonatomic, weak) UIView *target;
@property(nonatomic, weak) CALayer *layer;
@property(nonatomic) AxsHomeBackdropGlassTestApertureChangeKind kind;
@property(nonatomic) BOOL originalViewHidden;
@property(nonatomic) BOOL originalLayerHidden;
@property(nonatomic) BOOL appliedViewHidden;
@property(nonatomic) BOOL appliedLayerHidden;
@property(nonatomic) BOOL originalOpaque;
@property(nonatomic) BOOL appliedOpaque;
@property(nonatomic, strong, nullable) UIColor *originalViewBackgroundColor;
@property(nonatomic, strong, nullable) UIColor *appliedViewBackgroundColor;
@property(nonatomic, strong, nullable) UIColor *originalLayerBackgroundColor;
@property(nonatomic, strong, nullable) NSArray *originalFilters;
@property(nonatomic, strong, nullable) NSArray *originalBackgroundFilters;
@property(nonatomic) BOOL viewOpaqueOwned;
@property(nonatomic) BOOL viewBackgroundOwned;
@property(nonatomic) BOOL layerBackgroundOwned;
@property(nonatomic) BOOL filtersOwned;
@property(nonatomic) BOOL backgroundFiltersOwned;
@property(nonatomic) BOOL originalHostClipsToBounds;
@property(nonatomic) BOOL appliedHostClipsToBounds;
@property(nonatomic) BOOL originalHostMasksToBounds;
@property(nonatomic) BOOL appliedHostMasksToBounds;
@property(nonatomic) CGFloat originalHostBorderWidth;
@property(nonatomic) CGFloat appliedHostBorderWidth;
@property(nonatomic, strong, nullable) UIColor *originalHostBorderColor;
@property(nonatomic, strong, nullable) UIColor *appliedHostBorderColor;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestApertureChange
@end

@interface AxsHomeBackdropGlassTestApertureState : NSObject
@property(nonatomic, weak) UIView *container;
@property(nonatomic, weak) UIView *rootParent;
@property(nonatomic, weak) UIView *backgroundParent;
@property(nonatomic, weak) UIView *subbackgroundParent;
@property(nonatomic, weak) UIView *host;
@property(nonatomic, weak) UIWindow *window;
@property(nonatomic, strong, nullable) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic, strong) NSMutableArray<AxsHomeBackdropGlassTestApertureChange *> *changes;
@property(nonatomic) BOOL pendingRestore;
@end
@implementation AxsHomeBackdropGlassTestApertureState
@end

static BOOL AxsHomeBackdropGlassTestApertureIsUIView(id _Nullable value) {
    @try { return [value isKindOfClass:UIView.class]; }
    @catch (__unused NSException *exception) { return NO; }
}
static const char *AxsHomeBackdropGlassTestApertureUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsHomeBackdropGlassTestApertureObjectGetterABI(id owner, SEL selector) {
    if (!owner || !selector) return NO;
    @try {
        NSMethodSignature *sig = [owner methodSignatureForSelector:selector];
        if (!sig || sig.numberOfArguments != 2 || sig.methodReturnLength != sizeof(id)) return NO;
        const char *ret = AxsHomeBackdropGlassTestApertureUnqualify(sig.methodReturnType);
        const char *selfType = AxsHomeBackdropGlassTestApertureUnqualify([sig getArgumentTypeAtIndex:0]);
        const char *cmdType = AxsHomeBackdropGlassTestApertureUnqualify([sig getArgumentTypeAtIndex:1]);
        return ret && ret[0] == '@' && selfType && selfType[0] == '@' && cmdType && cmdType[0] == ':';
    } @catch (__unused NSException *exception) { return NO; }
}
static UIView * _Nullable AxsHomeBackdropGlassTestApertureReadObjectGetter(id owner, SEL selector) {
    if (!AxsHomeBackdropGlassTestApertureObjectGetterABI(owner, selector)) return nil;
    @try {
        id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id value = send(owner, selector);
        return AxsHomeBackdropGlassTestApertureIsUIView(value) ? (UIView *)value : nil;
    } @catch (__unused NSException *exception) { return nil; }
}
static UIView * _Nullable AxsHomeBackdropGlassTestApertureReadIvar(id owner,
        const char *firstName, const char *secondName) {
    if (!owner) return nil;
    Class cls = object_getClass(owner);
    Ivar ivar = firstName ? class_getInstanceVariable(cls, firstName) : NULL;
    if (!ivar && secondName) ivar = class_getInstanceVariable(cls, secondName);
    if (!ivar) return nil;
    const char *encoding = AxsHomeBackdropGlassTestApertureUnqualify(ivar_getTypeEncoding(ivar));
    if (!encoding || encoding[0] != '@') return nil;
    @try {
        id value = object_getIvar(owner, ivar);
        return AxsHomeBackdropGlassTestApertureIsUIView(value) ? (UIView *)value : nil;
    } @catch (__unused NSException *exception) { return nil; }
}
static UIView * _Nullable AxsHomeBackdropGlassTestApertureReadRouteValue(
        id owner, const char *ivar, const char *ivarFallback, const char *selectorName) {
    UIView *value = AxsHomeBackdropGlassTestApertureReadIvar(owner, ivar, ivarFallback);
    if (value) return value;
    SEL selector = sel_registerName(selectorName);
    return [owner respondsToSelector:selector]
        ? AxsHomeBackdropGlassTestApertureReadObjectGetter(owner, selector) : nil;
}

// Exact original 0x2c658 traversal contract: descendant-only pre-order DFS.
static UIView * _Nullable AxsHomeBackdropGlassTestApertureFindDescendant(
        UIView *root, Class target, NSUInteger depth) {
    if (!root || !target || depth == 0) return nil;
    NSArray<UIView *> *children = nil;
    @try { children = [root.subviews copy]; }
    @catch (__unused NSException *exception) { return nil; }
    for (UIView *child in children) {
        if ([child isKindOfClass:target]) return child;
        UIView *found = AxsHomeBackdropGlassTestApertureFindDescendant(child, target, depth - 1);
        if (found) return found;
    }
    return nil;
}
static UIView * _Nullable AxsHomeBackdropGlassTestApertureFindContainer(UIView *root) {
    Class target = objc_getClass("SBSystemApertureContainerView");
    if (!root || !target) return nil;
    if ([root isKindOfClass:target]) return root;
    return AxsHomeBackdropGlassTestApertureFindDescendant(root, target, 6);
}
static UIView * _Nullable AxsHomeBackdropGlassTestApertureFindMaterial(UIView *root) {
    Class target = NSClassFromString(@"MTMaterialView");
    return root && target ? AxsHomeBackdropGlassTestApertureFindDescendant(root, target, 6) : nil;
}
static UIView * _Nullable AxsHomeBackdropGlassTestApertureFindClippingHost(UIView *container,
        UIView *oldGlass) {
    SEL getter = sel_registerName("contentClippingView");
    UIView *candidate = [container respondsToSelector:getter]
        ? AxsHomeBackdropGlassTestApertureReadObjectGetter(container, getter) : nil;
    if (!candidate) candidate = AxsHomeBackdropGlassTestApertureReadIvar(
        container, "_contentClippingView", "contentClippingView");
    if (candidate && candidate != oldGlass &&
        (candidate == container || [candidate isDescendantOfView:container])) return candidate;

    Class scalingClass = NSClassFromString(@"_SBSystemApertureContainerViewScalingContentView");
    UIView *firstEligible = nil;
    NSArray<UIView *> *children = nil;
    @try { children = [container.subviews copy]; }
    @catch (__unused NSException *exception) { children = @[]; }
    for (UIView *child in children) {
        if (child == oldGlass) continue;
        CALayer *layer = child.layer;
        if (!layer.masksToBounds || !isfinite(layer.cornerRadius) || layer.cornerRadius <= 0.5) continue;
        if (!firstEligible) firstEligible = child;
        if (scalingClass && AxsHomeBackdropGlassTestApertureFindDescendant(child, scalingClass, 3))
            return child;
    }
    if (firstEligible) return firstEligible;
    return container; // Original orchestration falls back to the container itself.
}

static AxsHomeBackdropGlassTestApertureState * _Nullable
AxsHomeBackdropGlassTestApertureGetState(UIView *container, BOOL create) {
    if (!container) return nil;
    AxsHomeBackdropGlassTestApertureState *state = objc_getAssociatedObject(
        container, &AxsHomeBackdropGlassTestApertureStateKey);
    if (!state && create) {
        state = [AxsHomeBackdropGlassTestApertureState new];
        state.container = container;
        state.changes = [NSMutableArray array];
        objc_setAssociatedObject(container, &AxsHomeBackdropGlassTestApertureStateKey,
                                 state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (state) {
        if (!AxsHomeBackdropGlassTestApertureContainers)
            AxsHomeBackdropGlassTestApertureContainers = [NSHashTable weakObjectsHashTable];
        [AxsHomeBackdropGlassTestApertureContainers addObject:container];
    }
    return state;
}
static BOOL AxsHomeBackdropGlassTestApertureLiveInContainer(
        AxsHomeBackdropGlassTestApertureState *state, UIView *target) {
    UIView *container = state.container;
    return target && container && (target == container || [target isDescendantOfView:container]);
}
static AxsHomeBackdropGlassTestApertureChange * _Nullable
AxsHomeBackdropGlassTestApertureChangeFor(AxsHomeBackdropGlassTestApertureState *state,
                                           UIView *target) {
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes)
        if (change.target == target && change.kind == AxsHomeBackdropGlassTestApertureChangeHidden &&
            change.installed) return change;
    return nil;
}
static BOOL AxsHomeBackdropGlassTestApertureObjectValuesEqual(id a, id b) {
    return a == b || (a && b && [a isEqual:b]);
}
static BOOL AxsHomeBackdropGlassTestApertureCGColorsEqual(CGColorRef a, CGColorRef b) {
    return a == b || (!a && !b) || (a && b && CGColorEqualToColor(a, b));
}
static AxsHomeBackdropGlassTestApertureChange * _Nullable
AxsHomeBackdropGlassTestApertureChangeForKind(AxsHomeBackdropGlassTestApertureState *state,
        UIView *target, AxsHomeBackdropGlassTestApertureChangeKind kind) {
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes)
        if (change.target == target && change.kind == kind && change.installed) return change;
    return nil;
}
static BOOL AxsHomeBackdropGlassTestApertureRestoreOne(
        AxsHomeBackdropGlassTestApertureState *state,
        AxsHomeBackdropGlassTestApertureChange *change) {
    if (!change.installed) return YES;
    // Only the live state's own entries may be restored; the target itself may
    // already be detached from the aperture and still needs exact restoration.
    if (!state || ![state.changes containsObject:change]) {
        change.installed = NO;
        return YES;
    }
    UIView *target = change.target;
    CALayer *layer = change.layer;
    if (!target || !layer || target.layer != layer) {
        // Both kinds restore the exact weakly journaled UIView, including an
        // evidenced sibling background parent or a view detached by replacement.
        // Per-property comparisons below still guard ownership.
        change.installed = NO;
        return YES;
    }
    @try {
        if (change.kind == AxsHomeBackdropGlassTestApertureChangeHostAppearance) {
            BOOL complete = YES;
            const BOOL liveClips = target.clipsToBounds;
            const BOOL liveMasks = layer.masksToBounds;
            const BOOL clipsOwned = liveClips == change.appliedHostClipsToBounds;
            const BOOL masksOwned = liveMasks == change.appliedHostMasksToBounds;
            const CGFloat liveBorderWidth = layer.borderWidth;
            CGColorRef liveBorderColor = layer.borderColor;
            const BOOL borderWidthOwned = liveBorderWidth == change.appliedHostBorderWidth;
            const BOOL borderColorOwned = AxsHomeBackdropGlassTestApertureCGColorsEqual(
                liveBorderColor, change.appliedHostBorderColor.CGColor);

            // UIView.clipsToBounds and layer.masksToBounds are coupled on UIKit.
            // Snapshot both live values; if restoring one setter mutates an
            // externally changed alias, put that external value back.
            if (clipsOwned) {
                target.clipsToBounds = change.originalHostClipsToBounds;
                if (target.clipsToBounds != change.originalHostClipsToBounds) complete = NO;
            }
            if (target.layer == layer) {
                if (masksOwned) {
                    layer.masksToBounds = change.originalHostMasksToBounds;
                    if (layer.masksToBounds != change.originalHostMasksToBounds) complete = NO;
                } else if (clipsOwned && layer.masksToBounds != liveMasks) {
                    layer.masksToBounds = liveMasks;
                    if (layer.masksToBounds != liveMasks) complete = NO;
                }
                if (!clipsOwned && masksOwned && target.clipsToBounds != liveClips) {
                    target.clipsToBounds = liveClips;
                    if (target.clipsToBounds != liveClips) complete = NO;
                }
            }
            if (borderWidthOwned) {
                layer.borderWidth = change.originalHostBorderWidth;
                if (layer.borderWidth != change.originalHostBorderWidth) complete = NO;
            }
            if (borderColorOwned) {
                CGColorRef original = change.originalHostBorderColor
                    ? change.originalHostBorderColor.CGColor : NULL;
                layer.borderColor = original;
                if (!AxsHomeBackdropGlassTestApertureCGColorsEqual(layer.borderColor, original))
                    complete = NO;
            }
            if (complete) change.installed = NO;
            return complete;
        }
        if (change.kind == AxsHomeBackdropGlassTestApertureChangeNeutralization) {
            BOOL complete = YES;
            UIColor *viewColorBefore = target.backgroundColor;
            BOOL viewColorOwned = AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                viewColorBefore, change.appliedViewBackgroundColor);
            BOOL layerColorOwned = layer.backgroundColor == NULL;
            UIColor *layerColorBefore = layer.backgroundColor
                ? [UIColor colorWithCGColor:layer.backgroundColor] : nil;

            if (target.opaque == change.appliedOpaque) {
                target.opaque = change.originalOpaque;
                if (target.opaque != change.originalOpaque) complete = NO;
            }
            if (viewColorOwned) {
                target.backgroundColor = change.originalViewBackgroundColor;
                if (!AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                        target.backgroundColor, change.originalViewBackgroundColor)) complete = NO;
            }
            // UIView.backgroundColor can mutate layer.backgroundColor as a side effect.
            if (target.layer == layer && (layerColorOwned || viewColorOwned)) {
                BOOL viewSetterChangedLayer = viewColorOwned &&
                    !AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                        layer.backgroundColor ? [UIColor colorWithCGColor:layer.backgroundColor] : nil,
                        layerColorBefore);
                if (layerColorOwned || viewSetterChangedLayer) {
                    // If the layer color was externally non-null before the
                    // UIView setter, restore that live value rather than the
                    // older journal baseline. Otherwise restore our baseline.
                    CGColorRef original = layerColorOwned
                        ? (change.originalLayerBackgroundColor
                            ? (__bridge CGColorRef)change.originalLayerBackgroundColor : NULL)
                        : (layerColorBefore ? layerColorBefore.CGColor : NULL);
                    layer.backgroundColor = original;
                    if ((original == NULL) != (layer.backgroundColor == NULL) ||
                        (original && layer.backgroundColor &&
                         !CGColorEqualToColor(original, layer.backgroundColor))) complete = NO;
                }
            }
            if (change.filtersOwned) @try {
                id current = [layer valueForKey:@"filters"];
                if (current == nil && change.originalFilters) {
                    [layer setValue:change.originalFilters forKey:@"filters"];
                    if (!AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                            [layer valueForKey:@"filters"], change.originalFilters)) complete = NO;
                }
            } @catch (__unused NSException *exception) { complete = NO; }
            if (change.backgroundFiltersOwned) @try {
                id current = [layer valueForKey:@"backgroundFilters"];
                if (current == nil && change.originalBackgroundFilters) {
                    [layer setValue:change.originalBackgroundFilters forKey:@"backgroundFilters"];
                    if (!AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                            [layer valueForKey:@"backgroundFilters"], change.originalBackgroundFilters))
                        complete = NO;
                }
            } @catch (__unused NSException *exception) { complete = NO; }
            if (complete) change.installed = NO;
            return complete;
        }
        BOOL ownsView = target.hidden == change.appliedViewHidden;
        BOOL ownsLayer = layer.hidden == change.appliedLayerHidden;
        BOOL externalLayerValue = layer.hidden;
        if (ownsView) target.hidden = change.originalViewHidden;
        if (target.layer != layer) { change.installed = NO; return YES; }
        if (ownsLayer) layer.hidden = change.originalLayerHidden;
        else if (ownsView && layer.hidden != externalLayerValue)
            layer.hidden = externalLayerValue; // UIView.hidden also mutates its backing layer.
        BOOL viewRestored = !ownsView || target.hidden == change.originalViewHidden;
        BOOL layerRestored = ownsLayer ? layer.hidden == change.originalLayerHidden :
            layer.hidden == externalLayerValue;
        if (viewRestored && layerRestored) { change.installed = NO; return YES; }
    } @catch (__unused NSException *exception) { }
    return NO; // Keep both baselines so a later parent event can retry.
}
static BOOL AxsHomeBackdropGlassTestApertureRestoreChanges(
        AxsHomeBackdropGlassTestApertureState *state) {
    BOOL complete = YES;
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes.reverseObjectEnumerator)
        if (!AxsHomeBackdropGlassTestApertureRestoreOne(state, change)) complete = NO;
    NSMutableArray *pending = [NSMutableArray array];
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes)
        if (change.installed) [pending addObject:change];
    state.changes = pending;
    return complete && pending.count == 0;
}
static BOOL AxsHomeBackdropGlassTestApertureNeutralize(
        AxsHomeBackdropGlassTestApertureState *state, UIView *target) {
    if (!target || !AxsHomeBackdropGlassTestApertureLiveInContainer(state, target)) return NO;
    @try {
        CALayer *layer = target.layer;
        if (!layer) return NO;
        AxsHomeBackdropGlassTestApertureChange *change =
            AxsHomeBackdropGlassTestApertureChangeForKind(
                state, target, AxsHomeBackdropGlassTestApertureChangeNeutralization);
        BOOL opaque = target.opaque;
        UIColor *viewColor = target.backgroundColor;
        CGColorRef layerColor = layer.backgroundColor;
        // Snapshot baselines before mutation; a failed read aborts this target
        // before writes, rather than silently claiming a complete neutralization.
        id filters = [[layer valueForKey:@"filters"] copy];
        id backgroundFilters = [[layer valueForKey:@"backgroundFilters"] copy];
        if (!change) {
            if (state.changes.count >= 8) return NO;
            change = [AxsHomeBackdropGlassTestApertureChange new];
            change.kind = AxsHomeBackdropGlassTestApertureChangeNeutralization;
            change.target = target;
            change.layer = layer;
            change.originalOpaque = opaque;
            change.originalViewBackgroundColor = viewColor;
            if (layerColor) change.originalLayerBackgroundColor =
                CFBridgingRelease(CGColorCreateCopy(layerColor));
            change.originalFilters = filters;
            change.originalBackgroundFilters = backgroundFilters;
            change.filtersOwned = YES;
            change.backgroundFiltersOwned = YES;
            [state.changes addObject:change];
        } else {
            if (change.layer != layer) return NO; // Real identity change still fails closed.
            // UIKit may write the stock background again during a morph. The
            // original clears it on each event; this is not a renderer failure.
            // Rebase only a rewritten property; keep the earlier baseline for
            // values still equal to the last neutral write.
            if (opaque != change.appliedOpaque) change.originalOpaque = opaque;
            BOOL viewRewritten = !AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                viewColor, change.appliedViewBackgroundColor);
            if (viewRewritten) change.originalViewBackgroundColor = viewColor;
            if (viewRewritten || layerColor != NULL)
                change.originalLayerBackgroundColor = layerColor
                    ? CFBridgingRelease(CGColorCreateCopy(layerColor)) : nil;
            if (!change.filtersOwned || filters != nil) change.originalFilters = filters;
            if (!change.backgroundFiltersOwned || backgroundFilters != nil)
                change.originalBackgroundFilters = backgroundFilters;
        }
        change.appliedOpaque = NO;
        change.appliedViewBackgroundColor = UIColor.clearColor;
        change.installed = YES;
        if (target.opaque) target.opaque = NO;
        if (!AxsHomeBackdropGlassTestApertureObjectValuesEqual(
                target.backgroundColor, UIColor.clearColor)) target.backgroundColor = UIColor.clearColor;
        if (target.layer != layer) return NO;
        if (layer.backgroundColor != NULL) layer.backgroundColor = NULL;
        // As in original 2e248, filter writes are best-effort and isolated per key;
        // opaque and color neutralization remain independently effective.
        @try { [layer setValue:nil forKey:@"filters"]; }
        @catch (__unused NSException *exception) { }
        @try { [layer setValue:nil forKey:@"backgroundFilters"]; }
        @catch (__unused NSException *exception) { }
        UIColor *appliedViewColor = target.backgroundColor;
        return !target.opaque && (!appliedViewColor ||
            AxsHomeBackdropGlassTestApertureObjectValuesEqual(appliedViewColor, UIColor.clearColor)) &&
            target.layer == layer && layer.backgroundColor == NULL;
    } @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestApertureApplyHostAppearance(
        AxsHomeBackdropGlassTestApertureState *state, UIView *host,
        BOOL inactive, BOOL dark, BOOL applyBorder) {
    if (!host || !AxsHomeBackdropGlassTestApertureLiveInContainer(state, host)) return NO;
    @try {
        CALayer *layer = host.layer;
        if (!layer) return NO;
        AxsHomeBackdropGlassTestApertureChange *change =
            AxsHomeBackdropGlassTestApertureChangeForKind(
                state, host, AxsHomeBackdropGlassTestApertureChangeHostAppearance);
        const BOOL clips = host.clipsToBounds;
        const BOOL masks = layer.masksToBounds;
        const CGFloat borderWidth = layer.borderWidth;
        CGColorRef borderColor = layer.borderColor;
        if (!change) {
            if (state.changes.count >= 8) return NO;
            change = [AxsHomeBackdropGlassTestApertureChange new];
            change.kind = AxsHomeBackdropGlassTestApertureChangeHostAppearance;
            change.target = host;
            change.layer = layer;
            change.originalHostClipsToBounds = clips;
            change.originalHostMasksToBounds = masks;
            change.originalHostBorderWidth = borderWidth;
            change.originalHostBorderColor = borderColor
                ? [UIColor colorWithCGColor:borderColor] : nil;
            // Border is still unmodified during the pre-render clip stage.
            change.appliedHostBorderWidth = borderWidth;
            change.appliedHostBorderColor = change.originalHostBorderColor;
            [state.changes addObject:change];
        } else {
            if (change.layer != layer) return NO;
            if (clips != change.appliedHostClipsToBounds ||
                masks != change.appliedHostMasksToBounds) {
                // A rewrite of either alias rebases the coupled pair together.
                change.originalHostClipsToBounds = clips;
                change.originalHostMasksToBounds = masks;
            }
            if (borderWidth != change.appliedHostBorderWidth)
                change.originalHostBorderWidth = borderWidth;
            if (!AxsHomeBackdropGlassTestApertureCGColorsEqual(
                    borderColor, change.appliedHostBorderColor.CGColor))
                change.originalHostBorderColor = borderColor
                    ? [UIColor colorWithCGColor:borderColor] : nil;
        }
        // Set intended values before setters so a partial write/exception can
        // still be recognized and restored by the journal.
        change.appliedHostClipsToBounds = YES;
        change.appliedHostMasksToBounds = YES;
        UIColor *border = nil;
        if (applyBorder) {
            border = [UIColor colorWithWhite:1.0 alpha:
                inactive ? 0.0 : (dark ? 0.24 : 0.34)];
            change.appliedHostBorderWidth = inactive ? 0.0 : 0.8;
            change.appliedHostBorderColor = border;
        }
        change.installed = YES;
        host.clipsToBounds = YES;
        if (host.layer != layer) return NO;
        layer.masksToBounds = YES;
        if (applyBorder) {
            layer.borderWidth = change.appliedHostBorderWidth;
            layer.borderColor = border.CGColor;
        }
        return host.layer == layer && host.clipsToBounds && layer.masksToBounds &&
            (!applyBorder || (layer.borderWidth == (inactive ? 0.0 : 0.8) &&
             AxsHomeBackdropGlassTestApertureCGColorsEqual(
                 layer.borderColor, change.appliedHostBorderColor.CGColor)));
    } @catch (__unused NSException *exception) { return NO; }
}
// Exact role predicates at 0x2a774..0x2a8e0: controller background parents
// are hidden unless identical to root; the selected MTMaterialView is hidden
// unless it is the aperture container. Protect the host/foreground and ancestors.
static BOOL AxsHomeBackdropGlassTestApertureBackgroundTargetAllowed(
        AxsHomeBackdropGlassTestApertureState *state, UIView *host, UIView *target) {
    if (!state || !target) return NO;
    UIView *container = state.container;
    if (!container || !host || target == host ||
        target == container || target == state.glass ||
        [container isDescendantOfView:target] || [host isDescendantOfView:target] ||
        (state.glass && [state.glass isDescendantOfView:target])) return NO;
    if (target == state.backgroundParent || target == state.subbackgroundParent)
        return target != state.rootParent;
    Class materialClass = NSClassFromString(@"MTMaterialView");
    return materialClass && [target isKindOfClass:materialClass];
}
static BOOL AxsHomeBackdropGlassTestApertureSetHidden(
        AxsHomeBackdropGlassTestApertureState *state, UIView *target) {
    if (!AxsHomeBackdropGlassTestApertureBackgroundTargetAllowed(state, state.host, target)) return NO;
    CALayer *layer = target.layer;
    if (!layer) return NO;
    AxsHomeBackdropGlassTestApertureChange *change =
        AxsHomeBackdropGlassTestApertureChangeFor(state, target);
    @try {
        BOOL viewValue = target.hidden;
        BOOL layerValue = layer.hidden;
        if (!change) {
            if (viewValue && layerValue) return YES;
            if (state.changes.count >= 8) return NO;
            change = [AxsHomeBackdropGlassTestApertureChange new];
            change.target = target;
            change.layer = layer;
            change.originalViewHidden = viewValue;
            change.originalLayerHidden = layerValue;
            [state.changes addObject:change];
        } else if (change.layer != layer || viewValue != change.appliedViewHidden ||
                   layerValue != change.appliedLayerHidden) {
            // UIKit changed one half of the pair; rebase both current values.
            change.layer = layer;
            change.originalViewHidden = viewValue;
            change.originalLayerHidden = layerValue;
        }
        change.appliedViewHidden = YES;
        change.appliedLayerHidden = YES;
        change.installed = YES;
        if (!target.hidden) target.hidden = YES;
        if (target.layer != layer) return NO;
        if (!layer.hidden) layer.hidden = YES;
        return target.hidden && layer.hidden;
    } @catch (__unused NSException *exception) { return NO; }
}
static void AxsHomeBackdropGlassTestApertureDetachGlass(
        AxsHomeBackdropGlassTestApertureState *state) {
    UIView *container = state.container;
    if (container) AxsHomeBackdropGlassTestApertureGlowRemove(container);
    [state.glass removeFromSuperview];
}
static void AxsHomeBackdropGlassTestApertureDropState(
        AxsHomeBackdropGlassTestApertureState *state) {
    UIView *container = state.container;
    AxsHomeBackdropGlassTestApertureDetachGlass(state);
    if (container) {
        objc_setAssociatedObject(container, &AxsHomeBackdropGlassTestApertureStateKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestApertureContainers removeObject:container];
    }
}
static void AxsHomeBackdropGlassTestApertureRestoreState(
        AxsHomeBackdropGlassTestApertureState *state) {
    if (!state) return;
    AxsHomeBackdropGlassTestApertureDetachGlass(state);
    state.pendingRestore = !AxsHomeBackdropGlassTestApertureRestoreChanges(state);
    if (!state.pendingRestore) AxsHomeBackdropGlassTestApertureDropState(state);
}
static NSArray<UIView *> *AxsHomeBackdropGlassTestAperturePureBackgrounds(
        AxsHomeBackdropGlassTestApertureState *state, UIView *host) {
    // Original controller callback hides its two dedicated background parents
    // as well as the first material found in subbackground/background/root order.
    NSMutableArray<UIView *> *targets = [NSMutableArray array];
    for (UIView *parent in @[state.backgroundParent ?: (id)NSNull.null,
                             state.subbackgroundParent ?: (id)NSNull.null]) {
        if (parent == (id)NSNull.null) continue;
        if (AxsHomeBackdropGlassTestApertureBackgroundTargetAllowed(state, host, parent) &&
            ![targets containsObject:parent]) [targets addObject:parent];
    }
    UIView *material = AxsHomeBackdropGlassTestApertureFindMaterial(state.subbackgroundParent);
    if (!material) material = AxsHomeBackdropGlassTestApertureFindMaterial(state.backgroundParent);
    if (!material) material = AxsHomeBackdropGlassTestApertureFindMaterial(state.rootParent);
    if (AxsHomeBackdropGlassTestApertureBackgroundTargetAllowed(state, host, material) &&
        ![targets containsObject:material]) [targets addObject:material];
    return targets;
}
static void AxsHomeBackdropGlassTestApertureRestoreStaleBackgrounds(
        AxsHomeBackdropGlassTestApertureState *state, NSArray<UIView *> *keep) {
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes.copy) {
        UIView *target = change.target;
        if (target && [keep containsObject:target]) continue;
        (void)AxsHomeBackdropGlassTestApertureRestoreOne(state, change);
    }
    NSMutableArray *pending = [NSMutableArray array];
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes)
        if (change.installed) [pending addObject:change];
    state.changes = pending;
}
static BOOL AxsHomeBackdropGlassTestApertureHasPendingOutside(
        AxsHomeBackdropGlassTestApertureState *state, NSArray<UIView *> *keep) {
    for (AxsHomeBackdropGlassTestApertureChange *change in state.changes) {
        UIView *target = change.target;
        if (change.installed && (!target || ![keep containsObject:target])) return YES;
    }
    return NO;
}
static void AxsHomeBackdropGlassTestApertureApplyInner(
        UIView *container, UIView *root, UIView *background, UIView *subbackground) {
    AxsHomeBackdropGlassTestApertureState *state =
        AxsHomeBackdropGlassTestApertureGetState(container, YES);
    if (root) state.rootParent = root;
    if (background) state.backgroundParent = background;
    if (subbackground) state.subbackgroundParent = subbackground;

    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    if (!settings.enabled || !settings.dynamicIslandEnabled || !container.window) {
        AxsHomeBackdropGlassTestApertureRestoreState(state);
        return;
    }
    if (state.pendingRestore) {
        // Never rebuild over a partially restored transaction. Retry the exact
        // journaled writes first, keeping the glass detached until they settle.
        AxsHomeBackdropGlassTestApertureDetachGlass(state);
        if (!AxsHomeBackdropGlassTestApertureRestoreChanges(state)) return;
        state.pendingRestore = NO;
    }
    UIView *host = AxsHomeBackdropGlassTestApertureFindClippingHost(container, state.glass);
    CGRect bounds = host.bounds;
    CGFloat width = CGRectGetWidth(bounds), height = CGRectGetHeight(bounds);
    if (!host.window || !isfinite(width) || !isfinite(height) || width <= 1.0 || height <= 1.0 ||
        width > 4096.0 || height > 4096.0) {
        AxsHomeBackdropGlassTestApertureRestoreState(state);
        return;
    }

    NSArray<UIView *> *backgrounds = AxsHomeBackdropGlassTestAperturePureBackgrounds(state, host);
    NSMutableArray<UIView *> *ownedTargets = [NSMutableArray arrayWithObjects:container, host, nil];
    for (UIView *backgroundView in backgrounds)
        if (![ownedTargets containsObject:backgroundView]) [ownedTargets addObject:backgroundView];
    if (state.host != host) {
        AxsHomeBackdropGlassTestApertureDetachGlass(state);
        AxsHomeBackdropGlassTestApertureRestoreStaleBackgrounds(state, @[]);
        state.host = host;
    }
    AxsHomeBackdropGlassTestApertureRestoreStaleBackgrounds(state, ownedTargets);
    if (AxsHomeBackdropGlassTestApertureHasPendingOutside(state, ownedTargets)) {
        state.pendingRestore = YES;
        AxsHomeBackdropGlassTestApertureDetachGlass(state);
        return;
    }

    if (!state.glass) {
        state.glass = [AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:
            CGRectMake(0.0, 0.0, width, height)];
        if (!state.glass) {
            AxsHomeBackdropGlassTestApertureRestoreState(state);
            return;
        }
        // Select the recovered Aperture visibility ownership before any
        // override setter can synchronously invoke native rendering.
        state.glass.AxsHomeBackdropGlassTestNative_apertureOriginalSemantics = YES;
        state.glass.userInteractionEnabled = NO;
        state.glass.opaque = NO;
    }
    AxsHomeBackdropGlassTestNativeView *glass = state.glass;
    CGFloat heightScale = [NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:
        (NSOperatingSystemVersion){17, 0, 0}] ? 4.0 : 12.0;
    glass.blurRadiusOverride = @(heightScale * settings.blur);
    glass.refractionStrengthOverride = @(40.0 * settings.dispersion);
    glass.refractionHeightOverride = @(1.0 + 22.0 * settings.refractionThickness);

    @try {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        glass.frame = CGRectMake(0.0, 0.0, width, height);
        glass.bounds = CGRectMake(0.0, 0.0, width, height);
        glass.contentScaleFactor = MAX(1.0, host.window.screen.scale);
        glass.layer.contentsScale = MAX(1.0, host.window.screen.scale);
        glass.layer.cornerRadius = MIN(MAX(0.0, host.layer.cornerRadius), MIN(width, height) * 0.5);
        glass.layer.cornerCurve = host.layer.cornerCurve ?: kCACornerCurveCircular;
        glass.layer.maskedCorners = host.layer.maskedCorners;
        // Original glass root is unclipped; only its content and the host clip.
        // A model-radius root clip would cut the copied presentation animation.
        glass.clipsToBounds = NO;
        BOOL success = YES;
        // Preserve the recovered inactive semantics for the rendered surface.
        BOOL inactive = container.hidden || container.alpha <= 0.01;
        if (!inactive) inactive = host.hidden || host.alpha <= 0.01;
        glass.hidden = inactive;
        glass.layer.mask = nil;
        if (success) {
            // Original 0x2bc10/0x2bc18 -> 0x2e248: these two views only, no recursion.
            success = AxsHomeBackdropGlassTestApertureNeutralize(state, container);
            if (success && host != container)
                success = AxsHomeBackdropGlassTestApertureNeutralize(state, host);
        }
        if (success) {
            // Preserve the original order: neutralize first, then add the
            // black soft-alpha Glow beneath the glass, without owning media.
            UIView *glow = AxsHomeBackdropGlassTestApertureGlowUpdate(
                container, host, inactive, settings.dynamicIslandGlowEnabled,
                1.0);
            // Original 0x2b684 uses insertSubview:atIndex:, not a layer-only mount.
            // Keep a directly mounted Glow at index 0 and place glass immediately above it.
            NSUInteger glassIndex = (glow && glow.superview == host) ? 1U : 0U;
            NSUInteger currentIndex = [host.subviews indexOfObjectIdenticalTo:glass];
            if (glass.superview != host || currentIndex != glassIndex)
                [host insertSubview:glass atIndex:glassIndex];
            success = glass.superview == host && glass.layer.superlayer == host.layer;
            if (success) {
                // Original 0x2c00c..0x2c01c clips the selected host before updating glass.
                success = AxsHomeBackdropGlassTestApertureApplyHostAppearance(
                    state, host, inactive, NO, NO);
            }
            if (success)
                success = [glass axs_homeBackdropUpdateApertureForHost:host style:1];
            success = success && glass.superview == host && glass.layer.superlayer == host.layer;
        }
        if (success) {
            for (UIView *material in backgrounds)
                if (!AxsHomeBackdropGlassTestApertureSetHidden(state, material)) success = NO;
            if (success) {
                BOOL dark = host.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
                success = AxsHomeBackdropGlassTestApertureApplyHostAppearance(
                    state, host, inactive, dark, YES);
            }
        }
        [CATransaction commit];
        if (!success) AxsHomeBackdropGlassTestApertureRestoreState(state);
        else {
            state.window = container.window;
            state.pendingRestore = NO;
        }
    } @catch (__unused NSException *exception) {
        @try { [CATransaction commit]; } @catch (__unused NSException *ignored) { }
        AxsHomeBackdropGlassTestApertureRestoreState(state);
    }
}
static void AxsHomeBackdropGlassTestApertureEnqueue(
        AxsHomeBackdropGlassTestApertureWork *work) {
    if (!work || !NSThread.isMainThread) return;
    if (!AxsHomeBackdropGlassTestApertureFollowups)
        AxsHomeBackdropGlassTestApertureFollowups = [NSMutableArray array];
    for (AxsHomeBackdropGlassTestApertureWork *queued in AxsHomeBackdropGlassTestApertureFollowups) {
        if (queued.kind != work.kind) continue;
        if (work.kind == AxsHomeBackdropGlassTestApertureDispatchWork) {
            if (queued.object == work.object && queued.event == work.event) return;
        } else if (queued.container == work.container) {
            // Keep the newest nonnil route evidence while preserving earlier inputs
            // when the nested caller only requested a container rescan.
            if (work.root) queued.root = work.root;
            if (work.background) queued.background = work.background;
            if (work.subbackground) queued.subbackground = work.subbackground;
            return;
        }
    }
    if (AxsHomeBackdropGlassTestApertureFollowups.count >=
        AxsHomeBackdropGlassTestApertureFollowupCapacity) {
        // A real cap: replace the oldest coalesced request rather than allowing
        // recursion to grow without bound or silently refusing the latest rescan.
        [AxsHomeBackdropGlassTestApertureFollowups removeObjectAtIndex:0];
    }
    [AxsHomeBackdropGlassTestApertureFollowups addObject:work];
}
static BOOL AxsHomeBackdropGlassTestApertureWasProcessed(
        NSArray<NSDictionary *> *seen, AxsHomeBackdropGlassTestApertureWorkKind kind,
        id object, AxsHomeBackdropGlassTestApertureEvent event) {
    for (NSDictionary *entry in seen) {
        if (entry[@"kind"] && [entry[@"kind"] unsignedIntegerValue] == kind &&
            entry[@"object"] == object &&
            (kind != AxsHomeBackdropGlassTestApertureDispatchWork ||
             [entry[@"event"] unsignedIntegerValue] == event)) return YES;
    }
    return NO;
}
static void AxsHomeBackdropGlassTestApertureDrain(void) {
    if (!NSThread.isMainThread || !AxsHomeBackdropGlassTestApertureDrainScheduled) return;
    AxsHomeBackdropGlassTestApertureDrainScheduled = NO;
    if (AxsHomeBackdropGlassTestApertureReconciling || AxsHomeBackdropGlassTestApertureDraining)
        return; // The active outer apply schedules one new drain from its finally block.
    AxsHomeBackdropGlassTestApertureDraining = YES;
    NSMutableArray<NSDictionary *> *seen = [NSMutableArray array];
    NSUInteger processed = 0;
    while (AxsHomeBackdropGlassTestApertureFollowups.count &&
           processed < AxsHomeBackdropGlassTestApertureDrainLimit) {
        AxsHomeBackdropGlassTestApertureWork *work =
            AxsHomeBackdropGlassTestApertureFollowups.firstObject;
        [AxsHomeBackdropGlassTestApertureFollowups removeObjectAtIndex:0];
        ++processed;
        id object = work.kind == AxsHomeBackdropGlassTestApertureDispatchWork
            ? work.object : work.container;
        if (!object || AxsHomeBackdropGlassTestApertureWasProcessed(
                seen, work.kind, object, work.event)) continue;
        [seen addObject:@{@"kind": @(work.kind), @"object": object,
                          @"event": @(work.event)}];
        @try {
            if (work.kind == AxsHomeBackdropGlassTestApertureDispatchWork) {
                AxsHomeBackdropGlassTestApertureDispatchNow(object, work.event);
            } else {
                AxsHomeBackdropGlassTestApertureApplySafe(
                    work.container, work.root, work.background, work.subbackground);
            }
        } @catch (__unused NSException *exception) {
            // Keep draining other coalesced lifecycle/rescan requests.
        }
    }
    AxsHomeBackdropGlassTestApertureDraining = NO;
    // One pass per generation. Requests produced by this pass stay coalesced
    // for the next genuine entry point; repeated self-generated route events
    // cannot schedule an endless chain of main-queue drains.
}
static void AxsHomeBackdropGlassTestApertureScheduleDrain(void) {
    if (!NSThread.isMainThread || AxsHomeBackdropGlassTestApertureReconciling ||
        AxsHomeBackdropGlassTestApertureDraining ||
        AxsHomeBackdropGlassTestApertureDrainScheduled ||
        AxsHomeBackdropGlassTestApertureFollowups.count == 0) return;
    AxsHomeBackdropGlassTestApertureDrainScheduled = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestApertureDrain();
    });
}
static void AxsHomeBackdropGlassTestApertureApplySafe(
        UIView *container, UIView *root, UIView *background, UIView *subbackground) {
    if (!container) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weakContainer = container;
        __weak UIView *weakRoot = root;
        __weak UIView *weakBackground = background;
        __weak UIView *weakSubbackground = subbackground;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIView *strongContainer = weakContainer;
            if (strongContainer) AxsHomeBackdropGlassTestApertureApplySafe(
                strongContainer, weakRoot, weakBackground, weakSubbackground);
        });
        return;
    }
    if (AxsHomeBackdropGlassTestApertureReconciling) {
        AxsHomeBackdropGlassTestApertureWork *work =
            [AxsHomeBackdropGlassTestApertureWork new];
        work.kind = AxsHomeBackdropGlassTestApertureApplyWork;
        work.container = container;
        work.root = root;
        work.background = background;
        work.subbackground = subbackground;
        AxsHomeBackdropGlassTestApertureEnqueue(work);
        return;
    }
    AxsHomeBackdropGlassTestApertureReconciling = YES;
    @try {
        @try {
            AxsHomeBackdropGlassTestApertureApplyInner(container, root, background, subbackground);
        } @catch (__unused NSException *exception) {
            AxsHomeBackdropGlassTestApertureState *state = nil;
            @try { state = objc_getAssociatedObject(container, &AxsHomeBackdropGlassTestApertureStateKey); }
            @catch (__unused NSException *ignored) { }
            if (state) {
                @try { AxsHomeBackdropGlassTestApertureRestoreState(state); }
                @catch (__unused NSException *ignored) { state.pendingRestore = YES; }
            }
        }
    } @finally {
        AxsHomeBackdropGlassTestApertureReconciling = NO;
        AxsHomeBackdropGlassTestApertureScheduleDrain();
    }
}

static void AxsHomeBackdropGlassTestApertureDispatch(id object,
        AxsHomeBackdropGlassTestApertureEvent event) {
    if (!object) return;
    if (event != AxsHomeBackdropGlassTestApertureControllerEvent &&
        !AxsHomeBackdropGlassTestApertureIsUIView(object)) return;
    if (!NSThread.isMainThread) {
        __weak id weakObject = object;
        dispatch_async(dispatch_get_main_queue(), ^{
            id strongObject = weakObject;
            if (strongObject) AxsHomeBackdropGlassTestApertureDispatch(strongObject, event);
        });
        return;
    }
    if (AxsHomeBackdropGlassTestApertureReconciling) {
        AxsHomeBackdropGlassTestApertureWork *work =
            [AxsHomeBackdropGlassTestApertureWork new];
        work.kind = AxsHomeBackdropGlassTestApertureDispatchWork;
        work.object = object;
        work.event = event;
        AxsHomeBackdropGlassTestApertureEnqueue(work);
        return;
    }
    AxsHomeBackdropGlassTestApertureDispatchNow(object, event);
    AxsHomeBackdropGlassTestApertureScheduleDrain();
}
static void AxsHomeBackdropGlassTestApertureDispatchNow(id object,
        AxsHomeBackdropGlassTestApertureEvent event) {
    @try {
        if (event == AxsHomeBackdropGlassTestApertureControllerEvent) {
            UIView *root = AxsHomeBackdropGlassTestApertureReadRouteValue(
                object, "_containerParent", "containerParent", "containerParent");
            UIView *background = AxsHomeBackdropGlassTestApertureReadRouteValue(
                object, "_containerBackgroundParent", "containerBackgroundParent",
                "containerBackgroundParent");
            UIView *subbackground = AxsHomeBackdropGlassTestApertureReadRouteValue(
                object, "_containerSubBackgroundParent", "containerSubBackgroundParent",
                "containerSubBackgroundParent");
            UIView *container = AxsHomeBackdropGlassTestApertureFindContainer(root);
            if (container) AxsHomeBackdropGlassTestApertureApplySafe(
                container, root, background, subbackground);
        } else {
            UIView *container = (UIView *)object;
            if (event == AxsHomeBackdropGlassTestApertureCurtainEvent) {
                container = nil;
                // Original helper checks self and up to eleven parents.
                UIView *cursor = object;
                Class target = objc_getClass("SBSystemApertureContainerView");
                for (NSUInteger depth = 0; cursor && target && depth <= 11; ++depth) {
                    if ([cursor isKindOfClass:target]) { container = cursor; break; }
                    cursor = cursor.superview;
                }
            }
            if (container && [container isKindOfClass:
                    objc_getClass("SBSystemApertureContainerView")]) {
                AxsHomeBackdropGlassTestApertureApplySafe(container, nil, nil, nil);
            }
        }
    } @catch (__unused NSException *exception) {
        // Preserve the system call; ApplySafe owns rollback and pending restore.
    }
}
static BOOL AxsHomeBackdropGlassTestApertureMethodSignature(
        Method method, AxsHomeBackdropGlassTestApertureArgKind expected) {
    if (!method || method_getNumberOfArguments(method) !=
        (expected == AxsHomeBackdropGlassTestApertureArgNone ? 2U : 3U)) return NO;
    char returnType[32] = {0}, selfType[32] = {0}, commandType[32] = {0}, argumentType[32] = {0};
    method_getReturnType(method, returnType, sizeof(returnType));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, commandType, sizeof(commandType));
    if (AxsHomeBackdropGlassTestApertureUnqualify(returnType)[0] != 'v' ||
        AxsHomeBackdropGlassTestApertureUnqualify(selfType)[0] != '@' ||
        AxsHomeBackdropGlassTestApertureUnqualify(commandType)[0] != ':') return NO;
    if (expected == AxsHomeBackdropGlassTestApertureArgNone) return YES;
    method_getArgumentType(method, 2, argumentType, sizeof(argumentType));
    const char *arg = AxsHomeBackdropGlassTestApertureUnqualify(argumentType);
    if (!arg) return NO;
    if (expected == AxsHomeBackdropGlassTestApertureArgBool)
        return arg[0] == 'B' || arg[0] == 'c' || arg[0] == 'C';
    return expected == AxsHomeBackdropGlassTestApertureArgCGFloat &&
        strcmp(arg, @encode(CGFloat)) == 0 && sizeof(CGFloat) == sizeof(double);
}
static BOOL AxsHomeBackdropGlassTestApertureInstallOne(
        AxsHomeBackdropGlassTestApertureHookSlot *slot) {
    if (slot->installed) {
        return YES;
    }
    Class cls = objc_getClass(slot->className);
    SEL selector = sel_registerName(slot->selectorName);
    Method method = cls ? class_getInstanceMethod(cls, selector) : NULL;
    if (!cls || !selector || !method || !AxsHomeBackdropGlassTestApertureMethodSignature(
            method, slot->argumentKind)) {
        return NO;
    }
    const char *types = method_getTypeEncoding(method);
    IMP prior = method_getImplementation(method);
    if (!types || !prior) {
        return NO;
    }
    slot->owner = cls;
    slot->selector = selector;
    slot->original = prior;
    IMP replacement = NULL;
    if (slot->argumentKind == AxsHomeBackdropGlassTestApertureArgNone) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained id object) {
            AxsHomeBackdropGlassTestApertureVoidIMP original =
                (AxsHomeBackdropGlassTestApertureVoidIMP)slot->original;
            original(object, slot->selector);
            @try { AxsHomeBackdropGlassTestApertureDispatch(object, slot->event); }
            @catch (__unused NSException *exception) { }
        });
    } else if (slot->argumentKind == AxsHomeBackdropGlassTestApertureArgBool) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained id object, BOOL value) {
            AxsHomeBackdropGlassTestApertureBoolIMP original =
                (AxsHomeBackdropGlassTestApertureBoolIMP)slot->original;
            original(object, slot->selector, value); // Preserve UIKit's requested value.
            @try { AxsHomeBackdropGlassTestApertureDispatch(object, slot->event); }
            @catch (__unused NSException *exception) { }
        });
    } else {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained id object, CGFloat value) {
            AxsHomeBackdropGlassTestApertureCGFloatIMP original =
                (AxsHomeBackdropGlassTestApertureCGFloatIMP)slot->original;
            original(object, slot->selector, value);
            @try { AxsHomeBackdropGlassTestApertureDispatch(object, slot->event); }
            @catch (__unused NSException *exception) { }
        });
    }
    if (!replacement) {
        return NO;
    }
    slot->replacement = replacement;
    (void)class_replaceMethod(cls, selector, replacement, types);
    Method installedMethod = class_getInstanceMethod(cls, selector);
    if (!installedMethod || method_getImplementation(installedMethod) != replacement) {
        imp_removeBlock(replacement);
        slot->replacement = NULL;
        return NO;
    }
    slot->installed = YES;
    return YES;
}
static void AxsHomeBackdropGlassTestApertureInstallOnMain(void) {
    AxsHomeBackdropGlassTestInstallApertureGainMapHooks();
    if (AxsHomeBackdropGlassTestApertureInstallEvents >=
        AxsHomeBackdropGlassTestApertureMaximumInstallEvents) return;
    ++AxsHomeBackdropGlassTestApertureInstallEvents;
    /* Install exact callbacks even when the feature is currently off; each
     * callback remains gated at reconciliation so later Settings changes work. */
    for (NSUInteger i = 0; i < AxsHomeBackdropGlassTestApertureHookCount; ++i)
        (void)AxsHomeBackdropGlassTestApertureInstallOne(
            &AxsHomeBackdropGlassTestApertureHooks[i]);
}
void AxsHomeBackdropGlassTestInstallApertureHooks(void) {
    if (NSThread.isMainThread) AxsHomeBackdropGlassTestApertureInstallOnMain();
    else dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestApertureInstallOnMain();
    });
}
static void AxsHomeBackdropGlassTestApertureRefreshOnMain(void) {
    if (!NSThread.isMainThread || AxsHomeBackdropGlassTestApertureReconciling) return;
    AxsHomeBackdropGlassTestApertureInstallOnMain();
    NSArray<UIView *> *containers = AxsHomeBackdropGlassTestApertureContainers.allObjects.copy;
    for (UIView *container in containers) {
        AxsHomeBackdropGlassTestApertureState *state =
            AxsHomeBackdropGlassTestApertureGetState(container, NO);
        if (state) AxsHomeBackdropGlassTestApertureApplySafe(container, nil, nil, nil);
    }
}
void AxsHomeBackdropGlassTestRefreshAperture(void) {
    if (NSThread.isMainThread) AxsHomeBackdropGlassTestApertureRefreshOnMain();
    else dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestApertureRefreshOnMain();
    });
}
