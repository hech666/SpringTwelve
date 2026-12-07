#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
// Fixed-default, local alert path. No original dylib is linked or loaded.
// Parent-owned HaogeSpringTwelveGlassAlertsShared.h supplies material/default/safe-KVC helpers.
// Both action creation hooks must store HaogeSpringTwelveGlassAlertsActionHandlerBox under
// HaogeSpringTwelveGlassAlertsHandlerKey, including boxes whose handler is nil.
@interface HaogeSpringTwelveGlassAlertsActionHandlerBox : NSObject
@property(nonatomic, copy, nullable) void (^handler)(UIAlertAction *action);
@end

@interface HaogeSpringTwelveGlassAlertsButton : UIButton
@property(nonatomic, weak, nullable) UIAlertAction *alertAction;
@property(nonatomic, weak, nullable) id businessChatActionItem;
@property(nonatomic) UIAlertActionStyle glassActionStyle;
@property(nonatomic, getter=isGlassEmphasized) BOOL glassEmphasized;
- (void)haoge_springtwelve_glassalerts_refreshGlassAppearance;
@end

@interface HaogeSpringTwelveGlassAlertsOverlayView : UIView
@property(nonatomic, weak, nullable) UIAlertController *alertController;
@property(nonatomic, copy, nullable) void (^previewDismissHandler)(void);
@property(nonatomic, strong) UIVisualEffectView *cardView;
@property(nonatomic, strong) UIView *cardTintView;
@property(nonatomic, strong) UIScrollView *bodyScrollView;
@property(nonatomic, strong) UIStackView *bodyStackView;
@property(nonatomic, strong) UIStackView *actionsStackView;
@property(nonatomic, strong, nullable) NSLayoutConstraint *bodyZeroHeightConstraint;
@property(nonatomic, strong) NSLayoutConstraint *bodyMatchesContentHeightConstraint;
@property(nonatomic, strong) NSLayoutConstraint *actionsTopConstraint;
@property(nonatomic, strong) NSLayoutConstraint *cardCenterYConstraint;
@property(nonatomic, strong) NSLayoutConstraint *cardPreferredWidthConstraint;
@property(nonatomic, strong) NSLayoutConstraint *keyboardHeightConstraint;
@property(nonatomic, strong) NSLayoutConstraint *bodyLeadingConstraint;
@property(nonatomic, strong) NSLayoutConstraint *bodyTrailingConstraint;
@property(nonatomic) BOOL contentBuilt;
@property(nonatomic) BOOL isDismissing;
@property(nonatomic, weak, nullable) UICollectionView *niceCallerCollectionView;
@property(nonatomic, weak, nullable) UIView *niceCallerOriginalSuperview;
@property(nonatomic) NSUInteger niceCallerOriginalSubviewIndex;
@property(nonatomic) CGRect niceCallerOriginalFrame;
@property(nonatomic) CGAffineTransform niceCallerOriginalTransform;
@property(nonatomic, strong, nullable) UIColor *niceCallerOriginalBackgroundColor;
@property(nonatomic) BOOL niceCallerOriginalOpaque;
@property(nonatomic) BOOL niceCallerOriginalTranslatesAutoresizingMaskIntoConstraints;
@property(nonatomic) UIViewAutoresizing niceCallerOriginalAutoresizingMask;
@property(nonatomic, strong, nullable) NSLayoutConstraint *niceCallerHeightConstraint;
@property(nonatomic, strong, nullable) UIView *niceCallerScaledContainer;
@property(nonatomic) CGFloat niceCallerAppliedScale;
- (instancetype)initWithAlertController:(UIAlertController *)alertController;
- (void)haoge_springtwelve_glassalerts_rebuildContent;
- (void)haoge_springtwelve_glassalerts_refreshAppearance;
- (void)haoge_springtwelve_glassalerts_prepareForPresentationAnimated:(BOOL)animated;
- (void)haoge_springtwelve_glassalerts_prepareForDismissalAnimated:(BOOL)animated;
- (void)haoge_springtwelve_glassalerts_prepareForDismissalAnimated:(BOOL)animated completion:(void (^ _Nullable)(void))completion;
- (void)haoge_springtwelve_glassalerts_restoreNiceCallerCollection;
@end

// 0x15c04 and 0xd510; shared by parent support gate and this overlay.
FOUNDATION_EXPORT BOOL HaogeSpringTwelveGlassAlertsIsNiceCaller(UIAlertController * _Nullable alert);
FOUNDATION_EXPORT UICollectionView * _Nullable HaogeSpringTwelveGlassAlertsNiceCallerCollection(UIAlertController * _Nullable alert);

// Overlay-owned association keys. Hooks do not need to create these associations.
FOUNDATION_EXPORT const void *HaogeSpringTwelveGlassAlertsActionButtonKey;
FOUNDATION_EXPORT const void *HaogeSpringTwelveGlassAlertsBusinessChatButtonKey;
NS_ASSUME_NONNULL_END
