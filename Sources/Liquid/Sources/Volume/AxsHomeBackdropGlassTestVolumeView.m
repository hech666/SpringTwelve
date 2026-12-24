#import "AxsHomeBackdropGlassTestVolumeView.h"
#import "../Native/AxsHomeBackdropGlassTestNativeInternal.h"
#include <math.h>

@implementation AxsHomeBackdropGlassTestVolumeView

- (void)axs_homeBackdropVolumeConfigureDirectionalBorder:(BOOL)enabled fillColor:(UIColor *)color {
    if (!NSThread.isMainThread) return;
    // Recovered main path: border flag and shell flag are complements.
    self.AxsHomeBackdropGlassTestNative_directionalBorderEnabled=enabled;
    self.AxsHomeBackdropGlassTestNative_glassShellEnabled=!enabled;
    self.glassFillColorOverride=color;
    self.AxsHomeBackdropGlassTestNative_meshEnabled=YES;
    self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=NO;
}

- (void)axs_homeBackdropVolumeApplyHUDTrait:(UIView *)hudRoot {
    if (!NSThread.isMainThread || !hudRoot) return;
    self.overrideUserInterfaceStyle=hudRoot.traitCollection.userInterfaceStyle;
}

- (BOOL)axs_homeBackdropVolumeUpdate {
    if (!NSThread.isMainThread) return NO;
    @try {
        self.userInteractionEnabled=NO;
        self.opaque=NO;
        self.clipsToBounds=YES;
        self.backgroundColor=UIColor.clearColor;
        self.layer.masksToBounds=YES;
        // Call the recovered renderer body directly. The generic facade first
        // hides the root and promotes structural readback failure to removal;
        // Liquidify's Volume route does neither. It applies the glass to itself.
        [self AxsHomeBackdropGlassTestNative_updateForHostView:self preferredStyle:1 sourceView:nil];
        // Original 17d94 copies missing corner-radius animations, regardless of
        // the generic renderer's token-map protocol. The destination is ours.
        CALayer *from=self.layer,*to=self.AxsHomeBackdropGlassTestNative_contentView.layer;
        for (NSString *key in from.animationKeys.copy) {
            if ([to animationForKey:key]) continue;
            CAAnimation *animation=[from animationForKey:key];
            NSString *path=[animation isKindOfClass:CAPropertyAnimation.class] ?
                ((CAPropertyAnimation *)animation).keyPath : nil;
            if ([key rangeOfString:@"cornerRadius"].location!=NSNotFound || [path isEqualToString:@"cornerRadius"])
                [to addAnimation:[animation copy] forKey:key];
        }
        self.layer.hidden=NO;
        return YES;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

- (UIView *)axs_homeBackdropVolumeContentView { return self.AxsHomeBackdropGlassTestNative_contentView; }
- (UIImageView *)axs_homeBackdropVolumeForegroundView { return self.AxsHomeBackdropGlassTestNative_foregroundView; }
- (UIImageView *)axs_homeBackdropVolumeManualBackdropView { return self.AxsHomeBackdropGlassTestNative_manualBackdropView; }
- (CALayer *)axs_homeBackdropVolumeBackdropLayer { return self.AxsHomeBackdropGlassTestNative_backdropLayer; }
- (CALayer *)axs_homeBackdropVolumeDirectionalBorderMaskLayer { return self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer; }

- (NSArray<CALayer *> *)axs_homeBackdropVolumeAnimationLayers {
    NSMutableArray<CALayer *> *layers=[NSMutableArray array];
    CALayer *targets[]={self.axs_homeBackdropVolumeContentView.layer,
        self.axs_homeBackdropVolumeForegroundView.layer,self.axs_homeBackdropVolumeManualBackdropView.layer,
        self.axs_homeBackdropVolumeBackdropLayer,self.axs_homeBackdropVolumeDirectionalBorderMaskLayer};
    for (NSUInteger i=0;i<sizeof(targets)/sizeof(targets[0]);++i)
        if (targets[i] && ![layers containsObject:targets[i]]) [layers addObject:targets[i]];
    return layers.copy;
}
@end
