#import "HaogeSpringTwelveBatteryOverlay.h"
#import "HaogeSpringTwelveBatteryApertureElement.h"
#import <objc/message.h>
#import <math.h>
#import <string.h>

@protocol SBUISystemApertureContentViewProviding <NSObject>
- (id)providedView;
@end
@protocol SBUISystemApertureContentProviding <NSObject>
- (id)actionContentViewProvider;
- (id)leadingContentViewProvider;
- (id)minimalContentViewProvider;
- (id)primaryContentViewProvider;
- (id)secondaryContentViewProvider;
- (id)trailingContentViewProvider;
@end

// Each native element owns its provider and view independently of this UI owner.
// Old elements must never read a new presentation's view, or nil during teardown.
@interface HaogeSpringTwelveBatteryApertureProvider : NSObject <SBUISystemApertureContentProviding,SBUISystemApertureContentViewProviding>
@property(nonatomic,strong) UIView *haoge_springtwelve_battery_view;
- (id)providedView;
- (id)actionContentViewProvider;
- (id)leadingContentViewProvider;
- (id)minimalContentViewProvider;
- (id)primaryContentViewProvider;
- (id)secondaryContentViewProvider;
- (id)trailingContentViewProvider;
@end
@implementation HaogeSpringTwelveBatteryApertureProvider
- (id)providedView { return self.haoge_springtwelve_battery_view; }
- (id)actionContentViewProvider { return nil; }
- (id)leadingContentViewProvider { return self; }
- (id)minimalContentViewProvider { return self; }
- (id)primaryContentViewProvider { return self; }
- (id)secondaryContentViewProvider { return nil; }
- (id)trailingContentViewProvider { return nil; }
@end

@interface HaogeSpringTwelveBatteryOverlay ()
@property(nonatomic,strong) NSTimer *haoge_springtwelve_battery_dismissTimer;
@property(nonatomic,strong) id haoge_springtwelve_battery_assertion;
@property(nonatomic,strong) id haoge_springtwelve_battery_element;
@property(nonatomic,strong) UIScrollView *haoge_springtwelve_battery_contentView;
@property(nonatomic,strong) UILabel *haoge_springtwelve_battery_text;
@property(nonatomic,readwrite,getter=haoge_springtwelve_battery_isVisible,setter=haoge_springtwelve_battery_setVisible:) BOOL haoge_springtwelve_battery_visible;
@end

@implementation HaogeSpringTwelveBatteryOverlay
- (void)haoge_springtwelve_battery_onMain:(dispatch_block_t)b { if (NSThread.isMainThread) b(); else dispatch_async(dispatch_get_main_queue(),b); }
- (void)haoge_springtwelve_battery_showWithLeftRows:(NSArray<NSArray *> *)left rightRows:(NSArray<NSArray *> *)right title:(NSString *)title footer:(NSString *)footer duration:(NSNumber *)duration {
    [self haoge_springtwelve_battery_onMain:^{
        [self haoge_springtwelve_battery_dismissOnMain];
        [self haoge_springtwelve_battery_prepareView];
        [self haoge_springtwelve_battery_updateText:left right:right title:title footer:footer];
        Class base=NSClassFromString(@"SBSystemApertureProvidedContentElement");
        Class controllerClass=NSClassFromString(@"SBSystemApertureController");
        SEL getter=NSSelectorFromString(@"systemApertureControllerForMainDisplay");
        UIApplication *app=UIApplication.sharedApplication;
        id controller=[app respondsToSelector:getter] ? ((id(*)(id,SEL))objc_msgSend)(app,getter) : nil;
        SEL reg=NSSelectorFromString(@"registerElement:");
        if (!base || !controllerClass || ![controller isKindOfClass:controllerClass] || ![controller respondsToSelector:reg]) return;
        NSTimeInterval seconds=duration ? duration.doubleValue : 8.0;
        HaogeSpringTwelveBatteryApertureProvider *provider=[HaogeSpringTwelveBatteryApertureProvider new];
        provider.haoge_springtwelve_battery_view=self.haoge_springtwelve_battery_contentView;
        id e=HaogeSpringTwelveBatteryApertureCreate(base,provider,seconds);
        if (!e || !HaogeSpringTwelveBatteryApertureValidate(e)) {
            NSLog(@"[HaogeSpringTwelve battery-aperture-v2] contract rejected; not registered");
            self.haoge_springtwelve_battery_contentView=nil; self.haoge_springtwelve_battery_text=nil;
            return;
        }
        NSMethodSignature *signature=[controller methodSignatureForSelector:reg];
        if (!signature || signature.numberOfArguments!=3 || strcmp(signature.methodReturnType,@encode(id)) ||
            strcmp([signature getArgumentTypeAtIndex:2],@encode(id))) return;
        id a=((id(*)(id,SEL,id))objc_msgSend)(controller,reg,e);
        if (!a) return;
        self.haoge_springtwelve_battery_element=e; self.haoge_springtwelve_battery_assertion=a;
        self.haoge_springtwelve_battery_visible=YES;
        if ([a respondsToSelector:NSSelectorFromString(@"addInvalidationBlock:")]) {
            __weak typeof(self) w=self; __weak id wa=a;
            ((void(*)(id,SEL,dispatch_block_t))objc_msgSend)(a,NSSelectorFromString(@"addInvalidationBlock:"),^{
                dispatch_async(dispatch_get_main_queue(),^{
                    id expired=wa;
                    if (expired && w.haoge_springtwelve_battery_assertion==expired) {
                        // The system already invalidated it; finish local state only.
                        w.haoge_springtwelve_battery_assertion=nil;
                        [w haoge_springtwelve_battery_finish:YES];
                    }
                });
            });
        }
        if (duration) [self haoge_springtwelve_battery_setDismissAfter:duration.doubleValue];
    }];
}
- (void)haoge_springtwelve_battery_updateWithLeftRows:(NSArray<NSArray *> *)left rightRows:(NSArray<NSArray *> *)right title:(NSString *)title footer:(NSString *)footer duration:(NSNumber *)duration {
    [self haoge_springtwelve_battery_onMain:^{
        if (!self.haoge_springtwelve_battery_visible) return;
        [self haoge_springtwelve_battery_updateText:left right:right title:title footer:footer];
        if (duration) [self haoge_springtwelve_battery_setDismissAfter:duration.doubleValue];
    }];
}
- (NSString *)haoge_springtwelve_battery_string:(id)x { return [x isKindOfClass:NSString.class] ? ([x length]?x:@"—") : ([x isKindOfClass:NSNumber.class]?[x stringValue]:@"—"); }
- (void)haoge_springtwelve_battery_updateText:(NSArray *)left right:(NSArray *)right title:(NSString *)title footer:(NSString *)footer {
    NSMutableArray *lines=[NSMutableArray arrayWithObject:title.length?title:@"电池与设备信息"];
    NSUInteger n=MIN((NSUInteger)13,MAX(left.count,right.count));
    for (NSUInteger i=0;i<n;i++) {
        NSArray *a=i<left.count&&[left[i] isKindOfClass:NSArray.class]?left[i]:@[];
        NSArray *b=i<right.count&&[right[i] isKindOfClass:NSArray.class]?right[i]:@[];
        [lines addObject:[NSString stringWithFormat:@"%@ %@   %@ %@",
            a.count?[self haoge_springtwelve_battery_string:a[0]]:@"",a.count>1?[self haoge_springtwelve_battery_string:a[1]]:@"—",
            b.count?[self haoge_springtwelve_battery_string:b[0]]:@"",b.count>1?[self haoge_springtwelve_battery_string:b[1]]:@"—"]];
    }
    if (footer.length) [lines addObject:footer];
    self.haoge_springtwelve_battery_text.text=[lines componentsJoinedByString:@"\n"];
    CGSize size=[self.haoge_springtwelve_battery_text sizeThatFits:CGSizeMake(330,CGFLOAT_MAX)];
    self.haoge_springtwelve_battery_text.frame=CGRectMake(10,10,330,MAX(20,size.height));
    self.haoge_springtwelve_battery_contentView.contentSize=CGSizeMake(350,MAX(200,size.height+20));
}
- (void)haoge_springtwelve_battery_prepareView {
    UIScrollView *v=[[UIScrollView alloc] initWithFrame:CGRectMake(0,0,350,200)];
    v.alwaysBounceVertical=NO;
    UILabel *t=[UILabel new]; t.font=[UIFont monospacedDigitSystemFontOfSize:10 weight:UIFontWeightMedium];
    t.textColor=UIColor.whiteColor; t.numberOfLines=0; [v addSubview:t];
    self.haoge_springtwelve_battery_contentView=v; self.haoge_springtwelve_battery_text=t;
}
- (void)haoge_springtwelve_battery_setDismissAfter:(NSTimeInterval)s {
    [self.haoge_springtwelve_battery_dismissTimer invalidate]; self.haoge_springtwelve_battery_dismissTimer=nil;
    if (!isfinite(s)||s<=0) return;
    __weak typeof(self) w=self;
    self.haoge_springtwelve_battery_dismissTimer=[NSTimer timerWithTimeInterval:s repeats:NO block:^(__unused NSTimer *t){[w haoge_springtwelve_battery_finish:YES];}];
    [NSRunLoop.mainRunLoop addTimer:self.haoge_springtwelve_battery_dismissTimer forMode:NSRunLoopCommonModes];
}
- (void)haoge_springtwelve_battery_dismiss { [self haoge_springtwelve_battery_onMain:^{[self haoge_springtwelve_battery_finish:YES];}]; }
- (void)haoge_springtwelve_battery_dismissOnMain { [self haoge_springtwelve_battery_finish:YES]; }
- (void)haoge_springtwelve_battery_finish:(BOOL)notify {
    [self.haoge_springtwelve_battery_dismissTimer invalidate]; self.haoge_springtwelve_battery_dismissTimer=nil;
    BOOL was=self.haoge_springtwelve_battery_visible; self.haoge_springtwelve_battery_visible=NO;
    id a=self.haoge_springtwelve_battery_assertion; self.haoge_springtwelve_battery_assertion=nil;
    // Invalidation may synchronously read content. Keep the old element (and its
    // independently owned provider/view) alive through that call and callbacks.
    __attribute__((objc_precise_lifetime)) id oldElement=self.haoge_springtwelve_battery_element;
    self.haoge_springtwelve_battery_element=nil;
    SEL s=NSSelectorFromString(@"invalidateWithReason:");
    if ([a respondsToSelector:s]) ((void(*)(id,SEL,id))objc_msgSend)(a,s,@"Battery information dismissed");
    else { s=NSSelectorFromString(@"invalidate"); if ([a respondsToSelector:s]) ((void(*)(id,SEL))objc_msgSend)(a,s); }
    (void)oldElement;
    self.haoge_springtwelve_battery_contentView=nil; self.haoge_springtwelve_battery_text=nil;
    if (notify&&was&&self.haoge_springtwelve_battery_didDismiss) self.haoge_springtwelve_battery_didDismiss();
}
@end
