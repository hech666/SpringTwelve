#import <Preferences/PSTableCell.h>
#import <Preferences/PSSpecifier.h>

@protocol AxsHomeBackdropGlassTestSliderCellHandler <NSObject>
- (double)axs_homeBackdropGlassTestSliderValueForSpecifier:(PSSpecifier *)specifier;
- (void)axs_homeBackdropGlassTestSetSliderValue:(double)value specifier:(PSSpecifier *)specifier;
@end

@interface AxsHomeBackdropGlassTestSliderCell : PSTableCell
@property(nonatomic, weak) id<AxsHomeBackdropGlassTestSliderCellHandler> handler;
- (void)axs_homeBackdropGlassTestReloadState;
@end
