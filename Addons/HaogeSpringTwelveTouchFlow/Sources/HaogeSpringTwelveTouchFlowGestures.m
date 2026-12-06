#import "HaogeSpringTwelveTouchFlowGestures.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#import "HaogeSpringTwelveTouchFlowConfig.h"
#import "HaogeSpringTwelveTouchFlowPreferences.h"
#import "HaogeSpringTwelveTouchFlowShared.h"
#import "HaogeSpringTwelveTouchFlowActions.h"
#import "HaogeSpringTwelveTouchFlowPanel.h"
#import "HaogeSpringTwelveTouchFlowGeometry.h"
#import <objc/message.h>
#import <objc/runtime.h>

@interface HaogeSpringTwelveTouchFlowBottomSession : NSObject {
@public
    HaogeSpringTwelveTouchFlowBottomBand haoge_springtwelve_touchflow_band;
}
@property (nonatomic, copy) NSString *haoge_springtwelve_touchflow_trigger;
@property (nonatomic, copy) NSString *haoge_springtwelve_touchflow_farTrigger;
@property (nonatomic, strong) NSDictionary *haoge_springtwelve_touchflow_snapshot;
@property (nonatomic, weak) UIView *haoge_springtwelve_touchflow_view;
@property (nonatomic, assign) BOOL haoge_springtwelve_touchflow_fired;
@property (nonatomic, assign) BOOL haoge_springtwelve_touchflow_nearEnabled;
@property (nonatomic, assign) double haoge_springtwelve_touchflow_nearDistance;
@property (nonatomic, assign) double haoge_springtwelve_touchflow_farDistance;
@property (nonatomic, assign) BOOL haoge_springtwelve_touchflow_invalidated;
@end
@implementation HaogeSpringTwelveTouchFlowBottomSession
@end

static char haoge_springtwelve_touchflow_windowKey,haoge_springtwelve_touchflow_bottomSessionKey;
static id haoge_springtwelve_touchflow_object(id target, NSString *name) {
    SEL selector = NSSelectorFromString(name);
    return [target respondsToSelector:selector] ? ((id (*)(id,SEL))objc_msgSend)(target,selector) : nil;
}
static BOOL haoge_springtwelve_touchflow_bool(id target, NSString *name, BOOL fallback) {
    SEL selector = NSSelectorFromString(name);
    return [target respondsToSelector:selector] ? ((BOOL (*)(id,SEL))objc_msgSend)(target,selector) : fallback;
}
static BOOL haoge_springtwelve_touchflow_locked(void) {
    id manager = haoge_springtwelve_touchflow_object(NSClassFromString(@"SBLockScreenManager"), @"sharedInstance");
    if ([manager respondsToSelector:NSSelectorFromString(@"isUILocked")]) return haoge_springtwelve_touchflow_bool(manager,@"isUILocked",YES);
    if ([manager respondsToSelector:NSSelectorFromString(@"isLocked")]) return haoge_springtwelve_touchflow_bool(manager,@"isLocked",YES);
    return YES; // Unknown lock state never grants unlocked actions.
}


// Lock-screen single-tier fallback only. Unlocked two-tier recognition belongs to the system lifecycle.
@interface HaogeSpringTwelveTouchFlowBindingRecognizer : UIGestureRecognizer
@property (nonatomic, assign) CGPoint haoge_springtwelve_touchflow_origin;
@property (nonatomic, assign) BOOL haoge_springtwelve_touchflow_fired;
@end
@interface HaogeSpringTwelveTouchFlowGestures () <UIGestureRecognizerDelegate>
@property (nonatomic, strong) NSHashTable<HaogeSpringTwelveTouchFlowBindingRecognizer *> *haoge_springtwelve_touchflow_recognizers;
@property (nonatomic, strong) NSHashTable<UIGestureRecognizer *> *haoge_springtwelve_touchflow_claimedRecognizers;
@property (nonatomic, assign) BOOL haoge_springtwelve_touchflow_refreshing;
@property (nonatomic, assign) BOOL haoge_springtwelve_touchflow_started;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haoge_springtwelve_touchflow_feedbackWeak;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haoge_springtwelve_touchflow_feedbackMedium;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haoge_springtwelve_touchflow_feedbackStrong;
@property (nonatomic, strong) HaogeSpringTwelveTouchFlowConfig *haoge_springtwelve_touchflow_config;
- (NSDictionary *)haoge_springtwelve_touchflow_snapshot;
- (BOOL)haoge_springtwelve_touchflow_allowed;
- (BOOL)haoge_springtwelve_touchflow_enabledTrigger:(NSString *)trigger;
- (NSString *)haoge_springtwelve_touchflow_bottomTriggerForPoint:(CGPoint)point view:(UIView *)view;
- (double)haoge_springtwelve_touchflow_number:(NSString *)key fallback:(double)fallback min:(double)lo max:(double)hi;
- (void)haoge_springtwelve_touchflow_fire:(NSString *)trigger view:(UIView *)view;
- (void)haoge_springtwelve_touchflow_fire:(NSString *)trigger view:(UIView *)view withFeedback:(BOOL)feedback;
- (void)haoge_springtwelve_touchflow_emitHapticForSnapshot:(NSDictionary *)snapshot;
- (void)haoge_springtwelve_touchflow_refresh;
- (void)haoge_springtwelve_touchflow_recognized:(HaogeSpringTwelveTouchFlowBindingRecognizer *)recognizer;
@end
@implementation HaogeSpringTwelveTouchFlowBindingRecognizer
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (touches.count!=1||event.allTouches.count!=1||self.state!=UIGestureRecognizerStatePossible) {self.state=UIGestureRecognizerStateFailed;return;}
    self.haoge_springtwelve_touchflow_origin=[touches.anyObject locationInView:self.view];
    HaogeSpringTwelveTouchFlowGestures *manager=[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_shared];
    if (!haoge_springtwelve_touchflow_locked()||![manager haoge_springtwelve_touchflow_bottomTriggerForPoint:self.haoge_springtwelve_touchflow_origin view:self.view]) self.state=UIGestureRecognizerStateFailed;
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state==UIGestureRecognizerStateFailed||self.state==UIGestureRecognizerStateCancelled) return;
    HaogeSpringTwelveTouchFlowGestures *manager=[HaogeSpringTwelveTouchFlowGestures haoge_springtwelve_touchflow_shared];
    if (event.allTouches.count!=1||!haoge_springtwelve_touchflow_locked()||![manager haoge_springtwelve_touchflow_enabledTrigger:@"bottomRight"]) {
        self.state=self.state==UIGestureRecognizerStatePossible?UIGestureRecognizerStateFailed:UIGestureRecognizerStateCancelled;return;
    }
    if (self.haoge_springtwelve_touchflow_fired) {self.state=UIGestureRecognizerStateChanged;return;}
    CGPoint point=[touches.anyObject locationInView:self.view];
    double dx=point.x-self.haoge_springtwelve_touchflow_origin.x,dy=point.y-self.haoge_springtwelve_touchflow_origin.y;
    if (haoge_springtwelve_touchflow_upward(dx,dy,[manager haoge_springtwelve_touchflow_number:@"bottomDistance" fallback:110 min:60 max:200])) {
        self.haoge_springtwelve_touchflow_fired=YES;self.state=UIGestureRecognizerStateBegan;
    } else if (fabs(dx)>40&&fabs(dx)>-dy) self.state=UIGestureRecognizerStateFailed;
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;(void)event;self.state=self.haoge_springtwelve_touchflow_fired?UIGestureRecognizerStateEnded:UIGestureRecognizerStateFailed;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;(void)event;self.state=self.state==UIGestureRecognizerStatePossible?UIGestureRecognizerStateFailed:UIGestureRecognizerStateCancelled;
}
- (void)reset {[super reset];self.haoge_springtwelve_touchflow_fired=NO;}
@end
static HaogeSpringTwelveTouchFlowGestures *haoge_springtwelve_touchflow_gesturesInstance;
@implementation HaogeSpringTwelveTouchFlowGestures
+ (instancetype)haoge_springtwelve_touchflow_existing {
    return NSThread.isMainThread ? haoge_springtwelve_touchflow_gesturesInstance : nil;
}
+ (instancetype)haoge_springtwelve_touchflow_shared {
    NSAssert(NSThread.isMainThread, @"TouchFlow manager creation runs after application launch on main");
    static dispatch_once_t once;
    dispatch_once(&once, ^{ haoge_springtwelve_touchflow_gesturesInstance = [self new]; });
    return haoge_springtwelve_touchflow_gesturesInstance;
}
- (instancetype)init {
    if ((self = [super init])) {
        _haoge_springtwelve_touchflow_recognizers = [NSHashTable weakObjectsHashTable];
        _haoge_springtwelve_touchflow_claimedRecognizers = [NSHashTable weakObjectsHashTable];
        _haoge_springtwelve_touchflow_config = [HaogeSpringTwelveTouchFlowConfig haoge_springtwelve_touchflow_shared];
        // Haptic generators require a live screen coordinate space. Create only
        // the selected generator when an enabled, eligible gesture actually fires.
    } return self;
}
- (NSDictionary *)haoge_springtwelve_touchflow_snapshot { return [self.haoge_springtwelve_touchflow_config haoge_springtwelve_touchflow_snapshot]; }
- (BOOL)haoge_springtwelve_touchflow_allowed {
    if (![self.haoge_springtwelve_touchflow_config haoge_springtwelve_touchflow_isEnabled]) return NO;
    id allow = [self haoge_springtwelve_touchflow_snapshot][@"allowLocked"];
    return !haoge_springtwelve_touchflow_locked() || ([allow isKindOfClass:[NSNumber class]] && [allow boolValue]);
}
- (BOOL)haoge_springtwelve_touchflow_enabledTrigger:(NSString *)trigger {
    if (!trigger.length || ![self haoge_springtwelve_touchflow_allowed]) return NO;
    NSDictionary *binding=haoge_springtwelve_touchflow_binding([self haoge_springtwelve_touchflow_snapshot],trigger);
    return !(haoge_springtwelve_touchflow_hasPanelMode(binding) && haoge_springtwelve_touchflow_locked()) && haoge_springtwelve_touchflow_bindingEnabled(binding);
}
- (double)haoge_springtwelve_touchflow_number:(NSString *)key fallback:(double)fallback min:(double)lo max:(double)hi {
    id value = [self haoge_springtwelve_touchflow_snapshot][key];
    return haoge_springtwelve_touchflow_finiteClamp([value isKindOfClass:[NSNumber class]] ? [value doubleValue] : fallback,fallback,lo,hi);
}
- (BOOL)haoge_springtwelve_touchflow_portrait:(UIView *)view {
    UIWindowScene *scene = view.window.windowScene;
    return scene ? UIInterfaceOrientationIsPortrait(scene.interfaceOrientation)
                 : UIScreen.mainScreen.bounds.size.height >= UIScreen.mainScreen.bounds.size.width;
}
- (NSString *)haoge_springtwelve_touchflow_bottomSideForPoint:(CGPoint)point view:(UIView *)view {
    if (!view || ![self haoge_springtwelve_touchflow_allowed] || ![self haoge_springtwelve_touchflow_portrait:view] || !isfinite(point.y)) return nil;
    double height = fmax(54,view.safeAreaInsets.bottom+20);
    if (point.y < CGRectGetMaxY(view.bounds)-height || point.y > CGRectGetMaxY(view.bounds)+1) return nil;
    BOOL right = haoge_springtwelve_touchflow_rightSide(point.x-CGRectGetMinX(view.bounds),CGRectGetWidth(view.bounds),
        [self haoge_springtwelve_touchflow_number:@"sidePercent" fallback:15 min:10 max:33]);
    return right ? @"bottomRight" : nil;
}
- (NSString *)haoge_springtwelve_touchflow_bottomTriggerForPoint:(CGPoint)point view:(UIView *)view {
    NSString *trigger = [self haoge_springtwelve_touchflow_bottomSideForPoint:point view:view];
    return [self haoge_springtwelve_touchflow_enabledTrigger:trigger] ? trigger : nil;
}
static NSInteger haoge_springtwelve_touchflow_hapticLevel(NSDictionary *snapshot) {
    id value=snapshot[@"hapticLevelV2"];
    return (NSInteger)haoge_springtwelve_touchflow_finiteClamp([value isKindOfClass:NSNumber.class]?[value doubleValue]:2,2,0,3);
}
static CGFloat haoge_springtwelve_touchflow_hapticIntensity(NSDictionary *snapshot) {
    return (CGFloat)haoge_springtwelve_touchflow_hapticIntensityForLevel((int)haoge_springtwelve_touchflow_hapticLevel(snapshot));
}
- (void)haoge_springtwelve_touchflow_emitHapticForSnapshot:(NSDictionary *)snapshot {
    if (!NSThread.isMainThread) {
        NSDictionary *copy=[snapshot copy];
        dispatch_async(dispatch_get_main_queue(),^{ [self haoge_springtwelve_touchflow_emitHapticForSnapshot:copy]; });
        return;
    }
    if (![self haoge_springtwelve_touchflow_allowed] || [self haoge_springtwelve_touchflow_snapshot] != snapshot) return;
    NSInteger level=haoge_springtwelve_touchflow_hapticLevel(snapshot);
    if (level<=0) return;
    if (level==1 && !self.haoge_springtwelve_touchflow_feedbackWeak)
        self.haoge_springtwelve_touchflow_feedbackWeak = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    else if (level==2 && !self.haoge_springtwelve_touchflow_feedbackMedium)
        self.haoge_springtwelve_touchflow_feedbackMedium = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    else if (level==3 && !self.haoge_springtwelve_touchflow_feedbackStrong)
        self.haoge_springtwelve_touchflow_feedbackStrong = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
    UIImpactFeedbackGenerator *generator = level==1 ? self.haoge_springtwelve_touchflow_feedbackWeak :
        (level==2 ? self.haoge_springtwelve_touchflow_feedbackMedium : self.haoge_springtwelve_touchflow_feedbackStrong);
    CGFloat intensity=haoge_springtwelve_touchflow_hapticIntensity(snapshot);
    [generator prepare];
    [generator impactOccurredWithIntensity:intensity];
    if (level==3) {
        // Heavy feedback is already at Apple's maximum intensity; a second
        // closely spaced heavy pulse makes the new strongest preset perceptibly stronger.
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.065*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            typeof(self) strongSelf=weakSelf;
            if (!strongSelf || ![strongSelf haoge_springtwelve_touchflow_allowed] ||
                [strongSelf haoge_springtwelve_touchflow_snapshot]!=snapshot ||
                haoge_springtwelve_touchflow_hapticLevel([strongSelf haoge_springtwelve_touchflow_snapshot])!=3) return;
            [strongSelf.haoge_springtwelve_touchflow_feedbackStrong prepare];
            [strongSelf.haoge_springtwelve_touchflow_feedbackStrong impactOccurredWithIntensity:1.0];
        });
    }
}
- (void)haoge_springtwelve_touchflow_fire:(NSString *)trigger view:(UIView *)view {
    [self haoge_springtwelve_touchflow_fire:trigger view:view withFeedback:YES];
}
- (void)haoge_springtwelve_touchflow_fire:(NSString *)trigger view:(UIView *)view withFeedback:(BOOL)feedback {
    NSAssert(NSThread.isMainThread,@"SpringTwelveTouchFlow gestures run on main");
    if (![self haoge_springtwelve_touchflow_enabledTrigger:trigger]) return;
    NSDictionary *snapshot = [self haoge_springtwelve_touchflow_snapshot];
    NSDictionary *binding = haoge_springtwelve_touchflow_binding(snapshot,trigger);
    if (haoge_springtwelve_touchflow_hasPanelMode(binding) && haoge_springtwelve_touchflow_locked()) return;
    if (feedback) [self haoge_springtwelve_touchflow_emitHapticForSnapshot:snapshot];
    if (haoge_springtwelve_touchflow_hasPanelMode(binding)) {
        __weak UIWindow *sourceWindow = view.window;
        dispatch_async(dispatch_get_main_queue(), ^{
            NSDictionary *current = haoge_springtwelve_touchflow_binding([self haoge_springtwelve_touchflow_snapshot], trigger);
            if (!haoge_springtwelve_touchflow_hasPanelMode(current) || ![self haoge_springtwelve_touchflow_enabledTrigger:trigger]) return;
            UIWindow *window = sourceWindow;
            [[HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_shared] haoge_springtwelve_touchflow_showBinding:current trigger:trigger scene:window.windowScene sourceWindow:window];
        });
    } else haoge_springtwelve_touchflow_executeBinding(binding);
}
- (void)haoge_springtwelve_touchflow_start {
    if (self.haoge_springtwelve_touchflow_started) return;
    self.haoge_springtwelve_touchflow_started = YES;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(haoge_springtwelve_touchflow_refresh)
        name:HaogeSpringTwelveTouchFlowPreferencesChanged object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(haoge_springtwelve_touchflow_refresh)
        name:UIApplicationDidBecomeActiveNotification object:nil];
    [self haoge_springtwelve_touchflow_refresh];
}
- (void)haoge_springtwelve_touchflow_attachSystemWindow:(UIWindow *)window {
    if (!NSThread.isMainThread) {__weak UIWindow *weakWindow=window;dispatch_async(dispatch_get_main_queue(),^{[self haoge_springtwelve_touchflow_attachSystemWindow:weakWindow];});return;}
    if (![self.haoge_springtwelve_touchflow_config haoge_springtwelve_touchflow_isEnabled] ||
        ![window isKindOfClass:UIWindow.class]||objc_getAssociatedObject(window,&haoge_springtwelve_touchflow_windowKey)) return;
    HaogeSpringTwelveTouchFlowBindingRecognizer *bottom=[[HaogeSpringTwelveTouchFlowBindingRecognizer alloc] initWithTarget:self action:@selector(haoge_springtwelve_touchflow_recognized:)];
    bottom.enabled=NO;
    bottom.delegate=self;bottom.cancelsTouchesInView=NO;bottom.delaysTouchesBegan=NO;bottom.delaysTouchesEnded=NO;
    objc_setAssociatedObject(window,&haoge_springtwelve_touchflow_windowKey,bottom,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.haoge_springtwelve_touchflow_recognizers addObject:bottom];[window addGestureRecognizer:bottom];
    [self haoge_springtwelve_touchflow_refresh];
}
- (void)haoge_springtwelve_touchflow_refresh {
    if (!NSThread.isMainThread) {dispatch_async(dispatch_get_main_queue(),^{[self haoge_springtwelve_touchflow_refresh];});return;}
    if (self.haoge_springtwelve_touchflow_refreshing) return;
    if (![self.haoge_springtwelve_touchflow_config haoge_springtwelve_touchflow_isEnabled]) {
        for (UIGestureRecognizer *recognizer in self.haoge_springtwelve_touchflow_recognizers) recognizer.enabled=NO;
        // Keep claimed sessions until their matching end/cancel is consumed.
        // A settings snapshot change invalidates execution, not lifecycle ownership.
        return;
    }
    self.haoge_springtwelve_touchflow_refreshing=YES;
    @try {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *window in ((UIWindowScene *)scene).windows)
                if ([NSStringFromClass(window.class) containsString:@"SystemGesture"]) [self haoge_springtwelve_touchflow_attachSystemWindow:window];
        }
        // Observe existing windows only; never create SBSystemGestureManager as
        // a side effect of startup. Its configure/add hooks attach future windows.
        id windows=haoge_springtwelve_touchflow_object(UIApplication.sharedApplication,@"windows");
        if ([windows isKindOfClass:NSArray.class]) {
            for (id candidate in windows)
                if ([candidate isKindOfClass:UIWindow.class] && [NSStringFromClass([candidate class]) containsString:@"SystemGesture"])
                    [self haoge_springtwelve_touchflow_attachSystemWindow:candidate];
        }
        BOOL enabled=[self.haoge_springtwelve_touchflow_config haoge_springtwelve_touchflow_isEnabled];
        for (UIGestureRecognizer *recognizer in self.haoge_springtwelve_touchflow_recognizers) recognizer.enabled=enabled;
    } @finally {self.haoge_springtwelve_touchflow_refreshing=NO;}
}
- (void)haoge_springtwelve_touchflow_recognized:(HaogeSpringTwelveTouchFlowBindingRecognizer *)recognizer {
    if (recognizer.state==UIGestureRecognizerStateBegan&&haoge_springtwelve_touchflow_locked()) [self haoge_springtwelve_touchflow_fire:@"bottomRight" view:recognizer.view];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    if (![self haoge_springtwelve_touchflow_allowed]||!haoge_springtwelve_touchflow_locked()||[[HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_isVisible]) return NO;
    return [gesture isKindOfClass:HaogeSpringTwelveTouchFlowBindingRecognizer.class]&&[self haoge_springtwelve_touchflow_bottomTriggerForPoint:[touch locationInView:gesture.view] view:gesture.view]!=nil;
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
    return [self haoge_springtwelve_touchflow_allowed]&&haoge_springtwelve_touchflow_locked()&&[self haoge_springtwelve_touchflow_portrait:recognizer.view];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)first shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)second {(void)first;(void)second;return YES;}
- (BOOL)haoge_springtwelve_touchflow_claimBottomFromManager:(id)manager gesture:(UIGestureRecognizer *)gesture {
    if (!NSThread.isMainThread || ![self haoge_springtwelve_touchflow_allowed]) return NO;
    if ([[HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_isVisible] || ![gesture isKindOfClass:[UIPanGestureRecognizer class]] || haoge_springtwelve_touchflow_locked()) return NO;
    if (gesture != haoge_springtwelve_touchflow_object(manager,@"homeGestureBottomEdgeRecognizer")) return NO;
    if (![self haoge_springtwelve_touchflow_allowed] || !gesture.view) return NO;
    SEL modeSelector = NSSelectorFromString(@"_currentUnlockedEnvironmentMode");
    if ([manager respondsToSelector:modeSelector]) {
        NSInteger mode = ((NSInteger (*)(id,SEL))objc_msgSend)(manager,modeSelector);
        if (mode != 1 && mode != 3) return NO;
    }
    UIView *view = gesture.view;
    CGPoint location = [gesture locationInView:view];
    CGPoint translation = [(UIPanGestureRecognizer *)gesture translationInView:view];
    CGPoint start = CGPointMake(location.x-translation.x,location.y-translation.y);
    NSDictionary *snapshot = [self haoge_springtwelve_touchflow_snapshot];
    NSString *trigger = [self haoge_springtwelve_touchflow_bottomSideForPoint:start view:view];
    if (!trigger) return NO;
    NSString *far = @"bottomRightFar";
    BOOL dual = haoge_springtwelve_touchflow_bindingEnabled(haoge_springtwelve_touchflow_binding(snapshot,far));
    BOOL near = dual ? haoge_springtwelve_touchflow_bindingEnabled(haoge_springtwelve_touchflow_binding(snapshot,trigger))
                     : [self haoge_springtwelve_touchflow_enabledTrigger:trigger];
    if (!near && !dual) return NO;
    HaogeSpringTwelveTouchFlowBottomSession *session = [HaogeSpringTwelveTouchFlowBottomSession new];
    session.haoge_springtwelve_touchflow_trigger = trigger;
    session.haoge_springtwelve_touchflow_farTrigger = dual ? far : nil;
    session.haoge_springtwelve_touchflow_nearEnabled = near;
    session.haoge_springtwelve_touchflow_snapshot = snapshot;
    session.haoge_springtwelve_touchflow_view = view;
    if (dual) {
        session.haoge_springtwelve_touchflow_nearDistance = [self haoge_springtwelve_touchflow_number:@"bottomDistance"
            fallback:HaogeSpringTwelveTouchFlowBottomNearDefault min:HaogeSpringTwelveTouchFlowBottomNearMin max:HaogeSpringTwelveTouchFlowBottomNearMax];
        session.haoge_springtwelve_touchflow_farDistance = [self haoge_springtwelve_touchflow_number:@"bottomFarDistance"
            fallback:HaogeSpringTwelveTouchFlowBottomFarDefault min:HaogeSpringTwelveTouchFlowBottomFarMin max:HaogeSpringTwelveTouchFlowBottomFarMax];
    }
    if ([self haoge_springtwelve_touchflow_snapshot] != snapshot) return NO;
    objc_setAssociatedObject(gesture,&haoge_springtwelve_touchflow_bottomSessionKey,session,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.haoge_springtwelve_touchflow_claimedRecognizers addObject:gesture];
    return YES;
}
- (BOOL)haoge_springtwelve_touchflow_updateClaimedBottom:(UIGestureRecognizer *)gesture ended:(BOOL)ended cancelled:(BOOL)cancelled {
    HaogeSpringTwelveTouchFlowBottomSession *session = objc_getAssociatedObject(gesture,&haoge_springtwelve_touchflow_bottomSessionKey);
    if (!session) return NO;
    // Our began was consumed: always consume its matching terminal callback,
    // even if preferences or in-flight eligibility changed.
    if (ended || cancelled) {
        objc_setAssociatedObject(gesture,&haoge_springtwelve_touchflow_bottomSessionKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self.haoge_springtwelve_touchflow_claimedRecognizers removeObject:gesture];
    }
    if (cancelled) return YES;
    UIView *view = gesture.view;
    if (session.haoge_springtwelve_touchflow_farTrigger) {
        NSDictionary *snapshot = session.haoge_springtwelve_touchflow_snapshot;
        if (session.haoge_springtwelve_touchflow_invalidated || !view || view != session.haoge_springtwelve_touchflow_view ||
            [self haoge_springtwelve_touchflow_snapshot] != snapshot || haoge_springtwelve_touchflow_locked() ||
            ![self haoge_springtwelve_touchflow_portrait:view] || [[HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_isVisible]) {
            session.haoge_springtwelve_touchflow_invalidated = YES;
            return YES;
        }
        CGPoint translation = [(UIPanGestureRecognizer *)gesture translationInView:view];
        HaogeSpringTwelveTouchFlowBottomBand band = haoge_springtwelve_touchflow_bottomBand(translation.x,translation.y,
            session.haoge_springtwelve_touchflow_nearDistance,session.haoge_springtwelve_touchflow_farDistance);
        NSString *trigger = band == HaogeSpringTwelveTouchFlowBottomFar ? session.haoge_springtwelve_touchflow_farTrigger :
            (band == HaogeSpringTwelveTouchFlowBottomNear && session.haoge_springtwelve_touchflow_nearEnabled ? session.haoge_springtwelve_touchflow_trigger : nil);
        if (!ended) {
            BOOL entered = haoge_springtwelve_touchflow_bottomEnterBand(&session->haoge_springtwelve_touchflow_band,
                trigger ? band : HaogeSpringTwelveTouchFlowBottomNone);
            if (entered) [self haoge_springtwelve_touchflow_emitHapticForSnapshot:snapshot];
            return YES;
        }
        if (trigger) {
            __weak UIView *weakView = view;
            dispatch_async(dispatch_get_main_queue(), ^{
                UIView *currentView = weakView;
                if (!currentView || ![self haoge_springtwelve_touchflow_portrait:currentView] || [self haoge_springtwelve_touchflow_snapshot] != snapshot || haoge_springtwelve_touchflow_locked() ||
                    [[HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_isVisible]) return;
                [self haoge_springtwelve_touchflow_fire:trigger view:currentView withFeedback:NO];
            });
        }
        return YES;
    }
    NSString *trigger = session.haoge_springtwelve_touchflow_trigger;
    if (session.haoge_springtwelve_touchflow_invalidated || !view || view != session.haoge_springtwelve_touchflow_view ||
        [self haoge_springtwelve_touchflow_snapshot] != session.haoge_springtwelve_touchflow_snapshot || haoge_springtwelve_touchflow_locked() ||
        ![self haoge_springtwelve_touchflow_portrait:view] || [[HaogeSpringTwelveTouchFlowPanel haoge_springtwelve_touchflow_existing] haoge_springtwelve_touchflow_isVisible]) {
        session.haoge_springtwelve_touchflow_invalidated=YES;return YES;
    }
    if (!session.haoge_springtwelve_touchflow_fired && [self haoge_springtwelve_touchflow_enabledTrigger:trigger]) {
        CGPoint translation = [(UIPanGestureRecognizer *)gesture translationInView:view];
        if (haoge_springtwelve_touchflow_upward(translation.x,translation.y,
                [self haoge_springtwelve_touchflow_number:@"bottomDistance" fallback:110 min:60 max:200])) {
            session.haoge_springtwelve_touchflow_fired = YES;
            [self haoge_springtwelve_touchflow_fire:trigger view:view];
        }
    }
    return YES;
}
- (BOOL)haoge_springtwelve_touchflow_shouldReserveLockBottom:(UIGestureRecognizer *)gesture touch:(UITouch *)touch {
    if (!NSThread.isMainThread || ![self haoge_springtwelve_touchflow_allowed] || !haoge_springtwelve_touchflow_locked()) return NO;
    Class coverPan = NSClassFromString(@"SBCoverSheetScreenEdgePanGestureRecognizer");
    if (!coverPan || ![gesture isKindOfClass:coverPan] || ![gesture isKindOfClass:[UIScreenEdgePanGestureRecognizer class]]) return NO;
    if (((UIScreenEdgePanGestureRecognizer *)gesture).edges != UIRectEdgeBottom) return NO;
    return [self haoge_springtwelve_touchflow_bottomTriggerForPoint:[touch locationInView:gesture.view] view:gesture.view] != nil;
}
@end
