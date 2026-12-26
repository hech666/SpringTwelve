#import "AxsHomeBackdropGlassTestSliderCell.h"
#import <UIKit/UIKit.h>
#include <math.h>

@interface AxsHomeBackdropGlassTestSliderCell ()
@property(nonatomic, strong) UISlider *axs_slider;
@property(nonatomic, strong) UILabel *axs_valueLabel;
@end

@implementation AxsHomeBackdropGlassTestSliderCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier
                    specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier specifier:specifier];
    if (!self) return nil;
    _axs_slider = [[UISlider alloc] initWithFrame:CGRectZero];
    [_axs_slider addTarget:self action:@selector(axs_homeBackdropGlassTestSliderMoved:)
          forControlEvents:UIControlEventValueChanged];
    [_axs_slider addTarget:self action:@selector(axs_homeBackdropGlassTestSliderCommitted:)
          forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [self.contentView addSubview:_axs_slider];
    _axs_valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _axs_valueLabel.font = [self.textLabel.font fontWithSize:15];
    _axs_valueLabel.textColor = UIColor.secondaryLabelColor;
    _axs_valueLabel.textAlignment = NSTextAlignmentRight;
    _axs_valueLabel.adjustsFontSizeToFitWidth = YES;
    [self.contentView addSubview:_axs_valueLabel];
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    [self axs_homeBackdropGlassTestReloadState];
    return self;
}
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    [self axs_homeBackdropGlassTestReloadState];
}
- (void)prepareForReuse {
    [super prepareForReuse];
    self.handler = nil;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.contentView.bounds);
    CGFloat height = CGRectGetHeight(self.contentView.bounds);
    CGFloat valueWidth = MIN(50.0, MAX(0.0, width - 32.0) * 0.22);
    CGFloat titleWidth = MIN(105.0, MAX(0.0, width - 32.0) * 0.3);
    CGFloat sliderX = 16.0 + titleWidth + 8.0;
    CGFloat valueX = MAX(sliderX, width - 16.0 - valueWidth);
    self.textLabel.frame = CGRectMake(16.0, 0.0, titleWidth, height);
    self.axs_slider.frame = CGRectMake(sliderX, MAX(0.0, (height - 31.0) / 2.0),
                                       MAX(0.0, valueX - 8.0 - sliderX), 31.0);
    self.axs_valueLabel.frame = CGRectMake(valueX, 0.0, valueWidth, height);
}
- (void)axs_homeBackdropGlassTestReloadState {
    self.textLabel.text = self.specifier.name ?: @"";
    self.axs_slider.accessibilityLabel = self.textLabel.text;
    double minimum = [[self.specifier propertyForKey:@"min"] doubleValue];
    double maximum = [[self.specifier propertyForKey:@"max"] doubleValue];
    if (!isfinite(minimum)) minimum = 0.0;
    if (!isfinite(maximum) || maximum <= minimum) maximum = minimum + 1.0;
    self.axs_slider.minimumValue = (float)minimum;
    self.axs_slider.maximumValue = (float)maximum;
    id fallback = [self.specifier propertyForKey:@"default"];
    double value = self.handler ? [self.handler axs_homeBackdropGlassTestSliderValueForSpecifier:self.specifier]
                                : [fallback respondsToSelector:@selector(doubleValue)] ? [fallback doubleValue] : minimum;
    if (!isfinite(value)) value = minimum;
    self.axs_slider.value = (float)fmax(minimum, fmin(maximum, value));
    [self axs_homeBackdropGlassTestUpdateLabel];
}
- (void)axs_homeBackdropGlassTestUpdateLabel {
    // Preferences remain normalized for backwards-compatible stored keys.
    NSString *key=[self.specifier propertyForKey:@"key"];
    double normalized=fmax(0.0,fmin(1.0,(double)self.axs_slider.value));
    double display=normalized;
    BOOL mapped=YES;
    if ([key isEqualToString:@"refractionThickness"]) display=1.0+22.0*normalized;
    else if ([key isEqualToString:@"dispersion"]) display=40.0*normalized;
    else if ([key isEqualToString:@"blur"]) display=12.0*normalized;
    else mapped=NO;
    NSString *text=[NSString stringWithFormat:mapped ? @"%.1f" : @"%.2f",display];
    self.axs_valueLabel.text = text;
    self.axs_slider.accessibilityValue = text;
}
- (void)axs_homeBackdropGlassTestSliderMoved:(UISlider *)sender {
    if (UIAccessibilityIsVoiceOverRunning()) [self axs_homeBackdropGlassTestSliderCommitted:sender];
    else [self axs_homeBackdropGlassTestUpdateLabel];
}
- (void)axs_homeBackdropGlassTestSliderCommitted:(UISlider *)sender {
    [self axs_homeBackdropGlassTestUpdateLabel];
    [self.handler axs_homeBackdropGlassTestSetSliderValue:sender.value specifier:self.specifier];
}
@end
