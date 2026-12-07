#import "HaogeSpringTwelveAppCleanerInternal.h"
#import <QuartzCore/QuartzCore.h>

static BOOL haoge_springtwelve_appcleaner_cardMode(UIView *view) {
    if (!view.window || view.hidden || view.alpha < 0.1) return NO;
    CGRect frame = [view convertRect:view.bounds toView:view.window];
    CGFloat width = view.window.bounds.size.width;
    return isfinite(frame.size.width) && isfinite(width) && width > 0 &&
        frame.size.width > 0 && frame.size.width < width * 0.95;
}
static NSArray<NSString *> *haoge_springtwelve_appcleaner_cardIdentifiers(UIView *view) {
    return haoge_springtwelve_appcleaner_identifiers(haoge_springtwelve_appcleaner_object(view, "appLayout"));
}
static void haoge_springtwelve_appcleaner_feedback(void) {
    if (!haoge_springtwelve_appcleaner_active() || !NSClassFromString(@"UIImpactFeedbackGenerator")) return;
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
}

@implementation HaogeSpringTwelveAppCleanerCard
- (void)haoge_springtwelve_appcleaner_refresh {
    if (!NSThread.isMainThread) return;
    UIView *view = haoge_springtwelve_appcleaner_view;
    BOOL active = haoge_springtwelve_appcleaner_active();
    if (!active) {
        haoge_springtwelve_appcleaner_pan.enabled = NO;
        haoge_springtwelve_appcleaner_icon.hidden = YES;
        haoge_springtwelve_appcleaner_icon.userInteractionEnabled = NO;
        haoge_springtwelve_appcleaner_armed = NO;
        haoge_springtwelve_appcleaner_beganIdentifiers = nil;
        return;
    }
    if (!view) return;
    NSArray *identifiers = haoge_springtwelve_appcleaner_cardIdentifiers(view);
    HaogeSpringTwelveAppCleanerLockStore *store = [HaogeSpringTwelveAppCleanerLockStore haoge_springtwelve_appcleaner_shared];
    BOOL usable = identifiers.count && [store haoge_springtwelve_appcleaner_ready] &&
        haoge_springtwelve_appcleaner_cardSafe(view, haoge_springtwelve_appcleaner_pan);
    if (usable && !haoge_springtwelve_appcleaner_pan) {
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self
            action:@selector(haoge_springtwelve_appcleaner_pull:)];
        pan.cancelsTouchesInView = NO;
        pan.delegate = self;
        [view addGestureRecognizer:pan];
        haoge_springtwelve_appcleaner_pan = pan;
    }
    haoge_springtwelve_appcleaner_pan.enabled = usable;
    BOOL locked = NO;
    for (NSString *identifier in identifiers) if ([store haoge_springtwelve_appcleaner_locked:identifier]) locked = YES;
    if (usable && locked && !haoge_springtwelve_appcleaner_icon) {
        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"lock.fill"]];
        icon.tintColor = UIColor.whiteColor;
        icon.contentMode = UIViewContentModeScaleAspectFit;
        icon.userInteractionEnabled = NO;
        icon.layer.shadowColor = UIColor.blackColor.CGColor;
        icon.layer.shadowOpacity = 0.7f;
        icon.layer.shadowRadius = 2;
        icon.layer.shadowOffset = CGSizeMake(0, 1);
        icon.layer.zPosition = 9999;
        [view addSubview:icon];
        haoge_springtwelve_appcleaner_icon = icon;
    }
    haoge_springtwelve_appcleaner_icon.hidden = !usable || !locked;
    haoge_springtwelve_appcleaner_icon.frame = CGRectMake(14, 14, 22, 22);
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture {
    if (gesture != haoge_springtwelve_appcleaner_pan || !haoge_springtwelve_appcleaner_active()) return NO;
    UIView *view = haoge_springtwelve_appcleaner_view;
    if (!haoge_springtwelve_appcleaner_cardMode(view) || !haoge_springtwelve_appcleaner_cardSafe(view, gesture) ||
        !haoge_springtwelve_appcleaner_cardIdentifiers(view).count) {
        haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagPanRejected);
        return NO;
    }
    CGPoint velocity = [(UIPanGestureRecognizer *)gesture velocityInView:view];
    return haoge_springtwelve_appcleaner_policyDirection(velocity.x, velocity.y);
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    (void)other;
    return gesture == haoge_springtwelve_appcleaner_pan && haoge_springtwelve_appcleaner_active();
}
- (void)haoge_springtwelve_appcleaner_pull:(UIPanGestureRecognizer *)pan {
    if (!NSThread.isMainThread || pan != haoge_springtwelve_appcleaner_pan) return;
    UIView *view = haoge_springtwelve_appcleaner_view;
    if (!haoge_springtwelve_appcleaner_active() || !haoge_springtwelve_appcleaner_cardMode(view) ||
        !haoge_springtwelve_appcleaner_cardSafe(view, pan)) {
        haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagPanRejected);
        haoge_springtwelve_appcleaner_armed = NO;
        haoge_springtwelve_appcleaner_beganIdentifiers = nil;
        return;
    }
    CGPoint translation = [pan translationInView:view.superview];
    if (pan.state == UIGestureRecognizerStateBegan) {
        haoge_springtwelve_appcleaner_beganEpoch = haoge_springtwelve_appcleaner_generation();
        haoge_springtwelve_appcleaner_armed = NO;
        haoge_springtwelve_appcleaner_beganIdentifiers = haoge_springtwelve_appcleaner_cardIdentifiers(view);
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        BOOL armed = haoge_springtwelve_appcleaner_policyPull(translation.x, translation.y);
        if (armed && !haoge_springtwelve_appcleaner_armed) haoge_springtwelve_appcleaner_feedback();
        haoge_springtwelve_appcleaner_armed = armed;
    } else if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled ||
               pan.state == UIGestureRecognizerStateFailed) {
        BOOL commit = haoge_springtwelve_appcleaner_policyShouldToggle(haoge_springtwelve_appcleaner_armed,
            pan.state == UIGestureRecognizerStateEnded, pan.state == UIGestureRecognizerStateCancelled,
            translation.x, translation.y);
        NSArray *began = haoge_springtwelve_appcleaner_beganIdentifiers;
        haoge_springtwelve_appcleaner_armed = NO;
        haoge_springtwelve_appcleaner_beganIdentifiers = nil;
        NSArray *now = haoge_springtwelve_appcleaner_cardIdentifiers(view);
        if (commit && began.count && [now isEqualToArray:began] &&
            haoge_springtwelve_appcleaner_policySameGeneration(haoge_springtwelve_appcleaner_beganEpoch,
                haoge_springtwelve_appcleaner_generation())) {
            BOOL saved = [[HaogeSpringTwelveAppCleanerLockStore haoge_springtwelve_appcleaner_shared]
                haoge_springtwelve_appcleaner_toggle:now];
            if (saved) haoge_springtwelve_appcleaner_feedback();
            [self haoge_springtwelve_appcleaner_refresh];
        }
    }
}
@end

@implementation HaogeSpringTwelveAppCleanerButton
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = [UIColor colorWithWhite:0.15 alpha:0.78];
    self.layer.cornerRadius = 22;
    self.layer.zPosition = 9999;
    self.tintColor = UIColor.whiteColor;
    [self setImage:[UIImage systemImageNamed:@"trash.fill"] forState:UIControlStateNormal];
    self.accessibilityLabel = @"清理未锁定后台应用";
    [self addTarget:self action:@selector(haoge_springtwelve_appcleaner_press) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(haoge_springtwelve_appcleaner_release)
        forControlEvents:UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [self addTarget:self action:@selector(haoge_springtwelve_appcleaner_tap) forControlEvents:UIControlEventTouchUpInside];
    return self;
}
- (void)haoge_springtwelve_appcleaner_cancel {
    haoge_springtwelve_appcleaner_actionToken++;
    haoge_springtwelve_appcleaner_busy = NO;
    [haoge_springtwelve_appcleaner_emitter removeFromSuperlayer];
    haoge_springtwelve_appcleaner_emitter = nil;
    [self.layer removeAllAnimations];
    self.transform = CGAffineTransformIdentity;
    self.imageView.alpha = 1;
}
- (void)haoge_springtwelve_appcleaner_press {
    if (!haoge_springtwelve_appcleaner_active() || haoge_springtwelve_appcleaner_busy ||
        !haoge_springtwelve_appcleaner_ownerSafe(haoge_springtwelve_appcleaner_owner)) return;
    __weak HaogeSpringTwelveAppCleanerButton *weakSelf = self;
    [UIView animateWithDuration:0.12 animations:^{
        HaogeSpringTwelveAppCleanerButton *strongSelf = weakSelf;
        strongSelf.transform = CGAffineTransformMakeScale(0.85, 0.85);
    }];
}
- (void)haoge_springtwelve_appcleaner_release {
    if (!haoge_springtwelve_appcleaner_active()) return;
    __weak HaogeSpringTwelveAppCleanerButton *weakSelf = self;
    [UIView animateWithDuration:0.12 animations:^{
        HaogeSpringTwelveAppCleanerButton *strongSelf = weakSelf;
        strongSelf.transform = CGAffineTransformIdentity;
    }];
}
- (void)haoge_springtwelve_appcleaner_tap {
    if (!haoge_springtwelve_appcleaner_active() || haoge_springtwelve_appcleaner_busy ||
        self.hidden || !self.userInteractionEnabled || !self.window ||
        !haoge_springtwelve_appcleaner_ownerSafe(haoge_springtwelve_appcleaner_owner)) return;
    [self haoge_springtwelve_appcleaner_release];
    haoge_springtwelve_appcleaner_busy = YES;
    self.enabled = NO;
    self.imageView.alpha = 0;
    haoge_springtwelve_appcleaner_feedback();
    NSUInteger token = ++haoge_springtwelve_appcleaner_actionToken;
    NSUInteger epoch = haoge_springtwelve_appcleaner_generation();
    UIWindow *window = self.window;
    __weak UIWindow *weakWindow = window;
    __weak HaogeSpringTwelveAppCleanerButton *weakSelf = self;

    UIGraphicsBeginImageContextWithOptions(CGSizeMake(6, 6), NO, 1);
    [UIColor.whiteColor setFill];
    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 6, 6)] fill];
    UIImage *dot = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    CAEmitterLayer *emitter = [CAEmitterLayer layer];
    emitter.emitterPosition = CGPointMake(22, 22);
    emitter.emitterShape = kCAEmitterLayerCircle;
    NSMutableArray *cells = [NSMutableArray array];
    for (UIColor *color in @[UIColor.systemBlueColor, UIColor.systemRedColor, UIColor.systemYellowColor, UIColor.systemGreenColor]) {
        CAEmitterCell *cell = [CAEmitterCell emitterCell];
        cell.contents = (__bridge id)dot.CGImage;
        cell.color = color.CGColor;
        cell.birthRate = 55;
        cell.lifetime = 0.5f;
        cell.velocity = 110;
        cell.velocityRange = 25;
        cell.emissionRange = (CGFloat)(2 * M_PI);
        cell.alphaSpeed = -2;
        cell.scale = 0.6;
        cell.scaleSpeed = -0.6;
        [cells addObject:cell];
    }
    emitter.emitterCells = cells;
    [self.layer addSublayer:emitter];
    haoge_springtwelve_appcleaner_emitter = emitter;
    __weak CAEmitterLayer *weakEmitter = emitter;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50000000), dispatch_get_main_queue(), ^{
        weakEmitter.birthRate = 0;
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150000000), dispatch_get_main_queue(), ^{
        HaogeSpringTwelveAppCleanerButton *strongSelf = weakSelf;
        if (!strongSelf || token != strongSelf->haoge_springtwelve_appcleaner_actionToken ||
            epoch != haoge_springtwelve_appcleaner_generation() || !haoge_springtwelve_appcleaner_active() ||
            strongSelf.hidden || !strongSelf.userInteractionEnabled || !weakWindow || strongSelf.window != weakWindow) return;
        UIViewController *owner = strongSelf->haoge_springtwelve_appcleaner_owner;
        if ([owner isKindOfClass:UIViewController.class] && owner.isViewLoaded &&
            strongSelf.superview == owner.view && haoge_springtwelve_appcleaner_ownerSafe(owner))
            haoge_springtwelve_appcleaner_clean(owner);
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 600000000), dispatch_get_main_queue(), ^{
        HaogeSpringTwelveAppCleanerButton *strongSelf = weakSelf;
        if (!strongSelf || token != strongSelf->haoge_springtwelve_appcleaner_actionToken) return;
        [strongSelf haoge_springtwelve_appcleaner_cancel];
        if (haoge_springtwelve_appcleaner_active()) haoge_springtwelve_appcleaner_refreshTracked();
    });
}
@end

@implementation HaogeSpringTwelveAppCleanerController
- (void)haoge_springtwelve_appcleaner_hide {
    if (!NSThread.isMainThread) return;
    HaogeSpringTwelveAppCleanerButton *button = haoge_springtwelve_appcleaner_button;
    [button haoge_springtwelve_appcleaner_cancel];
    button.hidden = YES;
    button.alpha = 0;
    button.enabled = NO;
    button.userInteractionEnabled = NO;
}
- (void)haoge_springtwelve_appcleaner_refresh {
    if (!NSThread.isMainThread) return;
    UIViewController *controller = haoge_springtwelve_appcleaner_controller;
    if (!haoge_springtwelve_appcleaner_active() || !controller.isViewLoaded ||
        !haoge_springtwelve_appcleaner_canClean(controller) || !haoge_springtwelve_appcleaner_ownerSafe(controller) ||
        ![[HaogeSpringTwelveAppCleanerLockStore haoge_springtwelve_appcleaner_shared] haoge_springtwelve_appcleaner_ready]) {
        [self haoge_springtwelve_appcleaner_hide]; return;
    }
    UIView *view = controller.view;
    UIWindow *window = view.window;
    if (!window || view.hidden || view.alpha < 0.1) { [self haoge_springtwelve_appcleaner_hide]; return; }
    id visible = haoge_springtwelve_appcleaner_object(controller, "visibleItemContainers");
    NSArray *containers = nil;
    @try {
        containers = haoge_springtwelve_appcleaner_snapshot([visible isKindOfClass:NSDictionary.class] ? [visible allValues] : visible);
    } @catch (__unused NSException *exception) { }
    CGFloat width = window.bounds.size.width, height = window.bounds.size.height;
    BOOL centered = NO, wide = NO;
    if (isfinite(width) && isfinite(height) && width > 0 && height > 0) {
        for (id candidate in containers) {
            if (![candidate isKindOfClass:UIView.class]) continue;
            UIView *card = candidate;
            if (card.window != window || card.hidden || card.alpha < 0.9) continue;
            CGRect frame = [card convertRect:card.bounds toView:window];
            CGFloat ratio = frame.size.width / width, midY = CGRectGetMidY(frame);
            if (!isfinite(ratio) || !isfinite(midY)) continue;
            if (ratio > 0.73) { wide = YES; break; }
            if (ratio >= 0.4 && midY > height * 0.35 && midY < height * 0.65) centered = YES;
        }
    }
    if (!centered || wide || !isfinite(view.bounds.size.width) || !isfinite(view.bounds.size.height) ||
        view.bounds.size.width < 44 || view.bounds.size.height < 44) {
        [self haoge_springtwelve_appcleaner_hide]; return;
    }
    HaogeSpringTwelveAppCleanerButton *button = haoge_springtwelve_appcleaner_button;
    if (button && button.superview != view) {
        [button haoge_springtwelve_appcleaner_cancel];
        [button removeFromSuperview];
        haoge_springtwelve_appcleaner_button = nil;
        button = nil;
    }
    if (!button) {
        button = [[HaogeSpringTwelveAppCleanerButton alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
        button->haoge_springtwelve_appcleaner_owner = controller;
        [view addSubview:button];
        haoge_springtwelve_appcleaner_button = button;
    }
    CGFloat inset = view.safeAreaInsets.bottom;
    if (!isfinite(inset) || inset < 0) inset = 0;
    button.center = CGPointMake(round(view.bounds.size.width * 0.5),
        MAX(22, round(view.bounds.size.height - MAX(inset + 15, 25) - 22)));
    button.hidden = NO;
    button.alpha = 1;
    button.enabled = !button->haoge_springtwelve_appcleaner_busy;
    button.userInteractionEnabled = YES;
    haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagButtonVisible);
}
@end
