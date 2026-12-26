#import "HaogeSpringTwelveLiquidGlassListController.h"
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#include <math.h>

static NSString * const HaogeSpringTwelveLiquidGlassDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const HaogeSpringTwelveLiquidGlassChanged = @"com.axs.home-backdrop-glass-test.preferences-changed";

// Reuse the suite, never cache the values across reads or writes.
static NSUserDefaults *LiquidGlassDefaults(void) {
    static NSUserDefaults *defaults;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        defaults = [[NSUserDefaults alloc] initWithSuiteName:HaogeSpringTwelveLiquidGlassDomain];
    });
    return defaults;
}

@implementation HaogeSpringTwelveLiquidGlassListController

- (NSString *)haoge_springtwelve_specifierPlistName {
    return @"HaogeSpringTwelveLiquidGlass";
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0) return nil;
    NSUserDefaults *defaults = LiquidGlassDefaults();
    NSDictionary *domain = [defaults persistentDomainForName:HaogeSpringTwelveLiquidGlassDomain] ?: @{};
    return domain[key] ?: [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0 || !value) return;
    NSUserDefaults *defaults = LiquidGlassDefaults();
    NSMutableDictionary *snapshot = [[defaults persistentDomainForName:HaogeSpringTwelveLiquidGlassDomain] mutableCopy];
    if (!snapshot) snapshot = [NSMutableDictionary dictionary];
    if ([key isEqualToString:@"refractionThickness"] || [key isEqualToString:@"dispersion"] || [key isEqualToString:@"blur"]) {
        double number = [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 0.5;
        if (!isfinite(number)) number = 0.5;
        value = @(fmax(0.0, fmin(1.0, number)));
    }
    snapshot[key] = value;
    [defaults setPersistentDomain:snapshot forName:HaogeSpringTwelveLiquidGlassDomain];
    if (![defaults synchronize]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"设置未保存"
            message:@"偏好设置写入失败，请稍后重试。" preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)HaogeSpringTwelveLiquidGlassChanged, NULL, NULL, true);
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell
    forRowAtIndexPath:(NSIndexPath *)indexPath {
    // This optional table delegate callback may be absent on iOS 16.
    if ([PSListController instancesRespondToSelector:_cmd]) {
        [super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
    }
    if ([cell isKindOfClass:AxsHomeBackdropGlassTestSliderCell.class]) {
        AxsHomeBackdropGlassTestSliderCell *slider = (AxsHomeBackdropGlassTestSliderCell *)cell;
        slider.handler = self;
        [slider axs_homeBackdropGlassTestReloadState];
    }
}

- (double)axs_homeBackdropGlassTestSliderValueForSpecifier:(PSSpecifier *)specifier {
    id value = [self readPreferenceValue:specifier];
    return [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 0.5;
}

- (void)axs_homeBackdropGlassTestSetSliderValue:(double)value specifier:(PSSpecifier *)specifier {
    [self setPreferenceValue:@(value) specifier:specifier];
}

@end
