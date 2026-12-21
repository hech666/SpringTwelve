//
//  KayokoHelper.m
//  Kayoko
//
//  Created by Alexandra Aurora Göttlicher
//

#import "KayokoHelper.h"
#import "KayokoAppTouchPolicy.h"
#import <substrate.h>
#import <os/log.h>
#import <libSandy.h>
#import "../../Manager/PasteboardManager.h"
#import "../../Manager/PasteboardItem.h"
#import "../../Preferences/NotificationKeys.h"
#import "../../Preferences/PreferenceKeys.h"
#import "../TapOutsideDismiss.h"
#import "KayokoDictationActivation.h"

static void load_preferences(void);
static void kayoko_helper_install_activation_hooks(void);
static void kayoko_helper_start_runtime(void);
static NSUInteger kayokoPasteRequestSerial;
static NSUInteger kayokoFocusGeneration;
// Main-thread state only; never use a Darwin visibility hint to reject App touches.
static KayokoAppTouchState kayokoTouchState;
static void kayoko_helper_reset_panel_state(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ kayoko_helper_reset_panel_state(); });
        return;
    }
    KayokoAppTouchReset(&kayokoTouchState);
}

#pragma mark - UIKeyboardAutocorrectionController class hooks

/**
 * Updates the prediction bar with the original or custom items.
 *
 * This method usage only works on iOS 14 or lower.
 *
 * @param textSuggestionList The list that is used to update the prediciton bar with.
 */
static void (* orig_UIKeyboardAutocorrectionController_setTextSuggestionList)(UIKeyboardAutocorrectionController* self, SEL _cmd, TIAutocorrectionList* textSuggestionList);
static void override_UIKeyboardAutocorrectionController_setTextSuggestionList(UIKeyboardAutocorrectionController* self, SEL _cmd, TIAutocorrectionList* textSuggestionList) {
    if (pfEnabled && pfActivationMethod == kActivationMethodPredictionBar && shouldShowCustomSuggestions) {
        orig_UIKeyboardAutocorrectionController_setTextSuggestionList(self, _cmd, createAutocorrectionList());
    } else {
        orig_UIKeyboardAutocorrectionController_setTextSuggestionList(self, _cmd, textSuggestionList);
    }
}

/**
 * Updates the prediction bar with the original or custom items.
 *
 * This method usage only works on iOS 15 or above.
 *
 * @param autoCorrectionList The list that is used to update the prediciton bar with.
 */
static void (* orig_UIKeyboardAutocorrectionController_setAutocorrectionList)(UIKeyboardAutocorrectionController* self, SEL _cmd, TIAutocorrectionList* autoCorrectionList);
static void override_UIKeyboardAutocorrectionController_setAutocorrectionList(UIKeyboardAutocorrectionController* self, SEL _cmd, TIAutocorrectionList* autoCorrectionList) {
    if (pfEnabled && pfActivationMethod == kActivationMethodPredictionBar && shouldShowCustomSuggestions) {
        orig_UIKeyboardAutocorrectionController_setAutocorrectionList(self, _cmd, createAutocorrectionList());
    } else {
        orig_UIKeyboardAutocorrectionController_setAutocorrectionList(self, _cmd, autoCorrectionList);
    }
}

/**
 * Creates a list with custom prediction bar items.
 *
 * Each item has Kayoko's package id set as its bundle identifier to identify them later on.
 *
 * @return The list of custom items.
 */
static TIAutocorrectionList* createAutocorrectionList() {
    NSArray* labels = @[@"历史记录", @"复制", @"粘贴"];
    NSMutableArray* candidates = [[NSMutableArray alloc] init];
    for (NSString* label in labels) {
        TIZephyrCandidate* candidate = [[objc_getClass("TIZephyrCandidate") alloc] init];
        [candidate setLabel:label];
        [candidate setFromBundleId:@"codes.aurora.kayoko"];
        [candidates addObject:candidate];
    }

    return [objc_getClass("TIAutocorrectionList") listWithAutocorrection:nil predictions:candidates emojiList:nil];
}

#pragma mark - UIPredictionViewController class hooks

/**
 * Handles the selection of a prediction bar item.
 *
 * @see createAutocorrectionList to learn how the items are identified.
 *
 * @param predictionView The prediction bar on which the item was selected.
 * @param candidate The item that was selected.
 */
static void (* orig_UIPredictionViewController_predictionView_didSelectCandidate)(UIPredictionViewController* self, SEL _cmd, TUIPredictionView* predictionView, TIZephyrCandidate* candidate);
static void override_UIPredictionViewController_predictionView_didSelectCandidate(UIPredictionViewController* self, SEL _cmd, TUIPredictionView* predictionView, TIZephyrCandidate* candidate) {
    if (pfEnabled && pfActivationMethod == kActivationMethodPredictionBar && [candidate respondsToSelector:@selector(fromBundleId)] && [[candidate fromBundleId] isEqualToString:@"codes.aurora.kayoko"]) {
        if ([[candidate label] isEqualToString:@"历史记录"]) {
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), (CFStringRef)kNotificationKeyCoreShow, nil, nil, YES);
        } else if ([[candidate label] isEqualToString:@"复制"]) {
            if (@available(iOS 15.0, *)) {
                UIKBInputDelegateManager* delegateManager = [[objc_getClass("UIKeyboardImpl") activeInstance] inputDelegateManager];
                UITextRange* range = [delegateManager selectedTextRange];
                NSString* text = [delegateManager textInRange:range];

                if (![text isEqualToString:@""]) {
                    PasteboardItem *item = [[PasteboardItem alloc] initWithBundleIdentifier:NSBundle.mainBundle.bundleIdentifier andContent:[text copy] withImageNamed:nil];
                    [[PasteboardManager sharedInstance] updatePasteboardWithItem:item fromHistoryWithKey:nil shouldAutoPaste:NO];
                }
            } else {
                id delegate = [[objc_getClass("UIKeyboardImpl") activeInstance] inputDelegate];
                UITextRange* range = [delegate selectedTextRange];
                NSString* text = [delegate textInRange:range];

                if (![text isEqualToString:@""]) {
                    PasteboardItem *item = [[PasteboardItem alloc] initWithBundleIdentifier:NSBundle.mainBundle.bundleIdentifier andContent:[text copy] withImageNamed:nil];
                    [[PasteboardManager sharedInstance] updatePasteboardWithItem:item fromHistoryWithKey:nil shouldAutoPaste:NO];
                }
            }
        } else if ([[candidate label] isEqualToString:@"粘贴"]) {
            paste();
        }
    } else {
        orig_UIPredictionViewController_predictionView_didSelectCandidate(self, _cmd, predictionView, candidate);
    }
}

/**
 * Makes the prediction bar always visible.
 *
 * @param delegate
 * @param inputViews
 *
 * @return Whether the prediction bar should be visible or not.
 */
static BOOL (*kayoko_helper_original_prediction_visibility)(UIPredictionViewController *, SEL, id, id);
static BOOL override_UIPredictionViewController_isVisibleForInputDelegate_inputViews(UIPredictionViewController* self, SEL _cmd, id delegate, id inputViews) {
    if (pfEnabled && pfActivationMethod == kActivationMethodPredictionBar) return YES;
    return kayoko_helper_original_prediction_visibility(self, _cmd, delegate, inputViews);
}

#pragma mark - UIKeyboardLayoutStar class hooks

/**
 * Updates the prediction bar with the custom items once the user entered the numeric keyboard.
 *
 * @param name The name of the keyplane that was switched to.
 */
static void (* orig_UIKeyboardLayoutStar_setKeyplaneName)(UIKeyboardLayoutStar* self, SEL _cmd, NSString* name);
static void override_UIKeyboardLayoutStar_setKeyplaneName(UIKeyboardLayoutStar* self, SEL _cmd, NSString* name) {
    orig_UIKeyboardLayoutStar_setKeyplaneName(self, _cmd, name);

    if (!pfEnabled || pfActivationMethod != kActivationMethodPredictionBar) return;
    shouldShowCustomSuggestions = [name isEqualToString:@"numbers-and-punctuation"] || [name isEqualToString:@"numbers-and-punctuation-alternate"];

    if (@available(iOS 15.0, *)) {
        [[[objc_getClass("UIKeyboardImpl") activeInstance] autocorrectionController] setAutocorrectionList:nil];
    } else {
        [[[objc_getClass("UIKeyboardImpl") activeInstance] autocorrectionController] setTextSuggestionList:nil];
    }
}

/**
 * Shows the history with the dictation button.
 *
 * This method usage only works on devices with the old keyboard.
 * The modern keyboard has a specific dictation icon on the so-called "Keyboard Dock".
 *
 * @param point
 *
 * @return The key that was pressed.
 */
static UIKBTree* (* orig_UIKeyboardLayoutStar_keyHitTest)(UIKeyboardLayoutStar* self, SEL _cmd, CGPoint point);
static UIKBTree* override_UIKeyboardLayoutStar_keyHitTest(UIKeyboardLayoutStar* self, SEL _cmd, CGPoint point) {
    UIKBTree* orig = orig_UIKeyboardLayoutStar_keyHitTest(self, _cmd, point);

    // Unset the original action and tell the core to show the history.
    if (kayoko_dictation_active() && [[orig name] isEqualToString:@"Dictation-Key"]) {
        [[orig properties] setValue:@(0) forKey:@"KBinteractionType"];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), (CFStringRef)kNotificationKeyCoreShow, nil, nil, YES);
    }

    return orig;
}

/**
 * Hides the history when they keyboard was dismissed, if the history is already visible.
 */
static void (* orig_UIKeyboardLayoutStar_didMoveToWindow)(UIKeyboardLayoutStar* self, SEL _cmd);
static void override_UIKeyboardLayoutStar_didMoveToWindow(UIKeyboardLayoutStar* self, SEL _cmd) {
    orig_UIKeyboardLayoutStar_didMoveToWindow(self, _cmd);
    if (self.window == nil) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), (CFStringRef)kNotificationKeyCoreHide, nil, nil, YES);
    }
}

#pragma mark - UIKeyboardImpl class hooks

/**
 * Notes that the app became active.
 *
 * Knowing that, we can prevent pasting from happening in apps that became inactive.
 */
static void (* orig_UIKeyboardImpl_applicationDidBecomeActive)(UIKeyboardImpl* self, SEL _cmd, BOOL didBecomeActive);
static void override_UIKeyboardImpl_applicationDidBecomeActive(UIKeyboardImpl* self, SEL _cmd, BOOL didBecomeActive) {
    orig_UIKeyboardImpl_applicationDidBecomeActive(self, _cmd, didBecomeActive);
    applicationIsInForeground = YES;
    load_preferences();
    kayoko_helper_install_activation_hooks();
}

/**
 * Notes that the app became inactive.
 *
 * @see applicationDidBecomeActive why to save the state of an app.
 */
static void (* orig_UIKeyboardImpl_applicationWillResignActive)(UIKeyboardImpl* self, SEL _cmd, BOOL willResignActive);
static void override_UIKeyboardImpl_applicationWillResignActive(UIKeyboardImpl* self, SEL _cmd, BOOL willResignActive) {
    orig_UIKeyboardImpl_applicationWillResignActive(self, _cmd, willResignActive);
    applicationIsInForeground = NO;
    kayoko_helper_reset_panel_state();
    ++kayokoFocusGeneration;
    ++kayokoPasteRequestSerial;
}

#pragma mark - Notification callbacks

/**
 * Pastes the last copied item from the history.
 */
static void paste() {
    if (!applicationIsInForeground || !pfEnabled) return;
    NSUInteger request = ++kayokoPasteRequestSerial;
    NSUInteger focus = kayokoFocusGeneration;
    CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
    UIKeyboardImpl *keyboard = [objc_getClass("UIKeyboardImpl") activeInstance];
    id input = keyboard.inputDelegate;
    [[PasteboardManager sharedInstance] prepareForPasteWithCompletion:^(BOOL ready) {
        if (!ready || !pfEnabled || !applicationIsInForeground || request != kayokoPasteRequestSerial || focus != kayokoFocusGeneration || CFAbsoluteTimeGetCurrent() - started > 2.0) return;
        if ([objc_getClass("UIKeyboardImpl") activeInstance] != keyboard || keyboard.inputDelegate != input) return;
        [[UIApplication sharedApplication] sendAction:@selector(paste:) to:nil from:nil forEvent:nil];
    }];
}

static void kayoko_helper_paste_requested(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{
        // The Core posts only after its single clipboard write has returned.
        // Do not probe or restore the clipboard again on the App's main thread.
        ++kayokoPasteRequestSerial;
        if (pfAutomaticallyPaste && pfEnabled && applicationIsInForeground)
            [[UIApplication sharedApplication] sendAction:@selector(paste:) to:nil from:nil forEvent:nil];
    });
}

#pragma mark - Tap outside to dismiss

/**
 * App-side visibility is a hint and is cleared on the Core hide acknowledgement.
 * Keep it set throughout the hide animation so repeated hitTest calls for the
 * same outside tap cannot leak the dismissal gesture through to the App.
 */
static UIView* (* orig_UIWindow_hitTest)(UIWindow* self, SEL _cmd, CGPoint point, UIEvent* event);
static UIView* override_UIWindow_hitTest(UIWindow* self, SEL _cmd, CGPoint point, UIEvent* event) {
    UIView* result = orig_UIWindow_hitTest(self, _cmd, point, event);
    if (kayokoTouchState.panelVisible) {
        BOOL active = applicationIsInForeground && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        UIScreen *screen = self.screen;
        BOOL outside = NO;
        if (screen == UIScreen.mainScreen) {
            CGPoint screenPoint = [self convertPoint:point toCoordinateSpace:screen.coordinateSpace];
            CGRect panelFrame = KayokoTapOutsidePanelFrame(screen.bounds, kKayokoPanelHeight);
            outside = KayokoTapOutsideShouldDismiss(panelFrame, screenPoint);
        }
        KayokoAppTouchDecision decision = KayokoAppTouchRequestHide(&kayokoTouchState, pfEnabled, active, outside);
        if (decision == KayokoAppTouchDismiss) {
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), (CFStringRef)kNotificationKeyCoreHideOutside, nil, nil, YES);
        }
        if (decision != KayokoAppTouchPass) {
            return nil; // Consume outside touches until Core confirms the panel is hidden.
        }
    }
    return result;
}

static void kayoko_helper_history_changed(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    [[PasteboardManager sharedInstance] reloadHistoryAsync];
}

static void kayoko_helper_panel_did_show(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{
        BOOL active = applicationIsInForeground && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        KayokoAppTouchDidShow(&kayokoTouchState, pfEnabled, active);
    });
}

static void kayoko_helper_panel_did_hide(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{ kayoko_helper_reset_panel_state(); });
}

#pragma mark - Preferences

/**
 * Loads the user's preferences.
 */
static void load_preferences(void) {
    // Obtain sandbox access before opening the preferences file.
    libSandy_applyProfile("Kayoko");
    preferences = [[NSUserDefaults alloc] initWithSuiteName:kPreferencesIdentifier];
    [preferences synchronize];

#if defined(THEOS_PACKAGE_SCHEME_ROOTHIDE)
    NSString *path = ROOT_PATH_NS(@"/var/mobile/Library/Preferences/codes.aurora.kayoko.preferences.plist");
#else
    NSString *path = @"/var/mobile/Library/Preferences/codes.aurora.kayoko.preferences.plist";
#endif
    NSDictionary *snapshot = [NSDictionary dictionaryWithContentsOfFile:path];
    id enabled = snapshot[kPreferenceKeyEnabled];
    if (![enabled respondsToSelector:@selector(boolValue)])
        enabled = [preferences objectForKey:kPreferenceKeyEnabled];
    if (![enabled respondsToSelector:@selector(boolValue)]) {
        pfEnabled = NO;
        return;
    }
    id activation = snapshot[kPreferenceKeyActivationMethod];
    if (![activation respondsToSelector:@selector(unsignedIntegerValue)])
        activation = [preferences objectForKey:kPreferenceKeyActivationMethod];
    id automatic = snapshot[kPreferenceKeyAutomaticallyPaste];
    if (![automatic respondsToSelector:@selector(boolValue)])
        automatic = [preferences objectForKey:kPreferenceKeyAutomaticallyPaste];
    pfEnabled = [enabled respondsToSelector:@selector(boolValue)] ? [enabled boolValue] : NO;
    pfActivationMethod = [activation respondsToSelector:@selector(unsignedIntegerValue)] ? [activation unsignedIntegerValue] : kPreferenceKeyActivationMethodDefaultValue;
    if (pfActivationMethod != kActivationMethodDictationKey) pfActivationMethod = kActivationMethodPredictionBar;
    pfAutomaticallyPaste = [automatic respondsToSelector:@selector(boolValue)] ? [automatic boolValue] : kPreferenceKeyAutomaticallyPasteDefaultValue;
}

static void kayoko_helper_preferences_changed(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{
        load_preferences();
        if (pfEnabled) kayoko_helper_start_runtime();
        else kayoko_helper_reset_panel_state();
    });
}

static BOOL kayoko_helper_prediction_installed;
static BOOL kayoko_helper_legacy_key_installed;
static void kayoko_helper_install_activation_hooks(void) {
    if (pfEnabled && pfActivationMethod == kActivationMethodPredictionBar && !kayoko_helper_prediction_installed) {
        Class autocorrection = objc_getClass("UIKeyboardAutocorrectionController");
        Class prediction = objc_getClass("UIPredictionViewController");
        Class layout = objc_getClass("UIKeyboardLayoutStar");
        SEL setList;
        if (@available(iOS 15.0, *)) setList = @selector(setAutocorrectionList:);
        else setList = @selector(setTextSuggestionList:);
        SEL visibility = @selector(isVisibleForInputDelegate:inputViews:);
        SEL selection = @selector(predictionView:didSelectCandidate:);
        if (autocorrection && prediction && layout &&
            class_getInstanceMethod(autocorrection, setList) &&
            class_getInstanceMethod(prediction, visibility) &&
            class_getInstanceMethod(layout, @selector(setKeyplaneName:)) &&
            class_getInstanceMethod(prediction, selection)) {
            if (@available(iOS 15.0, *)) {
                MSHookMessageEx(autocorrection, setList,
                    (IMP)&override_UIKeyboardAutocorrectionController_setAutocorrectionList,
                    (IMP *)&orig_UIKeyboardAutocorrectionController_setAutocorrectionList);
            } else {
                MSHookMessageEx(autocorrection, setList,
                    (IMP)&override_UIKeyboardAutocorrectionController_setTextSuggestionList,
                    (IMP *)&orig_UIKeyboardAutocorrectionController_setTextSuggestionList);
            }
            MSHookMessageEx(prediction, visibility,
                (IMP)&override_UIPredictionViewController_isVisibleForInputDelegate_inputViews,
                (IMP *)&kayoko_helper_original_prediction_visibility);
            MSHookMessageEx(layout, @selector(setKeyplaneName:),
                (IMP)&override_UIKeyboardLayoutStar_setKeyplaneName,
                (IMP *)&orig_UIKeyboardLayoutStar_setKeyplaneName);
            MSHookMessageEx(prediction, selection,
                (IMP)&override_UIPredictionViewController_predictionView_didSelectCandidate,
                (IMP *)&orig_UIPredictionViewController_predictionView_didSelectCandidate);
            kayoko_helper_prediction_installed = YES;
        }
    }
    if (pfEnabled && pfActivationMethod == kActivationMethodDictationKey) {
        kayoko_dictation_install_hooks();
        Class layout = objc_getClass("UIKeyboardLayoutStar");
        SEL hit = @selector(keyHitTest:);
        if (!kayoko_helper_legacy_key_installed && layout && class_getInstanceMethod(layout, hit)) {
            MSHookMessageEx(layout, hit, (IMP)&override_UIKeyboardLayoutStar_keyHitTest, (IMP *)&orig_UIKeyboardLayoutStar_keyHitTest);
            kayoko_helper_legacy_key_installed = YES;
        }
    }
}

static BOOL kayoko_helper_runtime_installed;
static BOOL kayoko_helper_preferences_observer_installed;
static NSUInteger kayoko_helper_start_attempts;

static void kayoko_helper_start_runtime(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ kayoko_helper_start_runtime(); });
        return;
    }
    if (!pfEnabled || kayoko_helper_runtime_installed) return;

    Class window = objc_getClass("UIWindow");
    Class keyboardLayout = objc_getClass("UIKeyboardLayoutStar");
    Class keyboard = objc_getClass("UIKeyboardImpl");
    SEL hitTest = @selector(hitTest:withEvent:);
    SEL didMove = @selector(didMoveToWindow);
    SEL didBecomeActive = @selector(applicationDidBecomeActive:);
    SEL willResignActive = @selector(applicationWillResignActive:);
    if (!window || !keyboardLayout || !keyboard ||
        !class_getInstanceMethod(window, hitTest) ||
        !class_getInstanceMethod(keyboardLayout, didMove) ||
        !class_getInstanceMethod(keyboard, didBecomeActive) ||
        !class_getInstanceMethod(keyboard, willResignActive)) {
        if (kayoko_helper_start_attempts++ < 30) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                dispatch_get_main_queue(), ^{ kayoko_helper_start_runtime(); });
        }
        return;
    }

    kayoko_helper_install_activation_hooks();
    MSHookMessageEx(window, hitTest, (IMP)&override_UIWindow_hitTest, (IMP *)&orig_UIWindow_hitTest);
    MSHookMessageEx(keyboardLayout, didMove, (IMP)&override_UIKeyboardLayoutStar_didMoveToWindow,
        (IMP *)&orig_UIKeyboardLayoutStar_didMoveToWindow);
    MSHookMessageEx(keyboard, didBecomeActive, (IMP)&override_UIKeyboardImpl_applicationDidBecomeActive,
        (IMP *)&orig_UIKeyboardImpl_applicationDidBecomeActive);
    MSHookMessageEx(keyboard, willResignActive, (IMP)&override_UIKeyboardImpl_applicationWillResignActive,
        (IMP *)&orig_UIKeyboardImpl_applicationWillResignActive);

    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        kayoko_helper_panel_did_show, (CFStringRef)kNotificationKeyPanelDidShow, NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        kayoko_helper_panel_did_hide, (CFStringRef)kNotificationKeyPanelDidHide, NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    [[PasteboardManager sharedInstance] reloadHistoryAsync];
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        kayoko_helper_history_changed, (CFStringRef)kNotificationKeyCoreReload, NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        kayoko_helper_paste_requested, (CFStringRef)kNotificationKeyHelperPaste, NULL,
        (CFNotificationSuspensionBehavior)kNilOptions);
    kayoko_helper_runtime_installed = YES;
    os_log(os_log_create("codes.aurora.kayoko", "helper"),
        "KayokoHelperRuntime installed activation=%{public}lu",
        (unsigned long)pfActivationMethod);
}

#pragma mark - Constructor

__attribute((constructor)) static void kayoko_helper_initialize() {
    // Keep the upstream helper's SpringBoard support for system-keyboard cases.
    load_preferences();
    if (![NSProcessInfo processInfo]) return;

    NSString *processName = NSProcessInfo.processInfo.processName;
    BOOL isSpringBoard = [processName isEqualToString:@"SpringBoard"];
    NSArray *args = NSProcessInfo.processInfo.arguments;
    NSString *executablePath = args.count ? args[0] : nil;
    NSString *executableName = executablePath.lastPathComponent ?: @"";
    BOOL isApplication = executablePath.length > 0 &&
        ([executablePath rangeOfString:@"/Application/"].location != NSNotFound ||
         [executablePath rangeOfString:@"/Applications/"].location != NSNotFound);
    BOOL isFileProvider = [executableName.lowercaseString rangeOfString:@"fileprovider"].location != NSNotFound;
    BOOL skip = [executableName isEqualToString:@"AdSheet"] ||
                [executableName isEqualToString:@"CoreAuthUI"] ||
                [executableName isEqualToString:@"InCallService"] ||
                [executableName isEqualToString:@"MessagesNotificationViewService"] ||
                [executablePath rangeOfString:@".appex/"].location != NSNotFound;
    BOOL shouldLoad = isSpringBoard || (isApplication && !isFileProvider && !skip);
    os_log(os_log_create("codes.aurora.kayoko", "helper"),
        "KayokoHelperStartup allowed=%{public}d enabled=%{public}d", shouldLoad, pfEnabled);
    if (!shouldLoad) return;

    if (!kayoko_helper_preferences_observer_installed) {
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            kayoko_helper_preferences_changed, (CFStringRef)kNotificationKeyPreferencesReload,
            NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        kayoko_helper_preferences_observer_installed = YES;
    }
    if (pfEnabled) kayoko_helper_start_runtime();
}
