#import "../../../HaogeSpringTwelvePrefs/HaogeSpringTwelveRootListController.h"
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>

@interface HaogeSpringTwelveKayokoPrefsController : HaogeSpringTwelveRootListController
@end

@implementation HaogeSpringTwelveKayokoPrefsController
- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [[self loadSpecifiersFromPlistName:@"Kayoko" target:self] mutableCopy];
    return _specifiers;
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
