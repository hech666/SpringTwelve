// Settings Collection TouchFlow gesture-panel glass. Uses the main dylib's
// generic panel host path; no settings-collection dylib or package is modified.
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import "AxsHomeBackdropGlassTestAppData.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#include <stdatomic.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);
typedef void (*AxsHomeBackdropGlassTestTouchFlowHook)(id, SEL);

static IMP AxsHomeBackdropGlassTestTouchFlowOriginalDidLoad;
static IMP AxsHomeBackdropGlassTestTouchFlowOriginalLayout;
static BOOL AxsHomeBackdropGlassTestTouchFlowInstalled;
static _Atomic(BOOL) AxsHomeBackdropGlassTestTouchFlowScheduled;

static BOOL AxsHomeBackdropGlassTestTouchFlowInSpringBoard(void) {
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"];
}

static UIVisualEffectView *AxsHomeBackdropGlassTestTouchFlowSheet(UIViewController *controller) {
    SEL selector = NSSelectorFromString(@"haoge_springtwelve_touchflow_sheet");
    if (!controller || ![controller respondsToSelector:selector]) return nil;
    id value = ((id (*)(id, SEL))objc_msgSend)(controller, selector);
    return [value isKindOfClass:UIVisualEffectView.class] ? (UIVisualEffectView *)value : nil;
}

static void AxsHomeBackdropGlassTestTouchFlowApply(UIViewController *controller) {
    if (!controller || !NSThread.isMainThread) return;
    UIVisualEffectView *sheet = AxsHomeBackdropGlassTestTouchFlowSheet(controller);
    if (sheet) AxsHomeBackdropGlassTestPanelGlassApplyGesture(sheet);
}

static void AxsHomeBackdropGlassTestTouchFlowDidLoad(id self, SEL _cmd) {
    ((AxsHomeBackdropGlassTestTouchFlowHook)AxsHomeBackdropGlassTestTouchFlowOriginalDidLoad)(self, _cmd);
    __weak id weakController = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        id controller = weakController;
        if (controller) AxsHomeBackdropGlassTestTouchFlowApply(controller);
    });
}

static void AxsHomeBackdropGlassTestTouchFlowDidLayout(id self, SEL _cmd) {
    ((AxsHomeBackdropGlassTestTouchFlowHook)AxsHomeBackdropGlassTestTouchFlowOriginalLayout)(self, _cmd);
    AxsHomeBackdropGlassTestTouchFlowApply(self);
}

static void AxsHomeBackdropGlassTestTouchFlowInstallHooks(void) {
    if (AxsHomeBackdropGlassTestTouchFlowInstalled || !AxsHomeBackdropGlassTestTouchFlowInSpringBoard()) return;
    Class cls = objc_getClass("HaogeSpringTwelveTouchFlowPanelController");
    if (!cls) return;
    SEL loadSelector = @selector(viewDidLoad);
    SEL layoutSelector = @selector(viewDidLayoutSubviews);
    Method loadMethod = class_getInstanceMethod(cls, loadSelector);
    Method layoutMethod = class_getInstanceMethod(cls, layoutSelector);
    if (!loadMethod || !layoutMethod) return;
    MSHookMessageEx(cls, loadSelector, (IMP)AxsHomeBackdropGlassTestTouchFlowDidLoad,
                    &AxsHomeBackdropGlassTestTouchFlowOriginalDidLoad);
    MSHookMessageEx(cls, layoutSelector, (IMP)AxsHomeBackdropGlassTestTouchFlowDidLayout,
                    &AxsHomeBackdropGlassTestTouchFlowOriginalLayout);
    AxsHomeBackdropGlassTestTouchFlowInstalled = YES;
}

static void AxsHomeBackdropGlassTestTouchFlowScheduleInstall(void) {
    if (AxsHomeBackdropGlassTestTouchFlowInstalled) return;
    if (atomic_exchange(&AxsHomeBackdropGlassTestTouchFlowScheduled, YES)) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        atomic_store(&AxsHomeBackdropGlassTestTouchFlowScheduled, NO);
        AxsHomeBackdropGlassTestTouchFlowInstallHooks();
    });
}

static void AxsHomeBackdropGlassTestTouchFlowImageAdded(const struct mach_header *header,
                                                        intptr_t slide) {
    (void)header; (void)slide;
    if (objc_getClass("HaogeSpringTwelveTouchFlowPanelController"))
        AxsHomeBackdropGlassTestTouchFlowScheduleInstall();
}

__attribute__((constructor)) static void AxsHomeBackdropGlassTestTouchFlowInitialize(void) {
    if (!AxsHomeBackdropGlassTestTouchFlowInSpringBoard()) return;
    _dyld_register_func_for_add_image(AxsHomeBackdropGlassTestTouchFlowImageAdded);
    AxsHomeBackdropGlassTestTouchFlowScheduleInstall();
    for (NSUInteger delay = 2; delay <= 10; delay += 3) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            AxsHomeBackdropGlassTestTouchFlowInstallHooks();
        });
    }
}
