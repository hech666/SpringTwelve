#pragma once
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#include <string.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestOriginalRoute) {
    AxsHomeBackdropGlassTestOriginalRouteNone = 0,
    AxsHomeBackdropGlassTestOriginalRouteDock,
    AxsHomeBackdropGlassTestOriginalRouteNotification,
    AxsHomeBackdropGlassTestOriginalRouteQuick,
    AxsHomeBackdropGlassTestOriginalRouteSearch
};

static inline BOOL AxsHomeBackdropGlassTestOriginalIsKind(UIView * _Nullable view, NSString *className) {
    Class cls = NSClassFromString(className);
    return view && cls && [view isKindOfClass:cls];
}

/* Never cast objc_msgSend for a private selector until its runtime ABI matches.
   Objective-C signatures include self and _cmd in numberOfArguments. */
static inline const char * _Nullable AxsHomeBackdropGlassTestOriginalSkipTypeQualifiers(const char * _Nullable type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static inline BOOL AxsHomeBackdropGlassTestOriginalGetterArgumentsAreObjectAndSEL(NSMethodSignature *sig) {
    if (!sig || sig.numberOfArguments != 2) return NO;
    const char *selfType = AxsHomeBackdropGlassTestOriginalSkipTypeQualifiers([sig getArgumentTypeAtIndex:0]);
    const char *cmdType = AxsHomeBackdropGlassTestOriginalSkipTypeQualifiers([sig getArgumentTypeAtIndex:1]);
    return selfType && selfType[0] == '@' && cmdType && cmdType[0] == ':';
}
static inline BOOL AxsHomeBackdropGlassTestOriginalHasObjectGetterABI(id object, SEL selector) {
    NSMethodSignature *sig = object && selector ? [object methodSignatureForSelector:selector] : nil;
    const char *type = AxsHomeBackdropGlassTestOriginalSkipTypeQualifiers(sig.methodReturnType);
    return AxsHomeBackdropGlassTestOriginalGetterArgumentsAreObjectAndSEL(sig) &&
        sig.methodReturnLength == sizeof(id) && type && type[0] == '@';
}
static inline BOOL AxsHomeBackdropGlassTestOriginalHasCGFloatGetterABI(id object, SEL selector) {
    NSMethodSignature *sig = object && selector ? [object methodSignatureForSelector:selector] : nil;
    const char *type = AxsHomeBackdropGlassTestOriginalSkipTypeQualifiers(sig.methodReturnType);
    const char *expected = AxsHomeBackdropGlassTestOriginalSkipTypeQualifiers(@encode(CGFloat));
    return AxsHomeBackdropGlassTestOriginalGetterArgumentsAreObjectAndSEL(sig) &&
        sig.methodReturnLength == sizeof(CGFloat) && type && expected && strcmp(type, expected) == 0;
}

/* Mirrors Liquidify 0x8294: descendant-only DFS; test each child before
   recursing, and stop at the original caller-supplied edge depth. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalFindDescendant(
    UIView * _Nullable root, Class _Nullable targetClass, NSUInteger depth) {
    if (!root || !targetClass || depth == 0) return nil;
    for (UIView *child in root.subviews) {
        if ([child isKindOfClass:targetClass]) return child;
        UIView *found = AxsHomeBackdropGlassTestOriginalFindDescendant(child, targetClass, depth - 1);
        if (found) return found;
    }
    return nil;
}

/* Mirrors Liquidify 0xb330: read the real ivar (not KVC), and accept it only
   when it is a UIView. class_getInstanceVariable searches the class hierarchy. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalQuickContainer(UIView * _Nullable button) {
    if (!AxsHomeBackdropGlassTestOriginalIsKind(button, @"CSQuickActionsButton")) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(button), "_containerView");
    if (!ivar) return nil;
    const char *encoding = ivar_getTypeEncoding(ivar);
    if (!encoding || encoding[0] != '@') return nil;
    id value = object_getIvar(button, ivar);
    return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
}

/* Liquidify 0x56e0: current _containerView -> UIVisualEffectView DFS depth 4.
   Re-run for every event; no cached container/effect pointer. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalQuickHost(UIView * _Nullable button) {
    UIView *container = AxsHomeBackdropGlassTestOriginalQuickContainer(button);
    Class effectClass = NSClassFromString(@"UIVisualEffectView");
    return container && effectClass
        ? AxsHomeBackdropGlassTestOriginalFindDescendant(container, effectClass, 4) : nil;
}

/* Liquidify 0x5784: SBDockView itself is the lookup root, but the glass host
   passed to 0xb3ec/0x4c88 is its first immediate MTMaterialView child. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalFindDirectDockMaterial(UIView * _Nullable dock) {
    if (!AxsHomeBackdropGlassTestOriginalIsKind(dock, @"SBDockView")) return nil;
    Class materialClass = NSClassFromString(@"MTMaterialView");
    if (!materialClass) return nil;
    for (UIView *child in dock.subviews) {
        if (![child isKindOfClass:materialClass]) continue;
        /* 0x5784 accepts the first matching immediate child only, then rejects
           CGRectIsEmpty(frame) or width/height <= 1; it does not try later ones. */
        CGRect frame = child.frame;
        return (CGRectIsEmpty(frame) || CGRectGetWidth(frame) <= 1.0 ||
                CGRectGetHeight(frame) <= 1.0) ? nil : child;
    }
    return nil;
}

/* The floating-dock path (0x59dc, reached after its backgroundView/layout
   hooks) DFSes the current backgroundView for MTMaterialView, depth 6. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalFloatingDockBackground(UIView *dock) {
    if (!AxsHomeBackdropGlassTestOriginalIsKind(dock, @"SBFloatingDockPlatterView")) return nil;
    SEL selector = sel_registerName("backgroundView");
    if (![dock respondsToSelector:selector]) return nil;
    @try {
        if (!AxsHomeBackdropGlassTestOriginalHasObjectGetterABI(dock, selector)) return nil;
        id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id value = send(dock, selector);
        return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
    } @catch (__unused NSException *exception) { return nil; }
}
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalFindFloatingDockMaterial(UIView * _Nullable dock) {
    UIView *background = AxsHomeBackdropGlassTestOriginalFloatingDockBackground(dock);
    Class materialClass = NSClassFromString(@"MTMaterialView");
    UIView *host = background && materialClass
        ? AxsHomeBackdropGlassTestOriginalFindDescendant(background, materialClass, 6) : nil;
    if (!host) return nil;
    CGRect frame = host.frame;
    return (CGRectIsEmpty(frame) || CGRectGetWidth(frame) <= 1.0 ||
            CGRectGetHeight(frame) <= 1.0) ? nil : host;
}
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalDockHostForRoot(UIView * _Nullable dock) {
    if (AxsHomeBackdropGlassTestOriginalIsKind(dock, @"SBDockView"))
        return AxsHomeBackdropGlassTestOriginalFindDirectDockMaterial(dock);
    if (AxsHomeBackdropGlassTestOriginalIsKind(dock, @"SBFloatingDockPlatterView"))
        return AxsHomeBackdropGlassTestOriginalFindFloatingDockMaterial(dock);
    return nil;
}

static inline id _Nullable AxsHomeBackdropGlassTestOriginalIvarValue(id _Nullable object, const char * _Nullable name) {
    if (!object || !name) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    if (!ivar) return nil;
    const char *encoding = ivar_getTypeEncoding(ivar);
    /* object_getIvar is only defined for object ivars; reject scalar/pointer fields. */
    if (!encoding || encoding[0] != '@') return nil;
    return object_getIvar(object, ivar);
}

static inline id _Nullable AxsHomeBackdropGlassTestOriginalKVCObject(id object, NSString *key) {
    if (!object || !key.length) return nil;
    @try { return [object valueForKey:key]; }
    @catch (__unused NSException *exception) { return nil; }
}
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalKVCView(id object, NSString *key) {
    id value = AxsHomeBackdropGlassTestOriginalKVCObject(object, key);
    return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
}
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalIvarView(id object, const char *name) {
    id value = AxsHomeBackdropGlassTestOriginalIvarValue(object, name);
    return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
}

/* 0xc098 -> 0xbf18: auxiliary stack-dimming view lookup, not a glass host.
   Preserve KVC-property then real-ivar fallback order. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalStackDimmingView(id root) {
    UIView *view = AxsHomeBackdropGlassTestOriginalKVCView(root, @"stackDimmingOverlayView");
    if (!view) view = AxsHomeBackdropGlassTestOriginalIvarView(root, "_stackDimmingOverlayView");
    if (!view) view = AxsHomeBackdropGlassTestOriginalKVCView(root, @"stackDimmingView");
    if (!view) view = AxsHomeBackdropGlassTestOriginalIvarView(root, "_stackDimmingView");
    return view;
}
/* 0xbb78 fallback only after direct root lookup failed. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalNotificationStackDimmingView(id root) {
    UIView *view = AxsHomeBackdropGlassTestOriginalStackDimmingView(root);
    if (view) return view;
    id manager = AxsHomeBackdropGlassTestOriginalKVCObject(root, @"contentSizeManagingView");
    if (!manager) manager = AxsHomeBackdropGlassTestOriginalIvarValue(root, "_contentSizeManagingView");
    view = AxsHomeBackdropGlassTestOriginalKVCView(manager, @"stackDimmingView");
    if (!view) view = AxsHomeBackdropGlassTestOriginalIvarView(manager, "_stackDimmingView");
    return view;
}
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalNotificationBackgroundMaterialView(id preview) {
    if (![preview isKindOfClass:UIView.class]) return nil;
    /* Liquidify 0xbcec first asks the preview for backgroundMaterialView; only
     * if absent does it DFS MTMaterialView to depth 6. Do not select an
     * arbitrary later card from a whole ShortLook subtree. */
    UIView *view=AxsHomeBackdropGlassTestOriginalKVCView(preview,@"backgroundMaterialView");
    if (view) return view;
    Class materialClass=NSClassFromString(@"MTMaterialView");
    return materialClass ? AxsHomeBackdropGlassTestOriginalFindDescendant(preview,materialClass,6) : nil;
}
/* Notification controller lookup (0xbb78): KVC viewForPreview first, then
   view only when UIKit says it is already loaded. Never call loadView. */
static inline UIView * _Nullable AxsHomeBackdropGlassTestOriginalNotificationViewForController(id controller) {
    if (!controller) return nil;
    UIView *preview = AxsHomeBackdropGlassTestOriginalKVCView(controller, @"viewForPreview");
    if (preview) return preview;
    if (![controller isKindOfClass:UIViewController.class] || ![(UIViewController *)controller isViewLoaded]) return nil;
    return AxsHomeBackdropGlassTestOriginalKVCView(controller, @"view");
}

/* Route-specific fallback passed into the original shared 0x4c88 path.
   Dock's 0x5784 reads dock._visualConfiguration.dockBackgroundViewCornerRadius;
   its exact no-config/nonpositive fallback is 0x4047000000000000 (46.0). */
static inline CGFloat AxsHomeBackdropGlassTestOriginalRadius(UIView *host,
                                                              AxsHomeBackdropGlassTestOriginalRoute route) {
    if (!host) return 0.0;
    switch (route) {
        case AxsHomeBackdropGlassTestOriginalRouteDock: {
            UIView *dock = host.superview;
            if (!AxsHomeBackdropGlassTestOriginalIsKind(dock, @"SBDockView")) {
                for (UIView *cursor = host.superview; cursor; cursor = cursor.superview)
                    if (AxsHomeBackdropGlassTestOriginalIsKind(cursor, @"SBFloatingDockPlatterView")) {
                        dock = cursor; break;
                    }
            }
            if (AxsHomeBackdropGlassTestOriginalIsKind(dock, @"SBDockView")) {
                id config = AxsHomeBackdropGlassTestOriginalIvarValue(dock, "_visualConfiguration");
                SEL radiusSEL = sel_registerName("dockBackgroundViewCornerRadius");
                if ([config respondsToSelector:radiusSEL]) {
                    @try {
                        if (AxsHomeBackdropGlassTestOriginalHasCGFloatGetterABI(config, radiusSEL)) {
                            CGFloat (*send)(id, SEL) = (CGFloat (*)(id, SEL))objc_msgSend;
                            CGFloat radius = send(config, radiusSEL);
                            if (radius > 0.0 && isfinite(radius)) return radius;
                        }
                    } @catch (__unused NSException *exception) { }
                }
                return 46.0;
            }
            /* 0x59dc: dock selector radius, then selected material layer,
               current backgroundView layer, then half its shorter bound. */
            UIView *background = AxsHomeBackdropGlassTestOriginalFloatingDockBackground(dock);
            SEL continuousSEL = sel_registerName("currentContinuousCornerRadius");
            if ([dock respondsToSelector:continuousSEL]) {
                @try {
                    if (AxsHomeBackdropGlassTestOriginalHasCGFloatGetterABI(dock, continuousSEL)) {
                        CGFloat (*send)(id, SEL) = (CGFloat (*)(id, SEL))objc_msgSend;
                        CGFloat radius = send(dock, continuousSEL);
                        if (radius > 0.0 && isfinite(radius)) return radius;
                    }
                } @catch (__unused NSException *exception) { }
            }
            if (host.layer.cornerRadius > 0.0 && isfinite(host.layer.cornerRadius)) return host.layer.cornerRadius;
            if (background.layer.cornerRadius > 0.0 && isfinite(background.layer.cornerRadius)) return background.layer.cornerRadius;
            return background ? MIN(background.bounds.size.width, background.bounds.size.height) / 2.0 : 0.0;
        }
        case AxsHomeBackdropGlassTestOriginalRouteNotification:
            return 13.0;
        case AxsHomeBackdropGlassTestOriginalRouteQuick:
            return CGRectGetHeight(host.bounds) / 2.0;
        case AxsHomeBackdropGlassTestOriginalRouteSearch:
            return 15.0;
        default:
            return 0.0;
    }
}

static inline BOOL AxsHomeBackdropGlassTestOriginalHasAncestor(
    UIView *view, NSString *className, NSUInteger maxAncestors) {
    Class cls = NSClassFromString(className);
    UIView *cursor = view;
    for (NSUInteger n = 0; n < maxAncestors; ++n) {
        cursor = cursor.superview; /* original predicates exclude self */
        if (!cursor) return NO;
        if (cls && [cursor isKindOfClass:cls]) return YES;
    }
    return NO;
}

static inline AxsHomeBackdropGlassTestOriginalRoute
AxsHomeBackdropGlassTestOriginalRouteForHost(UIView *host) {
    if (!host) return AxsHomeBackdropGlassTestOriginalRouteNone;

    /* Quick's original host is the depth-4 effect descendant of its button's
       actual _containerView; ancestry alone is not sufficient. */
    if (AxsHomeBackdropGlassTestOriginalIsKind(host, @"UIVisualEffectView")) {
        UIView *cursor = host.superview;
        for (NSUInteger n = 0; cursor && n < 64; ++n, cursor = cursor.superview) {
            if (AxsHomeBackdropGlassTestOriginalIsKind(cursor, @"CSQuickActionsButton") &&
                AxsHomeBackdropGlassTestOriginalQuickHost(cursor) == host)
                return AxsHomeBackdropGlassTestOriginalRouteQuick;
        }
        return AxsHomeBackdropGlassTestOriginalRouteNone;
    }

    Class materialClass = NSClassFromString(@"MTMaterialView");
    if (!materialClass || ![host isKindOfClass:materialClass])
        return AxsHomeBackdropGlassTestOriginalRouteNone;

    /* Dock standard route selects only the direct MTMaterialView child found
       by 0x5784. Floating route selects a depth-6 descendant of backgroundView. */
    if (AxsHomeBackdropGlassTestOriginalFindDirectDockMaterial(host.superview) == host)
        return AxsHomeBackdropGlassTestOriginalRouteDock;
    for (UIView *cursor = host.superview; cursor; cursor = cursor.superview) {
        if (AxsHomeBackdropGlassTestOriginalIsKind(cursor, @"SBFloatingDockPlatterView")) {
            if (AxsHomeBackdropGlassTestOriginalFindFloatingDockMaterial(cursor) == host)
                return AxsHomeBackdropGlassTestOriginalRouteDock;
        }
    }

    /* Search 0xc0f0 requires the dynamic class name to be exactly
       MTMaterialView and checks the next eight ancestors, excluding self. */
    if (object_getClass(host) == materialClass &&
        AxsHomeBackdropGlassTestOriginalHasAncestor(host, @"SBFolderScrollAccessoryView", 8))
        return AxsHomeBackdropGlassTestOriginalRouteSearch;

    /* 0xc198/0xc1f8 exclude folder contexts before 0x9a2c: once thunks
       0x5e104/0x5e118 resolve SBFolderIconImageView / SBFolderBackgroundView. */
    if (AxsHomeBackdropGlassTestOriginalHasAncestor(host, @"SBFolderIconImageView", 8) ||
        AxsHomeBackdropGlassTestOriginalHasAncestor(host, @"SBFolderBackgroundView", 6))
        return AxsHomeBackdropGlassTestOriginalRouteNone;

    /* Notification 0x9a2c then checks the next eight ancestors. */
    if (AxsHomeBackdropGlassTestOriginalHasAncestor(host, @"NCNotificationListView", 8) ||
        AxsHomeBackdropGlassTestOriginalHasAncestor(host, @"NCNotificationShortLookView", 8))
        return AxsHomeBackdropGlassTestOriginalRouteNotification;

    return AxsHomeBackdropGlassTestOriginalRouteNone;
}

NS_ASSUME_NONNULL_END
