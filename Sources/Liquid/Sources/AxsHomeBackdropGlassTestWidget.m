// SpringBoard implementation adapted from RemoveWidgetBackground 2.1.1.
// Copyright (c) 2024 i_82. See docs/RemoveWidgetBackground-LICENSE.
#import "AxsHomeBackdropGlassTestWidget.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import "AxsWidgetBackgroundSupport.h"
#import <dispatch/dispatch.h>
#include <math.h>

@interface AxsWidgetHostState : NSObject
@property(nonatomic, weak) UIView *material;
@property(nonatomic) CGFloat originalAlpha;
@property(nonatomic, strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic) BOOL suppressed;
@property(nonatomic) BOOL updating;
@end
@implementation AxsWidgetHostState
@end

static NSMapTable<UIViewController *, AxsWidgetHostState *> *hosts;
static NSSet<NSString *> *exclusions;

static AxsWidgetHostState *State(UIViewController *controller) {
    AxsWidgetHostState *state = [hosts objectForKey:controller];
    if (!state) {
        state = [AxsWidgetHostState new];
        [hosts setObject:state forKey:controller];
    }
    return state;
}

static BOOL IsType(id object, NSString *name) {
    Class cls = NSClassFromString(name);
    return cls && [object isKindOfClass:cls];
}

static BOOL Allowed(UIViewController *controller, BOOL requireIdentifier) {
    if (!NSThread.isMainThread) return NO;
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    if (!settings.enabled || !settings.widgetEnabled) return NO;
    UIView *root = controller.viewIfLoaded;
    if (IsType(root.window, @"SBCoverSheetWindow")) return NO;
    for (UIView *p = root; p; p = p.superview) {
        if (IsType(p, @"CSCoverSheetViewBase") || IsType(p, @"CSCoverSheetView") ||
            IsType(p, @"CSQuickActionsView")) return NO;
    }
    NSString *identifier = AxsWidgetIdentifier(controller);
    if (!identifier && !requireIdentifier && exclusions.count) {
        for (UIViewController *p = controller.parentViewController; p && !identifier;
             p = p.parentViewController) identifier = AxsWidgetIdentifier(p);
        for (UIViewController *p in controller.childViewControllers) {
            if (identifier) break;
            identifier = AxsWidgetIdentifier(p);
        }
    }
    return identifier ? ![exclusions containsObject:identifier] : !requireIdentifier && !exclusions.count;
}

static UIView *FirstNative(UIView *root) {
    for (UIView *child in root.subviews)
        if (![child isKindOfClass:AxsHomeBackdropGlassTestNativeView.class]) return child;
    return nil;
}

// Match only the three placements used by RWB. Never search through content
// for a vaguely named "background" and never clear a content hierarchy.
static UIView *Material(UIViewController *controller, UIView *root) {
    UIView *first = FirstNative(root);
    if (IsType(controller, @"SBHWidgetStackViewController")) {
        UIView *inner = FirstNative(first);
        return IsType(inner, @"MTMaterialView") ? inner : nil;
    }
    if (IsType(controller, @"WGWidgetListItemViewController"))
        return IsType(first, @"MTMaterialView") ? first : nil;
    if (IsType(controller, @"SBHWidgetViewController") &&
        [first isKindOfClass:UIVisualEffectView.class] &&
        !((UIVisualEffectView *)first).contentView.subviews.count) return first;
    return nil;
}

static void Restore(AxsWidgetHostState *state) {
    UIView *material = state.material;
    if (material && material.alpha == 0) material.alpha = state.originalAlpha;
    state.material = nil;
    [state.glass removeFromSuperview];
    state.glass = nil;
}

// Keep the existing Liquid Glass appearance independent of the background
// mask. A missing native glass implementation must not cancel transparency.
static void UpdateGlass(AxsWidgetHostState *state, UIView *root, UIView *material) {
    CGRect bounds = root.bounds;
    CGFloat w = bounds.size.width, h = bounds.size.height;
    if (!root.window || !isfinite(w) || !isfinite(h) || !isfinite(bounds.origin.x) ||
        !isfinite(bounds.origin.y) || w <= 2 || h <= 2 || MAX(w,h) >= 5 * MIN(w,h)) {
        [state.glass removeFromSuperview];
        return;
    }
    if (!state.glass)
        state.glass = [AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:bounds];
    AxsHomeBackdropGlassTestNativeView *glass = state.glass;
    if (!glass) return;
    CGFloat radius = material.layer.cornerRadius;
    if (!isfinite(radius) || radius <= 0) radius = root.layer.cornerRadius;
    if (!isfinite(radius) || radius <= 0) radius = 22;
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    glass.userInteractionEnabled = NO;
    glass.opaque = NO;
    glass.clipsToBounds = YES;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    glass.frame = bounds;
    glass.layer.cornerRadius = MIN(radius, MIN(w,h) * 0.5);
    glass.layer.cornerCurve = kCACornerCurveContinuous;
    glass.layer.maskedCorners = material.layer.maskedCorners;
    glass.blurRadiusOverride = @((NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 17
                                  ? 4.0 : 12.0) * settings.blur);
    glass.refractionStrengthOverride = @(40.0 * settings.dispersion);
    glass.refractionHeightOverride = @(1.0 + 22.0 * settings.refractionThickness);
    if (glass.superview != root) [root insertSubview:glass atIndex:0];
    else if (root.subviews.firstObject != glass) [root sendSubviewToBack:glass];
    [glass axs_homeBackdropUpdateForHost:glass style:1];
    if (![glass axs_homeBackdropNativeReady]) [glass removeFromSuperview];
}

static void Refresh(UIViewController *controller) {
    if (!NSThread.isMainThread) return;
    AxsWidgetHostState *state = State(controller);
    if (state.updating) return;
    state.updating = YES;
    @try {
        UIView *root = controller.viewIfLoaded;
        UIView *material = root && Allowed(controller, NO) ? Material(controller, root) : nil;
        if (!material || state.material != material || (state.glass.superview && state.glass.superview != root))
            Restore(state);
        if (!material) return;
        if (!state.material || material.alpha != 0) {
            state.originalAlpha = material.alpha;
            state.material = material;
            material.alpha = 0;
        }
        UpdateGlass(state, root, material);
    } @catch (__unused NSException *exception) {
        Restore(state);
    } @finally {
        state.updating = NO;
    }
}

static BOOL Suppress(UIViewController *host) {
    if (!NSThread.isMainThread) return NO;
    AxsWidgetHostState *state = State(host);
    if (!Allowed(host, YES)) return NO;
    state.suppressed = YES;
    return YES;
}

typedef enum { Layout, Appear, SetView, SkipUpdate, SkipManager, SkipImage } HostAction;
typedef struct {
    const char *name;
    const char *method;
    HostAction action;
    IMP original;
} HostHook;

#define MATERIAL_HOST(name) \
    {name, "viewWillAppear:", Appear, NULL}, \
    {name, "viewDidLayoutSubviews", Layout, NULL}, \
    {name, "setView:", SetView, NULL}

static HostHook hooks[] = {
    MATERIAL_HOST("SBHWidgetViewController"),
    MATERIAL_HOST("SBHWidgetStackViewController"),
    MATERIAL_HOST("WGWidgetListItemViewController"),
    {"CHUISAvocadoHostViewController", "_updateBackgroundMaterialAndColor", SkipUpdate, NULL},
    {"CHUISAvocadoHostViewController", "screenshotManager", SkipManager, NULL},
    {"CHUISWidgetHostViewController", "_updateBackgroundMaterialAndColor", SkipUpdate, NULL},
    {"CHUISWidgetHostViewController", "_updatePersistedSnapshotContent", SkipUpdate, NULL},
    {"CHUISWidgetHostViewController", "_updatePersistedSnapshotContentIfNecessary", SkipUpdate, NULL},
    {"CHUISWidgetHostViewController", "_snapshotImageFromURL:", SkipImage, NULL}
};
#undef MATERIAL_HOST

static void Install(HostHook *hook) {
    if (hook->original) return;
    Class cls = objc_getClass(hook->name);
    if (![cls isSubclassOfClass:UIViewController.class]) return;
    SEL sel = sel_registerName(hook->method);
    HostAction action = hook->action;
    const char *result = action == SkipImage || action == SkipManager ? @encode(id) : @encode(void);
    const char *arg = action == Appear ? @encode(BOOL) :
        (action == SetView || action == SkipImage ? @encode(id) : NULL);
    if (!AxsWidgetMethodMatches(cls, sel, result, arg)) return;
    IMP replacement = NULL;
    if (action == Appear) {
        replacement = imp_implementationWithBlock(^(UIViewController *host, BOOL animated) {
            ((void (*)(id, SEL, BOOL))hook->original)(host, sel, animated);
            Refresh(host);
        });
    } else if (action == SetView) {
        replacement = imp_implementationWithBlock(^(UIViewController *host, UIView *view) {
            if (NSThread.isMainThread && host.viewIfLoaded != view) Restore([hosts objectForKey:host]);
            ((void (*)(id, SEL, id))hook->original)(host, sel, view);
            Refresh(host);
        });
    } else if (action == SkipImage) {
        replacement = imp_implementationWithBlock(^id(UIViewController *host, id url) {
            if (Suppress(host)) return nil;
            return ((id (*)(id, SEL, id))hook->original)(host, sel, url);
        });
    } else if (action == SkipManager) {
        replacement = imp_implementationWithBlock(^id(UIViewController *host) {
            if (Suppress(host)) return nil;
            return ((id (*)(id, SEL))hook->original)(host, sel);
        });
    } else {
        replacement = imp_implementationWithBlock(^(UIViewController *host) {
            if (action == SkipUpdate && Suppress(host)) return;
            ((void (*)(id, SEL))hook->original)(host, sel);
            if (action == Layout) Refresh(host);
        });
    }
    if (replacement) MSHookMessageEx(cls, sel, replacement, &hook->original);
}

void AxsHomeBackdropGlassTestInstallWidgetHooks(void) {
    if (!NSThread.isMainThread || ![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    if (!hosts) {
        hosts = [NSMapTable weakToStrongObjectsMapTable];
        exclusions = AxsWidgetExclusions(AxsWidgetPreferences(NO));
    }
    for (size_t i = 0; i < sizeof(hooks) / sizeof(*hooks); i++) Install(&hooks[i]);
}

void AxsHomeBackdropGlassTestRefreshWidgets(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsHomeBackdropGlassTestRefreshWidgets(); });
        return;
    }
    AxsHomeBackdropGlassTestInstallWidgetHooks();
    if (!hosts) return;
    exclusions = AxsWidgetExclusions(AxsWidgetPreferences(NO));
    for (UIViewController *host in hosts.keyEnumerator.allObjects) {
        AxsWidgetHostState *state = [hosts objectForKey:host];
        if (!state.suppressed && Allowed(host, YES) && host.isViewLoaded)
            [host.viewIfLoaded setNeedsLayout];
        if (state.suppressed && !Allowed(host, YES)) {
            state.suppressed = NO;
            for (NSString *name in @[@"_updateBackgroundMaterialAndColor", @"_updatePersistedSnapshotContentIfNecessary"]) {
                SEL sel = NSSelectorFromString(name);
                if (host.isViewLoaded && AxsWidgetMethodMatches(host.class, sel, @encode(void), NULL)) {
                    IMP update = [host methodForSelector:sel];
                    ((void (*)(id, SEL))update)(host, sel);
                }
            }
        }
        Refresh(host);
    }
}
