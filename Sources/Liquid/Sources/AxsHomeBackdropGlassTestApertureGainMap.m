#import "AxsHomeBackdropGlassTestAperture.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <string.h>

@interface AxsHomeBackdropGlassTestApertureFakeGainMapLayer : CALayer {
    __unsafe_unretained NSString *_renderMode;
}
@property(nonatomic, assign) NSString *renderMode;
@end
@implementation AxsHomeBackdropGlassTestApertureFakeGainMapLayer
@synthesize renderMode = _renderMode;
@end

typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestApertureGainMapHookKind) {
    AxsHomeBackdropGlassTestApertureGainMapInitFrame,
    AxsHomeBackdropGlassTestApertureGainMapLayout,
    AxsHomeBackdropGlassTestApertureGainMapLayerClass,
    AxsHomeBackdropGlassTestApertureGainMapTransition
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestApertureGainMapHookKind kind;
    BOOL classMethod;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
} AxsHomeBackdropGlassTestApertureGainMapHook;
#define AXS_GM_HOOK(c,s,k,cm) { c, s, k, cm, Nil, NULL, NULL, NULL, NO }
static AxsHomeBackdropGlassTestApertureGainMapHook AxsHomeBackdropGlassTestApertureGainMapHooks[] = {
    AXS_GM_HOOK("_SBGainMapView", "initWithFrame:", AxsHomeBackdropGlassTestApertureGainMapInitFrame, NO),
    AXS_GM_HOOK("_SBGainMapView", "layoutSubviews", AxsHomeBackdropGlassTestApertureGainMapLayout, NO),
    AXS_GM_HOOK("_SBGainMapView", "layerClass", AxsHomeBackdropGlassTestApertureGainMapLayerClass, YES),
    AXS_GM_HOOK("SAUILayoutSpecifyingElementViewController", "_configureTransitionShadowViewIfNecessary", AxsHomeBackdropGlassTestApertureGainMapTransition, NO),
    AXS_GM_HOOK("SAUILayoutSpecifyingElementViewController", "_layoutTransitionShadowView", AxsHomeBackdropGlassTestApertureGainMapTransition, NO)
};
#undef AXS_GM_HOOK
static BOOL AxsHomeBackdropGlassTestApertureGainMapDidAdjust;
static const NSUInteger AxsHomeBackdropGlassTestApertureGainMapHookLimit =
    sizeof(AxsHomeBackdropGlassTestApertureGainMapHooks) / sizeof(AxsHomeBackdropGlassTestApertureGainMapHooks[0]);

typedef id (*AxsHomeBackdropGlassTestApertureGainMapInitIMP)(__unsafe_unretained id, SEL, CGRect)
    __attribute__((ns_returns_retained));
typedef void (*AxsHomeBackdropGlassTestApertureGainMapVoidIMP)(id, SEL);
typedef Class (*AxsHomeBackdropGlassTestApertureGainMapClassIMP)(id, SEL);
static const char *AxsHomeBackdropGlassTestApertureGainMapUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsHomeBackdropGlassTestApertureGainMapFeatureActive(void) {
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    return settings.enabled && settings.dynamicIslandEnabled;
}
// Initializer method-family return convention is +1; an ordinary ARC block
// returns +0, so this hook must be a retained-return C IMP.
static id AxsHomeBackdropGlassTestApertureGainMapInitWithFrame(
        __unsafe_unretained id object, SEL selector, CGRect frame)
    __attribute__((ns_returns_retained));
static id AxsHomeBackdropGlassTestApertureGainMapInitWithFrame(
        __unsafe_unretained id object, SEL selector, CGRect frame) {
    AxsHomeBackdropGlassTestApertureGainMapHook *slot =
        &AxsHomeBackdropGlassTestApertureGainMapHooks[0];
    AxsHomeBackdropGlassTestApertureGainMapInitIMP original =
        (AxsHomeBackdropGlassTestApertureGainMapInitIMP)slot->original;
    id result = original(object, selector, frame);
    if (result && AxsHomeBackdropGlassTestApertureGainMapFeatureActive()) {
        [(UIView *)result setBackgroundColor:UIColor.blackColor];
    }
    return result;
}
static BOOL AxsHomeBackdropGlassTestApertureGainMapSignature(
        Method method, AxsHomeBackdropGlassTestApertureGainMapHookKind kind) {
    if (!method) return NO;
    unsigned int expected = kind == AxsHomeBackdropGlassTestApertureGainMapInitFrame ? 3U : 2U;
    if (method_getNumberOfArguments(method) != expected) return NO;
    char result[128] = {0}, selfType[32] = {0}, command[32] = {0}, argument[128] = {0};
    method_getReturnType(method, result, sizeof(result));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, command, sizeof(command));
    const char *ret = AxsHomeBackdropGlassTestApertureGainMapUnqualify(result);
    const char *self = AxsHomeBackdropGlassTestApertureGainMapUnqualify(selfType);
    const char *cmd = AxsHomeBackdropGlassTestApertureGainMapUnqualify(command);
    if (!ret || !self || !cmd || self[0] != '@' || cmd[0] != ':') return NO;
    if (kind == AxsHomeBackdropGlassTestApertureGainMapInitFrame) {
        method_getArgumentType(method, 2, argument, sizeof(argument));
        const char *arg = AxsHomeBackdropGlassTestApertureGainMapUnqualify(argument);
        return ret[0] == '@' && arg && strcmp(arg, @encode(CGRect)) == 0;
    }
    if (kind == AxsHomeBackdropGlassTestApertureGainMapLayerClass)
        return strcmp(ret, @encode(Class)) == 0;
    return ret[0] == 'v';
}
static void AxsHomeBackdropGlassTestApertureHideTransitionShadow(id owner) {
    if (!owner) return;
    Ivar ivar = class_getInstanceVariable([owner class], "_contentsTransitionShadowView");
    if (!ivar) return;
    id value = object_getIvar(owner, ivar);
    if ([value isKindOfClass:UIView.class] && ![(UIView *)value isHidden])
        [(UIView *)value setHidden:YES];
}
static IMP AxsHomeBackdropGlassTestApertureGainMapReplacement(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot) {
    if (!slot) return NULL;
    if (slot->kind == AxsHomeBackdropGlassTestApertureGainMapInitFrame)
        return (IMP)AxsHomeBackdropGlassTestApertureGainMapInitWithFrame;
    if (slot->kind == AxsHomeBackdropGlassTestApertureGainMapLayout) {
        return imp_implementationWithBlock(^(__unsafe_unretained id object) {
            AxsHomeBackdropGlassTestApertureGainMapVoidIMP original =
                (AxsHomeBackdropGlassTestApertureGainMapVoidIMP)slot->original;
            original(object, slot->selector);
            if (!AxsHomeBackdropGlassTestApertureGainMapFeatureActive() ||
                AxsHomeBackdropGlassTestApertureGainMapDidAdjust || ![object isKindOfClass:UIView.class]) return;
            Class parentClass = NSClassFromString(@"_SBSystemApertureGainMapView");
            UIView *view = (UIView *)object;
            if (!parentClass || ![view.superview isMemberOfClass:parentClass]) return;
            CGAffineTransform transform = view.transform;
            transform.d = 0x1.028f5c28f5c29p+0;
            view.transform = transform;
            AxsHomeBackdropGlassTestApertureGainMapDidAdjust = YES;
        });
    }
    if (slot->kind == AxsHomeBackdropGlassTestApertureGainMapLayerClass) {
        return imp_implementationWithBlock(^Class(__unsafe_unretained id object) {
            AxsHomeBackdropGlassTestApertureGainMapClassIMP original =
                (AxsHomeBackdropGlassTestApertureGainMapClassIMP)slot->original;
            BOOL active = AxsHomeBackdropGlassTestApertureGainMapFeatureActive();
            Class result = active
                ? AxsHomeBackdropGlassTestApertureFakeGainMapLayer.class
                : original(object, slot->selector);
            return result;
        });
    }
    return imp_implementationWithBlock(^(__unsafe_unretained id object) {
        AxsHomeBackdropGlassTestApertureGainMapVoidIMP original =
            (AxsHomeBackdropGlassTestApertureGainMapVoidIMP)slot->original;
        original(object, slot->selector);
        if (AxsHomeBackdropGlassTestApertureGainMapFeatureActive()) {
            AxsHomeBackdropGlassTestApertureHideTransitionShadow(object);
        }
    });
}
static BOOL AxsHomeBackdropGlassTestApertureGainMapInstallOne(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot) {
    if (!slot || slot->installed) return slot && slot->installed;
    Class cls = objc_getClass(slot->className);
    if (!cls) return NO;
    SEL selector = sel_registerName(slot->selectorName);
    Class owner = slot->classMethod ? object_getClass(cls) : cls;
    Method method = slot->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
    if (!owner || !selector || !AxsHomeBackdropGlassTestApertureGainMapSignature(method, slot->kind)) return NO;
    const char *types = method_getTypeEncoding(method);
    IMP prior = method_getImplementation(method);
    if (!types || !prior) return NO;
    slot->owner = owner;
    slot->selector = selector;
    slot->original = prior;
    IMP replacement = AxsHomeBackdropGlassTestApertureGainMapReplacement(slot);
    if (!replacement) return NO;
    slot->replacement = replacement;
    (void)class_replaceMethod(owner, selector, replacement, types);
    Method installed = slot->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
    if (!installed || method_getImplementation(installed) != replacement) {
        if (slot->kind != AxsHomeBackdropGlassTestApertureGainMapInitFrame)
            imp_removeBlock(replacement);
        slot->replacement = NULL;
        slot->original = NULL;
        return NO;
    }
    slot->installed = YES;
    return YES;
}
void AxsHomeBackdropGlassTestInstallApertureGainMapHooks(void) {
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"] ||
        !AxsHomeBackdropGlassTestApertureGainMapFeatureActive()) return;
    for (NSUInteger index = 0; index < AxsHomeBackdropGlassTestApertureGainMapHookLimit; ++index) {
        AxsHomeBackdropGlassTestApertureGainMapHook *slot = &AxsHomeBackdropGlassTestApertureGainMapHooks[index];
        (void)AxsHomeBackdropGlassTestApertureGainMapInstallOne(slot);
    }
}
void AxsHomeBackdropGlassTestInstallApertureGainMapHooksEarly(void) {
    // UIKit asks +layerClass while each view creates its backing layer. Install
    // only this class-method hook synchronously, without reading preferences or
    // touching views, so the first live GainMap does not permanently retain a
    // pre-hook CAGainMapLayer. If the class is not registered yet, the normal
    // main-queue install below retries all hooks after SpringBoard launch.
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
    AxsHomeBackdropGlassTestApertureGainMapHook *slot =
        &AxsHomeBackdropGlassTestApertureGainMapHooks[2];
    (void)AxsHomeBackdropGlassTestApertureGainMapInstallOne(slot);
}
