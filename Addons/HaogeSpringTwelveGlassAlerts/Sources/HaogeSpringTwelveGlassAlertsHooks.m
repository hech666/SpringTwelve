#import "HaogeSpringTwelveGlassAlertsShared.h"
#import "HaogeSpringTwelveGlassAlertsOverlay.h"
#import "HaogeSpringTwelveGlassAlertsRemote.h"
#include <string.h>
#include <stdint.h>
// The iOS SDK omits this libSystem export; original import: _proc_name.
extern int proc_name(int pid, void *buffer, uint32_t buffersize);

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

static char HaogeSpringTwelveGlassAlertsOverlayStorage;
static char HaogeSpringTwelveGlassAlertsRebuildQueuedStorage;
static char HaogeSpringTwelveGlassAlertsRemoteQueuedStorage;

static HaogeSpringTwelveGlassAlertsOverlayView *HaogeSpringTwelveGlassAlertsOverlay(UIAlertController *alert) {
    return objc_getAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsOverlayStorage);
}

// Original arm64 0x1753c. Only descendants are tested, as in the binary.
static BOOL HaogeSpringTwelveGlassAlertsContainsRemoteContent(UIViewController *controller) {
    for (UIViewController *child in controller.childViewControllers) {
        if ([NSStringFromClass(child.class) hasPrefix:@"_SBSUICFUserNotificationContent"] ||
            HaogeSpringTwelveGlassAlertsContainsRemoteContent(child)) return YES;
    }
    return NO;
}

static BOOL HaogeSpringTwelveGlassAlertsOriginatesFromSharingd(UIAlertController *alert) {
    if (!HaogeSpringTwelveGlassAlertsIsSpringBoard()) return NO;
    Class controllerClass = NSClassFromString(@"_SBAlertController");
    Class itemClass = NSClassFromString(@"SBUserNotificationAlert");
    SEL selector = NSSelectorFromString(@"alertItem");
    if (!controllerClass || !itemClass || ![alert isKindOfClass:controllerClass] ||
        ![alert respondsToSelector:selector]) return NO;
    id item = ((id (*)(id, SEL))objc_msgSend)(alert, selector);
    if (![item isKindOfClass:itemClass]) return NO;
    Ivar ivar = class_getInstanceVariable(itemClass, "_originatingPID");
    if (!ivar || strcmp(ivar_getTypeEncoding(ivar), @encode(int)) != 0) return NO;
    pid_t pid = 0;
    memcpy(&pid, (const uint8_t *)(__bridge const void *)item + ivar_getOffset(ivar), sizeof(pid));
    if (pid < 1) return NO;
    char name[256] = {0};
    return proc_name(pid, name, sizeof(name)) > 0 && strcmp(name, "sharingd") == 0;
}

// Original arm64 0x16bd0. Enabled is fixed YES; no legacy preference is read.
static BOOL HaogeSpringTwelveGlassAlertsSupportsOrdinary(UIAlertController *alert) {
    if (!alert) return NO;
    if (HaogeSpringTwelveGlassAlertsIsNiceCaller(alert) && !HaogeSpringTwelveGlassAlertsNiceCallerCollection(alert)) return NO;
    NSString *process = NSProcessInfo.processInfo.processName;
    if (HaogeSpringTwelveGlassAlertsOriginatesFromSharingd(alert) || [process isEqualToString:@"InCallService"] ||
        [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.InCallService"] ||
        HaogeSpringTwelveGlassAlertsContainsRemoteContent(alert)) return NO;
    if ((NSUInteger)alert.preferredStyle >= 2 || NSProcessInfo.processInfo.operatingSystemVersion.majorVersion > 25) return NO;
    for (UIAlertAction *action in alert.actions) {
        // A box must exist even for a nil native handler. Missing capture is not
        // permission to dismiss an action without forwarding its native behavior.
        if (!objc_getAssociatedObject(action, HaogeSpringTwelveGlassAlertsHandlerKey) || action.title.length == 0) return NO;
        SEL content = NSSelectorFromString(@"_contentViewController");
        if ([action respondsToSelector:content] && ((id (*)(id, SEL))objc_msgSend)(action, content)) return NO;
    }
    return YES;
}

// Original arm64 0x18a34. Remove only this reconstruction's own view/state.
void HaogeSpringTwelveGlassAlertsRemoveOverlay(UIAlertController *alert) {
    if (!alert) return;
    HaogeSpringTwelveGlassAlertsOverlayView *overlay = HaogeSpringTwelveGlassAlertsOverlay(alert);
    [overlay haoge_springtwelve_glassalerts_restoreNiceCallerCollection];
    [overlay removeFromSuperview];
    objc_setAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsOverlayStorage, nil, OBJC_ASSOCIATION_ASSIGN);
    UIView *native = alert.view;
    native.hidden = NO;
    native.alpha = 1;
    [native.superview bringSubviewToFront:native];
}

// Original arm64 0x18544: sibling of native alert, not a child of hidden view.
static HaogeSpringTwelveGlassAlertsOverlayView *HaogeSpringTwelveGlassAlertsInstallOverlay(UIAlertController *alert, BOOL animated) {
    if (!HaogeSpringTwelveGlassAlertsSupportsOrdinary(alert)) {
        HaogeSpringTwelveGlassAlertsRemoveOverlay(alert);
        return nil;
    }
    UIView *container = alert.presentationController.containerView ?: alert.view.superview;
    if (!container) return nil;
    HaogeSpringTwelveGlassAlertsOverlayView *overlay = HaogeSpringTwelveGlassAlertsOverlay(alert);
    if (!overlay) {
        overlay = [[HaogeSpringTwelveGlassAlertsOverlayView alloc] initWithAlertController:alert];
        objc_setAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsOverlayStorage, overlay, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    BOOL moved = overlay.superview != container;
    if (moved) {
        [overlay removeFromSuperview];
        [container addSubview:overlay];
        [NSLayoutConstraint activateConstraints:@[
            [overlay.topAnchor constraintEqualToAnchor:container.topAnchor],
            [overlay.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
            [overlay.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
            [overlay.bottomAnchor constraintEqualToAnchor:container.bottomAnchor]]];
    }
    alert.view.alpha = 0;
    alert.view.hidden = YES;
    [container bringSubviewToFront:overlay];
    if (moved) [overlay haoge_springtwelve_glassalerts_prepareForPresentationAnimated:animated];
    return overlay;
}

// Original arm64 0x18df4/0x18ef0: coalesced, weak remote update.
static void HaogeSpringTwelveGlassAlertsScheduleRemote(UIAlertController *alert) {
    if (!HaogeSpringTwelveGlassAlertsIsRemoteAlert(alert) || objc_getAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsRemoteQueuedStorage)) return;
    objc_setAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsRemoteQueuedStorage, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIAlertController *weakAlert = alert;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIAlertController *current = weakAlert;
        if (!current) return;
        objc_setAssociatedObject(current, &HaogeSpringTwelveGlassAlertsRemoteQueuedStorage, nil, OBJC_ASSOCIATION_ASSIGN);
        if (current.isViewLoaded && current.view.window && HaogeSpringTwelveGlassAlertsIsRemoteAlert(current) &&
            !HaogeSpringTwelveGlassAlertsRemoteIsDismissing(current)) {
            [current.view setNeedsLayout];
            (void)HaogeSpringTwelveGlassAlertsInstallRemote(current);
        }
    });
}

// Original arm64 0x19048/0x19154: coalesced rebuild only for existing overlay.
static void HaogeSpringTwelveGlassAlertsScheduleRebuild(UIAlertController *alert) {
    if (!HaogeSpringTwelveGlassAlertsOverlay(alert) || objc_getAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsRebuildQueuedStorage)) return;
    objc_setAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsRebuildQueuedStorage, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    dispatch_async(dispatch_get_main_queue(), ^{
        objc_setAssociatedObject(alert, &HaogeSpringTwelveGlassAlertsRebuildQueuedStorage, nil, OBJC_ASSOCIATION_ASSIGN);
        HaogeSpringTwelveGlassAlertsOverlayView *overlay = HaogeSpringTwelveGlassAlertsOverlay(alert);
        if (overlay) {
            if (HaogeSpringTwelveGlassAlertsSupportsOrdinary(alert)) [overlay haoge_springtwelve_glassalerts_rebuildContent];
            else HaogeSpringTwelveGlassAlertsRemoveOverlay(alert);
        }
    });
}

static UIAlertAction *(*HaogeSpringTwelveGlassAlertsOriginalCreateAction)(id, SEL, NSString *, UIAlertActionStyle, void (^)(UIAlertAction *));
static void (*HaogeSpringTwelveGlassAlertsOriginalSetEnabled)(id, SEL, BOOL);
static void (*HaogeSpringTwelveGlassAlertsOriginalViewDidLoad)(id, SEL);
static void (*HaogeSpringTwelveGlassAlertsOriginalViewWillAppear)(id, SEL, BOOL);
static void (*HaogeSpringTwelveGlassAlertsOriginalViewDidAppear)(id, SEL, BOOL);
static void (*HaogeSpringTwelveGlassAlertsOriginalViewDidLayout)(id, SEL);
static void (*HaogeSpringTwelveGlassAlertsOriginalPreferredSize)(id, SEL, id);
static void (*HaogeSpringTwelveGlassAlertsOriginalTraits)(id, SEL, id);
static void (*HaogeSpringTwelveGlassAlertsOriginalViewWillDisappear)(id, SEL, BOOL);
static void (*HaogeSpringTwelveGlassAlertsOriginalViewDidDisappear)(id, SEL, BOOL);
static void (*HaogeSpringTwelveGlassAlertsOriginalAddAction)(id, SEL, id);
static void (*HaogeSpringTwelveGlassAlertsOriginalAddTextField)(id, SEL, id);
static void (*HaogeSpringTwelveGlassAlertsOriginalSetPreferredAction)(id, SEL, id);
static void (*HaogeSpringTwelveGlassAlertsOriginalSetMessage)(id, SEL, id);
static void (*HaogeSpringTwelveGlassAlertsOriginalSetTitle)(id, SEL, id);

static UIAlertAction *HaogeSpringTwelveGlassAlertsCreateAction(id cls, SEL cmd, NSString *title, UIAlertActionStyle style, void (^handler)(UIAlertAction *)) {
    UIAlertAction *action = HaogeSpringTwelveGlassAlertsOriginalCreateAction(cls, cmd, title, style, handler);
    HaogeSpringTwelveGlassAlertsActionHandlerBox *box = [HaogeSpringTwelveGlassAlertsActionHandlerBox new];
    box.handler = handler;
    objc_setAssociatedObject(action, HaogeSpringTwelveGlassAlertsHandlerKey, box, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return action;
}
static void HaogeSpringTwelveGlassAlertsSetEnabled(UIAlertAction *action, SEL cmd, BOOL enabled) {
    HaogeSpringTwelveGlassAlertsOriginalSetEnabled(action, cmd, enabled);
    UIButton *button = objc_getAssociatedObject(action, HaogeSpringTwelveGlassAlertsActionButtonKey);
    button.enabled = enabled;
}
static void HaogeSpringTwelveGlassAlertsViewDidLoad(UIAlertController *alert, SEL cmd) {
    HaogeSpringTwelveGlassAlertsOriginalViewDidLoad(alert, cmd);
    if (HaogeSpringTwelveGlassAlertsIsRemoteAlert(alert)) {
        alert.view.hidden = NO;
        alert.view.alpha = 1;
    } else if (HaogeSpringTwelveGlassAlertsSupportsOrdinary(alert)) {
        alert.view.alpha = 0;
        alert.view.hidden = YES;
    }
}
static void HaogeSpringTwelveGlassAlertsViewWillAppear(UIAlertController *alert, SEL cmd, BOOL animated) {
    HaogeSpringTwelveGlassAlertsOriginalViewWillAppear(alert, cmd, animated);
    if (HaogeSpringTwelveGlassAlertsIsRemoteAlert(alert)) { HaogeSpringTwelveGlassAlertsInstallRemote(alert); return; }
    if (HaogeSpringTwelveGlassAlertsSupportsOrdinary(alert)) {
        alert.view.alpha = 0;
        alert.view.hidden = YES;
    }
    HaogeSpringTwelveGlassAlertsInstallOverlay(alert, animated);
}
static void HaogeSpringTwelveGlassAlertsViewDidAppear(UIAlertController *alert, SEL cmd, BOOL animated) {
    HaogeSpringTwelveGlassAlertsOriginalViewDidAppear(alert, cmd, animated);
    if (HaogeSpringTwelveGlassAlertsIsRemoteAlert(alert)) { HaogeSpringTwelveGlassAlertsInstallRemote(alert); return; }
    if (HaogeSpringTwelveGlassAlertsInstallOverlay(alert, animated)) {
        UITextField *first = alert.textFields.firstObject;
        if (first && !first.isFirstResponder) [first becomeFirstResponder];
    }
}
static void HaogeSpringTwelveGlassAlertsViewDidLayout(UIAlertController *alert, SEL cmd) {
    HaogeSpringTwelveGlassAlertsOriginalViewDidLayout(alert, cmd);
    if (HaogeSpringTwelveGlassAlertsIsRemoteAlert(alert)) { HaogeSpringTwelveGlassAlertsInstallRemote(alert); return; }
    HaogeSpringTwelveGlassAlertsOverlayView *overlay = HaogeSpringTwelveGlassAlertsInstallOverlay(alert, YES);
    if (overlay.superview) {
        alert.view.alpha = 0;
        alert.view.hidden = YES;
        [overlay.superview bringSubviewToFront:overlay];
    }
}
static void HaogeSpringTwelveGlassAlertsPreferredSize(UIAlertController *alert, SEL cmd, id child) {
    HaogeSpringTwelveGlassAlertsOriginalPreferredSize(alert, cmd, child);
    HaogeSpringTwelveGlassAlertsScheduleRemote(alert);
}
static void HaogeSpringTwelveGlassAlertsTraits(UIAlertController *alert, SEL cmd, UITraitCollection *previous) {
    HaogeSpringTwelveGlassAlertsOriginalTraits(alert, cmd, previous);
    HaogeSpringTwelveGlassAlertsScheduleRemote(alert);
}
static void HaogeSpringTwelveGlassAlertsViewWillDisappear(UIAlertController *alert, SEL cmd, BOOL animated) {
    HaogeSpringTwelveGlassAlertsBeginRemoteDismissal(alert);
    [HaogeSpringTwelveGlassAlertsOverlay(alert) haoge_springtwelve_glassalerts_prepareForDismissalAnimated:animated];
    HaogeSpringTwelveGlassAlertsOriginalViewWillDisappear(alert, cmd, animated);
}
static void HaogeSpringTwelveGlassAlertsViewDidDisappear(UIAlertController *alert, SEL cmd, BOOL animated) {
    HaogeSpringTwelveGlassAlertsOriginalViewDidDisappear(alert, cmd, animated);
    HaogeSpringTwelveGlassAlertsRestoreRemote(alert);
    HaogeSpringTwelveGlassAlertsOverlayView *overlay = HaogeSpringTwelveGlassAlertsOverlay(alert);
    [overlay haoge_springtwelve_glassalerts_restoreNiceCallerCollection];
    [overlay removeFromSuperview];
    // Original retains the overlay association for reuse by the same alert.
    alert.view.hidden = NO;
    alert.view.alpha = 1;
}
static void HaogeSpringTwelveGlassAlertsAddAction(UIAlertController *alert, SEL cmd, UIAlertAction *action) {
    HaogeSpringTwelveGlassAlertsOriginalAddAction(alert, cmd, action);
    HaogeSpringTwelveGlassAlertsScheduleRemote(alert);
    HaogeSpringTwelveGlassAlertsScheduleRebuild(alert);
}
static void HaogeSpringTwelveGlassAlertsAddTextField(UIAlertController *alert, SEL cmd, void (^handler)(UITextField *)) {
    HaogeSpringTwelveGlassAlertsOriginalAddTextField(alert, cmd, handler);
    HaogeSpringTwelveGlassAlertsScheduleRebuild(alert);
}
static void HaogeSpringTwelveGlassAlertsSetPreferredAction(UIAlertController *alert, SEL cmd, UIAlertAction *action) {
    HaogeSpringTwelveGlassAlertsOriginalSetPreferredAction(alert, cmd, action);
    HaogeSpringTwelveGlassAlertsScheduleRemote(alert);
    HaogeSpringTwelveGlassAlertsScheduleRebuild(alert);
}
static void HaogeSpringTwelveGlassAlertsSetMessage(UIAlertController *alert, SEL cmd, NSString *message) {
    HaogeSpringTwelveGlassAlertsOriginalSetMessage(alert, cmd, message);
    HaogeSpringTwelveGlassAlertsScheduleRemote(alert);
    HaogeSpringTwelveGlassAlertsScheduleRebuild(alert);
}
static void HaogeSpringTwelveGlassAlertsSetTitle(UIAlertController *alert, SEL cmd, NSString *title) {
    HaogeSpringTwelveGlassAlertsOriginalSetTitle(alert, cmd, title);
    HaogeSpringTwelveGlassAlertsScheduleRemote(alert);
    HaogeSpringTwelveGlassAlertsScheduleRebuild(alert);
}

static void HaogeSpringTwelveGlassAlertsHook(Class cls, NSString *name, IMP replacement, IMP *original) {
    SEL selector = NSSelectorFromString(name);
    if (cls && class_getInstanceMethod(cls, selector)) MSHookMessageEx(cls, selector, replacement, original);
}

void HaogeSpringTwelveGlassAlertsInstallHooks(void) {
    @autoreleasepool {
        // Keep the source plugin's SpringBoard process and OS guards.
        // Installation is explicitly deferred until SpringBoard has launched.
        if (!HaogeSpringTwelveGlassAlertsIsSpringBoard() || NSProcessInfo.processInfo.operatingSystemVersion.majorVersion > 25) return;
        Class alerts = UIAlertController.class;
        Class actions = UIAlertAction.class;
#define HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(cls, selector, name) HaogeSpringTwelveGlassAlertsHook(cls, @selector, (IMP)HaogeSpringTwelveGlassAlerts##name, (IMP *)&HaogeSpringTwelveGlassAlertsOriginal##name)
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(object_getClass(actions), "actionWithTitle:style:handler:", CreateAction);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(actions, "setEnabled:", SetEnabled);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "viewDidLoad", ViewDidLoad);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "viewWillAppear:", ViewWillAppear);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "viewDidAppear:", ViewDidAppear);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "viewDidLayoutSubviews", ViewDidLayout);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "preferredContentSizeDidChangeForChildContentContainer:", PreferredSize);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "traitCollectionDidChange:", Traits);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "viewWillDisappear:", ViewWillDisappear);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "viewDidDisappear:", ViewDidDisappear);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "addAction:", AddAction);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "addTextFieldWithConfigurationHandler:", AddTextField);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "setPreferredAction:", SetPreferredAction);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "setMessage:", SetMessage);
        HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK(alerts, "setTitle:", SetTitle);
#undef HAOGE_SPRINGTWELVE_GLASSALERTS_HOOK
    }
}
