#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestOverlay.h"
#import "Volume/AxsHomeBackdropGlassTestRh15Volume.h"
#import "AxsHomeBackdropGlassTestAppData.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
#include <math.h>

@interface AxsHomeBackdropGlassTestPreferences : NSObject
@end
@implementation AxsHomeBackdropGlassTestPreferences
@end

static NSString * const AxsHomeBackdropGlassTestDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsHomeBackdropGlassTestChangedName = @"com.axs.home-backdrop-glass-test.preferences-changed";
static AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestCached = {
    .enabled=YES, .dockEnabled=NO, .quickActionsEnabled=NO,
    .bannerEnabled=NO, .searchPillEnabled=NO, .widgetEnabled=NO,
    .folderEnabled=NO, .dynamicIslandEnabled=NO, .dynamicIslandGlowEnabled=YES,
    .volumeHUDEnabled=NO,
    .appDataPanelEnabled=YES,
    .touchFlowPanelEnabled=YES,
    .refractionThickness=0.5, .dispersion=0.5, .blur=0.5
};
static dispatch_once_t AxsHomeBackdropGlassTestObserverOnce;

static AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestReadSnapshot(void) {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsHomeBackdropGlassTestDomain];
    [defaults synchronize];
    NSDictionary *snapshot = [defaults persistentDomainForName:AxsHomeBackdropGlassTestDomain] ?: @{};
    id enabled = snapshot[@"enabled"];
    id dock = snapshot[@"dockEnabled"];
    id quick = snapshot[@"quickActionsEnabled"];
    id notifications = snapshot[@"notificationEnabled"];
    id searchPill = snapshot[@"searchPillEnabled"];
    id glowEnabled = snapshot[@"dynamicIslandGlowEnabled"];
    id volumeHUD = snapshot[@"volumeHUDEnabled"];
    id appDataPanel = snapshot[@"appDataPanelEnabled"];
    id touchFlowPanel = snapshot[@"touchFlowPanelEnabled"];
    id thickness = snapshot[@"refractionThickness"];
    id dispersion = snapshot[@"dispersion"];
    id blur = snapshot[@"blur"];
    double t = [thickness respondsToSelector:@selector(doubleValue)] ? [thickness doubleValue] : 0.5;
    double d = [dispersion respondsToSelector:@selector(doubleValue)] ? [dispersion doubleValue] : 0.5;
    double b = [blur respondsToSelector:@selector(doubleValue)] ? [blur doubleValue] : 0.5;
    if (!isfinite(t)) t = 0.5;
    if (!isfinite(d)) d = 0.5;
    if (!isfinite(b)) b = 0.5;
    AxsHomeBackdropGlassTestSettings settings = {
        .enabled=enabled ? [enabled boolValue] : YES,
        .dockEnabled=dock ? [dock boolValue] : NO,
        .quickActionsEnabled=quick ? [quick boolValue] : NO,
        .bannerEnabled=notifications ? [notifications boolValue] : NO,
        .searchPillEnabled=searchPill ? [searchPill boolValue] : NO,
        .widgetEnabled=[snapshot[@"widgetEnabled"] respondsToSelector:@selector(boolValue)] ? [snapshot[@"widgetEnabled"] boolValue] : NO,
        .folderEnabled=[snapshot[@"folderEnabled"] respondsToSelector:@selector(boolValue)] ? [snapshot[@"folderEnabled"] boolValue] : NO,
        .dynamicIslandEnabled=[snapshot[@"dynamicIslandEnabled"] respondsToSelector:@selector(boolValue)] ? [snapshot[@"dynamicIslandEnabled"] boolValue] : NO,
        .dynamicIslandGlowEnabled=glowEnabled ? [glowEnabled boolValue] : YES,
        .volumeHUDEnabled=volumeHUD ? [volumeHUD boolValue] : NO,
        .appDataPanelEnabled=appDataPanel ? [appDataPanel boolValue] : YES,
        .touchFlowPanelEnabled=touchFlowPanel ? [touchFlowPanel boolValue] : YES,
        .refractionThickness=(CGFloat)fmax(0.0, fmin(1.0, t)),
        .dispersion=(CGFloat)fmax(0.0, fmin(1.0, d)),
        .blur=(CGFloat)fmax(0.0, fmin(1.0, b))
    };
    return settings;
}

static void AxsHomeBackdropGlassTestPreferencesChanged(CFNotificationCenterRef center,
                                                        void *observer,
                                                        CFStringRef name,
                                                        const void *object,
                                                        CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    AxsHomeBackdropGlassTestSettings latest = AxsHomeBackdropGlassTestReadSnapshot();
    @synchronized ([AxsHomeBackdropGlassTestPreferences class]) {
        AxsHomeBackdropGlassTestCached = latest;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestRefreshAllHosts();
        AxsHomeBackdropGlassTestRh15VolumeRefresh();
        AxsHomeBackdropGlassTestAppDataRefresh();
    });
}

void AxsHomeBackdropGlassTestStartPreferenceObserver(void) {
    dispatch_once(&AxsHomeBackdropGlassTestObserverOnce, ^{
        AxsHomeBackdropGlassTestCached = AxsHomeBackdropGlassTestReadSnapshot();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            AxsHomeBackdropGlassTestPreferencesChanged,
            (__bridge CFStringRef)AxsHomeBackdropGlassTestChangedName, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    });
}

AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestCurrentSettings(void) {
    AxsHomeBackdropGlassTestStartPreferenceObserver();
    @synchronized ([AxsHomeBackdropGlassTestPreferences class]) {
        return AxsHomeBackdropGlassTestCached;
    }
}
