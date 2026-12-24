#import "AxsHomeBackdropGlassTestUIKitControls.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import "../UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <string.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

@interface AxsHomeBackdropGlassTestControlGlassView : UIView
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *renderer;
@property(nonatomic,readonly) BOOL axs_homeBackdropControlSupported;
- (BOOL)axs_homeBackdropControlRefresh;
@end
static NSDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestUIKitControlGlassConfiguration(void) {
    /* Switch/slider thumb optics are fixed independently from global glass sliders. */
    return @{@"blurRadius":@0.0,@"refractionStrength":@4.0,@"refractionEdgeDistance":@5.0,
        @"refractionOuterEdgeDistance":@2.0,@"meshCornerResolution":@12.0};
}
@implementation AxsHomeBackdropGlassTestControlGlassView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor; self.opaque=NO; self.clipsToBounds=NO; self.userInteractionEnabled=NO;
        _renderer=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:self.bounds];
        if (_renderer) { _renderer.userInteractionEnabled=NO; _renderer.backgroundColor=UIColor.clearColor; [self addSubview:_renderer]; }
    }
    return self;
}
- (BOOL)axs_homeBackdropControlSupported { return self.renderer!=nil; }
- (BOOL)axs_homeBackdropControlRefresh {
    if (!NSThread.isMainThread || !self.renderer || CGRectGetWidth(self.bounds)<2.0 || CGRectGetHeight(self.bounds)<2.0) return NO;
    self.renderer.frame=self.bounds; self.renderer.layer.cornerRadius=self.layer.cornerRadius;
    self.renderer.layer.cornerCurve=kCACornerCurveContinuous;
    self.renderer.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=AxsHomeBackdropGlassTestUIKitControlGlassConfiguration();
    self.renderer.glassFillColorOverride=UIColor.clearColor;
    [self.renderer axs_homeBackdropUpdateForHost:self.renderer style:1];
    BOOL ready=[self.renderer axs_homeBackdropNativeReady];
    if (!ready) ready=[self.renderer axs_homeBackdropRebuildForHost:self.renderer style:1];
    return ready;
}
- (void)layoutSubviews { [super layoutSubviews]; if (self.renderer) (void)[self axs_homeBackdropControlRefresh]; }
@end

static const void *AxsHomeBackdropGlassTestUIKitSwitchOverlayKey=&AxsHomeBackdropGlassTestUIKitSwitchOverlayKey;
static const void *AxsHomeBackdropGlassTestUIKitSliderOverlayKey=&AxsHomeBackdropGlassTestUIKitSliderOverlayKey;
static NSHashTable<UISwitch *> *AxsHomeBackdropGlassTestUIKitSwitchHosts;
static NSHashTable<UISlider *> *AxsHomeBackdropGlassTestUIKitSliderHosts;
static id AxsHomeBackdropGlassTestUIKitControlObserver;
static BOOL AxsHomeBackdropGlassTestUIKitControlsInstalled;

@interface AxsHomeBackdropGlassTestUIKitVisibilityRecord : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic) CGFloat originalAlpha;
@property(nonatomic) CGFloat appliedAlpha;
@property(nonatomic) BOOL originalUserInteractionEnabled;
@property(nonatomic) BOOL appliedUserInteractionEnabled;
@end
@implementation AxsHomeBackdropGlassTestUIKitVisibilityRecord @end

static AxsHomeBackdropGlassTestUIKitVisibilityRecord *AxsHomeBackdropGlassTestUIKitFindVisibility(NSMutableArray *records,UIView *view) {
    for (AxsHomeBackdropGlassTestUIKitVisibilityRecord *record in records) if (record.view==view) return record;
    return nil;
}
static void AxsHomeBackdropGlassTestUIKitHideView(NSMutableArray *records,UIView *view) {
    if (!view) return;
    AxsHomeBackdropGlassTestUIKitVisibilityRecord *record=AxsHomeBackdropGlassTestUIKitFindVisibility(records,view);
    if (!record) {
        record=[AxsHomeBackdropGlassTestUIKitVisibilityRecord new]; record.view=view;
        record.originalAlpha=view.alpha; record.appliedAlpha=0.0;
        record.originalUserInteractionEnabled=view.userInteractionEnabled; record.appliedUserInteractionEnabled=NO;
        [records addObject:record];
    } else if (fabs(view.alpha-record.appliedAlpha)>0.001 || view.userInteractionEnabled!=record.appliedUserInteractionEnabled) {
        record.originalAlpha=view.alpha; record.appliedAlpha=0.0;
        record.originalUserInteractionEnabled=view.userInteractionEnabled; record.appliedUserInteractionEnabled=NO;
    }
    if (view.alpha>0.001) view.alpha=0.0;
    if (view.userInteractionEnabled) view.userInteractionEnabled=NO;
}
static void AxsHomeBackdropGlassTestUIKitRestoreVisibility(NSMutableArray *records) {
    for (AxsHomeBackdropGlassTestUIKitVisibilityRecord *record in records.copy) {
        UIView *view=record.view;
        if (!view) continue;
        if (fabs(view.alpha-record.appliedAlpha)<=0.001) view.alpha=record.originalAlpha;
        if (view.userInteractionEnabled==record.appliedUserInteractionEnabled) view.userInteractionEnabled=record.originalUserInteractionEnabled;
    }
    [records removeAllObjects];
}
static BOOL AxsHomeBackdropGlassTestUIKitOwnControlView(UIView *view) {
    return [view isKindOfClass:AxsHomeBackdropGlassTestUIKitNativeView.class] ||
        [NSStringFromClass(object_getClass(view)) hasPrefix:@"AxsHomeBackdropGlassTestUIKitControl"];
}
static BOOL AxsHomeBackdropGlassTestUIKitHookSignature(Method method,NSUInteger args,const char *arg2,const char *arg3) {
    if (!method || method_getNumberOfArguments(method)!=args) return NO;
    char ret[16]={0},a2[32]={0},a3[32]={0};
    method_getReturnType(method,ret,sizeof(ret));
    if (ret[0]!='v') return NO;
    if (args>=3) { method_getArgumentType(method,2,a2,sizeof(a2)); if (arg2 && strcmp(a2,arg2)!=0) return NO; }
    if (args>=4) { method_getArgumentType(method,3,a3,sizeof(a3)); if (arg3 && strcmp(a3,arg3)!=0) return NO; }
    return YES;
}
static BOOL AxsHomeBackdropGlassTestUIKitInstallHook(Class cls,SEL selector,IMP replacement,IMP *original,BOOL *installed,NSUInteger args,const char *arg2,const char *arg3) {
    if (*installed) return YES;
    Method method=cls ? class_getInstanceMethod(cls,selector) : NULL;
    if (!AxsHomeBackdropGlassTestUIKitHookSignature(method,args,arg2,arg3)) return NO;
    IMP before=method_getImplementation(method),saved=NULL;
    if (!before || before==replacement) return NO;
    *original=before;
    MSHookMessageEx(cls,selector,replacement,&saved);
    if (saved && saved!=replacement) *original=saved;
    *installed=saved!=NULL && saved!=replacement;
    return *installed;
}

// Motion/dual-thumb adaptation of LiquidAss by winaviation-tweaks (CC BY-NC 4.0).
// RH35 changes: RH15 CA renderer, weak finite animation driver, native host event bridge.
@protocol AxsHomeBackdropGlassTestUIKitControlMotion <NSObject>
- (void)axs_homeBackdropControlTick:(CADisplayLink *)link;
@end
@interface AxsHomeBackdropGlassTestUIKitControlMotionProxy : NSObject
@property(nonatomic,weak) id<AxsHomeBackdropGlassTestUIKitControlMotion> owner;
- (void)axs_homeBackdropControlTick:(CADisplayLink *)link;
@end
@implementation AxsHomeBackdropGlassTestUIKitControlMotionProxy
- (void)axs_homeBackdropControlTick:(CADisplayLink *)link {
    id<AxsHomeBackdropGlassTestUIKitControlMotion> owner=self.owner;
    if (owner) [owner axs_homeBackdropControlTick:link]; else [link invalidate];
}
@end
static CGFloat AxsHomeBackdropGlassTestUIKitControlLerp(CGFloat value,CGFloat target,CGFloat amount) {
    return value+(target-value)*MIN(MAX(amount,0.0),1.0);
}
static CGFloat AxsHomeBackdropGlassTestUIKitControlClamp(CGFloat value,CGFloat low,CGFloat high) {
    return MIN(MAX(value,low),high);
}
static BOOL AxsHomeBackdropGlassTestUIKitControlInside(UIControl *control,UITouch *touch) {
    return touch && CGRectContainsPoint(control.bounds,[touch locationInView:control]);
}
static CADisplayLink *AxsHomeBackdropGlassTestUIKitControlStart(id<AxsHomeBackdropGlassTestUIKitControlMotion> owner) {
    AxsHomeBackdropGlassTestUIKitControlMotionProxy *proxy=[AxsHomeBackdropGlassTestUIKitControlMotionProxy new];
    proxy.owner=owner;
    CADisplayLink *link=[CADisplayLink displayLinkWithTarget:proxy selector:@selector(axs_homeBackdropControlTick:)];
    [link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    return link;
}

@interface AxsHomeBackdropGlassTestUIKitControlSlider : UIControl <AxsHomeBackdropGlassTestUIKitControlMotion>
@property(nonatomic,weak) UISlider *host;
@property(nonatomic,strong) UIView *track;
@property(nonatomic,strong) UIView *fill;
@property(nonatomic,strong) UIView *contractedThumb;
@property(nonatomic,strong) AxsHomeBackdropGlassTestControlGlassView *glassThumb;
@property(nonatomic,strong) UIImageView *minimumImageView;
@property(nonatomic,strong) UIImageView *maximumImageView;
@property(nonatomic) BOOL dragging;
@property(nonatomic) BOOL glassReady;
@property(nonatomic) CGFloat renderedThumbX;
@property(nonatomic) CGFloat targetThumbX;
@property(nonatomic) CGFloat renderedProgress;
@property(nonatomic) CGFloat targetProgress;
@property(nonatomic) CGSize renderedThumbSize;
@property(nonatomic) CGSize targetThumbSize;
@property(nonatomic) CGFloat renderedExpansion;
@property(nonatomic) BOOL renderedStateValid;
@property(nonatomic) CGFloat targetExpansion;
@property(nonatomic) CGFloat lastTouchX;
@property(nonatomic) CGFloat lastVelocityX;
@property(nonatomic) CGFloat touchOffsetX;
@property(nonatomic) CGFloat thumbMinimumX;
@property(nonatomic) CGFloat thumbMaximumX;
@property(nonatomic) CFTimeInterval lastTouchTime;
@property(nonatomic) CFTimeInterval lastTickTime;
@property(nonatomic) CFTimeInterval expandedUntil;
@property(nonatomic,strong) CADisplayLink *displayLink;
@property(nonatomic) float lastSentValue;
@property(nonatomic) float startingValue;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestUIKitVisibilityRecord *> *hiddenViews;
@property(nonatomic) BOOL originalClipsToBounds;
@property(nonatomic) BOOL originalMasksToBounds;
@property(nonatomic) BOOL hostClippingSnapshotValid;
- (BOOL)axs_syncFromHost;
- (void)axs_render;
- (void)axs_startMotion;
- (void)axs_stopMotion;
- (void)axs_restore;
@end

@interface AxsHomeBackdropGlassTestUIKitControlSwitch : UIControl <AxsHomeBackdropGlassTestUIKitControlMotion>
@property(nonatomic,weak) UISwitch *host;
@property(nonatomic,strong) UIView *track;
@property(nonatomic,strong) UIView *fill;
@property(nonatomic,strong) UIView *contractedThumb;
@property(nonatomic,strong) AxsHomeBackdropGlassTestControlGlassView *glassThumb;
@property(nonatomic) BOOL glassReady;
@property(nonatomic) BOOL renderedOn;
@property(nonatomic) BOOL renderedStateInitialized;
@property(nonatomic) BOOL dragging;
@property(nonatomic) BOOL pressed;
@property(nonatomic) BOOL tapExpanded;
@property(nonatomic) BOOL moved;
@property(nonatomic) CGFloat startX;
@property(nonatomic) CGFloat startThumbCenterX;
@property(nonatomic) BOOL startOn;
@property(nonatomic) CGFloat minimumX;
@property(nonatomic) CGFloat maximumX;
@property(nonatomic) CGFloat renderedProgress;
@property(nonatomic) CGFloat targetProgress;
@property(nonatomic) CGFloat renderedThumbX;
@property(nonatomic) CGFloat targetThumbX;
@property(nonatomic) CGSize renderedThumbSize;
@property(nonatomic) CGSize targetThumbSize;
@property(nonatomic) CGFloat lastTouchX;
@property(nonatomic) CGFloat lastVelocityX;
@property(nonatomic) CGFloat renderedExpansion;
@property(nonatomic) CGFloat renderedFillAlpha;
@property(nonatomic) CGFloat targetFillAlpha;
@property(nonatomic) CFTimeInterval touchBeganTime;
@property(nonatomic) CFTimeInterval expandedUntil;
@property(nonatomic) CFTimeInterval lastTouchTime;
@property(nonatomic) CFTimeInterval lastTickTime;
@property(nonatomic) CFTimeInterval animationStartedAt;
@property(nonatomic,strong) CADisplayLink *displayLink;
@property(nonatomic) CGFloat targetExpansion;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestUIKitVisibilityRecord *> *hiddenViews;
@property(nonatomic) BOOL originalClipsToBounds;
@property(nonatomic) BOOL originalMasksToBounds;
@property(nonatomic) BOOL hostClippingSnapshotValid;
- (BOOL)axs_syncFromHost;
- (void)axs_render;
- (void)axs_startMotion;
- (void)axs_stopMotion;
- (void)axs_restore;
@end

@implementation AxsHomeBackdropGlassTestUIKitControlSlider
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor; self.clipsToBounds=NO; self.hiddenViews=[NSMutableArray array];
        self.isAccessibilityElement=NO; self.accessibilityElementsHidden=YES;
        _track=[UIView new]; _track.userInteractionEnabled=NO; _track.layer.cornerRadius=3.0; _track.clipsToBounds=YES; [self addSubview:_track];
        _fill=[UIView new]; _fill.userInteractionEnabled=NO; _fill.layer.cornerRadius=3.0; [_track addSubview:_fill];
        _minimumImageView=[UIImageView new]; _minimumImageView.contentMode=UIViewContentModeScaleAspectFit; _minimumImageView.userInteractionEnabled=NO; [self addSubview:_minimumImageView];
        _maximumImageView=[UIImageView new]; _maximumImageView.contentMode=UIViewContentModeScaleAspectFit; _maximumImageView.userInteractionEnabled=NO; [self addSubview:_maximumImageView];
        _contractedThumb=[[UIView alloc] initWithFrame:CGRectMake(0,0,36,24)]; _contractedThumb.userInteractionEnabled=NO;
        _contractedThumb.backgroundColor=UIColor.whiteColor; _contractedThumb.layer.cornerRadius=12.0;
        _contractedThumb.layer.shadowColor=UIColor.blackColor.CGColor; _contractedThumb.layer.shadowOpacity=0.12f; _contractedThumb.layer.shadowRadius=5.0; _contractedThumb.layer.shadowOffset=CGSizeZero; [self addSubview:_contractedThumb];
        _glassThumb=[[AxsHomeBackdropGlassTestControlGlassView alloc] initWithFrame:CGRectMake(0,0,54,34)];
        if (_glassThumb) { _glassThumb.userInteractionEnabled=NO; _glassThumb.layer.cornerRadius=17.0; _glassThumb.layer.shadowColor=UIColor.blackColor.CGColor; _glassThumb.layer.shadowOpacity=0.08f; _glassThumb.layer.shadowRadius=4.0; _glassThumb.hidden=YES; [self addSubview:_glassThumb]; }
    }
    return self;
}
- (void)axs_startMotion {
    if (self.displayLink || !self.window) return;
    self.lastTickTime=CACurrentMediaTime(); self.displayLink=AxsHomeBackdropGlassTestUIKitControlStart(self);
}
- (void)axs_stopMotion {
    [self.displayLink invalidate]; self.displayLink=nil; self.lastTickTime=0;
}
- (void)dealloc { [self.displayLink invalidate]; }
- (void)axs_restore {
    [self axs_stopMotion]; self.dragging=NO; AxsHomeBackdropGlassTestUIKitRestoreVisibility(self.hiddenViews);
    UISlider *host=self.host;
    if (host && self.hostClippingSnapshotValid) {
        if (!host.clipsToBounds) host.clipsToBounds=self.originalClipsToBounds;
        if (!host.layer.masksToBounds) host.layer.masksToBounds=self.originalMasksToBounds;
    }
    self.hostClippingSnapshotValid=NO; self.hidden=YES; [self removeFromSuperview]; self.host=nil;
}
- (BOOL)axs_syncFromHost {
    UISlider *host=self.host;
    if (!NSThread.isMainThread || !host || !host.window || !self.glassThumb) return NO;
    CGRect b=host.bounds; self.frame=b; self.enabled=host.enabled && host.userInteractionEnabled;
    self.thumbMinimumX=0; self.thumbMaximumX=0;
    double minimum=host.minimumValue,maximum=host.maximumValue,value=host.value;
    if (!isfinite(minimum)) minimum=0.0;
    if (!isfinite(maximum) || maximum<=minimum) maximum=minimum+1.0;
    if (!isfinite(value)) value=minimum;
    value=fmax(minimum,fmin(maximum,value));
    CGRect nativeTrack=[host trackRectForBounds:b];
    CGRect minThumb=[host thumbRectForBounds:b trackRect:nativeTrack value:(float)minimum];
    CGRect maxThumb=[host thumbRectForBounds:b trackRect:nativeTrack value:(float)maximum];
    CGFloat minX=CGRectGetMidX(minThumb),maxX=CGRectGetMidX(maxThumb);
    CGFloat trackX=CGRectGetMinX(nativeTrack),trackW=CGRectGetWidth(nativeTrack),trackY=CGRectGetMidY(nativeTrack)-3.0;
    if (!isfinite(minX) || !isfinite(maxX) || fabs(maxX-minX)<1.0 || !isfinite(trackX) || !isfinite(trackW) || trackW<1.0 || !isfinite(trackY)) return NO;
    self.thumbMinimumX=minX; self.thumbMaximumX=maxX;
    CGFloat progress=(CGFloat)((value-minimum)/(maximum-minimum)); progress=AxsHomeBackdropGlassTestUIKitControlClamp(progress,0.0,1.0);
    CGFloat canonicalX=minX+(maxX-minX)*progress;
    CGFloat previousX=self.targetThumbX,previousProgress=self.targetProgress;
    self.targetProgress=progress;
    if (!self.dragging) self.targetThumbX=canonicalX;
    self.track.frame=CGRectMake(trackX,trackY,trackW,6.0);
    self.track.backgroundColor=host.maximumTrackTintColor ?: ([host.traitCollection userInterfaceStyle]==UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.24] : [UIColor colorWithWhite:0 alpha:0.20]);
    UIColor *accent=host.minimumTrackTintColor ?: host.tintColor ?: UIColor.systemBlueColor;
    self.fill.backgroundColor=accent;
    self.minimumImageView.image=host.minimumValueImage; self.minimumImageView.hidden=(host.minimumValueImage==nil);
    self.maximumImageView.image=host.maximumValueImage; self.maximumImageView.hidden=(host.maximumValueImage==nil);
    CGFloat imageY=(CGRectGetHeight(b)-20.0)*0.5;
    self.minimumImageView.frame=CGRectMake(0,imageY,20,20); self.maximumImageView.frame=CGRectMake(MAX(0,CGRectGetWidth(b)-20),imageY,20,20);
    CGFloat active=(self.dragging || CACurrentMediaTime()<self.expandedUntil)?1.0:0.0;
    self.targetExpansion=active;
    CGFloat speed=active?MIN(fabs(self.lastVelocityX)/900.0,1.0):0.0,stretch=pow(speed,0.71);
    CGFloat rawX=self.targetThumbX;
    CGFloat overshoot=MAX(0.0,MAX(minX-rawX,rawX-maxX));
    CGFloat edge=MIN(overshoot/16.0,1.0);
    self.targetThumbSize=CGSizeMake(36.0+18.0*active+19.5*stretch+5.8*edge*active,
                                    MAX(18.8,24.0+10.0*active-5.4*stretch-1.8*edge*active));
    if (!self.renderedStateValid) {
        self.renderedStateValid=YES; self.renderedThumbX=canonicalX; self.renderedProgress=progress;
        self.renderedExpansion=0; self.renderedThumbSize=CGSizeMake(36,24);
        self.targetThumbX=canonicalX; self.targetThumbSize=CGSizeMake(36,24); self.targetExpansion=0;
        [self axs_render];
    } else if (fabs(previousX-self.targetThumbX)>0.25 || fabs(previousProgress-self.targetProgress)>0.001 || self.dragging) {
        [self axs_startMotion];
    }
    return YES;
}
- (void)axs_render {
    CGFloat shownX=self.renderedThumbX,cy=CGRectGetMidY(self.bounds);
    CGFloat shownProgress=AxsHomeBackdropGlassTestUIKitControlClamp(self.renderedProgress,0.0,1.0);
    CGFloat trackX=CGRectGetMinX(self.track.frame),trackW=CGRectGetWidth(self.track.frame);
    CGFloat fillStart=self.thumbMinimumX<=self.thumbMaximumX ? trackX : trackX+trackW;
    CGFloat fillEnd=self.thumbMinimumX<=self.thumbMaximumX ? (self.thumbMinimumX+(self.thumbMaximumX-self.thumbMinimumX)*shownProgress) : (self.thumbMinimumX+(self.thumbMaximumX-self.thumbMinimumX)*shownProgress);
    CGFloat fillX=MIN(fillStart,fillEnd),fillWidth=MIN(trackW,fabs(fillEnd-fillStart));
    self.fill.frame=CGRectMake(fillX-trackX,0,MAX(0.0,fillWidth),CGRectGetHeight(self.track.bounds));
    CGSize size=self.renderedThumbSize; size.width=MAX(2.0,size.width); size.height=MAX(2.0,size.height);
    BOOL geometryChanged=fabs(self.glassThumb.bounds.size.width-size.width)>0.25 || fabs(self.glassThumb.bounds.size.height-size.height)>0.25;
    self.contractedThumb.bounds=CGRectMake(0,0,36,24); self.contractedThumb.center=CGPointMake(shownX,cy); self.contractedThumb.layer.cornerRadius=12.0;
    self.glassThumb.bounds=CGRectMake(0,0,size.width,size.height); self.glassThumb.center=CGPointMake(shownX,cy);
    self.glassThumb.layer.cornerRadius=size.height*0.5; self.glassThumb.layer.cornerCurve=kCACornerCurveContinuous;
    if (geometryChanged || !self.glassReady) self.glassReady=[self.glassThumb axs_homeBackdropControlRefresh];
    CGFloat expansion=AxsHomeBackdropGlassTestUIKitControlClamp(self.renderedExpansion,0.0,1.0);
    self.glassThumb.alpha=expansion; self.glassThumb.hidden=!self.glassReady || expansion<0.01;
    self.contractedThumb.alpha=1.0-expansion; self.contractedThumb.hidden=expansion>0.995;
}
- (void)axs_homeBackdropControlTick:(CADisplayLink *)link {
    if (!self.window || !self.host) { [self axs_stopMotion]; return; }
    CFTimeInterval now=CACurrentMediaTime(),dt=self.lastTickTime>0 ? now-self.lastTickTime : 1.0/60.0;
    if (!self.dragging && self.expandedUntil>0 && now>=self.expandedUntil) {
        self.expandedUntil=0; self.targetExpansion=0; self.lastVelocityX=0; self.targetThumbSize=CGSizeMake(36,24);
    }
    self.lastTickTime=now; CGFloat factor=(CGFloat)MIN(MAX(dt*60.0,0.35),1.4);
    CGFloat posAmount=(self.dragging?0.21:0.14)*factor,sizeAmount=(self.dragging?0.25:0.15)*factor;
    self.renderedThumbX=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedThumbX,self.targetThumbX,posAmount);
    self.renderedProgress=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedProgress,self.targetProgress,posAmount);
    self.renderedExpansion=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedExpansion,self.targetExpansion,sizeAmount);
    self.renderedThumbSize=CGSizeMake(AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedThumbSize.width,self.targetThumbSize.width,sizeAmount),
                                      AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedThumbSize.height,self.targetThumbSize.height,sizeAmount));
    [self axs_render];
    if (!self.dragging && fabs(self.renderedExpansion-self.targetExpansion)<0.01 && fabs(self.renderedThumbX-self.targetThumbX)<0.25 && fabs(self.renderedThumbSize.width-self.targetThumbSize.width)<0.25) {
        self.renderedExpansion=self.targetExpansion; self.renderedThumbSize=self.targetThumbSize; self.renderedThumbX=self.targetThumbX; self.renderedProgress=self.targetProgress;
        [self axs_render]; [self axs_stopMotion];
    }
}
- (void)layoutSubviews {
    [super layoutSubviews]; if (!self.track) return;
    for (UIView *child in self.subviews.copy) {
        if (child==self.track || child==self.contractedThumb || child==self.glassThumb || child==self.minimumImageView || child==self.maximumImageView) continue;
        AxsHomeBackdropGlassTestUIKitHideView(self.hiddenViews,child);
    }
    (void)[self axs_syncFromHost];
}
- (CGFloat)axs_visualCenterForTouch:(CGFloat)x {
    CGFloat raw=x-self.touchOffsetX,edge=0.0;
    if (raw<self.thumbMinimumX) edge=self.thumbMinimumX-raw;
    else if (raw>self.thumbMaximumX) edge=raw-self.thumbMaximumX;
    if (edge<=0.0) return raw;
    CGFloat bound=raw<self.thumbMinimumX?self.thumbMinimumX:self.thumbMaximumX;
    CGFloat direction=raw<self.thumbMinimumX?-1.0:1.0;
    return bound+direction*sqrt(edge)*1.24;
}
- (void)axs_applyTouch:(UITouch *)touch sendContinuous:(BOOL)sendContinuous {
    UISlider *host=self.host; if (!host || !host.enabled || !touch) return;
    CGFloat x=[touch locationInView:self].x,visual=[self axs_visualCenterForTouch:x];
    CGFloat raw=x-self.touchOffsetX,progress=(raw-self.thumbMinimumX)/(self.thumbMaximumX-self.thumbMinimumX);
    progress=AxsHomeBackdropGlassTestUIKitControlClamp(progress,0.0,1.0);
    float value=(float)(host.minimumValue+(host.maximumValue-host.minimumValue)*progress);
    if (fabsf(host.value-value)>0.000001f) {
        [host setValue:value animated:NO];
        if (sendContinuous && host.continuous && fabsf(value-self.lastSentValue)>0.000001f) {
            [host sendActionsForControlEvents:UIControlEventValueChanged]; self.lastSentValue=value;
        }
    }
    self.targetProgress=progress; self.targetThumbX=visual; self.targetExpansion=1.0;
    (void)[self axs_syncFromHost]; self.targetThumbX=visual; [self axs_startMotion];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    (void)event; UISlider *host=self.host;
    if (!self.enabled || !host || !host.enabled || !touch) return NO;
    CGFloat x=[touch locationInView:self].x;
    self.dragging=YES; self.startingValue=host.value; self.lastSentValue=host.value;
    self.lastTouchX=x; self.lastTouchTime=CACurrentMediaTime(); self.lastVelocityX=0.0;
    self.touchOffsetX=fabs(x-self.renderedThumbX)<=20.0 ? x-self.renderedThumbX : 0.0;
    self.expandedUntil=CACurrentMediaTime()+0.12; self.targetExpansion=1.0; self.targetThumbSize=CGSizeMake(54,34);
    [host sendActionsForControlEvents:UIControlEventTouchDown]; [self axs_startMotion]; return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    (void)event; if (!self.dragging || !self.host || !touch) return NO;
    CGFloat x=[touch locationInView:self].x; CFTimeInterval now=CACurrentMediaTime(),dt=now-self.lastTouchTime;
    if (dt>0.001) self.lastVelocityX=self.lastVelocityX*0.35+((x-self.lastTouchX)/dt)*0.65;
    self.lastTouchX=x; self.lastTouchTime=now;
    [self.host sendActionsForControlEvents:AxsHomeBackdropGlassTestUIKitControlInside(self,touch)?UIControlEventTouchDragInside:UIControlEventTouchDragOutside];
    [self axs_applyTouch:touch sendContinuous:YES]; return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    (void)event; if (!self.dragging || !self.host) return;
    UISlider *host=self.host; if (touch) [self axs_applyTouch:touch sendContinuous:YES];
    if (!host.continuous && fabsf(host.value-self.startingValue)>0.000001f) [host sendActionsForControlEvents:UIControlEventValueChanged];
    else if (host.continuous && fabsf(host.value-self.lastSentValue)>0.000001f) [host sendActionsForControlEvents:UIControlEventValueChanged];
    [host sendActionsForControlEvents:AxsHomeBackdropGlassTestUIKitControlInside(self,touch)?UIControlEventTouchUpInside:UIControlEventTouchUpOutside];
    self.dragging=NO; self.expandedUntil=CACurrentMediaTime()+0.08; self.targetExpansion=1.0;
    [self axs_syncFromHost]; self.targetExpansion=1.0; [self axs_startMotion];
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    (void)event; UISlider *host=self.host;
    if (host) { [host sendActionsForControlEvents:UIControlEventTouchCancel]; [host setValue:self.startingValue animated:NO]; }
    self.dragging=NO; self.targetThumbX=self.thumbMinimumX+(self.thumbMaximumX-self.thumbMinimumX)*self.targetProgress;
    self.targetExpansion=0.0; self.expandedUntil=0; [self axs_startMotion];
}
@end

@implementation AxsHomeBackdropGlassTestUIKitControlSwitch
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor; self.clipsToBounds=NO; self.hiddenViews=[NSMutableArray array];
        self.isAccessibilityElement=NO; self.accessibilityElementsHidden=YES;
        _track=[UIView new]; _track.userInteractionEnabled=NO; _track.layer.cornerRadius=14.0; _track.clipsToBounds=YES; [self addSubview:_track];
        _fill=[UIView new]; _fill.userInteractionEnabled=NO; _fill.layer.cornerRadius=14.0; [_track addSubview:_fill];
        _contractedThumb=[[UIView alloc] initWithFrame:CGRectMake(0,0,36,24)]; _contractedThumb.userInteractionEnabled=NO;
        _contractedThumb.backgroundColor=UIColor.whiteColor; _contractedThumb.layer.cornerRadius=12.0;
        _contractedThumb.layer.shadowColor=UIColor.blackColor.CGColor; _contractedThumb.layer.shadowOpacity=0.12; _contractedThumb.layer.shadowRadius=5.0; _contractedThumb.layer.shadowOffset=CGSizeZero; [self addSubview:_contractedThumb];
        _glassThumb=[[AxsHomeBackdropGlassTestControlGlassView alloc] initWithFrame:CGRectMake(0,0,54,34)];
        if (_glassThumb) { _glassThumb.userInteractionEnabled=NO; _glassThumb.layer.cornerRadius=17.0; _glassThumb.layer.shadowColor=UIColor.blackColor.CGColor; _glassThumb.layer.shadowOpacity=0.08; _glassThumb.layer.shadowRadius=4.0; _glassThumb.layer.shadowOffset=CGSizeZero; _glassThumb.hidden=YES; [self addSubview:_glassThumb]; }
    }
    return self;
}
- (void)axs_startMotion {
    if (self.displayLink || !self.window) return;
    self.lastTickTime=CACurrentMediaTime(); self.displayLink=AxsHomeBackdropGlassTestUIKitControlStart(self);
}
- (void)axs_stopMotion {
    [self.displayLink invalidate]; self.displayLink=nil; self.lastTickTime=0;
}
- (void)dealloc { [self.displayLink invalidate]; }
- (void)axs_restore {
    [self axs_stopMotion]; self.dragging=NO; AxsHomeBackdropGlassTestUIKitRestoreVisibility(self.hiddenViews);
    UISwitch *host=self.host;
    if (host && self.hostClippingSnapshotValid) {
        if (!host.clipsToBounds) host.clipsToBounds=self.originalClipsToBounds;
        if (!host.layer.masksToBounds) host.layer.masksToBounds=self.originalMasksToBounds;
    }
    self.hostClippingSnapshotValid=NO; self.hidden=YES; [self removeFromSuperview]; self.host=nil;
}
- (BOOL)axs_syncFromHost {
    UISwitch *host=self.host;
    if (!NSThread.isMainThread || !host || !host.window || !self.glassThumb) return NO;
    BOOL firstState=!self.renderedStateInitialized;
    CGRect b=host.bounds; CGFloat width=MAX(CGRectGetWidth(b),63.0),height=MAX(CGRectGetHeight(b),28.0);
    self.bounds=CGRectMake(0,0,width,height); self.center=CGPointMake(CGRectGetMidX(b),CGRectGetMidY(b));
    self.enabled=host.enabled && host.userInteractionEnabled;
    CGFloat trackX=(width-63.0)*0.5; self.minimumX=trackX+20.5; self.maximumX=trackX+42.5;
    BOOL stateChanged=!firstState && self.renderedOn!=host.isOn;
    self.renderedOn=host.isOn; self.renderedStateInitialized=YES;
    CGFloat fillAlpha=host.isOn?1.0:0.0;
    UIColor *trackColor=([self.traitCollection userInterfaceStyle]==UIUserInterfaceStyleDark)?[UIColor colorWithWhite:1 alpha:0.18]:[UIColor colorWithWhite:0.20 alpha:0.10];
    UIColor *accent=host.onTintColor ?: UIColor.systemGreenColor;
    self.track.frame=CGRectMake(trackX,(height-28.0)*0.5,63.0,28.0); self.track.layer.cornerRadius=14.0; self.track.backgroundColor=trackColor;
    self.fill.frame=self.track.bounds; self.fill.layer.cornerRadius=14.0; self.fill.backgroundColor=[accent colorWithAlphaComponent:([self.traitCollection userInterfaceStyle]==UIUserInterfaceStyleDark?0.78:0.92)];
    CGFloat wanted=host.isOn?self.maximumX:self.minimumX;
    if (!self.dragging) { self.targetProgress=host.isOn?1.0:0.0; self.targetThumbX=wanted; }
    self.targetExpansion=(self.dragging || self.tapExpanded || CACurrentMediaTime()<self.expandedUntil)?1.0:0.0;
    self.targetFillAlpha=fillAlpha;
    if (firstState) {
        self.renderedProgress=self.targetProgress; self.renderedFillAlpha=fillAlpha; self.renderedThumbX=wanted;
        self.renderedExpansion=0.0; self.renderedThumbSize=CGSizeMake(36,24);
    }
    CGFloat speed=self.dragging?MIN(fabs(self.lastVelocityX)/900.0,1.0):0.0;
    CGFloat stretch=pow(speed,0.71);
    CGFloat tapExtra=self.tapExpanded?34.0:18.0;
    CGFloat tapHeight=self.tapExpanded?22.0:10.0;
    self.targetThumbSize=CGSizeMake(36.0+tapExtra*self.targetExpansion+19.5*stretch,
                                    MAX(18.8,24.0+tapHeight*self.targetExpansion-5.4*stretch));
    if (!self.glassReady || self.glassThumb.bounds.size.width<2) self.glassReady=[self.glassThumb axs_homeBackdropControlRefresh];
    [self axs_render];
    if (stateChanged || self.dragging || self.targetExpansion>0.0 || fabs(self.renderedThumbX-wanted)>0.25) [self axs_startMotion];
    return YES;
}
- (void)axs_render {
    CGFloat center=self.renderedThumbX;
    if (!self.renderedStateInitialized) center=self.host.isOn?self.maximumX:self.minimumX;
    CGFloat expansion=AxsHomeBackdropGlassTestUIKitControlClamp(self.renderedExpansion,0,1);
    CGFloat fillAlpha=AxsHomeBackdropGlassTestUIKitControlClamp(self.renderedFillAlpha,0,1);
    CGSize size=self.renderedThumbSize; size.width=MAX(2.0,size.width); size.height=MAX(2.0,size.height);
    BOOL geometryChanged=fabs(self.glassThumb.bounds.size.width-size.width)>0.25 || fabs(self.glassThumb.bounds.size.height-size.height)>0.25;
    self.fill.alpha=fillAlpha;
    self.contractedThumb.bounds=CGRectMake(0,0,36,24); self.contractedThumb.center=CGPointMake(center,CGRectGetMidY(self.bounds));
    self.glassThumb.bounds=CGRectMake(0,0,size.width,size.height); self.glassThumb.center=CGPointMake(center,CGRectGetMidY(self.bounds));
    self.glassThumb.layer.cornerRadius=size.height*0.5; self.glassThumb.layer.cornerCurve=kCACornerCurveContinuous;
    if (geometryChanged || !self.glassReady) self.glassReady=[self.glassThumb axs_homeBackdropControlRefresh];
    self.glassThumb.alpha=expansion; self.glassThumb.hidden=!self.glassReady || expansion<0.01;
    // Keep the white thumb hidden while expanded; crossfade it back as soon
    // as contraction starts, rather than waiting for the interpolation tail.
    BOOL hideWhiteThumb=self.tapExpanded || self.targetExpansion>0.0;
    self.contractedThumb.alpha=hideWhiteThumb?0.0:(1.0-expansion);
    self.contractedThumb.hidden=self.contractedThumb.alpha<0.01;
}
- (void)axs_homeBackdropControlTick:(CADisplayLink *)link {
    (void)link;
    if (!self.window || !self.host) { [self axs_stopMotion]; return; }
    CFTimeInterval now=CACurrentMediaTime(),dt=self.lastTickTime>0?now-self.lastTickTime:1.0/60.0; self.lastTickTime=now;
    CGFloat factor=(CGFloat)MIN(MAX(dt*60.0,0.35),1.4),position=(self.dragging?0.21:0.14)*factor,size=(self.dragging?0.25:0.18)*factor;
    if (!self.dragging && self.expandedUntil>0 && now>=self.expandedUntil) {
        self.expandedUntil=0; self.tapExpanded=NO; self.targetExpansion=0; self.lastVelocityX=0; self.targetThumbSize=CGSizeMake(36,24);
    }
    CGFloat targetCenter=self.dragging?self.targetThumbX:(self.minimumX+(self.maximumX-self.minimumX)*self.targetProgress);
    self.renderedThumbX=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedThumbX,targetCenter,position);
    self.renderedProgress=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedProgress,self.targetProgress,position);
    self.renderedExpansion=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedExpansion,self.targetExpansion,size);
    self.renderedFillAlpha=AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedFillAlpha,self.targetFillAlpha,MIN(1.0,dt/0.10));
    self.renderedThumbSize=CGSizeMake(AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedThumbSize.width,self.targetThumbSize.width,size),AxsHomeBackdropGlassTestUIKitControlLerp(self.renderedThumbSize.height,self.targetThumbSize.height,size));
    [self axs_render];
    if (!self.dragging && fabs(self.renderedExpansion-self.targetExpansion)<0.01 && fabs(self.renderedThumbX-targetCenter)<0.25 && fabs(self.renderedThumbSize.width-self.targetThumbSize.width)<0.25) {
        self.renderedExpansion=self.targetExpansion; self.renderedProgress=self.targetProgress; self.renderedThumbX=targetCenter; self.renderedThumbSize=self.targetThumbSize; self.renderedFillAlpha=self.targetFillAlpha; [self axs_render]; [self axs_stopMotion];
    }
}
- (void)layoutSubviews {
    [super layoutSubviews]; if (!self.track) return;
    for (UIView *child in self.subviews.copy) if (child!=self.track && child!=self.contractedThumb && child!=self.glassThumb) AxsHomeBackdropGlassTestUIKitHideView(self.hiddenViews,child);
    (void)[self axs_syncFromHost];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    (void)event; if (!self.host || !self.enabled || !touch) return NO;
    CGFloat x=[touch locationInView:self].x; CFTimeInterval now=CACurrentMediaTime();
    self.pressed=YES; self.dragging=NO; self.moved=NO; self.tapExpanded=NO; self.startX=x; self.startOn=self.host.isOn;
    self.startThumbCenterX=self.startOn?self.maximumX:self.minimumX; self.touchBeganTime=now;
    self.lastTouchX=x; self.lastVelocityX=0; self.lastTouchTime=now; self.expandedUntil=0;
    self.targetProgress=self.startOn?1.0:0.0; self.targetThumbX=self.startThumbCenterX;
    self.targetExpansion=0.0; self.targetThumbSize=CGSizeMake(36,24);
    [self.host sendActionsForControlEvents:UIControlEventTouchDown];
    return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    (void)event; if (!self.pressed || !self.host || !touch) return NO;
    CGFloat x=[touch locationInView:self].x; CFTimeInterval now=CACurrentMediaTime(),dt=now-self.touchBeganTime,sample=now-self.lastTouchTime;
    if (sample>0.001) self.lastVelocityX=self.lastVelocityX*0.35+((x-self.lastTouchX)/sample)*0.65;
    self.lastTouchX=x; self.lastTouchTime=now;
    CGFloat delta=x-self.startX,proposed=self.startThumbCenterX+delta;
    if (fabs(delta)>4.0) { self.moved=YES; self.dragging=YES; }
    else if (dt>=0.15) self.dragging=YES;
    CGFloat rawProgress=(proposed-self.minimumX)/MAX(self.maximumX-self.minimumX,1.0);
    self.targetProgress=AxsHomeBackdropGlassTestUIKitControlClamp(rawProgress,0.0,1.0);
    CGFloat visual=proposed,edge=0.0;
    if (proposed<self.minimumX) edge=self.minimumX-proposed; else if (proposed>self.maximumX) edge=proposed-self.maximumX;
    if (edge>0) { CGFloat bound=proposed<self.minimumX?self.minimumX:self.maximumX; CGFloat sign=proposed<self.minimumX?-1.0:1.0; visual=bound+sign*sqrt(edge)*1.24; }
    self.targetThumbX=visual;
    CGFloat speed=MIN(fabs(self.lastVelocityX)/900.0,1.0),stretch=pow(speed,0.71),overshoot=MIN(edge/16.0,1.0);
    self.targetExpansion=self.dragging?1.0:0.0;
    self.targetThumbSize=CGSizeMake(36+18*self.targetExpansion+19.5*stretch+5.8*overshoot,
                                    MAX(18.8,24+10*self.targetExpansion-5.4*stretch-1.8*overshoot));
    CGFloat thresholdProgress=AxsHomeBackdropGlassTestUIKitControlClamp(rawProgress,0.0,1.0);
    BOOL next=thresholdProgress>=0.5;
    if (next!=self.host.isOn) { [self.host setOn:next animated:NO]; [self.host sendActionsForControlEvents:UIControlEventValueChanged]; }
    [self.host sendActionsForControlEvents:AxsHomeBackdropGlassTestUIKitControlInside(self,touch)?UIControlEventTouchDragInside:UIControlEventTouchDragOutside];
    [self axs_startMotion]; return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    (void)event; if (!self.pressed || !self.host) return;
    UISwitch *host=self.host; BOOL old=host.isOn;
    BOOL tap=!self.moved && CACurrentMediaTime()-self.touchBeganTime<0.15;
    CGFloat x=touch?[touch locationInView:self].x:self.startX;
    CGFloat progress=AxsHomeBackdropGlassTestUIKitControlClamp((self.startThumbCenterX+(x-self.startX)-self.minimumX)/MAX(self.maximumX-self.minimumX,1.0),0.0,1.0);
    BOOL next=tap?!old:(self.dragging?(progress>=0.5):old);
    if (next!=old) { [host setOn:next animated:NO]; [host sendActionsForControlEvents:UIControlEventValueChanged]; }
    self.pressed=NO; self.dragging=NO; self.moved=NO;
    self.targetProgress=host.isOn?1.0:0.0; self.targetThumbX=host.isOn?self.maximumX:self.minimumX;
    if (tap) {
        self.tapExpanded=YES; self.expandedUntil=CACurrentMediaTime()+0.30;
        self.targetExpansion=1.0; self.targetThumbSize=CGSizeMake(70,46);
        [self axs_startMotion];
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.43*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            __strong typeof(weakSelf) strongSelf=weakSelf;
            if (!strongSelf || strongSelf.pressed || CACurrentMediaTime()<strongSelf.expandedUntil) return;
            strongSelf.tapExpanded=NO; strongSelf.targetExpansion=0; strongSelf.targetThumbSize=CGSizeMake(36,24); strongSelf.expandedUntil=0; [strongSelf axs_startMotion];
        });
    } else {
        self.tapExpanded=NO; self.expandedUntil=CACurrentMediaTime()+0.22; self.targetExpansion=1.0;
        self.targetThumbSize=CGSizeMake(54,34); [self axs_startMotion];
        __weak typeof(self) weakSelf= self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.23*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            __strong typeof(weakSelf) strongSelf=weakSelf;
            if (!strongSelf || strongSelf.pressed || CACurrentMediaTime()<strongSelf.expandedUntil) return;
            strongSelf.targetExpansion=0; strongSelf.targetThumbSize=CGSizeMake(36,24); strongSelf.expandedUntil=0; [strongSelf axs_startMotion];
        });
    }
    [host sendActionsForControlEvents:AxsHomeBackdropGlassTestUIKitControlInside(self,touch)?UIControlEventTouchUpInside:UIControlEventTouchUpOutside];
    [self axs_syncFromHost];
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    (void)event; UISwitch *host=self.host; if (host) [host sendActionsForControlEvents:UIControlEventTouchCancel];
    self.pressed=NO; self.dragging=NO; self.tapExpanded=NO; self.moved=NO; self.targetProgress=host.isOn?1.0:0.0;
    self.targetThumbX=host.isOn?self.maximumX:self.minimumX; self.expandedUntil=0; self.targetExpansion=0; self.targetThumbSize=CGSizeMake(36,24); [self axs_startMotion];
}
@end

static BOOL AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(NSString *key) {
    return AxsHomeBackdropGlassTestUIKitFeatureEnabled(key);
}
static void AxsHomeBackdropGlassTestUIKitHideSliderNative(UISlider *host,AxsHomeBackdropGlassTestUIKitControlSlider *overlay) {
    if (!host || !overlay) return;
    for (UIView *child in host.subviews.copy) {
        if (child==overlay || AxsHomeBackdropGlassTestUIKitOwnControlView(child)) continue;
        AxsHomeBackdropGlassTestUIKitHideView(overlay.hiddenViews,child);
    }
}
static void AxsHomeBackdropGlassTestUIKitHideSwitchNative(UISwitch *host,AxsHomeBackdropGlassTestUIKitControlSwitch *overlay) {
    if (!host || !overlay) return;
    for (UIView *child in host.subviews.copy) {
        if (child==overlay || AxsHomeBackdropGlassTestUIKitOwnControlView(child)) continue;
        AxsHomeBackdropGlassTestUIKitHideView(overlay.hiddenViews,child);
    }
}
static void AxsHomeBackdropGlassTestUIKitRestoreSlider(UISlider *host) {
    AxsHomeBackdropGlassTestUIKitControlSlider *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey);
    if (overlay) { [overlay axs_restore]; objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static void AxsHomeBackdropGlassTestUIKitRestoreSwitch(UISwitch *host) {
    AxsHomeBackdropGlassTestUIKitControlSwitch *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey);
    if (overlay) { [overlay axs_restore]; objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static void AxsHomeBackdropGlassTestUIKitReconcileSlider(UISlider *host) {
    if (!host || [host isKindOfClass:AxsHomeBackdropGlassTestUIKitControlSlider.class]) return;
    if (!AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(@"sliderEnabled") || !host.window || host.hidden || host.alpha<0.01) { AxsHomeBackdropGlassTestUIKitRestoreSlider(host); return; }
    AxsHomeBackdropGlassTestUIKitControlSlider *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey);
    if (!overlay) {
        overlay=[[AxsHomeBackdropGlassTestUIKitControlSlider alloc] initWithFrame:host.bounds]; overlay.host=host;
        overlay.originalClipsToBounds=host.clipsToBounds; overlay.originalMasksToBounds=host.layer.masksToBounds; overlay.hostClippingSnapshotValid=YES;
        objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [AxsHomeBackdropGlassTestUIKitSliderHosts addObject:host];
    }
    overlay.host=host; host.clipsToBounds=NO; host.layer.masksToBounds=NO;
    if (overlay.superview!=host) [host addSubview:overlay];
    BOOL ready=[overlay axs_syncFromHost];
    if (!ready) { AxsHomeBackdropGlassTestUIKitRestoreSlider(host); return; }
    AxsHomeBackdropGlassTestUIKitHideSliderNative(host,overlay); overlay.hidden=NO; [host bringSubviewToFront:overlay];
}
static void AxsHomeBackdropGlassTestUIKitReconcileSwitch(UISwitch *host) {
    if (!host || [host isKindOfClass:AxsHomeBackdropGlassTestUIKitControlSwitch.class]) return;
    if (!AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(@"switchEnabled") || !host.window || host.hidden || host.alpha<0.01) { AxsHomeBackdropGlassTestUIKitRestoreSwitch(host); return; }
    AxsHomeBackdropGlassTestUIKitControlSwitch *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey);
    if (!overlay) {
        overlay=[[AxsHomeBackdropGlassTestUIKitControlSwitch alloc] initWithFrame:host.bounds]; overlay.host=host;
        overlay.originalClipsToBounds=host.clipsToBounds; overlay.originalMasksToBounds=host.layer.masksToBounds; overlay.hostClippingSnapshotValid=YES;
        objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [AxsHomeBackdropGlassTestUIKitSwitchHosts addObject:host];
    }
    overlay.host=host; host.clipsToBounds=NO; host.layer.masksToBounds=NO;
    if (overlay.superview!=host) [host addSubview:overlay];
    BOOL ready=[overlay axs_syncFromHost];
    if (!ready) { AxsHomeBackdropGlassTestUIKitRestoreSwitch(host); return; }
    AxsHomeBackdropGlassTestUIKitHideSwitchNative(host,overlay); overlay.hidden=NO; [host bringSubviewToFront:overlay];
}

static IMP AxsHomeBackdropGlassTestUIKitSliderOrigDidMove;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigLayout;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetValue;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetValueAnimated;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimum;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximum;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetContinuous;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetThumbTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigTintChanged;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumImage;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumImage;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetEnabled;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigDidMove;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigLayout;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigSetOnAnimated;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigSetEnabled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderDidMoveInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetValueInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetValueAnimatedInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMinimumInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMaximumInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetContinuousInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMinimumTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMaximumTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetThumbTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderTintChangedInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMinimumImageInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMaximumImageInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetEnabledInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchDidMoveInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimatedInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchSetEnabledInstalled;

static void AxsHomeBackdropGlassTestUIKitSliderDidMove(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSliderOrigDidMove)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderLayout(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSliderOrigLayout)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetValue(id object,SEL selector,float value) {
    ((void(*)(id,SEL,float))AxsHomeBackdropGlassTestUIKitSliderOrigSetValue)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetValueAnimated(id object,SEL selector,float value,BOOL animated) {
    ((void(*)(id,SEL,float,BOOL))AxsHomeBackdropGlassTestUIKitSliderOrigSetValueAnimated)(object,selector,value,animated);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMinimum(id object,SEL selector,float value) {
    ((void(*)(id,SEL,float))AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimum)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMaximum(id object,SEL selector,float value) {
    ((void(*)(id,SEL,float))AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximum)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetContinuous(id object,SEL selector,BOOL value) {
    ((void(*)(id,SEL,BOOL))AxsHomeBackdropGlassTestUIKitSliderOrigSetContinuous)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMinimumTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMaximumTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetThumbTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetThumbTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderTintChanged(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSliderOrigTintChanged)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMinimumImage(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumImage)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMaximumImage(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumImage)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetEnabled(id object,SEL selector,BOOL value) {
    ((void(*)(id,SEL,BOOL))AxsHomeBackdropGlassTestUIKitSliderOrigSetEnabled)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchDidMove(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSwitchOrigDidMove)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchLayout(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSwitchOrigLayout)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimated(id object,SEL selector,BOOL on,BOOL animated) {
    ((void(*)(id,SEL,BOOL,BOOL))AxsHomeBackdropGlassTestUIKitSwitchOrigSetOnAnimated)(object,selector,on,animated);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchSetEnabled(id object,SEL selector,BOOL enabled) {
    ((void(*)(id,SEL,BOOL))AxsHomeBackdropGlassTestUIKitSwitchOrigSetEnabled)(object,selector,enabled);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}

static void AxsHomeBackdropGlassTestUIKitScanControls(UIView *root,NSUInteger *budget) {
    if (!root || !*budget) return;
    --*budget;
    if ([root isKindOfClass:UISlider.class]) AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)root);
    else if ([root isKindOfClass:UISwitch.class]) AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)root);
    for (UIView *child in root.subviews.copy) { if (!*budget) break; AxsHomeBackdropGlassTestUIKitScanControls(child,budget); }
}
static void AxsHomeBackdropGlassTestUIKitScanWindows(void) {
    NSUInteger budget=512;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            AxsHomeBackdropGlassTestUIKitScanControls(window,&budget);
            if (!budget) return;
        }
    }
}
static void AxsHomeBackdropGlassTestUIKitRefreshControls(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestUIKitRefreshControls(); }); return; }
    for (UISlider *host in AxsHomeBackdropGlassTestUIKitSliderHosts.allObjects) AxsHomeBackdropGlassTestUIKitReconcileSlider(host);
    for (UISwitch *host in AxsHomeBackdropGlassTestUIKitSwitchHosts.allObjects) AxsHomeBackdropGlassTestUIKitReconcileSwitch(host);
    if (!AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(@"sliderEnabled") &&
        !AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(@"switchEnabled")) return;
    AxsHomeBackdropGlassTestUIKitScanWindows();
}
static void AxsHomeBackdropGlassTestUIKitInstallControlHooks(void) {
    if (AxsHomeBackdropGlassTestUIKitControlsInstalled) return;
    Class slider=UISlider.class,sw=UISwitch.class;
    const char *f=@encode(float), *b=@encode(BOOL), *obj="@";
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestUIKitSliderDidMove,&AxsHomeBackdropGlassTestUIKitSliderOrigDidMove,&AxsHomeBackdropGlassTestUIKitSliderDidMoveInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestUIKitSliderLayout,&AxsHomeBackdropGlassTestUIKitSliderOrigLayout,&AxsHomeBackdropGlassTestUIKitSliderLayoutInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setValue:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetValue,&AxsHomeBackdropGlassTestUIKitSliderOrigSetValue,&AxsHomeBackdropGlassTestUIKitSliderSetValueInstalled,3,f,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setValue:animated:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetValueAnimated,&AxsHomeBackdropGlassTestUIKitSliderOrigSetValueAnimated,&AxsHomeBackdropGlassTestUIKitSliderSetValueAnimatedInstalled,4,f,b);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMinimumValue:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMinimum,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimum,&AxsHomeBackdropGlassTestUIKitSliderSetMinimumInstalled,3,f,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMaximumValue:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMaximum,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximum,&AxsHomeBackdropGlassTestUIKitSliderSetMaximumInstalled,3,f,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setContinuous:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetContinuous,&AxsHomeBackdropGlassTestUIKitSliderOrigSetContinuous,&AxsHomeBackdropGlassTestUIKitSliderSetContinuousInstalled,3,b,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMinimumTrackTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMinimumTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumTint,&AxsHomeBackdropGlassTestUIKitSliderSetMinimumTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMaximumTrackTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMaximumTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumTint,&AxsHomeBackdropGlassTestUIKitSliderSetMaximumTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setThumbTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetThumbTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetThumbTint,&AxsHomeBackdropGlassTestUIKitSliderSetThumbTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetTint,&AxsHomeBackdropGlassTestUIKitSliderSetTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(tintColorDidChange),(IMP)AxsHomeBackdropGlassTestUIKitSliderTintChanged,&AxsHomeBackdropGlassTestUIKitSliderOrigTintChanged,&AxsHomeBackdropGlassTestUIKitSliderTintChangedInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMinimumValueImage:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMinimumImage,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumImage,&AxsHomeBackdropGlassTestUIKitSliderSetMinimumImageInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMaximumValueImage:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMaximumImage,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumImage,&AxsHomeBackdropGlassTestUIKitSliderSetMaximumImageInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setEnabled:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetEnabled,&AxsHomeBackdropGlassTestUIKitSliderOrigSetEnabled,&AxsHomeBackdropGlassTestUIKitSliderSetEnabledInstalled,3,b,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestUIKitSwitchDidMove,&AxsHomeBackdropGlassTestUIKitSwitchOrigDidMove,&AxsHomeBackdropGlassTestUIKitSwitchDidMoveInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestUIKitSwitchLayout,&AxsHomeBackdropGlassTestUIKitSwitchOrigLayout,&AxsHomeBackdropGlassTestUIKitSwitchLayoutInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(setOn:animated:),(IMP)AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimated,&AxsHomeBackdropGlassTestUIKitSwitchOrigSetOnAnimated,&AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimatedInstalled,4,b,b);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(setEnabled:),(IMP)AxsHomeBackdropGlassTestUIKitSwitchSetEnabled,&AxsHomeBackdropGlassTestUIKitSwitchOrigSetEnabled,&AxsHomeBackdropGlassTestUIKitSwitchSetEnabledInstalled,3,b,NULL);
    AxsHomeBackdropGlassTestUIKitControlsInstalled=YES;
}
void AxsHomeBackdropGlassTestUIKitControlsInstall(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestUIKitControlsInstall(); }); return; }
    if (!AxsHomeBackdropGlassTestUIKitSwitchHosts) AxsHomeBackdropGlassTestUIKitSwitchHosts=[NSHashTable weakObjectsHashTable];
    if (!AxsHomeBackdropGlassTestUIKitSliderHosts) AxsHomeBackdropGlassTestUIKitSliderHosts=[NSHashTable weakObjectsHashTable];
    AxsHomeBackdropGlassTestUIKitStartPreferences();
    AxsHomeBackdropGlassTestUIKitInstallControlHooks();
    if (!AxsHomeBackdropGlassTestUIKitControlObserver) {
        AxsHomeBackdropGlassTestUIKitControlObserver=[NSNotificationCenter.defaultCenter addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            AxsHomeBackdropGlassTestUIKitRefreshControls();
        }];
    }
    AxsHomeBackdropGlassTestUIKitRefreshControls();
}
