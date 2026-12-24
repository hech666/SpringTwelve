#import "AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#if __has_include(<roothide.h>)
#import <roothide.h>
#else
// Syntax-only fallback for the local toolchain; the Roothide build resolves
// these overloaded APIs from the official <roothide.h> and its linked runtime.
extern NSString *rootfs(NSString *) __attribute__((overloadable));
extern NSString *jbroot(NSString *) __attribute__((overloadable));
#endif
#import <math.h>

NSString * const AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification = @"AxsHomeBackdropGlassTestUIKitPreferencesDidChange";
static NSString * const AxsHomeBackdropGlassTestUIKitDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsHomeBackdropGlassTestUIKitDarwinName = @"com.axs.home-backdrop-glass-test.preferences-changed";
static NSDictionary *AxsHomeBackdropGlassTestUIKitSnapshot;
static NSDictionary *AxsHomeBackdropGlassTestUIKitDefaults;
static dispatch_once_t AxsHomeBackdropGlassTestUIKitOnce;
@interface AxsHomeBackdropGlassTestUIKitPreferences : NSObject @end
@implementation AxsHomeBackdropGlassTestUIKitPreferences @end

static NSDictionary *AxsHomeBackdropGlassTestUIKitReadSnapshot(void) {
    NSUserDefaults *defaults=[[NSUserDefaults alloc] initWithSuiteName:AxsHomeBackdropGlassTestUIKitDomain];
    [defaults synchronize];
    NSMutableDictionary *snapshot=[[defaults persistentDomainForName:AxsHomeBackdropGlassTestUIKitDomain] mutableCopy] ?: [NSMutableDictionary dictionary];
    // Same domain and current user as the preference UI. Only fill missing
    // keys so an explicitly saved NO is never replaced by an older value.
    CFPreferencesAppSynchronize((__bridge CFStringRef)AxsHomeBackdropGlassTestUIKitDomain);
    id copied=CFBridgingRelease(CFPreferencesCopyMultiple(NULL,
        (__bridge CFStringRef)AxsHomeBackdropGlassTestUIKitDomain,
        kCFPreferencesCurrentUser,kCFPreferencesAnyHost));
    if ([copied isKindOfClass:NSDictionary.class]) {
        for (NSString *key in AxsHomeBackdropGlassTestUIKitDefaults)
            if (!snapshot[key] && copied[key]) snapshot[key]=copied[key];
    }

    // Match the original Liquidify reader's cross-process fallback: some UIKit
    // hosts cannot see every tweak preference through CFPreferences. Use the
    // jailbreak-aware mapped preference plist only for still-missing keys.
    NSString *logicalPath=@"/var/mobile/Library/Preferences/com.axs.home-backdrop-glass-test.plist";
    NSString *rootfsPath=rootfs(logicalPath);
    NSString *jbrootPath=jbroot(logicalPath);
    for (NSString *path in @[rootfsPath ?: @"",jbrootPath ?: @""]) {
        if (!path.length) continue;
        NSDictionary *disk=[NSDictionary dictionaryWithContentsOfFile:path];
        if (![disk isKindOfClass:NSDictionary.class]) continue;
        for (NSString *key in AxsHomeBackdropGlassTestUIKitDefaults)
            if (!snapshot[key] && disk[key]) snapshot[key]=disk[key];
    }
    return [snapshot copy];
}
static void AxsHomeBackdropGlassTestUIKitReload(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info) {
    (void)center; (void)observer; (void)name; (void)object; (void)info;
    @synchronized (AxsHomeBackdropGlassTestUIKitPreferences.class) { AxsHomeBackdropGlassTestUIKitSnapshot=AxsHomeBackdropGlassTestUIKitReadSnapshot(); }
    dispatch_async(dispatch_get_main_queue(),^{ [NSNotificationCenter.defaultCenter postNotificationName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification object:nil]; });
}
void AxsHomeBackdropGlassTestUIKitStartPreferences(void) {
    dispatch_once(&AxsHomeBackdropGlassTestUIKitOnce,^{
        AxsHomeBackdropGlassTestUIKitDefaults=@{@"enabled":@YES,@"volumeHUDEnabled":@NO,@"keyboardEnabled":@NO,@"switchEnabled":@NO,@"sliderEnabled":@NO,@"refractionThickness":@0.5,@"dispersion":@0.5,@"blur":@0.5};
        AxsHomeBackdropGlassTestUIKitSnapshot=AxsHomeBackdropGlassTestUIKitReadSnapshot();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,AxsHomeBackdropGlassTestUIKitReload,(__bridge CFStringRef)AxsHomeBackdropGlassTestUIKitDarwinName,NULL,CFNotificationSuspensionBehaviorDeliverImmediately);
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            AxsHomeBackdropGlassTestUIKitReload(NULL,NULL,NULL,NULL,NULL);
        }];
    });
}
id AxsHomeBackdropGlassTestUIKitPreference(NSString *key) {
    if (![key isKindOfClass:NSString.class] || !key.length) return nil;
    AxsHomeBackdropGlassTestUIKitStartPreferences();
    @synchronized (AxsHomeBackdropGlassTestUIKitPreferences.class) { return AxsHomeBackdropGlassTestUIKitSnapshot[key] ?: AxsHomeBackdropGlassTestUIKitDefaults[key]; }
}
BOOL AxsHomeBackdropGlassTestUIKitFeatureEnabled(NSString *key) {
    id global=AxsHomeBackdropGlassTestUIKitPreference(@"enabled"),feature=AxsHomeBackdropGlassTestUIKitPreference(key);
    return [global respondsToSelector:@selector(boolValue)] && [global boolValue] && [feature respondsToSelector:@selector(boolValue)] && [feature boolValue];
}
static double AxsHomeBackdropGlassTestUIKitUnitNumber(NSString *key) {
    id value=AxsHomeBackdropGlassTestUIKitPreference(key);
    double number=[value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : .5;
    return isfinite(number) ? fmin(1.0,fmax(0.0,number)) : .5;
}
NSDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestUIKitGlassConfiguration(void) {
    double t=AxsHomeBackdropGlassTestUIKitUnitNumber(@"refractionThickness");
    double d=AxsHomeBackdropGlassTestUIKitUnitNumber(@"dispersion");
    double b=AxsHomeBackdropGlassTestUIKitUnitNumber(@"blur");
    BOOL newer=[NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion){17,0,0}];
    return @{@"blurRadius":@((newer?4.0:12.0)*b),@"refractionStrength":@(40.0*d),@"refractionEdgeDistance":@(1.0+22.0*t),@"refractionOuterEdgeDistance":@2.0,@"meshCornerResolution":@12.0};
}
