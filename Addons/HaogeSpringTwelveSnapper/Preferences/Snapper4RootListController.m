#import "Snapper4RootListController.h"
#import "Snapper4DeepLinkPickerController.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation Snapper4RootListController

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshLongShotVisibility];
}

- (void)refreshLongShotVisibility {
    _specifiers = nil;
    [self reloadSpecifiers];
}

- (NSArray *)specifiers {
    if (_specifiers == nil) {
        _specifiers = [[self loadSpecifiersFromPlistName:@"Root" target:self] mutableCopy];
        NSString *mode = [self readValueForKey:@"LongScreenshotMode" fallback:@"stitch"];
        if ([mode isEqualToString:@"bigshot"]) {
            for (PSSpecifier *specifier in _specifiers) {
                if ([[specifier propertyForKey:@"key"] isEqualToString:@"LongScreenshotResolution"]) {
                    [_specifiers removeObject:specifier];
                    break;
                }
            }
        }
    }
    return _specifiers;
}

- (void)showURLDeepLinks {
    Snapper4DeepLinkPickerController *picker = [[Snapper4DeepLinkPickerController alloc] init];
    UINavigationController *navigationController = [[UINavigationController alloc] initWithRootViewController:picker];
    navigationController.modalPresentationStyle = UIModalPresentationPageSheet;
    if (@available(iOS 15.0, *)) {
        UISheetPresentationController *sheet = navigationController.sheetPresentationController;
        sheet.detents = @[ [UISheetPresentationControllerDetent mediumDetent] ];
        sheet.prefersGrabberVisible = YES;
        sheet.prefersScrollingExpandsWhenScrolledToEdge = NO;
    }
    [self presentViewController:navigationController animated:YES completion:nil];
}

- (id)readValueForKey:(NSString *)key fallback:(id)fallback {
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
    CFTypeRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR("com.axs.snapper4.prefs"));
    if (value != NULL) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            NSString *string = CFBridgingRelease(value);
            if (string.length != 0) {
                return string;
            }
            return fallback;
        }
        CFRelease(value);
    }
    return fallback;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [super setPreferenceValue:value specifier:specifier];
    NSString *notification = specifier.properties[@"PostNotification"];
    if (notification.length != 0) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             (__bridge CFStringRef)notification,
                                             NULL, NULL, true);
    }
    if ([[specifier propertyForKey:@"key"] isEqualToString:@"LongScreenshotMode"]) {
        [self refreshLongShotVisibility];
    }
}

@end
