#import "HaogeSpringTwelveBatteryFeature.h"
#import "HaogeSpringTwelveBatteryConfig.h"
#import "HaogeSpringTwelvePreferences.h"
#import "HaogeSpringTwelveBatteryHooks.h"
#import "HaogeSpringTwelveBatteryInfo.h"
#import "HaogeSpringTwelveBatteryPolicy.h"
#import "HaogeSpringTwelveBatterySystemInfo.h"
#import "HaogeSpringTwelveBatteryOverlay.h"
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>

static BOOL haoge_springtwelve_battery_running;
static BOOL haoge_springtwelve_battery_sampling;
static NSUInteger haoge_springtwelve_battery_generation;
static NSTimer *haoge_springtwelve_battery_refreshTimer;
static HaogeSpringTwelveBatteryOverlay *haoge_springtwelve_battery_overlay;
static dispatch_queue_t haoge_springtwelve_battery_sampleQueue;
static BOOL haoge_springtwelve_battery_originalMonitoring;
static BOOL haoge_springtwelve_battery_monitoringChanged;
static BOOL haoge_springtwelve_battery_endingPresentation;
static BOOL haoge_springtwelve_battery_protectedDataRevoked;
static BOOL haoge_springtwelve_battery_darwinRegistered;
static char haoge_springtwelve_battery_darwinIdentity;
static NSMutableArray<id> *haoge_springtwelve_battery_observers;

static BOOL haoge_springtwelve_battery_boolMethod(Method method) {
    if (!method || method_getNumberOfArguments(method) != 2) return NO;
    char result[8] = {0}, selfType[8] = {0}, selectorType[8] = {0};
    method_getReturnType(method, result, sizeof(result));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, selectorType, sizeof(selectorType));
    return (result[0] == 'B' || result[0] == 'c') && selfType[0] == '@' && selectorType[0] == ':';
}
static BOOL haoge_springtwelve_battery_lockIsActive(void) {
    UIApplication *application = UIApplication.sharedApplication;
    if (!application || !application.protectedDataAvailable) return YES;
    Class managerClass = NSClassFromString(@"SBLockScreenManager");
    SEL sharedSelector = NSSelectorFromString(@"sharedInstance");
    SEL lockedSelector = NSSelectorFromString(@"isUILocked");
    Method sharedMethod = managerClass ? class_getClassMethod(managerClass, sharedSelector) : NULL;
    Method lockedMethod = managerClass ? class_getInstanceMethod(managerClass, lockedSelector) : NULL;
    if (!sharedMethod || method_getNumberOfArguments(sharedMethod) != 2 || !lockedMethod || !haoge_springtwelve_battery_boolMethod(lockedMethod)) return YES;
    char sharedReturn[8] = {0};
    method_getReturnType(sharedMethod, sharedReturn, sizeof(sharedReturn));
    if (sharedReturn[0] != '@') return YES;
    @try {
        id manager = ((id(*)(id,SEL))objc_msgSend)((id)managerClass, sharedSelector);
        if (!manager || ![manager isKindOfClass:managerClass] ||
            !haoge_springtwelve_battery_boolMethod(class_getInstanceMethod(object_getClass(manager), lockedSelector))) return YES;
        return ((BOOL(*)(id,SEL))objc_msgSend)(manager, lockedSelector);
    } @catch (NSException *exception) {
        (void)exception;
        return YES;
    }
}

BOOL HaogeSpringTwelveBatteryCanPresent(void) {
    if (!NSThread.isMainThread || !haoge_springtwelve_battery_running || haoge_springtwelve_battery_protectedDataRevoked ||
        ![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
        ![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return NO;
    if (![HaogeSpringTwelveBatteryConfig haoge_springtwelve_battery_shared].haoge_springtwelve_battery_enabled) return NO;
    return !haoge_springtwelve_battery_lockIsActive();
}
static void haoge_springtwelve_battery_endPresentation(void) {
    if (haoge_springtwelve_battery_endingPresentation) return;
    haoge_springtwelve_battery_endingPresentation = YES;
    ++haoge_springtwelve_battery_generation;
    // An in-flight bounded helper remains the only worker until it completes;
    // do not clear sampling here and queue unbounded work on repeated presses.
    [haoge_springtwelve_battery_refreshTimer invalidate];
    haoge_springtwelve_battery_refreshTimer = nil;
    [haoge_springtwelve_battery_overlay haoge_springtwelve_battery_dismiss];
    HaogeSpringTwelveBatterySystemInfoStopFPS();
    if (haoge_springtwelve_battery_monitoringChanged) {
        UIDevice *device = UIDevice.currentDevice;
        if (device.batteryMonitoringEnabled) device.batteryMonitoringEnabled = haoge_springtwelve_battery_originalMonitoring;
        haoge_springtwelve_battery_monitoringChanged = NO;
    }
    haoge_springtwelve_battery_endingPresentation = NO;
}
static void haoge_springtwelve_battery_prepareBatteryMonitoring(void) {
    UIDevice *device = UIDevice.currentDevice;
    haoge_springtwelve_battery_originalMonitoring = device.batteryMonitoringEnabled;
    haoge_springtwelve_battery_monitoringChanged = !device.batteryMonitoringEnabled;
    if (haoge_springtwelve_battery_monitoringChanged) device.batteryMonitoringEnabled = YES;
}
static NSArray<NSArray<NSString *> *> *haoge_springtwelve_battery_presentationRows(HaogeSpringTwelveBatteryInfoSnapshot *snapshot) {
    NSMutableArray *rows = [snapshot.batteryRows mutableCopy] ?: [NSMutableArray array];
    UIDevice *device = UIDevice.currentDevice;
    UIDeviceBatteryState state = device.batteryState;
    NSString *chargeState = @"—";
    if (state == UIDeviceBatteryStateUnplugged) chargeState = @"未充电";
    else if (state == UIDeviceBatteryStateCharging) chargeState = @"充电中";
    else if (state == UIDeviceBatteryStateFull) chargeState = @"已充满";
    id measured = snapshot.values[@"batteryPowerW"];
    id current = snapshot.values[@"currentMA"];
    NSInteger fastThreshold = HaogeSpringTwelveBatteryConfig.haoge_springtwelve_battery_shared.haoge_springtwelve_battery_fastChargeWatts;
    BOOL positiveCurrent = [current isKindOfClass:NSNumber.class] && isfinite([current doubleValue]) && [current doubleValue] > 0.0;
    if ([measured isKindOfClass:NSNumber.class] && positiveCurrent &&
        HaogeSpringTwelveBatteryChargeModeForBatteryWatts([measured doubleValue], state == UIDeviceBatteryStateCharging, fastThreshold) == 2)
        chargeState = [NSString stringWithFormat:@"充电中 快充(约%.0fW)", [measured doubleValue]];
    if (rows.count > 5) rows[5] = @[@"当前充电状态", chargeState];
    id percent = snapshot.values[@"batteryPercent"];
    if (![percent isKindOfClass:NSNumber.class] && device.batteryLevel >= 0 && rows.count > 4)
        rows[4] = @[@"当前实时电量", [NSString stringWithFormat:@"%.0f%%", device.batteryLevel * 100.0]];
    if (state == UIDeviceBatteryStateUnplugged && rows.count > 9) {
        rows[8] = @[@"适配器额定功率", @"—"];
        rows[9] = @[@"电池充电类型", @"未充电"];
    }
    return rows;
}
static void haoge_springtwelve_battery_requestSample(NSUInteger generation) {
    if (haoge_springtwelve_battery_sampling || generation != haoge_springtwelve_battery_generation || !HaogeSpringTwelveBatteryCanPresent()) return;
    haoge_springtwelve_battery_sampling = YES;
    dispatch_async(haoge_springtwelve_battery_sampleQueue, ^{
        @autoreleasepool {
            NSDictionary *raw = haoge_springtwelve_battery_privilegedSnapshot();
            HaogeSpringTwelveBatteryInfoSnapshot *snapshot = raw
                ? HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(raw)
                : HaogeSpringTwelveBatteryInfoCollectLocal(nil);
            dispatch_async(dispatch_get_main_queue(), ^{
                haoge_springtwelve_battery_sampling = NO;
                if (generation != haoge_springtwelve_battery_generation) return;
                if (!HaogeSpringTwelveBatteryCanPresent() || !haoge_springtwelve_battery_overlay.haoge_springtwelve_battery_isVisible) {
                    haoge_springtwelve_battery_endPresentation();
                    return;
                }
                [haoge_springtwelve_battery_overlay haoge_springtwelve_battery_updateWithLeftRows:haoge_springtwelve_battery_presentationRows(snapshot)
                    rightRows:HaogeSpringTwelveBatterySystemInfoRows() title:@"电池与设备信息"
                    footer:@"快充基于电池侧电压×电流；适配器额定功率单列。CPU频率为静态表。" duration:nil];
            });
        }
    });
}
void HaogeSpringTwelveBatteryOverlayShow(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(), ^{ HaogeSpringTwelveBatteryOverlayShow(); }); return; }
    if (!HaogeSpringTwelveBatteryCanPresent()) return;
    haoge_springtwelve_battery_endPresentation();
    if (!haoge_springtwelve_battery_overlay) {
        haoge_springtwelve_battery_overlay = [HaogeSpringTwelveBatteryOverlay new];
        haoge_springtwelve_battery_overlay.haoge_springtwelve_battery_didDismiss = ^{
            haoge_springtwelve_battery_endPresentation();
        };
    }
    haoge_springtwelve_battery_prepareBatteryMonitoring();
    HaogeSpringTwelveBatterySystemInfoStartFPS();
    HaogeSpringTwelveBatteryInfoSnapshot *empty = HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(nil);
    [haoge_springtwelve_battery_overlay haoge_springtwelve_battery_showWithLeftRows:haoge_springtwelve_battery_presentationRows(empty)
        rightRows:HaogeSpringTwelveBatterySystemInfoRows() title:@"电池与设备信息"
        footer:@"快充基于电池侧电压×电流；适配器额定功率单列。CPU频率为静态表。"
        duration:@(HaogeSpringTwelveBatteryConfig.haoge_springtwelve_battery_shared.haoge_springtwelve_battery_durationSeconds)];
    if (!haoge_springtwelve_battery_overlay.haoge_springtwelve_battery_isVisible) { haoge_springtwelve_battery_endPresentation(); return; }
    NSUInteger generation = haoge_springtwelve_battery_generation;
    haoge_springtwelve_battery_requestSample(generation);
    haoge_springtwelve_battery_refreshTimer = [NSTimer timerWithTimeInterval:1.0 repeats:YES block:^(__unused NSTimer *timer) {
        if (generation != haoge_springtwelve_battery_generation) { [timer invalidate]; return; }
        if (!HaogeSpringTwelveBatteryCanPresent() || !haoge_springtwelve_battery_overlay.haoge_springtwelve_battery_isVisible) {
            haoge_springtwelve_battery_endPresentation(); return;
        }
        haoge_springtwelve_battery_requestSample(generation);
    }];
    [NSRunLoop.mainRunLoop addTimer:haoge_springtwelve_battery_refreshTimer forMode:NSRunLoopCommonModes];
}
static void haoge_springtwelve_battery_onMain(dispatch_block_t work) {
    if (NSThread.isMainThread) work(); else dispatch_async(dispatch_get_main_queue(), work);
}
static void haoge_springtwelve_battery_securityStateChanged(NSNotification *note) {
    NSString *name = [note.name copy];
    haoge_springtwelve_battery_onMain(^{
        if (!haoge_springtwelve_battery_running) return;
        if ([name isEqualToString:UIApplicationProtectedDataWillBecomeUnavailable])
            haoge_springtwelve_battery_protectedDataRevoked = YES;
        else if ([name isEqualToString:UIApplicationProtectedDataDidBecomeAvailable])
            haoge_springtwelve_battery_protectedDataRevoked = NO;
        // A Will notification can precede the queried state change. Always
        // hide first; never let a fade or a stale query expose the old window.
        haoge_springtwelve_battery_endPresentation();
        HaogeSpringTwelveBatteryRefreshGestures();
    });
}
static void haoge_springtwelve_battery_darwinChanged(CFNotificationCenterRef center,
    void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    haoge_springtwelve_battery_onMain(^{
        if (!haoge_springtwelve_battery_running) return;
        haoge_springtwelve_battery_endPresentation();
        HaogeSpringTwelveBatteryRefreshGestures();
    });
}
static void haoge_springtwelve_battery_preferencesChanged(NSNotification *note) {
    (void)note;
    haoge_springtwelve_battery_onMain(^{
        if (!haoge_springtwelve_battery_running) return;
        [HaogeSpringTwelveBatteryConfig.haoge_springtwelve_battery_shared haoge_springtwelve_battery_reload];
        if (!HaogeSpringTwelveBatteryCanPresent()) haoge_springtwelve_battery_endPresentation();
        HaogeSpringTwelveBatteryRefreshGestures();
    });
}
void HaogeSpringTwelveBatteryStart(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(), ^{ HaogeSpringTwelveBatteryStart(); }); return; }
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
        ![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
    if (haoge_springtwelve_battery_running) return;
    haoge_springtwelve_battery_running = YES;
    haoge_springtwelve_battery_protectedDataRevoked = !UIApplication.sharedApplication.protectedDataAvailable;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        haoge_springtwelve_battery_sampleQueue = dispatch_queue_create("com.haoge.springtwelve.battery.sample", DISPATCH_QUEUE_SERIAL);
    });
    (void)HaogeSpringTwelveBatteryConfig.haoge_springtwelve_battery_shared;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    haoge_springtwelve_battery_observers = [NSMutableArray array];
    id token = [center addObserverForName:HaogeSpringTwelvePreferencesChanged object:nil
        queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { haoge_springtwelve_battery_preferencesChanged(note); }];
    [haoge_springtwelve_battery_observers addObject:token];
    for (NSString *name in @[@"SBLockScreenManagerDidLockNotification", @"SBLockScreenManagerDidUnlockNotification",
        UIApplicationProtectedDataWillBecomeUnavailable, UIApplicationProtectedDataDidBecomeAvailable]) {
        token = [center addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
            usingBlock:^(NSNotification *note) { haoge_springtwelve_battery_securityStateChanged(note); }];
        [haoge_springtwelve_battery_observers addObject:token];
    }
    CFNotificationCenterRef darwin = CFNotificationCenterGetDarwinNotifyCenter();
    CFNotificationCenterAddObserver(darwin, &haoge_springtwelve_battery_darwinIdentity,
        haoge_springtwelve_battery_darwinChanged, CFSTR("com.apple.springboard.lockcomplete"), NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(darwin, &haoge_springtwelve_battery_darwinIdentity,
        haoge_springtwelve_battery_darwinChanged, CFSTR("com.apple.springboard.lockstate"), NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    haoge_springtwelve_battery_darwinRegistered = YES;
    HaogeSpringTwelveBatteryInstallHooks();
    HaogeSpringTwelveBatteryRefreshGestures();
}
void HaogeSpringTwelveBatteryStop(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(), ^{ HaogeSpringTwelveBatteryStop(); }); return; }
    haoge_springtwelve_battery_running = NO;
    haoge_springtwelve_battery_endPresentation();
    HaogeSpringTwelveBatteryStopHooks();
    for (id token in haoge_springtwelve_battery_observers)
        [NSNotificationCenter.defaultCenter removeObserver:token];
    haoge_springtwelve_battery_observers = nil;
    if (haoge_springtwelve_battery_darwinRegistered)
        CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(), &haoge_springtwelve_battery_darwinIdentity);
    haoge_springtwelve_battery_darwinRegistered = NO;
}
