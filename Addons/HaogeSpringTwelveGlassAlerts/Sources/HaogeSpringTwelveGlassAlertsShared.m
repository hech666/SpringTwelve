#import "HaogeSpringTwelveGlassAlertsShared.h"
#include <math.h>

static char HaogeSpringTwelveGlassAlertsHandlerStorage;
const void *HaogeSpringTwelveGlassAlertsHandlerKey = &HaogeSpringTwelveGlassAlertsHandlerStorage;

CGFloat HaogeSpringTwelveGlassAlertsDefaultNumber(NSString *key) {
    // Verified in both original slices; see docs/defaults-audit.json.
    static NSDictionary<NSString *, NSNumber *> *values;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        values = @{@"Enabled":@YES, @"TitleAlignment":@0,
            @"CardRadius":@34, @"CardWidth":@328, @"NiceCallerCardWidth":@357,
            @"GlassMaterial":@0, @"CardBorderWidth":@0.85,
            @"LiquidBlur":@5, @"LiquidRefraction":@9,
            @"LiquidHighlight":@0.51, @"LiquidVeil":@12,
            @"ButtonLayout":@0, @"ButtonHeight":@50,
            @"ButtonRadius":@0, @"ButtonSpacing":@10, @"ButtonFontSize":@17,
            @"AccentOpacity":@0.6, @"NormalOpacity":@0.25,
            @"PresentationDuration":@0.38, @"DismissalDuration":@0.18,
            @"PressScale":@0.965, @"InputRadius":@14,
            @"InputFontSize":@16, @"InputOpacity":@0.86};
    });
    return values[key].doubleValue;
}

UIColor *HaogeSpringTwelveGlassAlertsDefaultColor(NSString *key) {
    // The binary defaults to dynamic system colors, not the picker RGB examples.
    return [key isEqualToString:@"DestructiveColor"] ? UIColor.systemRedColor : UIColor.systemBlueColor;
}

id HaogeSpringTwelveGlassAlertsSafeValue(id object, NSString *key) {
    if (!object) return nil;
    @try { return [object valueForKey:key]; }
    @catch (__unused NSException *exception) { return nil; }
}

BOOL HaogeSpringTwelveGlassAlertsIsSpringBoard(void) {
    return [NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"];
}

void HaogeSpringTwelveGlassAlertsConfigureMaterial(UIVisualEffectView *effectView, UIView *tintView,
                                    UITraitCollection *traits, CGFloat radius) {
    if (!effectView || !tintView) return;
    // Original arm64 0x1004c / arm64e 0x14448, fixed material=0.
    BOOL dark = traits.userInterfaceStyle == UIUserInterfaceStyleDark;
    if (UIAccessibilityIsReduceTransparencyEnabled()) {
        effectView.effect = nil;
        effectView.backgroundColor = UIColor.systemBackgroundColor;
        tintView.backgroundColor = UIColor.clearColor;
    } else {
        effectView.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        effectView.backgroundColor = UIColor.clearColor;
        tintView.backgroundColor = [UIColor.systemBackgroundColor colorWithAlphaComponent:dark ? .06 : .10];
    }
    CALayer *layer = effectView.layer;
    layer.cornerRadius = radius;
    layer.cornerCurve = kCACornerCurveContinuous;
    layer.borderWidth = .85;
    layer.borderColor = [UIColor.whiteColor colorWithAlphaComponent:dark ? .18 : .62].CGColor;
    layer.shadowColor = UIColor.blackColor.CGColor;
    layer.shadowOpacity = dark ? .32f : .18f;
    layer.shadowRadius = 24;
    layer.shadowOffset = CGSizeMake(0, 12);
}
