#import "HaogeSpringTwelveBatteryOverlay.h"
#import <math.h>

@interface HaogeSpringTwelveBatteryOverlayWindow : UIWindow
@property(nonatomic,weak) UIView *haoge_springtwelve_battery_interactivePanel;
@end
@implementation HaogeSpringTwelveBatteryOverlayWindow
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:p withEvent:event];
    return self.haoge_springtwelve_battery_interactivePanel && [hit isDescendantOfView:self.haoge_springtwelve_battery_interactivePanel] ? hit : nil;
}
@end

@interface HaogeSpringTwelveBatteryOverlay ()
@property(nonatomic,strong) HaogeSpringTwelveBatteryOverlayWindow *haoge_springtwelve_battery_window;
@property(nonatomic,strong) UIView *haoge_springtwelve_battery_panel;
@property(nonatomic,strong) NSTimer *haoge_springtwelve_battery_dismissTimer;
@property(nonatomic,readwrite,getter=haoge_springtwelve_battery_isVisible, setter=haoge_springtwelve_battery_setVisible:) BOOL haoge_springtwelve_battery_visible;
@property(nonatomic,copy) NSArray<NSArray *> *haoge_springtwelve_battery_leftRows;
@property(nonatomic,copy) NSArray<NSArray *> *haoge_springtwelve_battery_rightRows;
@property(nonatomic,copy) NSString *haoge_springtwelve_battery_titleText;
@property(nonatomic,copy) NSString *haoge_springtwelve_battery_footerText;
@end

static NSString *HaogeSpringTwelveBatteryDisplay(id value) {
    if ([value isKindOfClass:NSString.class]) return [value length] ? value : @"—";
    if ([value isKindOfClass:NSNumber.class]) return [value stringValue];
    return @"—";
}
static NSArray *HaogeSpringTwelveBatteryRow(id value) {
    return [value isKindOfClass:NSArray.class] ? value : @[];
}

@implementation HaogeSpringTwelveBatteryOverlay
- (void)haoge_springtwelve_battery_onMain:(dispatch_block_t)block {
    if (NSThread.isMainThread) block(); else dispatch_async(dispatch_get_main_queue(), block);
}
- (void)haoge_springtwelve_battery_showWithLeftRows:(NSArray<NSArray *> *)leftRows rightRows:(NSArray<NSArray *> *)rightRows
                   title:(NSString *)title footer:(NSString *)footer duration:(NSNumber *)duration {
    [self haoge_springtwelve_battery_onMain:^{
        [self haoge_springtwelve_battery_dismissOnMain];
        [self haoge_springtwelve_battery_setRowsLeft:leftRows right:rightRows title:title footer:footer];
        [self haoge_springtwelve_battery_createWindow];
        [self haoge_springtwelve_battery_rebuildPanel];
        self.haoge_springtwelve_battery_window.hidden = NO;
        self.haoge_springtwelve_battery_visible = YES;
        UIView *panel = self.haoge_springtwelve_battery_panel;
        panel.alpha = 0;
        panel.transform = CGAffineTransformMakeTranslation(0, -24);
        // Reconstructed animation durations, not a claim of exact original timing.
        [UIView animateWithDuration:0.25 animations:^{ panel.alpha = 1; panel.transform = CGAffineTransformIdentity; }];
        if (duration) [self haoge_springtwelve_battery_setDismissAfter:duration.doubleValue];
    }];
}
- (void)haoge_springtwelve_battery_updateWithLeftRows:(NSArray<NSArray *> *)leftRows rightRows:(NSArray<NSArray *> *)rightRows
                     title:(NSString *)title footer:(NSString *)footer duration:(NSNumber *)duration {
    [self haoge_springtwelve_battery_onMain:^{
        // Never revive a dismissed window from a late data callback.
        if (!self.haoge_springtwelve_battery_visible || !self.haoge_springtwelve_battery_window) return;
        [self haoge_springtwelve_battery_setRowsLeft:leftRows right:rightRows title:title footer:footer];
        [self haoge_springtwelve_battery_rebuildPanel];
        // nil means preserve the existing deadline, including during 1Hz refresh.
        if (duration) [self haoge_springtwelve_battery_setDismissAfter:duration.doubleValue];
    }];
}
- (void)haoge_springtwelve_battery_setRowsLeft:(NSArray *)left right:(NSArray *)right title:(NSString *)title footer:(NSString *)footer {
    self.haoge_springtwelve_battery_leftRows = [left isKindOfClass:NSArray.class] ? [left copy] : @[];
    self.haoge_springtwelve_battery_rightRows = [right isKindOfClass:NSArray.class] ? [right copy] : @[];
    self.haoge_springtwelve_battery_titleText = [title isKindOfClass:NSString.class] && title.length ? title : @"设备信息";
    self.haoge_springtwelve_battery_footerText = [footer isKindOfClass:NSString.class] ? footer : @"by：设置合集";
}
- (void)haoge_springtwelve_battery_createWindow {
    UIWindowScene *chosen = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:UIWindowScene.class] && scene.activationState == UISceneActivationStateForegroundActive) {
            chosen = (UIWindowScene *)scene; break;
        }
    }
    CGRect bounds = chosen ? chosen.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
    self.haoge_springtwelve_battery_window = chosen ? [[HaogeSpringTwelveBatteryOverlayWindow alloc] initWithWindowScene:chosen]
                         : [[HaogeSpringTwelveBatteryOverlayWindow alloc] initWithFrame:bounds];
    self.haoge_springtwelve_battery_window.frame = bounds;
    self.haoge_springtwelve_battery_window.windowLevel = UIWindowLevelAlert + 1;
    self.haoge_springtwelve_battery_window.backgroundColor = UIColor.clearColor;
    self.haoge_springtwelve_battery_window.opaque = NO;
    UIViewController *root = [UIViewController new];
    root.view.frame = self.haoge_springtwelve_battery_window.bounds;
    root.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    root.view.backgroundColor = UIColor.clearColor;
    self.haoge_springtwelve_battery_window.rootViewController = root;
    // Do not makeKeyAndVisible: the prior key window and keyboard focus stay intact.
}
- (UILabel *)haoge_springtwelve_battery_label:(NSString *)text frame:(CGRect)frame font:(UIFont *)font color:(UIColor *)color {
    UILabel *haoge_springtwelve_battery_label = [[UILabel alloc] initWithFrame:frame];
    haoge_springtwelve_battery_label.text = text; haoge_springtwelve_battery_label.font = font; haoge_springtwelve_battery_label.textColor = color;
    haoge_springtwelve_battery_label.adjustsFontSizeToFitWidth = YES; haoge_springtwelve_battery_label.minimumScaleFactor = 0.7;
    haoge_springtwelve_battery_label.numberOfLines = 1;
    return haoge_springtwelve_battery_label;
}
- (void)haoge_springtwelve_battery_rebuildPanel {
    [self.haoge_springtwelve_battery_panel removeFromSuperview];
    CGRect bounds = self.haoge_springtwelve_battery_window.bounds;
    CGFloat w = MAX(1, CGRectGetWidth(bounds) - 24), inset = 16, gap = 16;
    CGFloat column = MAX(1, (w - inset * 2 - gap) / 2);
    NSUInteger count = MIN((NSUInteger)13, MAX(self.haoge_springtwelve_battery_leftRows.count, self.haoge_springtwelve_battery_rightRows.count));
    CGFloat rowHeight = 16, bodyTop = 48, footerHeight = self.haoge_springtwelve_battery_footerText.length ? 30 : 10;
    CGFloat fullBodyHeight = MAX(16, count * rowHeight);
    CGFloat bodyHeight = MIN(fullBodyHeight, MAX(16, CGRectGetHeight(bounds) - 24 - bodyTop - footerHeight));
    CGFloat h = bodyTop + bodyHeight + footerHeight;
    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(12, 12, w, h)];
    panel.backgroundColor = UIColor.blackColor;
    panel.layer.cornerRadius = MIN(32, h / 2); // screenshot-based reconstruction
    panel.clipsToBounds = YES;
    [self.haoge_springtwelve_battery_window.rootViewController.view addSubview:panel];
    self.haoge_springtwelve_battery_panel = panel;
    self.haoge_springtwelve_battery_window.haoge_springtwelve_battery_interactivePanel = panel;
    UILabel *title = [self haoge_springtwelve_battery_label:self.haoge_springtwelve_battery_titleText frame:CGRectMake(inset, 12, w - 2 * inset, 24)
                         font:[UIFont boldSystemFontOfSize:15] color:UIColor.whiteColor];
    title.userInteractionEnabled = YES;
    title.accessibilityLabel = [self.haoge_springtwelve_battery_titleText stringByAppendingString:@"，轻点关闭"];
    [title addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(haoge_springtwelve_battery_dismiss)]];
    [panel addSubview:title];
    UIScrollView *body = [[UIScrollView alloc] initWithFrame:CGRectMake(inset, bodyTop, w - inset * 2, bodyHeight)];
    body.contentSize = CGSizeMake(body.bounds.size.width, fullBodyHeight);
    body.showsHorizontalScrollIndicator = NO;
    body.alwaysBounceVertical = NO;
    [panel addSubview:body];
    UIFont *font = [UIFont monospacedDigitSystemFontOfSize:10 weight:UIFontWeightMedium];
    for (NSUInteger side = 0; side < 2; ++side) {
        NSArray *sourceRows = side ? self.haoge_springtwelve_battery_rightRows : self.haoge_springtwelve_battery_leftRows;
        NSArray *rows = sourceRows.count > 13 ? [sourceRows subarrayWithRange:NSMakeRange(0, 13)] : sourceRows;
        CGFloat haoge_springtwelve_battery_labelWidth = 0;
        for (id item in rows) {
            NSArray *row = HaogeSpringTwelveBatteryRow(item);
            NSString *text = row.count ? [HaogeSpringTwelveBatteryDisplay(row[0]) stringByAppendingString:@":"] : @"";
            haoge_springtwelve_battery_labelWidth = MAX(haoge_springtwelve_battery_labelWidth, [text sizeWithAttributes:@{NSFontAttributeName:font}].width);
        }
        haoge_springtwelve_battery_labelWidth = MIN(ceil(haoge_springtwelve_battery_labelWidth) + 4, column * 0.55);
        for (NSUInteger i = 0; i < rows.count; ++i) {
            NSArray *row = HaogeSpringTwelveBatteryRow(rows[i]);
            NSString *name = row.count ? [HaogeSpringTwelveBatteryDisplay(row[0]) stringByAppendingString:@":"] : @"";
            NSString *value = row.count > 1 ? HaogeSpringTwelveBatteryDisplay(row[1]) : @"—";
            CGFloat x = side * (column + gap), y = i * rowHeight;
            UILabel *key = [self haoge_springtwelve_battery_label:name frame:CGRectMake(x, y, haoge_springtwelve_battery_labelWidth, rowHeight)
                                 font:font color:[UIColor colorWithWhite:0.55 alpha:1]];
            UILabel *val = [self haoge_springtwelve_battery_label:value frame:CGRectMake(x + haoge_springtwelve_battery_labelWidth + 4, y, MAX(1, column - haoge_springtwelve_battery_labelWidth - 4), rowHeight)
                                 font:font color:[UIColor colorWithWhite:0.95 alpha:1]];
            key.accessibilityLabel = name; val.accessibilityLabel = value;
            [body addSubview:key]; [body addSubview:val];
        }
    }
    UILabel *footer = [self haoge_springtwelve_battery_label:self.haoge_springtwelve_battery_footerText frame:CGRectMake(inset, h - footerHeight, w - inset * 2, footerHeight)
                            font:[UIFont systemFontOfSize:10] color:[UIColor colorWithWhite:0.38 alpha:1]];
    footer.textAlignment = NSTextAlignmentCenter;
    [panel addSubview:footer];
}
- (void)haoge_springtwelve_battery_setDismissAfter:(NSTimeInterval)seconds {
    [self.haoge_springtwelve_battery_dismissTimer invalidate]; self.haoge_springtwelve_battery_dismissTimer = nil;
    if (!isfinite(seconds) || seconds <= 0) return;
    __weak HaogeSpringTwelveBatteryOverlay *weakSelf = self;
    self.haoge_springtwelve_battery_dismissTimer = [NSTimer timerWithTimeInterval:seconds repeats:NO block:^(NSTimer *timer) {
        HaogeSpringTwelveBatteryOverlay *strongSelf = weakSelf;
        if (strongSelf.haoge_springtwelve_battery_dismissTimer == timer) [strongSelf haoge_springtwelve_battery_dismissOnMain];
    }];
    [NSRunLoop.mainRunLoop addTimer:self.haoge_springtwelve_battery_dismissTimer forMode:NSRunLoopCommonModes];
}
- (void)haoge_springtwelve_battery_dismiss { [self haoge_springtwelve_battery_onMain:^{ [self haoge_springtwelve_battery_dismissOnMain]; }]; }
- (void)haoge_springtwelve_battery_dismissOnMain {
    [self.haoge_springtwelve_battery_dismissTimer invalidate]; self.haoge_springtwelve_battery_dismissTimer = nil;
    BOOL wasVisible = self.haoge_springtwelve_battery_visible;
    self.haoge_springtwelve_battery_visible = NO;
    // Never leave a detached fading window visible across a security transition.
    // Hiding is immediate for both user close and lock/protected-data events.
    HaogeSpringTwelveBatteryOverlayWindow *window = self.haoge_springtwelve_battery_window;
    UIView *panel = self.haoge_springtwelve_battery_panel;
    window.hidden = YES;
    [panel.layer removeAllAnimations];
    self.haoge_springtwelve_battery_window = nil; self.haoge_springtwelve_battery_panel = nil;
    window.haoge_springtwelve_battery_interactivePanel = nil;
    [panel removeFromSuperview];
    window.rootViewController = nil;
    if (wasVisible && self.haoge_springtwelve_battery_didDismiss)
        self.haoge_springtwelve_battery_didDismiss();
}
@end
