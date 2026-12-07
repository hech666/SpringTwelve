#import "HaogeSpringTwelveGlassAlertsOverlay.h"
#import "HaogeSpringTwelveGlassAlertsShared.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <float.h>
#import <math.h>
#import <string.h>

const void *HaogeSpringTwelveGlassAlertsActionButtonKey = &HaogeSpringTwelveGlassAlertsActionButtonKey;
const void *HaogeSpringTwelveGlassAlertsBusinessChatButtonKey = &HaogeSpringTwelveGlassAlertsBusinessChatButtonKey;
static char HaogeSpringTwelveGlassAlertsInputHeightKey;

// Original private selectors are system/third-party interfaces, not new selectors.
static id HaogeSpringTwelveGlassAlertsSendObject(id object, NSString *name) {
    SEL selector = NSSelectorFromString(name);
    if (![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

// arm64 0x15c04: exact class and originating image, not a subclass allowance.
BOOL HaogeSpringTwelveGlassAlertsIsNiceCaller(UIAlertController *alert) {
    if (!HaogeSpringTwelveGlassAlertsIsSpringBoard()) return NO;
    Class cls = NSClassFromString(@"SimChooseViewController");
    if (!cls || alert.class != cls) return NO;
    const char *image = class_getImageName(cls);
    if (!image) return NO;
    const char *slash = strrchr(image, '/');
    return slash && strcmp(slash + 1, "NiceCaller.dylib") == 0;
}
// arm64 0xd510: preserve NiceCaller's self-delegate/self-dataSource collection.
UICollectionView *HaogeSpringTwelveGlassAlertsNiceCallerCollection(UIAlertController *alert) {
    if (!HaogeSpringTwelveGlassAlertsIsNiceCaller(alert)) return nil;
    id collection = HaogeSpringTwelveGlassAlertsSendObject(alert, @"simchooseCollectView");
    Class niceClass = NSClassFromString(@"SimChooseCollectView");
    if (!niceClass || ![collection isKindOfClass:niceClass] ||
        ![collection isKindOfClass:UICollectionView.class]) return nil;
    UICollectionView *view = collection;
    if (!view.superview || view.dataSource != (id)view || view.delegate != (id)view ||
        ![view respondsToSelector:NSSelectorFromString(@"dataArr")] ||
        CGRectGetWidth(view.bounds) <= 0 || CGRectGetHeight(view.bounds) <= 0) return nil;
    id array = HaogeSpringTwelveGlassAlertsSendObject(view, @"dataArr");
    if (![array isKindOfClass:NSArray.class]) return nil;
    NSUInteger count = [array count];
    if (count == 2 && ![view.collectionViewLayout isKindOfClass:UICollectionViewFlowLayout.class]) return nil;
    return count == 1 || count == 2 ? view : nil;
}

@implementation HaogeSpringTwelveGlassAlertsActionHandlerBox
// 0x6d58/0x6d60/0x6d68: copy accessor and ARC destruction, no invocation here.
@end

@implementation HaogeSpringTwelveGlassAlertsButton
// 0x6d74
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.titleLabel.font = [UIFont systemFontOfSize:HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonFontSize") weight:UIFontWeightSemibold];
        self.titleLabel.adjustsFontForContentSizeCategory = YES;
        self.titleLabel.minimumScaleFactor = .75;
        self.titleLabel.adjustsFontSizeToFitWidth = YES;
        self.accessibilityTraits |= UIAccessibilityTraitButton;
    }
    return self;
}
// 0x7070: zero configured radius means height/2, nonzero is capped at height/2.
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonRadius");
    self.layer.cornerRadius = radius == 0 ? CGRectGetHeight(self.bounds)/2 : MIN(radius, CGRectGetHeight(self.bounds)/2);
}
// 0x714c + block 0x7240; 6 = AllowUserInteraction | BeginFromCurrentState.
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    CGFloat scale = highlighted ? HaogeSpringTwelveGlassAlertsDefaultNumber(@"PressScale") : 1;
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled() ? 0 : .22 delay:0
        usingSpringWithDamping:.72 initialSpringVelocity:.4 options:6 animations:^{
            self.transform = CGAffineTransformMakeScale(scale, scale);
        } completion:nil];
}
// 0x72a0
- (void)setEnabled:(BOOL)enabled { [super setEnabled:enabled]; self.alpha = enabled ? 1 : .42; }
// 0x7300
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self haoge_springtwelve_glassalerts_refreshGlassAppearance];
}
// 0x7374..0x76a4. Normal fill is secondarySystemFill, not white.
- (void)haoge_springtwelve_glassalerts_refreshGlassAppearance {
    BOOL destructive = self.glassActionStyle == UIAlertActionStyleDestructive;
    BOOL accent = destructive || self.isGlassEmphasized;
    UIColor *foreground = accent ? UIColor.whiteColor : UIColor.labelColor;
    UIColor *base = destructive ? HaogeSpringTwelveGlassAlertsDefaultColor(@"DestructiveColor") :
        (self.isGlassEmphasized ? HaogeSpringTwelveGlassAlertsDefaultColor(@"AccentColor") : UIColor.secondarySystemFillColor);
    self.backgroundColor = [base colorWithAlphaComponent:HaogeSpringTwelveGlassAlertsDefaultNumber(accent ? @"AccentOpacity" : @"NormalOpacity")];
    self.tintColor = foreground;
    [self setTitleColor:foreground forState:UIControlStateNormal];
    [self setTitleColor:[foreground colorWithAlphaComponent:.7] forState:UIControlStateHighlighted];
    self.layer.borderWidth = accent ? 0 : .65;
    self.layer.borderColor = [UIColor.whiteColor colorWithAlphaComponent:self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? .16 : .46].CGColor;
}
@end

@interface HaogeSpringTwelveGlassAlertsOverlayView ()
- (void)haoge_springtwelve_glassalerts_layoutNiceCallerScaledCollection;
- (UILabel *)haoge_springtwelve_glassalerts_labelWithText:(NSString *)text title:(BOOL)title standalone:(BOOL)standalone;
- (NSAttributedString *)haoge_springtwelve_glassalerts_attributedTextByAllowingWrapping:(NSAttributedString *)text;
- (UILabel *)haoge_springtwelve_glassalerts_labelWithAttributedText:(NSAttributedString *)text title:(BOOL)title;
- (NSUInteger)haoge_springtwelve_glassalerts_composedCharacterCountForString:(NSString *)text;
- (BOOL)haoge_springtwelve_glassalerts_shouldUseVerticalLayoutForActions:(NSArray<UIAlertAction *> *)actions actionSheet:(BOOL)actionSheet;
- (void)haoge_springtwelve_glassalerts_removeAllArrangedSubviewsFromStack:(UIStackView *)stack;
- (void)haoge_springtwelve_glassalerts_embedNiceCallerCollection:(UICollectionView *)collection;
- (nullable UIAlertAction *)haoge_springtwelve_glassalerts_emphasizedActionFromActions:(NSArray<UIAlertAction *> *)actions;
- (void)haoge_springtwelve_glassalerts_prepareTextFieldForGlassLayout:(UITextField *)field;
- (HaogeSpringTwelveGlassAlertsButton *)haoge_springtwelve_glassalerts_buttonForAction:(UIAlertAction *)action emphasized:(BOOL)emphasized;
- (NSArray *)haoge_springtwelve_glassalerts_businessChatActionItems;
- (HaogeSpringTwelveGlassAlertsButton *)haoge_springtwelve_glassalerts_buttonForBusinessChatActionItem:(id)item;
- (void)haoge_springtwelve_glassalerts_actionButtonTapped:(HaogeSpringTwelveGlassAlertsButton *)button;
- (void)haoge_springtwelve_glassalerts_businessChatActionButtonTapped:(HaogeSpringTwelveGlassAlertsButton *)button;
- (void)haoge_springtwelve_glassalerts_textFieldDidEndOnExit:(UITextField *)field;
- (void)haoge_springtwelve_glassalerts_keyboardWillChangeFrame:(NSNotification *)notification;
- (void)haoge_springtwelve_glassalerts_keyboardWillHide:(NSNotification *)notification;
- (void)haoge_springtwelve_glassalerts_animateKeyboardLayoutWithNotification:(NSNotification *)notification;
@end

@implementation HaogeSpringTwelveGlassAlertsOverlayView
// 0x82ec..0x93b0 (remaining tail is EH cleanup, not extra UI behavior).
- (instancetype)initWithAlertController:(UIAlertController *)alertController {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.alertController = alertController;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    self.accessibilityViewIsModal = YES;
    self.cardView = [[UIVisualEffectView alloc] initWithEffect:nil];
    UIVisualEffectView *card = self.cardView;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.clipsToBounds = YES;
    card.layer.cornerRadius = HaogeSpringTwelveGlassAlertsDefaultNumber(@"CardRadius");
    card.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:card];
    UIView *content = card.contentView;
    self.cardTintView = [[UIView alloc] initWithFrame:CGRectZero];
    self.cardTintView.translatesAutoresizingMaskIntoConstraints = NO;
    self.cardTintView.userInteractionEnabled = NO;
    [content addSubview:self.cardTintView];
    self.bodyScrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    UIScrollView *scroll = self.bodyScrollView;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = NO;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.backgroundColor = UIColor.clearColor;
    [content addSubview:scroll];
    self.bodyStackView = [[UIStackView alloc] initWithFrame:CGRectZero];
    UIStackView *body = self.bodyStackView;
    body.translatesAutoresizingMaskIntoConstraints = NO;
    body.axis = UILayoutConstraintAxisVertical;
    body.alignment = UIStackViewAlignmentFill;
    body.spacing = 8;
    [scroll addSubview:body];
    self.actionsStackView = [[UIStackView alloc] initWithFrame:CGRectZero];
    UIStackView *actions = self.actionsStackView;
    actions.translatesAutoresizingMaskIntoConstraints = NO;
    actions.axis = UILayoutConstraintAxisVertical;
    actions.alignment = UIStackViewAlignmentFill;
    actions.distribution = UIStackViewDistributionFillEqually;
    actions.spacing = HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonSpacing");
    [content addSubview:actions];
    self.cardPreferredWidthConstraint = [card.widthAnchor constraintEqualToConstant:HaogeSpringTwelveGlassAlertsDefaultNumber(@"CardWidth")];
    self.cardPreferredWidthConstraint.priority = 750;
    self.bodyLeadingConstraint = [scroll.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20];
    self.bodyTrailingConstraint = [scroll.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20];
    self.bodyMatchesContentHeightConstraint = [scroll.heightAnchor constraintEqualToAnchor:body.heightAnchor];
    self.bodyMatchesContentHeightConstraint.priority = 750;
    self.actionsTopConstraint = [actions.topAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:16];
    self.actionsTopConstraint.priority = 750;
    [actions.topAnchor constraintGreaterThanOrEqualToAnchor:scroll.bottomAnchor].active = YES;
    self.keyboardHeightConstraint = [card.heightAnchor constraintLessThanOrEqualToConstant:DBL_MAX];
    self.keyboardHeightConstraint.priority = 999;
    self.cardCenterYConstraint = [card.centerYAnchor constraintEqualToAnchor:self.centerYAnchor];
    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:self.centerXAnchor], self.cardCenterYConstraint,
        self.cardPreferredWidthConstraint,
        [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.safeAreaLayoutGuide.leadingAnchor constant:18],
        [card.trailingAnchor constraintLessThanOrEqualToAnchor:self.safeAreaLayoutGuide.trailingAnchor constant:-18],
        [card.heightAnchor constraintLessThanOrEqualToAnchor:self.safeAreaLayoutGuide.heightAnchor constant:-28],
        [self.cardTintView.topAnchor constraintEqualToAnchor:content.topAnchor],
        [self.cardTintView.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [self.cardTintView.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
        [self.cardTintView.bottomAnchor constraintEqualToAnchor:content.bottomAnchor],
        [scroll.topAnchor constraintEqualToAnchor:content.topAnchor constant:20],
        self.bodyLeadingConstraint, self.bodyTrailingConstraint,
        [scroll.heightAnchor constraintLessThanOrEqualToAnchor:self.safeAreaLayoutGuide.heightAnchor multiplier:.58],
        self.bodyMatchesContentHeightConstraint,
        [body.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [body.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [body.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [body.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [body.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor], self.actionsTopConstraint,
        [actions.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:16],
        [actions.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-16],
        [actions.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-16]
    ]];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(haoge_springtwelve_glassalerts_keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [center addObserver:self selector:@selector(haoge_springtwelve_glassalerts_keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    [self haoge_springtwelve_glassalerts_refreshAppearance];
    [self haoge_springtwelve_glassalerts_rebuildContent];
    return self;
}
// 0x9afc; original does not restore collection here (parent teardown must call it).
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
// 0x9bb0: short cards below 68 points use circular rather than continuous curve.
- (void)layoutSubviews {
    [super layoutSubviews];
    [self haoge_springtwelve_glassalerts_layoutNiceCallerScaledCollection];
    CGFloat height = CGRectGetHeight(self.cardView.bounds);
    if (height <= 0) return;
    self.cardView.layer.cornerCurve = height < 68 ? kCACornerCurveCircular : kCACornerCurveContinuous;
    self.cardView.layer.cornerRadius = MIN(HaogeSpringTwelveGlassAlertsDefaultNumber(@"CardRadius"), height/2);
}
// 0x9d58; thresholds .5 point / .001 scale avoid recursive layout churn.
- (void)haoge_springtwelve_glassalerts_layoutNiceCallerScaledCollection {
    UIView *container = self.niceCallerScaledContainer;
    UICollectionView *collection = self.niceCallerCollectionView;
    CGFloat width = CGRectGetWidth(self.niceCallerOriginalFrame);
    CGFloat height = CGRectGetHeight(self.niceCallerOriginalFrame);
    CGFloat available = CGRectGetWidth(container.bounds);
    if (!container || !collection || width <= 0 || height <= 0 || available <= 0) return;
    CGFloat scale = MIN(available / width, 1);
    CGFloat target = ceil(height * scale);
    if (fabs(self.niceCallerHeightConstraint.constant - target) > .5) {
        self.niceCallerHeightConstraint.constant = target;
        [self setNeedsLayout];
    }
    if (fabs(self.niceCallerAppliedScale - scale) > .001) {
        collection.transform = CGAffineTransformMakeScale(scale, scale);
        self.niceCallerAppliedScale = scale;
    }
    collection.center = CGPointMake(width * scale / 2, height * scale / 2);
}
// 0x9f40; title 17 semibold, standalone message 17 regular, other message 15.
- (UILabel *)haoge_springtwelve_glassalerts_labelWithText:(NSString *)text title:(BOOL)title standalone:(BOOL)standalone {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.numberOfLines = 0;
    label.lineBreakMode = NSLineBreakByWordWrapping;
    label.textAlignment = title ? (HaogeSpringTwelveGlassAlertsDefaultNumber(@"TitleAlignment") == 0 ? NSTextAlignmentCenter : NSTextAlignmentLeft) : NSTextAlignmentNatural;
    label.adjustsFontForContentSizeCategory = YES;
    label.textColor = title ? UIColor.labelColor : UIColor.secondaryLabelColor;
    [label setContentCompressionResistancePriority:1000 forAxis:UILayoutConstraintAxisVertical];
    UIFont *base = [UIFont systemFontOfSize:(title || standalone) ? 17 : 15 weight:title ? UIFontWeightSemibold : UIFontWeightRegular];
    label.font = [[UIFontMetrics metricsForTextStyle:title ? UIFontTextStyleHeadline : UIFontTextStyleBody] scaledFontForFont:base];
    return label;
}
// 0xa18c + block 0xa288: modify only lineBreakMode, retain all other attributes.
- (NSAttributedString *)haoge_springtwelve_glassalerts_attributedTextByAllowingWrapping:(NSAttributedString *)text {
    NSMutableAttributedString *result = [text mutableCopy];
    [text enumerateAttribute:NSParagraphStyleAttributeName inRange:NSMakeRange(0, text.length) options:0 usingBlock:^(NSParagraphStyle *style, NSRange range, BOOL *stop) {
        (void)stop;
        NSMutableParagraphStyle *paragraph = style ? [style mutableCopy] : [[NSMutableParagraphStyle alloc] init];
        paragraph.lineBreakMode = NSLineBreakByWordWrapping;
        [result addAttribute:NSParagraphStyleAttributeName value:paragraph range:range];
    }];
    return result;
}
// 0xa344 + 0xa5cc: title override only; message paragraph alignments survive.
- (UILabel *)haoge_springtwelve_glassalerts_labelWithAttributedText:(NSAttributedString *)text title:(BOOL)title {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.numberOfLines = 0;
    label.lineBreakMode = NSLineBreakByWordWrapping;
    label.textAlignment = title ? (HaogeSpringTwelveGlassAlertsDefaultNumber(@"TitleAlignment") == 0 ? NSTextAlignmentCenter : NSTextAlignmentLeft) : NSTextAlignmentNatural;
    label.adjustsFontForContentSizeCategory = YES;
    label.textColor = title ? UIColor.labelColor : UIColor.secondaryLabelColor;
    NSMutableAttributedString *result = [[self haoge_springtwelve_glassalerts_attributedTextByAllowingWrapping:text] mutableCopy];
    if (title) {
        [result enumerateAttribute:NSParagraphStyleAttributeName inRange:NSMakeRange(0, result.length) options:0 usingBlock:^(NSParagraphStyle *style, NSRange range, BOOL *stop) {
            (void)stop;
            NSMutableParagraphStyle *paragraph = style ? [style mutableCopy] : [[NSMutableParagraphStyle alloc] init];
            paragraph.alignment = label.textAlignment;
            [result addAttribute:NSParagraphStyleAttributeName value:paragraph range:range];
        }];
    }
    label.attributedText = result;
    label.accessibilityLabel = text.string;
    [label setContentCompressionResistancePriority:1000 forAxis:UILayoutConstraintAxisVertical];
    return label;
}
// 0xa6e4: composed sequences, not UTF-16 length or code-point count.
- (NSUInteger)haoge_springtwelve_glassalerts_composedCharacterCountForString:(NSString *)text {
    NSUInteger count = 0, index = 0;
    while (index < text.length) {
        NSRange sequence = [text rangeOfComposedCharacterSequenceAtIndex:index];
        index = NSMaxRange(sequence);
        count++;
    }
    return count;
}
// 0xa768: sheet / >2 / fixed ButtonLayout==1 / any title >7 graphemes.
- (BOOL)haoge_springtwelve_glassalerts_shouldUseVerticalLayoutForActions:(NSArray<UIAlertAction *> *)actions actionSheet:(BOOL)actionSheet {
    if (actionSheet || actions.count > 2 || HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonLayout") == 1) return YES;
    for (UIAlertAction *action in actions) {
        if ([self haoge_springtwelve_glassalerts_composedCharacterCountForString:action.title ?: @""] > 7) return YES;
    }
    return NO;
}
// 0xa94c
- (void)haoge_springtwelve_glassalerts_removeAllArrangedSubviewsFromStack:(UIStackView *)stack {
    for (UIView *view in [stack.arrangedSubviews copy]) {
        [stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
}
// 0xaab8: reset identity before frame, then restore original transform.
- (void)haoge_springtwelve_glassalerts_restoreNiceCallerCollection {
    UICollectionView *collection = self.niceCallerCollectionView;
    if (!collection) return;
    self.niceCallerHeightConstraint.active = NO;
    UIView *container = self.niceCallerScaledContainer;
    [self.bodyStackView removeArrangedSubview:container ?: collection];
    [collection removeFromSuperview];
    [container removeFromSuperview];
    collection.transform = CGAffineTransformIdentity;
    collection.translatesAutoresizingMaskIntoConstraints = self.niceCallerOriginalTranslatesAutoresizingMaskIntoConstraints;
    collection.autoresizingMask = self.niceCallerOriginalAutoresizingMask;
    collection.backgroundColor = self.niceCallerOriginalBackgroundColor;
    collection.opaque = self.niceCallerOriginalOpaque;
    UIView *parent = self.niceCallerOriginalSuperview;
    if (parent) {
        [parent insertSubview:collection atIndex:MIN(self.niceCallerOriginalSubviewIndex, parent.subviews.count)];
        collection.frame = self.niceCallerOriginalFrame;
        collection.transform = self.niceCallerOriginalTransform;
        [collection.collectionViewLayout invalidateLayout];
    }
    self.niceCallerCollectionView = nil;
    self.niceCallerOriginalSuperview = nil;
    self.niceCallerOriginalBackgroundColor = nil;
    self.niceCallerHeightConstraint = nil;
    self.niceCallerScaledContainer = nil;
    self.niceCallerAppliedScale = 0;
}
// 0xadb8: one entry remains unscaled; two entries use a clipped scaling wrapper.
- (void)haoge_springtwelve_glassalerts_embedNiceCallerCollection:(UICollectionView *)collection {
    if (!collection || collection.superview == self.bodyStackView || collection.superview == self.niceCallerScaledContainer) return;
    self.niceCallerCollectionView = collection;
    self.niceCallerOriginalSuperview = collection.superview;
    self.niceCallerOriginalSubviewIndex = [collection.superview.subviews indexOfObject:collection];
    self.niceCallerOriginalFrame = collection.frame;
    self.niceCallerOriginalTransform = collection.transform;
    self.niceCallerOriginalBackgroundColor = collection.backgroundColor;
    self.niceCallerOriginalOpaque = collection.opaque;
    self.niceCallerOriginalTranslatesAutoresizingMaskIntoConstraints = collection.translatesAutoresizingMaskIntoConstraints;
    self.niceCallerOriginalAutoresizingMask = collection.autoresizingMask;
    collection.backgroundColor = UIColor.clearColor;
    collection.opaque = NO;
    CGFloat width = CGRectGetWidth(self.niceCallerOriginalFrame);
    CGFloat height = CGRectGetHeight(self.niceCallerOriginalFrame);
    if ([HaogeSpringTwelveGlassAlertsSendObject(collection, @"dataArr") count] == 2) {
        UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
        container.translatesAutoresizingMaskIntoConstraints = NO;
        container.clipsToBounds = YES;
        self.niceCallerScaledContainer = container;
        collection.translatesAutoresizingMaskIntoConstraints = YES;
        collection.autoresizingMask = UIViewAutoresizingNone;
        collection.transform = CGAffineTransformIdentity;
        collection.frame = CGRectMake(0, 0, width, height);
        [container addSubview:collection];
        [self.bodyStackView addArrangedSubview:container];
        CGFloat available = MIN(self.cardPreferredWidthConstraint.constant, MAX(0, CGRectGetWidth(UIScreen.mainScreen.bounds) - 36)) - 24;
        CGFloat scale = MIN(1, MAX(.1, available / width));
        self.niceCallerHeightConstraint = [container.heightAnchor constraintEqualToConstant:ceil(height * scale)];
        collection.transform = CGAffineTransformMakeScale(scale, scale);
        collection.center = CGPointMake(width * scale / 2, height * scale / 2);
        self.niceCallerAppliedScale = scale;
    } else {
        collection.translatesAutoresizingMaskIntoConstraints = NO;
        [self.bodyStackView addArrangedSubview:collection];
        self.niceCallerHeightConstraint = [collection.heightAnchor constraintEqualToConstant:height];
    }
    self.niceCallerHeightConstraint.active = YES;
    [collection.collectionViewLayout invalidateLayout];
}
// 0xb4c0: preferred if contained; otherwise last default only when count >=2.
- (UIAlertAction *)haoge_springtwelve_glassalerts_emphasizedActionFromActions:(NSArray<UIAlertAction *> *)actions {
    UIAlertAction *preferred = self.alertController.preferredAction;
    if (preferred && [actions containsObject:preferred]) return preferred;
    if (actions.count >= 2) {
        for (UIAlertAction *action in actions.reverseObjectEnumerator) if (action.style == UIAlertActionStyleDefault) return action;
    }
    return nil;
}
// 0xb6b0: the actual UIAlertController textFields are moved, never recreated.
- (void)haoge_springtwelve_glassalerts_prepareTextFieldForGlassLayout:(UITextField *)field {
    [field removeFromSuperview];
    field.translatesAutoresizingMaskIntoConstraints = NO;
    field.backgroundColor = [UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:HaogeSpringTwelveGlassAlertsDefaultNumber(@"InputOpacity")];
    field.textColor = UIColor.labelColor;
    field.tintColor = UIColor.systemBlueColor;
    field.font = [UIFont systemFontOfSize:HaogeSpringTwelveGlassAlertsDefaultNumber(@"InputFontSize") weight:UIFontWeightRegular];
    field.layer.cornerRadius = HaogeSpringTwelveGlassAlertsDefaultNumber(@"InputRadius");
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.layer.borderWidth = .65;
    field.layer.borderColor = [UIColor.separatorColor colorWithAlphaComponent:.45].CGColor;
    field.clipsToBounds = YES;
    if (!field.leftView) {
        field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
        field.leftViewMode = UITextFieldViewModeAlways;
    }
    if (!objc_getAssociatedObject(field, &HaogeSpringTwelveGlassAlertsInputHeightKey)) {
        NSLayoutConstraint *height = [field.heightAnchor constraintGreaterThanOrEqualToConstant:44];
        height.active = YES;
        objc_setAssociatedObject(field, &HaogeSpringTwelveGlassAlertsInputHeightKey, height, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [field removeTarget:self action:@selector(haoge_springtwelve_glassalerts_textFieldDidEndOnExit:) forControlEvents:UIControlEventEditingDidEndOnExit];
    [field addTarget:self action:@selector(haoge_springtwelve_glassalerts_textFieldDidEndOnExit:) forControlEvents:UIControlEventEditingDidEndOnExit];
}
// 0xbaac
- (HaogeSpringTwelveGlassAlertsButton *)haoge_springtwelve_glassalerts_buttonForAction:(UIAlertAction *)action emphasized:(BOOL)emphasized {
    HaogeSpringTwelveGlassAlertsButton *button = [HaogeSpringTwelveGlassAlertsButton buttonWithType:UIButtonTypeCustom];
    button.alertAction = action;
    button.glassActionStyle = action.style;
    button.glassEmphasized = emphasized;
    [button setTitle:action.title ?: @"" forState:UIControlStateNormal];
    button.enabled = action.enabled;
    button.accessibilityLabel = action.title;
    [button haoge_springtwelve_glassalerts_refreshGlassAppearance];
    [button.heightAnchor constraintEqualToConstant:HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonHeight")].active = YES;
    [button addTarget:self action:@selector(haoge_springtwelve_glassalerts_actionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    objc_setAssociatedObject(action, HaogeSpringTwelveGlassAlertsActionButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return button;
}
// 0xbc94: direct child only; no recursive invented content discovery.
- (NSArray *)haoge_springtwelve_glassalerts_businessChatActionItems {
    Class listClass = NSClassFromString(@"BCActionsListViewController");
    if (!listClass) return @[];
    for (UIViewController *child in self.alertController.childViewControllers) {
        if (![child isKindOfClass:listClass] || ![child respondsToSelector:NSSelectorFromString(@"actionItems")]) continue;
        id array = HaogeSpringTwelveGlassAlertsSendObject(child, @"actionItems");
        if ([array isKindOfClass:NSArray.class]) return array;
    }
    return @[];
}
// 0xbe8c: business action icons use AlwaysTemplate; handler takes the item.
- (HaogeSpringTwelveGlassAlertsButton *)haoge_springtwelve_glassalerts_buttonForBusinessChatActionItem:(id)item {
    HaogeSpringTwelveGlassAlertsButton *button = [HaogeSpringTwelveGlassAlertsButton buttonWithType:UIButtonTypeCustom];
    button.businessChatActionItem = item;
    button.glassActionStyle = UIAlertActionStyleDefault;
    button.glassEmphasized = YES;
    NSString *title = HaogeSpringTwelveGlassAlertsSendObject(item, @"title") ?: @"";
    [button setTitle:title forState:UIControlStateNormal];
    UIImage *image = HaogeSpringTwelveGlassAlertsSendObject(item, @"icon");
    if (image) [button setImage:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
    button.accessibilityLabel = title;
    [button haoge_springtwelve_glassalerts_refreshGlassAppearance];
    [button.heightAnchor constraintEqualToConstant:HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonHeight")].active = YES;
    [button addTarget:self action:@selector(haoge_springtwelve_glassalerts_businessChatActionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    objc_setAssociatedObject(item, HaogeSpringTwelveGlassAlertsBusinessChatButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return button;
}
// 0xc0c8..0xd1a4; body actions scroll, cancel/footer actions remain pinned.
- (void)haoge_springtwelve_glassalerts_rebuildContent {
    UIAlertController *alert = self.alertController;
    if (!alert) return;
    [self haoge_springtwelve_glassalerts_restoreNiceCallerCollection];
    self.cardPreferredWidthConstraint.constant = HaogeSpringTwelveGlassAlertsDefaultNumber(@"CardWidth");
    self.bodyLeadingConstraint.constant = 20;
    self.bodyTrailingConstraint.constant = -20;
    for (UIAlertAction *action in [alert.actions copy]) objc_setAssociatedObject(action, HaogeSpringTwelveGlassAlertsActionButtonKey, nil, OBJC_ASSOCIATION_ASSIGN);
    NSArray *business = [self haoge_springtwelve_glassalerts_businessChatActionItems];
    for (id item in business) objc_setAssociatedObject(item, HaogeSpringTwelveGlassAlertsBusinessChatButtonKey, nil, OBJC_ASSOCIATION_ASSIGN);
    [self haoge_springtwelve_glassalerts_removeAllArrangedSubviewsFromStack:self.bodyStackView];
    [self haoge_springtwelve_glassalerts_removeAllArrangedSubviewsFromStack:self.actionsStackView];
    NSArray<UIAlertAction *> *actions = [alert.actions copy];
    BOOL sheet = alert.preferredStyle == UIAlertControllerStyleActionSheet;
    NSMutableArray<UIAlertAction *> *bodyActions = [NSMutableArray array];
    NSMutableArray<UIAlertAction *> *footerActions = [NSMutableArray array];
    if (sheet || actions.count >= 3) {
        for (UIAlertAction *action in actions) {
            [(action.style == UIAlertActionStyleCancel ? footerActions : bodyActions) addObject:action];
        }
    } else {
        [footerActions addObjectsFromArray:actions];
    }
    // 0xc494: preferredStyle != 0 (ordinary alert) takes emphasized helper;
    // ActionSheet (style 0) uses only preferredAction, never auto-emphasizes.
    UIAlertAction *emphasized = sheet ? alert.preferredAction : [self haoge_springtwelve_glassalerts_emphasizedActionFromActions:actions];
    id attributedTitle = HaogeSpringTwelveGlassAlertsSendObject(alert, @"_attributedTitle");
    if (![attributedTitle isKindOfClass:NSAttributedString.class]) attributedTitle = nil;
    id attributedMessage = HaogeSpringTwelveGlassAlertsSendObject(alert, @"_attributedMessage");
    if (![attributedMessage isKindOfClass:NSAttributedString.class]) attributedMessage = nil;
    BOOL hasTitle = [attributedTitle length] > 0 || alert.title.length > 0;
    BOOL hasMessage = [attributedMessage length] > 0 || alert.message.length > 0;
    if (hasTitle) {
        UILabel *label = [attributedTitle length] ? [self haoge_springtwelve_glassalerts_labelWithAttributedText:attributedTitle title:YES] :
            [self haoge_springtwelve_glassalerts_labelWithText:alert.title title:YES standalone:NO];
        [self.bodyStackView addArrangedSubview:label];
    }
    if (hasMessage) {
        UILabel *label = [attributedMessage length] ? [self haoge_springtwelve_glassalerts_labelWithAttributedText:attributedMessage title:NO] :
            [self haoge_springtwelve_glassalerts_labelWithText:alert.message title:NO standalone:!hasTitle];
        [self.bodyStackView addArrangedSubview:label];
    }
    NSArray<UITextField *> *fields = [alert.textFields copy];
    if (fields.count && (hasTitle || hasMessage)) {
        UIView *spacer = [[UIView alloc] initWithFrame:CGRectZero];
        spacer.translatesAutoresizingMaskIntoConstraints = NO;
        [spacer.heightAnchor constraintEqualToConstant:4].active = YES;
        [self.bodyStackView addArrangedSubview:spacer];
    }
    for (UITextField *field in fields) {
        [self haoge_springtwelve_glassalerts_prepareTextFieldForGlassLayout:field];
        [self.bodyStackView addArrangedSubview:field];
    }
    UICollectionView *nice = HaogeSpringTwelveGlassAlertsNiceCallerCollection(alert);
    if (nice) {
        if ([HaogeSpringTwelveGlassAlertsSendObject(nice, @"dataArr") count] == 2) {
            // 0xc940..0xca0c: no stored width -> 357, independent of ordinary 328.
            self.cardPreferredWidthConstraint.constant = HaogeSpringTwelveGlassAlertsDefaultNumber(@"NiceCallerCardWidth");
            self.bodyLeadingConstraint.constant = 12;
            self.bodyTrailingConstraint.constant = -12;
        }
        [self haoge_springtwelve_glassalerts_embedNiceCallerCollection:nice];
    }
    if (sheet && bodyActions.count && (hasTitle || hasMessage || fields.count)) {
        UIView *spacer = [[UIView alloc] initWithFrame:CGRectZero];
        spacer.translatesAutoresizingMaskIntoConstraints = NO;
        [spacer.heightAnchor constraintEqualToConstant:4].active = YES;
        [self.bodyStackView addArrangedSubview:spacer];
    }
    for (UIAlertAction *action in bodyActions) [self.bodyStackView addArrangedSubview:[self haoge_springtwelve_glassalerts_buttonForAction:action emphasized:action == emphasized]];
    for (id item in business) {
        if ([HaogeSpringTwelveGlassAlertsSendObject(item, @"title") length] && HaogeSpringTwelveGlassAlertsSendObject(item, @"handler")) {
            [self.bodyStackView addArrangedSubview:[self haoge_springtwelve_glassalerts_buttonForBusinessChatActionItem:item]];
        }
    }
    BOOL hasBody = hasTitle || hasMessage || fields.count || nice || bodyActions.count || business.count;
    self.bodyScrollView.hidden = !hasBody;
    if (hasBody) {
        self.bodyZeroHeightConstraint.active = NO;
        self.actionsTopConstraint.constant = footerActions.count ? (sheet ? 18 : 16) : 0;
    } else {
        if (!self.bodyZeroHeightConstraint) self.bodyZeroHeightConstraint = [self.bodyScrollView.heightAnchor constraintEqualToConstant:0];
        self.bodyZeroHeightConstraint.active = YES;
        self.actionsTopConstraint.constant = 0;
    }
    self.actionsStackView.axis = [self haoge_springtwelve_glassalerts_shouldUseVerticalLayoutForActions:footerActions actionSheet:sheet] ? UILayoutConstraintAxisVertical : UILayoutConstraintAxisHorizontal;
    for (UIAlertAction *action in footerActions) [self.actionsStackView addArrangedSubview:[self haoge_springtwelve_glassalerts_buttonForAction:action emphasized:action == emphasized]];
    for (UIView *view in self.bodyStackView.arrangedSubviews) {
        if ([view isKindOfClass:HaogeSpringTwelveGlassAlertsButton.class]) [self.bodyStackView setCustomSpacing:HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonSpacing") afterView:view];
    }
    self.actionsStackView.hidden = footerActions.count == 0;
    self.contentBuilt = YES;
    [self haoge_springtwelve_glassalerts_refreshAppearance];
    [self setNeedsLayout];
}
// 0xd7d0 + wrapper 0xdc08: all three original kinds of existing controls refresh.
- (void)haoge_springtwelve_glassalerts_refreshAppearance {
    HaogeSpringTwelveGlassAlertsConfigureMaterial(self.cardView, self.cardTintView, self.traitCollection, HaogeSpringTwelveGlassAlertsDefaultNumber(@"CardRadius"));
    for (UIAlertAction *action in self.alertController.actions) {
        HaogeSpringTwelveGlassAlertsButton *button = objc_getAssociatedObject(action, HaogeSpringTwelveGlassAlertsActionButtonKey);
        [button haoge_springtwelve_glassalerts_refreshGlassAppearance];
    }
    for (id item in [self haoge_springtwelve_glassalerts_businessChatActionItems]) {
        HaogeSpringTwelveGlassAlertsButton *button = objc_getAssociatedObject(item, HaogeSpringTwelveGlassAlertsBusinessChatButtonKey);
        [button haoge_springtwelve_glassalerts_refreshGlassAppearance];
    }
    for (UITextField *field in self.alertController.textFields) field.layer.borderColor = [UIColor.separatorColor colorWithAlphaComponent:.45].CGColor;
}
// 0xddb4
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self haoge_springtwelve_glassalerts_refreshAppearance];
}
// 0xde28, fallback completion 0xe194. Native dismissal triggers handler itself.
- (void)haoge_springtwelve_glassalerts_actionButtonTapped:(HaogeSpringTwelveGlassAlertsButton *)button {
    if (self.isDismissing || !button.enabled) return;
    if (self.previewDismissHandler) {
        self.isDismissing = YES;
        [self endEditing:YES];
        self.previewDismissHandler();
        return;
    }
    UIAlertAction *action = button.alertAction;
    UIAlertController *alert = self.alertController;
    HaogeSpringTwelveGlassAlertsActionHandlerBox *box = objc_getAssociatedObject(action, HaogeSpringTwelveGlassAlertsHandlerKey);
    if (!action || !alert || !box) return;
    self.isDismissing = YES;
    [self endEditing:YES];
    for (UIAlertAction *candidate in alert.actions) {
        HaogeSpringTwelveGlassAlertsButton *candidateButton = objc_getAssociatedObject(candidate, HaogeSpringTwelveGlassAlertsActionButtonKey);
        candidateButton.enabled = NO;
    }
    SEL dismiss = NSSelectorFromString(@"_dismissAnimated:triggeringAction:");
    if ([alert respondsToSelector:dismiss]) {
        ((void (*)(id, SEL, BOOL, id))objc_msgSend)(alert, dismiss, YES, action);
    } else {
        void (^handler)(UIAlertAction *) = [box.handler copy];
        [alert dismissViewControllerAnimated:YES completion:^{ if (handler) handler(action); }];
    }
}
// 0xe1e4: disable both groups, directly call business handler(item), no own dismiss.
- (void)haoge_springtwelve_glassalerts_businessChatActionButtonTapped:(HaogeSpringTwelveGlassAlertsButton *)button {
    if (self.isDismissing || !button.enabled) return;
    id item = button.businessChatActionItem;
    void (^handler)(id) = HaogeSpringTwelveGlassAlertsSendObject(item, @"handler");
    if (!item || !handler) return;
    self.isDismissing = YES;
    [self endEditing:YES];
    for (id candidate in [self haoge_springtwelve_glassalerts_businessChatActionItems]) {
        HaogeSpringTwelveGlassAlertsButton *candidateButton = objc_getAssociatedObject(candidate, HaogeSpringTwelveGlassAlertsBusinessChatButtonKey);
        candidateButton.enabled = NO;
    }
    for (UIAlertAction *candidate in self.alertController.actions) {
        HaogeSpringTwelveGlassAlertsButton *candidateButton = objc_getAssociatedObject(candidate, HaogeSpringTwelveGlassAlertsActionButtonKey);
        candidateButton.enabled = NO;
    }
    handler(item);
}
// 0xe510: Return is an action trigger, not creation of a replacement text field.
- (void)haoge_springtwelve_glassalerts_textFieldDidEndOnExit:(UITextField *)field {
    (void)field;
    NSArray<UIAlertAction *> *actions = self.alertController.actions;
    UIAlertAction *target = [self haoge_springtwelve_glassalerts_emphasizedActionFromActions:actions];
    if (!target) {
        for (UIAlertAction *action in actions) {
            if (action.style != UIAlertActionStyleCancel && action.enabled) { target = action; break; }
        }
    }
    HaogeSpringTwelveGlassAlertsButton *button = objc_getAssociatedObject(target, HaogeSpringTwelveGlassAlertsActionButtonKey);
    if (button.enabled) [button sendActionsForControlEvents:UIControlEventTouchUpInside];
}
// 0xe710: outside tap only dismisses action sheets; cancel action is tried first.
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesEnded:touches withEvent:event];
    if (self.isDismissing || self.alertController.preferredStyle != UIAlertControllerStyleActionSheet) return;
    CGPoint point = [touches.anyObject locationInView:self];
    CGRect cardFrame = [self.cardView.superview convertRect:self.cardView.frame toView:self];
    if (CGRectContainsPoint(cardFrame, point)) return;
    UIAlertAction *cancel = nil;
    for (UIAlertAction *action in self.alertController.actions) {
        if (action.style == UIAlertActionStyleCancel) { cancel = action; break; }
    }
    HaogeSpringTwelveGlassAlertsButton *button = objc_getAssociatedObject(cancel, HaogeSpringTwelveGlassAlertsActionButtonKey);
    if (button.enabled) { [button sendActionsForControlEvents:UIControlEventTouchUpInside]; return; }
    self.isDismissing = YES;
    if (self.previewDismissHandler) self.previewDismissHandler();
    else [self.alertController dismissViewControllerAnimated:YES completion:nil];
}
// 0xeaf0 + block 0xecac. No backdrop dimmer was added by this class.
- (void)haoge_springtwelve_glassalerts_prepareForPresentationAnimated:(BOOL)animated {
    BOOL animate = animated && !UIAccessibilityIsReduceMotionEnabled();
    self.isDismissing = NO;
    self.alpha = 1;
    self.cardView.alpha = animate ? 0 : 1;
    self.cardView.transform = animate ? CGAffineTransformMakeScale(.9, .9) : CGAffineTransformIdentity;
    if (animate) {
        [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled() ? 0 : HaogeSpringTwelveGlassAlertsDefaultNumber(@"PresentationDuration")
            delay:.02 usingSpringWithDamping:.78 initialSpringVelocity:.45 options:6 animations:^{
                self.cardView.alpha = 1;
                self.cardView.transform = CGAffineTransformIdentity;
            } completion:nil];
    }
}
// 0xed58
- (void)haoge_springtwelve_glassalerts_prepareForDismissalAnimated:(BOOL)animated {
    [self haoge_springtwelve_glassalerts_prepareForDismissalAnimated:animated completion:nil];
}
// 0xed60 + blocks 0xee90 / 0xef1c. Completion is void(void), not void(BOOL).
- (void)haoge_springtwelve_glassalerts_prepareForDismissalAnimated:(BOOL)animated completion:(void (^)(void))completion {
    NSTimeInterval duration = animated && !UIAccessibilityIsReduceMotionEnabled() ? HaogeSpringTwelveGlassAlertsDefaultNumber(@"DismissalDuration") : 0;
    [UIView animateWithDuration:duration delay:0 options:0x10004 animations:^{
        self.alpha = 0;
        self.cardView.transform = CGAffineTransformMakeScale(.96, .96);
    } completion:^(BOOL finished) { (void)finished; if (completion) completion(); }];
}
// 0xef40: geometry is in window coordinates, keeping the card above keyboard.
- (void)haoge_springtwelve_glassalerts_keyboardWillChangeFrame:(NSNotification *)notification {
    UIWindow *window = self.window;
    if (!window || !self.alertController.textFields.count) return;
    CGRect keyboard = [window convertRect:[notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue] fromWindow:nil];
    CGRect safe = [self convertRect:self.safeAreaLayoutGuide.layoutFrame toView:window];
    CGFloat keyboardTop = CGRectGetMinY(keyboard);
    BOOL visible = keyboardTop < CGRectGetMaxY(window.bounds);
    self.keyboardHeightConstraint.constant = MAX(120, keyboardTop - CGRectGetMinY(safe) - 28);
    self.keyboardHeightConstraint.active = visible;
    self.cardCenterYConstraint.constant = 0;
    [self layoutIfNeeded];
    CGRect card = [self.cardView convertRect:self.cardView.bounds toView:window];
    CGFloat overlap = CGRectGetMaxY(card) - keyboardTop + 18;
    CGFloat room = MAX(0, CGRectGetMinY(card) - CGRectGetMinY(safe));
    self.cardCenterYConstraint.constant = visible && overlap > 0 ? -MIN(overlap, room) : 0;
    [self haoge_springtwelve_glassalerts_animateKeyboardLayoutWithNotification:notification];
}
// 0xf444
- (void)haoge_springtwelve_glassalerts_keyboardWillHide:(NSNotification *)notification {
    self.keyboardHeightConstraint.active = NO;
    self.cardCenterYConstraint.constant = 0;
    [self haoge_springtwelve_glassalerts_animateKeyboardLayoutWithNotification:notification];
}
// 0xf4f4 + block 0xf668; original uses keyboard curve <<16, no guessed spring.
- (void)haoge_springtwelve_glassalerts_animateKeyboardLayoutWithNotification:(NSNotification *)notification {
    NSTimeInterval duration = [notification.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    UIViewAnimationOptions options = ((NSUInteger)[notification.userInfo[UIKeyboardAnimationCurveUserInfoKey] integerValue] << 16) | UIViewAnimationOptionBeginFromCurrentState;
    [UIView animateWithDuration:duration delay:0 options:options animations:^{ [self layoutIfNeeded]; } completion:nil];
}
@end
