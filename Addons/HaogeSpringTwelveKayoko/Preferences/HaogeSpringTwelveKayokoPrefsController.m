#import "../../../HaogeSpringTwelvePrefs/HaogeSpringTwelveRootListController.h"
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
#import "PreferenceKeys.h"
#import "NotificationKeys.h"
#import "../../../Sources/HaogeSpringTwelvePreferences.h"

@interface HaogeSpringTwelveKayokoPrefsController : HaogeSpringTwelveRootListController
@end

@implementation HaogeSpringTwelveKayokoPrefsController
- (void)haoge_springtwelve_migrateLegacyKayokoPreferences {
    // 5.2.0-112 routed Kayoko rows through the collection controller, so
    // values may have landed in the collection domain instead of Kayoko's.
    NSUserDefaults *kayoko = [[NSUserDefaults alloc] initWithSuiteName:kPreferencesIdentifier];
    NSDictionary *current = [kayoko persistentDomainForName:kPreferencesIdentifier] ?: @{};
    NSDictionary *legacy = haoge_springtwelve_readPreferences();
    NSArray *keys = @[kPreferenceKeyEnabled, kPreferenceKeyMaximumHistoryAmount,
        kPreferenceKeySaveText, kPreferenceKeySaveImages,
        kPreferenceKeyActivationMethod, kPreferenceKeyAutomaticallyPaste];
    NSMutableDictionary *merged = [current mutableCopy];
    BOOL changed = NO;
    for (NSString *key in keys) {
        id value = legacy[key];
        if (!merged[key] && value) {
            merged[key] = value;
            changed = YES;
        }
    }
    if (changed) {
        [kayoko setPersistentDomain:merged forName:kPreferencesIdentifier];
        [kayoko synchronize];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            (CFStringRef)kNotificationKeyPreferencesReload, NULL, NULL, true);
    }
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        [self haoge_springtwelve_migrateLegacyKayokoPreferences];
        _specifiers = [[self loadSpecifiersFromPlistName:@"Kayoko" target:self] mutableCopy];
    }
    return _specifiers;
}
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *domain = [specifier propertyForKey:@"defaults"];
    NSString *key = [specifier propertyForKey:@"key"];
    if (![domain isEqualToString:kPreferencesIdentifier] || key.length == 0)
        return [super readPreferenceValue:specifier];

    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kPreferencesIdentifier];
    id value = [defaults objectForKey:key];
    return value ?: [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *domain = [specifier propertyForKey:@"defaults"];
    NSString *key = [specifier propertyForKey:@"key"];
    if (![domain isEqualToString:kPreferencesIdentifier] || key.length == 0) {
        [super setPreferenceValue:value specifier:specifier];
        return;
    }

    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kPreferencesIdentifier];
    if (value) [defaults setObject:value forKey:key];
    else [defaults removeObjectForKey:key];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (CFStringRef)kNotificationKeyPreferencesReload, NULL, NULL, true);
    [self reloadSpecifier:specifier];

    // SpringBoard and keyboard hooks may have returned from their constructors
    // while Kayoko was disabled; a desktop logout is required to install them.
    if ([key isEqualToString:kPreferenceKeyEnabled] && [value boolValue]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Kayoko 已启用"
            message:@"设置已保存。请点页面右上角「注销」重启桌面，剪贴板面板和键盘入口才会生效。"
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

- (void)resetPrompt {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Kayoko"
        message:@"重置 Kayoko 设置？" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"重置" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
        NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"codes.aurora.kayoko.preferences"];
        for (NSString *key in defaults.dictionaryRepresentation) [defaults removeObjectForKey:key];
        [defaults synchronize];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            CFSTR("codes.aurora.kayoko.preferences.reload"), NULL, NULL, true);
        [self reloadSpecifiers];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end
