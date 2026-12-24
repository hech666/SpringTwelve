#pragma once
#import "../Native/AxsHomeBackdropGlassTestNativeView.h"

NS_ASSUME_NONNULL_BEGIN
@interface AxsHomeBackdropGlassTestVolumeView : AxsHomeBackdropGlassTestNativeView
- (BOOL)axs_homeBackdropVolumeUpdate;
- (void)axs_homeBackdropVolumeConfigureDirectionalBorder:(BOOL)enabled fillColor:(UIColor *)color;
- (void)axs_homeBackdropVolumeApplyHUDTrait:(UIView *)hudRoot;
@property(nonatomic,readonly) UIView *axs_homeBackdropVolumeContentView;
@property(nonatomic,readonly) UIImageView *axs_homeBackdropVolumeForegroundView;
@property(nonatomic,readonly) UIImageView *axs_homeBackdropVolumeManualBackdropView;
@property(nonatomic,readonly) CALayer *axs_homeBackdropVolumeBackdropLayer;
@property(nonatomic,readonly) CALayer *axs_homeBackdropVolumeDirectionalBorderMaskLayer;
@property(nonatomic,copy,readonly) NSArray<CALayer *> *axs_homeBackdropVolumeAnimationLayers;
@end
NS_ASSUME_NONNULL_END
