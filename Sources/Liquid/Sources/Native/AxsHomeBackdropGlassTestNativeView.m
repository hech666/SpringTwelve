// Offline instruction recovery. ARC; no hooks, constructor, selector stub or fallback.
#import "AxsHomeBackdropGlassTestNativeView.h"
#import "AxsHomeBackdropGlassTestNativeInternal.h"
#import "AxsHomeBackdropGlassTestNativeBackend.h"
#include <math.h>
#include <string.h>
#import <objc/runtime.h>
#if !__has_feature(objc_arc)
#error View implementation requires ARC
#endif

char AxsHomeBackdropGlassTestNativeAnimationTokenMapKey;
static NSCache *AxsHomeBackdropGlassTestNative_MeshCache;
// 0x13718, fmaxnm + fcsel clamp, followed by the original platform test.
static double AxsHomeBackdropGlassTestNative_GlassBlur(NSInteger style, NSInteger scope, NSDictionary *configuration) {
    double r = AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"blurRadius",
                                    scope==1 ? 0.0 : 2.0);
    r = fmax(r,0.0); if (r > 10.0) r = 10.0;
    if (style == 1 && !AxsHomeBackdropGlassTestNativeIsOperatingSystemAtLeast(2,17,0,0)) r *= 3.0;
    return r;
}
// 0x13de4: exceptions return NO; nil receiver/empty key are not success.
static BOOL AxsHomeBackdropGlassTestNative_GlassSet(id receiver, NSString *key, id value) {
    if (!receiver || !key.length) return NO;
    @try { [receiver setValue:value forKey:key]; return YES; }
    @catch (NSException *exception) { (void)exception; return NO; }
}
// 0x137c0: key PATH, with a distinct catch boundary.
static void AxsHomeBackdropGlassTestNative_GlassSetBlur(id layer, NSNumber *radius) {
    if (!layer || ![@"filters.gaussianBlur.inputRadius" length]) return;
    @try { [layer setValue:radius forKeyPath:@"filters.gaussianBlur.inputRadius"]; }
    @catch (NSException *exception) { (void)exception; }
}
// 0x16db8: NSInvocation, not an unchecked objc_msgSend to CAFilter.
static id AxsHomeBackdropGlassTestNative_GlassFilter(NSString *name) {
    Class cls=NSClassFromString(@"CAFilter");
    SEL sel=NSSelectorFromString(@"filterWithName:");
    if (!cls || !sel || ![cls respondsToSelector:sel]) return nil;
    NSMethodSignature *sig=[cls methodSignatureForSelector:sel];
    if (!sig) return nil;
    NSInvocation *inv=[NSInvocation invocationWithMethodSignature:sig];
    inv.target=cls; inv.selector=sel;
    if (sig.numberOfArguments!=3 || sig.methodReturnLength!=sizeof(id)) return nil;
    @try { [inv setArgument:&name atIndex:2]; [inv invoke]; }
    @catch (NSException *exception) { (void)exception; return nil; }
    __unsafe_unretained id value=nil;
    [inv getReturnValue:&value];
    return value;
}

// 0x13238: missing class returns nil without entering the allocation call.
static CALayer *AxsHomeBackdropGlassTestNative_GlassNativeBackdrop(void) {
    Class cls=NSClassFromString(@"CABackdropLayer");
    @try { return cls ? [[cls alloc] init] : nil; }
    @catch (NSException *exception) { (void)exception; return nil; }
}

// 0x133a8: nil != transparent, and the four-decimal quantization is intentional.
static NSString *AxsHomeBackdropGlassTestNative_GlassColorSignature(UIColor *color) {
    if (!color) return @"nil";
    CGFloat r=0,g=0,b=0,a=0,w=0;
    if (![color getRed:&r green:&g blue:&b alpha:&a] && [color getWhite:&w alpha:&a])
        r=g=b=w;
    return [NSString stringWithFormat:@"%.4f:%.4f:%.4f:%.4f",r,g,b,a];
}
// 0x13f6c + block 0x1b9d0. The ellipse uses DIAMETER, not radius.
static UIImage *AxsHomeBackdropGlassTestNative_GlassFillImage(double diameter, UIColor *color) {
    double side=fmax(diameter+0.0,2.0);
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side,side)];
    UIImage *image=[renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cg=context.CGContext;
        CGContextClearRect(cg,CGRectMake(0,0,side,side));
        CGContextSetBlendMode(cg,kCGBlendModeCopy);
        CGContextSetFillColorWithColor(cg,color.CGColor);
        CGContextFillEllipseInRect(cg,CGRectMake(0,0,diameter,diameter));
        CGContextSetBlendMode(cg,kCGBlendModeNormal);
    }];
    double half=side*0.5;
    return [image resizableImageWithCapInsets:UIEdgeInsetsMake(half,half,half,half)];
}
// ARM b.hi after fcmp includes unordered. Do not silently substitute ordinary >.
static BOOL AxsHomeBackdropGlassTestNative_GlassDimension(double v) { return !(v <= 1.0); }
// 0x13a04: cache and preference policy; the geometry backend remains an explicit dependency.
static id AxsHomeBackdropGlassTestNative_GlassMesh(CGSize size,double radius,NSInteger scope,NSNumber *strengthOverride,NSNumber *heightOverride,NSDictionary *configuration) {
    if (!AxsHomeBackdropGlassTestNative_GlassDimension(size.width) || !AxsHomeBackdropGlassTestNative_GlassDimension(size.height)) return nil;
    double strength=strengthOverride ? strengthOverride.doubleValue :
        AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"refractionStrength",
                               scope==1 ? 50.0 : 20.0);
    double edge;
    if (heightOverride) edge=heightOverride.doubleValue;
    else {
        edge=AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"refractionEdgeDistance",
                                  scope==1 ? 38.0 : 12.0);
        edge=fmax(edge,1.0); if (edge>64.0) edge=64.0;
    }
    double outer=AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"refractionOuterEdgeDistance",scope==1?2.5:2.0);
    outer=fmax(outer,0.0); if (outer>16.0) outer=16.0;
    double res=AxsHomeBackdropGlassTestNativeDefaultNumber(configuration,@"meshCornerResolution",12.0);
    res=fmax(res,4.0); if (res>14.0) res=14.0;
    NSInteger resolution=(NSInteger)round(res); // fcvtas, ties away from zero
    if (![NSThread isMainThread])
        return AxsHomeBackdropGlassTestNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution);
    if (!AxsHomeBackdropGlassTestNative_MeshCache) {
        AxsHomeBackdropGlassTestNative_MeshCache=[NSCache new]; AxsHomeBackdropGlassTestNative_MeshCache.countLimit=128;
    }
    NSString *key=[[NSString stringWithFormat:@"%.1fx%.1f@%.1f#%.3f/%.3f/%.3f/%ld",
        round(size.width+size.width)*0.5,round(size.height+size.height)*0.5,
        round(radius+radius)*0.5,strength,edge,outer,(long)resolution]
        stringByAppendingString:@"/native:0"];
    id mesh=[AxsHomeBackdropGlassTestNative_MeshCache objectForKey:key];
    if (!mesh) {
        mesh=AxsHomeBackdropGlassTestNativeCreateMesh(size.width,size.height,radius,strength,edge,outer,resolution);
        if (mesh) [AxsHomeBackdropGlassTestNative_MeshCache setObject:mesh forKey:key];
    }
    return mesh;
}

static BOOL AxsHomeBackdropGlassTestNativeAttachedMeshMatches(id attached,id expected) {
    if (!attached || !expected) return NO;
    Class cls=NSClassFromString(@"CAMeshTransform") ?: NSClassFromString(@"CAMutableMeshTransform");
    if (!cls || ![attached isKindOfClass:cls]) return NO;
    if (attached==expected || [attached isEqual:expected]) return YES;
    // Some OS releases copy mesh values; accept a structurally matching copy.
    @try {
        NSNumber *av=[attached valueForKey:@"vertexCount"],*ev=[expected valueForKey:@"vertexCount"];
        NSNumber *af=[attached valueForKey:@"faceCount"],*ef=[expected valueForKey:@"faceCount"];
        return [av isKindOfClass:NSNumber.class] && [ev isKindOfClass:NSNumber.class] &&
            [af isKindOfClass:NSNumber.class] && [ef isKindOfClass:NSNumber.class] &&
            av.unsignedLongLongValue>0 && af.unsignedLongLongValue>0 && [av isEqual:ev] && [af isEqual:ef];
    } @catch (NSException *exception) { (void)exception; return NO; }
}

static BOOL AxsHomeBackdropGlassTestNativeFilterStructure(CALayer *layer,BOOL needsMatrix,double expectedRadius) {
    @try {
        id objects=[layer valueForKey:@"filters"];
        if (![objects isKindOfClass:NSArray.class]) return NO;
        BOOL blur=NO,matrix=NO;
        for (id filter in objects) {
            if (![filter isKindOfClass:NSClassFromString(@"CAFilter")]) return NO;
            NSString *name=[filter valueForKey:@"name"];
            if ([name isEqualToString:@"gaussianBlur"]) {
                id radius=[filter valueForKey:@"inputRadius"];
                blur=[radius respondsToSelector:@selector(doubleValue)] && isfinite([radius doubleValue]) &&
                    fabs([radius doubleValue]-expectedRadius)<0.0001;
            } else if ([name isEqualToString:@"colorMatrix"]) {
                id value=[filter valueForKey:@"inputColorMatrix"];
                matrix=[value isKindOfClass:NSValue.class] &&
                    strcmp([value objCType],"{CAColorMatrix=ffffffffffffffffffff}")==0;
            }
        }
        return blur && (!needsMatrix || matrix);
    } @catch (NSException *exception) { (void)exception; return NO; }
}

@implementation AxsHomeBackdropGlassTestNativeView
+ (nullable instancetype)axs_homeBackdropCreateWithFrame:(CGRect)frame {
    if (![NSThread isMainThread]) return nil;
    @try { return [[self alloc] initWithFrame:frame]; }
    @catch (NSException *exception) { (void)exception; return nil; }
}
@synthesize AxsHomeBackdropGlassTestNative_contentView=_AxsHomeBackdropGlassTestNative_contentView, AxsHomeBackdropGlassTestNative_manualBackdropView=_AxsHomeBackdropGlassTestNative_manualBackdropView;
@synthesize AxsHomeBackdropGlassTestNative_backdropLayer=_AxsHomeBackdropGlassTestNative_backdropLayer, AxsHomeBackdropGlassTestNative_shadowView=_AxsHomeBackdropGlassTestNative_shadowView, AxsHomeBackdropGlassTestNative_foregroundView=_AxsHomeBackdropGlassTestNative_foregroundView;
@synthesize AxsHomeBackdropGlassTestNative_directionalBorderLayer=_AxsHomeBackdropGlassTestNative_directionalBorderLayer, AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer=_AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer;
@synthesize AxsHomeBackdropGlassTestNative_cachedShellPrepared=_AxsHomeBackdropGlassTestNative_cachedShellPrepared, AxsHomeBackdropGlassTestNative_cachedCornerRadius=_AxsHomeBackdropGlassTestNative_cachedCornerRadius, AxsHomeBackdropGlassTestNative_cachedIsDark=_AxsHomeBackdropGlassTestNative_cachedIsDark;
@synthesize AxsHomeBackdropGlassTestNative_cachedStyle=_AxsHomeBackdropGlassTestNative_cachedStyle, AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop=_AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop;
@synthesize AxsHomeBackdropGlassTestNative_cachedMeshEnabled=_AxsHomeBackdropGlassTestNative_cachedMeshEnabled, AxsHomeBackdropGlassTestNative_cachedMeshSize=_AxsHomeBackdropGlassTestNative_cachedMeshSize;
@synthesize AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius=_AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius, AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop=_AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop;
@synthesize AxsHomeBackdropGlassTestNative_cachedMeshTransform=_AxsHomeBackdropGlassTestNative_cachedMeshTransform;
@synthesize AxsHomeBackdropGlassTestNative_cachedFillColorSignature=_AxsHomeBackdropGlassTestNative_cachedFillColorSignature, AxsHomeBackdropGlassTestNative_cachedShellEnabled=_AxsHomeBackdropGlassTestNative_cachedShellEnabled;
@synthesize AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable=_AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable, AxsHomeBackdropGlassTestNative_loggedMeshUnavailable=_AxsHomeBackdropGlassTestNative_loggedMeshUnavailable;
@synthesize AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed=_AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed, AxsHomeBackdropGlassTestNative_meshEnabled=_AxsHomeBackdropGlassTestNative_meshEnabled;
@synthesize AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=_AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences;
@synthesize glassFillColorOverride=_glassFillColorOverride, blurRadiusOverride=_blurRadiusOverride;
@synthesize refractionStrengthOverride=_refractionStrengthOverride, refractionHeightOverride=_refractionHeightOverride;
@synthesize backdropColorMatrixOverride=_backdropColorMatrixOverride, AxsHomeBackdropGlassTestNative_glassShellEnabled=_AxsHomeBackdropGlassTestNative_glassShellEnabled;
@synthesize AxsHomeBackdropGlassTestNative_directionalBorderEnabled=_AxsHomeBackdropGlassTestNative_directionalBorderEnabled;

// 0x12b94. Gate failure (including backdrop allocation failure) returns nil.
- (instancetype)initWithFrame:(CGRect)frame {
    if (![NSThread isMainThread] || !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        !isfinite(frame.origin.x) || !isfinite(frame.origin.y) || frame.size.width<0 || frame.size.height<0) return nil;
    self=[super initWithFrame:frame];
    if (!self || !NSClassFromString(@"CABackdropLayer") || !NSClassFromString(@"CAFilter") ||
        !NSSelectorFromString(@"filterWithName:") || !NSClassFromString(@"CAMutableMeshTransform") ||
        !NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:")) return nil;
    self.userInteractionEnabled=NO; self.backgroundColor=UIColor.clearColor;
    self.opaque=NO; self.clipsToBounds=NO; self.AxsHomeBackdropGlassTestNative_meshEnabled=YES; self.AxsHomeBackdropGlassTestNative_glassShellEnabled=YES;
    self.AxsHomeBackdropGlassTestNative_contentView=[[UIView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestNative_contentView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestNative_contentView.opaque=NO; self.AxsHomeBackdropGlassTestNative_contentView.clipsToBounds=YES;
    [self addSubview:self.AxsHomeBackdropGlassTestNative_contentView];
    self.AxsHomeBackdropGlassTestNative_manualBackdropView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestNative_manualBackdropView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestNative_manualBackdropView.contentMode=UIViewContentModeScaleToFill;
    self.AxsHomeBackdropGlassTestNative_manualBackdropView.hidden=YES; [self.AxsHomeBackdropGlassTestNative_contentView addSubview:self.AxsHomeBackdropGlassTestNative_manualBackdropView];
    self.AxsHomeBackdropGlassTestNative_backdropLayer=AxsHomeBackdropGlassTestNative_GlassNativeBackdrop(); // helper 0x13238
    if (!self.AxsHomeBackdropGlassTestNative_backdropLayer) return nil;
    [self.AxsHomeBackdropGlassTestNative_contentView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_backdropLayer];
    self.AxsHomeBackdropGlassTestNative_foregroundView=[[UIImageView alloc] initWithFrame:CGRectZero];
    self.AxsHomeBackdropGlassTestNative_foregroundView.userInteractionEnabled=NO; self.AxsHomeBackdropGlassTestNative_foregroundView.opaque=NO;
    [self addSubview:self.AxsHomeBackdropGlassTestNative_foregroundView];
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer=[CAGradientLayer layer];
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.startPoint=CGPointMake(0,0); self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.endPoint=CGPointMake(1,1);
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.locations=@[@0.0,@0.18,@0.42,@0.58,@0.82,@1.0];
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer=[CALayer layer];
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.borderColor=UIColor.whiteColor.CGColor;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.borderWidth=0.65;
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.mask=self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer;
    [self.AxsHomeBackdropGlassTestNative_foregroundView.layer addSublayer:self.AxsHomeBackdropGlassTestNative_directionalBorderLayer];
    self.AxsHomeBackdropGlassTestNative_directionalBorderEnabled=YES;
    [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:0];
    // Probe both filters and a real mesh attachment; never substitute a flat renderer.
    if (!_AxsHomeBackdropGlassTestNative_filtersConfigured || !AxsHomeBackdropGlassTestNativeFilterStructure(self.AxsHomeBackdropGlassTestNative_backdropLayer,YES,2.0)) return nil;
    if (!AxsHomeBackdropGlassTestNative_GlassFilter(@"colorMatrix")) return nil;
    id probe=AxsHomeBackdropGlassTestNativeCreateMesh(8,8,4,20,12,2,12);
    if (!probe || !AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",probe)) return nil;
    @try {
        id attached=[self.AxsHomeBackdropGlassTestNative_backdropLayer valueForKey:@"meshTransform"];
        if (!AxsHomeBackdropGlassTestNativeAttachedMeshMatches(attached,probe)) return nil;
    } @catch (NSException *exception) { (void)exception; return nil; }
    if (!AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",nil)) return nil;
    self.layer.hidden=YES; // Becomes visible only following a structurally ready host update.

    // No preference IO, registry, Darwin notification or external lifecycle ownership.
    return self;
}
// 0x13270
- (UIColor *)AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor { return self.glassFillColorOverride ?: [UIColor colorWithWhite:0 alpha:0]; }
// 0x132e8: equal quantized signatures leave the ORIGINAL object in place.
- (void)setGlassFillColorOverride:(UIColor *)color {
    if (![AxsHomeBackdropGlassTestNative_GlassColorSignature(_glassFillColorOverride) isEqualToString:AxsHomeBackdropGlassTestNative_GlassColorSignature(color)]) {
        _glassFillColorOverride=color; self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=NO;
    }
}
// 0x13480
- (void)setAxsHomeBackdropGlassTestNative_glassShellEnabled:(BOOL)value {
    if (_AxsHomeBackdropGlassTestNative_glassShellEnabled==value) return;
    _AxsHomeBackdropGlassTestNative_glassShellEnabled=value; self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=NO;
}
// 0x134a8: does not short-circuit equal values.
- (void)setAxsHomeBackdropGlassTestNative_directionalBorderEnabled:(BOOL)value {
    _AxsHomeBackdropGlassTestNative_directionalBorderEnabled=value; self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.hidden=!value;
}
// Main and lock-screen scopes are the only retained preference policies.
- (NSInteger)AxsHomeBackdropGlassTestNative_cc_preferenceScope { return self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences ? 1 : 0; }
// Preserve the lock-screen policy setter and its filter/mesh refresh.
- (void)setAxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences:(BOOL)value {
    if (_AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences==value) return;
    _AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=value;
    [self AxsHomeBackdropGlassTestNative_cc_applyBackdropBlurRadius]; [self AxsHomeBackdropGlassTestNative_cc_applyGlassRefractionStrength];
}
// 0x13628
- (void)AxsHomeBackdropGlassTestNative_cc_applyBackdropBlurRadius {
    double radius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsHomeBackdropGlassTestNative_GlassBlur(self.AxsHomeBackdropGlassTestNative_cachedStyle,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    AxsHomeBackdropGlassTestNative_GlassSetBlur(self.AxsHomeBackdropGlassTestNative_backdropLayer,@(radius));
}
// 0x13844: only reapply an already enabled cached mesh, no cache-size mutation.
- (void)AxsHomeBackdropGlassTestNative_cc_applyGlassRefractionStrength {
    if (!self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled) return;
    CGSize size=self.bounds.size;
    if (!AxsHomeBackdropGlassTestNative_GlassDimension(size.width) || !AxsHomeBackdropGlassTestNative_GlassDimension(size.height)) return;
    self.AxsHomeBackdropGlassTestNative_cachedMeshTransform=AxsHomeBackdropGlassTestNative_GlassMesh(size,self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,
                                     self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop)
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_manualBackdropView.layer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
    else AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
}
// 0x13e80
- (void)AxsHomeBackdropGlassTestNative_cc_applyGlassFillAppearance {
    if (!self.AxsHomeBackdropGlassTestNative_cachedShellPrepared) return;
    self.AxsHomeBackdropGlassTestNative_foregroundView.image=self.AxsHomeBackdropGlassTestNative_glassShellEnabled ?
        AxsHomeBackdropGlassTestNative_GlassFillImage(self.AxsHomeBackdropGlassTestNative_cachedCornerRadius*2.0,[self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor]) : nil;
}
// 0x140a8: directional lens border for retained scopes.
- (void)AxsHomeBackdropGlassTestNative_cc_updateDirectionalLensBorderForBounds:(CGRect)bounds cornerRadius:(double)radius
                                   cornerCurve:(NSString *)curve maskedCorners:(NSUInteger)corners isDark:(BOOL)dark {
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.hidden=!self.AxsHomeBackdropGlassTestNative_directionalBorderEnabled;
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.frame=bounds; self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.frame=bounds;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.borderWidth=0.65;
    double width=CGRectGetWidth(bounds),height=CGRectGetHeight(bounds);
    double limit=(width<height ? width : height)*0.5;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.cornerRadius=fmax(radius<limit ? radius : limit,0.0);
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.cornerCurve=curve ?: kCACornerCurveCircular;
    self.AxsHomeBackdropGlassTestNative_directionalBorderMaskLayer.maskedCorners=corners;
    double a=dark?0.62:0.82,b=dark?0.34:0.48,c=dark?0.015:0.025;
    UIColor *ca=[UIColor colorWithWhite:1 alpha:a],*cb=[UIColor colorWithWhite:1 alpha:b],*cc=[UIColor colorWithWhite:1 alpha:c];
    self.AxsHomeBackdropGlassTestNative_directionalBorderLayer.colors=@[(__bridge id)ca.CGColor,(__bridge id)cb.CGColor,(__bridge id)cc.CGColor,
        (__bridge id)cc.CGColor,(__bridge id)cb.CGColor,(__bridge id)ca.CGColor];
}
// 0x17168 / 0x171f0. nil-to-nil still enters: messaging nil isEqual: returns NO.
- (void)setBlurRadiusOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_blurRadiusOverride isEqual:value]) return;
    _blurRadiusOverride=value; [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
- (void)setBackdropColorMatrixOverride:(NSArray *)value {
    if (value && (![value isKindOfClass:NSArray.class] || value.count!=20)) return;
    for (id number in value) if (![number isKindOfClass:NSNumber.class] || !isfinite([number doubleValue])) return;
    if ([_backdropColorMatrixOverride isEqual:value]) return;
    _backdropColorMatrixOverride=[value copy]; [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
// 0x17280 / 0x17310. Do not invent immediate mesh regeneration here.
- (void)setRefractionHeightOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionHeightOverride isEqual:value]) return;
    _refractionHeightOverride=value; self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero; if (!self.AxsHomeBackdropGlassTestNative_apertureOriginalSemantics) self.layer.hidden=YES; [self setNeedsLayout];
}
- (void)setRefractionStrengthOverride:(NSNumber *)value {
    if (value && (![value isKindOfClass:NSNumber.class] || !isfinite(value.doubleValue))) return;
    if ([_refractionStrengthOverride isEqual:value]) return;
    _refractionStrengthOverride=value; self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero; if (!self.AxsHomeBackdropGlassTestNative_apertureOriginalSemantics) self.layer.hidden=YES; [self setNeedsLayout];
}
// 0x173a0: retained main/lock-screen color matrix policy.
- (void)AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:(NSInteger)style {
    _AxsHomeBackdropGlassTestNative_filtersConfigured=NO;
    static const double normalMatrix[20]={1.420862,-0.382345,-0.038517,0,0,-0.113621,1.152207,-0.038586,0,0,-0.11369,-0.382207,1.495897,0,0,0,0,0,1,0};
    id gaussian=AxsHomeBackdropGlassTestNative_GlassFilter(@"gaussianBlur"); if (!gaussian) return;
    NSNumber *override=self.blurRadiusOverride;
    AxsHomeBackdropGlassTestNative_GlassSet(gaussian,@"inputRadius",override ?: @(AxsHomeBackdropGlassTestNative_GlassBlur(style,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestNative_configurationNumbers)));
    if (self.backdropColorMatrixOverride.count==20) AxsHomeBackdropGlassTestNative_GlassSet(gaussian,@"inputNormalizeEdges",@YES);
    NSMutableArray *filters=[NSMutableArray array];
    if (style==0 || self.backdropColorMatrixOverride.count==20) {
        id matrix=AxsHomeBackdropGlassTestNative_GlassFilter(@"colorMatrix");
        if (matrix) {
            const double *defaults=normalMatrix;
            float values[20];
            for (NSUInteger i=0;i<20;i++)
                values[i]=(float)(self.backdropColorMatrixOverride.count==20 ?
                    [self.backdropColorMatrixOverride[i] doubleValue] : defaults[i]);
            NSValue *value=[NSValue valueWithBytes:values objCType:"{CAColorMatrix=ffffffffffffffffffff}"];
            AxsHomeBackdropGlassTestNative_GlassSet(matrix,@"inputColorMatrix",value); AxsHomeBackdropGlassTestNative_GlassSet(matrix,@"inputBackdropAware",@YES);
            self.AxsHomeBackdropGlassTestNative_contentView.layer.filters=nil; [filters addObject:matrix];
        }
    }
    if (self.backdropColorMatrixOverride.count==20) [filters insertObject:gaussian atIndex:0];
    else [filters addObject:gaussian];
    _AxsHomeBackdropGlassTestNative_filtersConfigured=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"filters",filters);
    NSNumber *scale=self.backdropColorMatrixOverride.count==20 ? @0.25 : @0.4;
    _AxsHomeBackdropGlassTestNative_filtersConfigured=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"scale",scale) && _AxsHomeBackdropGlassTestNative_filtersConfigured;
    if (self.backdropColorMatrixOverride.count==20)
        AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"groupName",[NSString stringWithFormat:@"AxsHomeBackdropGlassTestNativeSelection-%p",self]);
    self.AxsHomeBackdropGlassTestNative_backdropLayer.rasterizationScale=1.0;
}
// 0x17a6c / 0x17a74: real dynamic dispatch, not C forwarding aliases.
- (void)AxsHomeBackdropGlassTestNative_updateForHostView:(UIView *)host { [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:0]; }
- (void)AxsHomeBackdropGlassTestNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style {
    [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:style sourceView:nil];
}
// 0x17a7c: host geometry, shell, animations and mesh for retained scopes.
- (void)AxsHomeBackdropGlassTestNative_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style sourceView:(UIView *)source {
    if (!host || source) return;
    BOOL dark=host.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    double radius=fmax(host.layer.cornerRadius,0.0);
    double width=CGRectGetWidth(self.bounds),height=CGRectGetHeight(self.bounds);
    double limit=(width<height ? width : height)*0.5; // fcsel mi, not fminnm
    radius=radius<limit ? radius : limit;
    CALayer *backdrop=self.AxsHomeBackdropGlassTestNative_backdropLayer; Class backdropClass=NSClassFromString(@"CABackdropLayer");
    BOOL available=backdrop && backdropClass && [backdrop isKindOfClass:backdropClass];
    if (!available && !self.AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable) self.AxsHomeBackdropGlassTestNative_loggedBackdropUnavailable=YES;
    CGRect bounds=self.bounds; CGSize size=bounds.size;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
    self.AxsHomeBackdropGlassTestNative_contentView.frame=bounds; self.AxsHomeBackdropGlassTestNative_contentView.layer.cornerRadius=radius;
    self.AxsHomeBackdropGlassTestNative_contentView.layer.maskedCorners=host.layer.maskedCorners;
    self.AxsHomeBackdropGlassTestNative_contentView.layer.cornerCurve=host.layer.cornerCurve ?: kCACornerCurveCircular;
    // Integration adaptation of 0x17d94: maintain only our corner animation copies.
    // Source timing/delegate and cancelled/replaced keys must not restart native work.
    CALayer *from=host.layer,*to=self.AxsHomeBackdropGlassTestNative_contentView.layer;
    if (self.AxsHomeBackdropGlassTestNative_apertureOriginalSemantics) {
        // Original 0x17d94: System Aperture owns ordinary CA animation keys,
        // not NativeOverlay's associated token map. Copy only a missing radius
        // animation under its original key, without restarting it each layout.
        if (from && to) for (NSString *key in from.animationKeys) {
            if ([to animationForKey:key]) continue;
            CAAnimation *animation=[from animationForKey:key];
            NSString *path=[animation isKindOfClass:CAPropertyAnimation.class] ?
                ((CAPropertyAnimation *)animation).keyPath : nil;
            if ([key rangeOfString:@"cornerRadius"].location!=NSNotFound ||
                [path isEqualToString:@"cornerRadius"])
                [to addAnimation:[animation copy] forKey:key];
        }
    } else {
    // Keep the frozen token-based behavior for every non-Aperture instance.
    NSString *prefix=@"AxsHomeBackdropGlassTestNative.cornerRadius.";
    NSMutableSet *wanted=[NSMutableSet set];
    NSMutableDictionary *sourceTokens=objc_getAssociatedObject(from,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey);
    if (![sourceTokens isKindOfClass:NSMutableDictionary.class]) sourceTokens=[NSMutableDictionary dictionary];
    NSMutableDictionary *targetTokens=objc_getAssociatedObject(to,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey);
    if (![targetTokens isKindOfClass:NSMutableDictionary.class]) targetTokens=[NSMutableDictionary dictionary];
    objc_setAssociatedObject(to,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey,targetTokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSString *key in from.animationKeys) {
        if (![key hasPrefix:prefix]) continue;
        CAAnimation *animation=[from animationForKey:key];
        if (![animation isKindOfClass:CAPropertyAnimation.class] ||
            ![((CAPropertyAnimation *)animation).keyPath isEqualToString:@"cornerRadius"]) continue;
        id token=sourceTokens[key];
        if (!token) continue;
        [wanted addObject:key];
        CAAnimation *previous=[to animationForKey:key];
        id previousToken=targetTokens[key];
        if (previous && [token isEqual:previousToken]) continue;
        CAAnimation *copy=[animation copy]; copy.delegate=nil;
        if (animation.beginTime!=0) copy.beginTime=[to convertTime:animation.beginTime fromLayer:from];
        [to addAnimation:copy forKey:key]; targetTokens[key]=token;
    }
    for (NSString *key in to.animationKeys) if ([key hasPrefix:prefix] && ![wanted containsObject:key]) {
        [to removeAnimationForKey:key]; [targetTokens removeObjectForKey:key];
    }
    }
    self.AxsHomeBackdropGlassTestNative_backdropLayer.frame=bounds; self.AxsHomeBackdropGlassTestNative_foregroundView.frame=bounds;
    NSString *curve=host.layer.cornerCurve ?: kCACornerCurveCircular;
    [self AxsHomeBackdropGlassTestNative_cc_updateDirectionalLensBorderForBounds:bounds cornerRadius:radius cornerCurve:curve
                                    maskedCorners:host.layer.maskedCorners isDark:dark];
    BOOL manual=source!=nil;
    self.AxsHomeBackdropGlassTestNative_manualBackdropView.hidden=!manual; self.AxsHomeBackdropGlassTestNative_backdropLayer.hidden=manual || !available;
    // Manual sources deliberately unsupported: public facade always supplies nil.
    double blurRadius=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue : AxsHomeBackdropGlassTestNative_GlassBlur(style,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (!manual) {
        if (self.AxsHomeBackdropGlassTestNative_cachedStyle!=style)
            [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:style];
        else AxsHomeBackdropGlassTestNative_GlassSetBlur(self.AxsHomeBackdropGlassTestNative_backdropLayer,@(blurRadius));
    }
    BOOL shellChanged=!self.AxsHomeBackdropGlassTestNative_cachedShellPrepared || fabs(self.AxsHomeBackdropGlassTestNative_cachedCornerRadius-radius)>0.5 ||
        self.AxsHomeBackdropGlassTestNative_cachedIsDark!=dark || self.AxsHomeBackdropGlassTestNative_cachedStyle!=style || self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop!=manual ||
        self.AxsHomeBackdropGlassTestNative_cachedShellEnabled!=self.AxsHomeBackdropGlassTestNative_glassShellEnabled ||
        ![self.AxsHomeBackdropGlassTestNative_cachedFillColorSignature isEqualToString:AxsHomeBackdropGlassTestNative_GlassColorSignature([self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor])];
    if (shellChanged) {
        self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=YES; self.AxsHomeBackdropGlassTestNative_cachedCornerRadius=radius; self.AxsHomeBackdropGlassTestNative_cachedIsDark=dark;
        self.AxsHomeBackdropGlassTestNative_cachedStyle=style; self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop=manual; self.AxsHomeBackdropGlassTestNative_cachedShellEnabled=self.AxsHomeBackdropGlassTestNative_glassShellEnabled;
        self.AxsHomeBackdropGlassTestNative_cachedFillColorSignature=AxsHomeBackdropGlassTestNative_GlassColorSignature([self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor]);
        UIColor *color=[self AxsHomeBackdropGlassTestNative_cc_currentGlassFillColor];
        self.AxsHomeBackdropGlassTestNative_foregroundView.image=self.AxsHomeBackdropGlassTestNative_glassShellEnabled ? AxsHomeBackdropGlassTestNative_GlassFillImage(radius+radius,color) : nil;
    }
    self.AxsHomeBackdropGlassTestNative_foregroundView.alpha=manual ? 0.34 : available ? 1.0 : style==1 ? 0.18 : 0.32;
    BOOL dimensions=size.width>1.0 && size.height>1.0; // csel le excludes unordered here
    // Preserve the previous disabled outer-refraction path's group reset.
    AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"groupName",nil);
    BOOL enabled=self.AxsHomeBackdropGlassTestNative_meshEnabled && dimensions;
    CGSize cached=self.AxsHomeBackdropGlassTestNative_cachedMeshSize;
    BOOL meshChanged=self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled!=enabled || cached.width!=size.width || cached.height!=size.height ||
        fabs(self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius-radius)>0.5 || self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop!=manual;
    if (!enabled) {
        if (self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled || self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) {
            CALayer *old=self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop ? self.AxsHomeBackdropGlassTestNative_manualBackdropView.layer : self.AxsHomeBackdropGlassTestNative_backdropLayer;
            AxsHomeBackdropGlassTestNative_GlassSet(old,@"meshTransform",nil);
        }
        self.AxsHomeBackdropGlassTestNative_cachedMeshTransform=nil; self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled=NO;
        self.AxsHomeBackdropGlassTestNative_cachedMeshSize=size; self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius=radius; self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop=manual;
    } else if (meshChanged) {
        self.AxsHomeBackdropGlassTestNative_cachedMeshTransform=AxsHomeBackdropGlassTestNative_GlassMesh(size,radius,self.AxsHomeBackdropGlassTestNative_cc_preferenceScope,
            self.refractionStrengthOverride,self.refractionHeightOverride,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
        self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled=YES; self.AxsHomeBackdropGlassTestNative_cachedMeshSize=size;
        self.AxsHomeBackdropGlassTestNative_cachedMeshCornerRadius=radius; self.AxsHomeBackdropGlassTestNative_cachedMeshUsesManualBackdrop=manual;
        if (!self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) {
            if (!self.AxsHomeBackdropGlassTestNative_loggedMeshUnavailable) self.AxsHomeBackdropGlassTestNative_loggedMeshUnavailable=YES;
        } else {
            BOOL applied=NO;
            if (manual) applied=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_manualBackdropView.layer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
            else if (available) applied=AxsHomeBackdropGlassTestNative_GlassSet(self.AxsHomeBackdropGlassTestNative_backdropLayer,@"meshTransform",self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
            if (!applied && !self.AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed) self.AxsHomeBackdropGlassTestNative_loggedMeshApplyFailed=YES;
        }
    }
    } @finally { [CATransaction commit]; }
}

- (NSDictionary *)AxsHomeBackdropGlassTestNative_configurationNumbers { return _AxsHomeBackdropGlassTestNative_configurationNumbers; }
- (void)setAxsHomeBackdropGlassTestNative_configurationNumbers:(NSDictionary *)value {
    if (value && ![value isKindOfClass:NSDictionary.class]) return;
    NSMutableDictionary *clean=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"blurRadius",@"refractionStrength",@"refractionEdgeDistance",@"refractionOuterEdgeDistance",@"meshCornerResolution"]) {
        id number=value[key];
        if ([number isKindOfClass:NSNumber.class] && isfinite([number doubleValue])) clean[key]=number;
    }
    _AxsHomeBackdropGlassTestNative_configurationNumbers=[clean copy];
    self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero;
    if (!self.AxsHomeBackdropGlassTestNative_apertureOriginalSemantics) self.layer.hidden=YES;
    [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:self.AxsHomeBackdropGlassTestNative_cachedStyle];
}
- (BOOL)axs_homeBackdropUpdateApertureForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread] || !host || (style != 0 && style != 1)) return NO;
    CGSize size = self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width <= 1.0 ||
        size.height <= 1.0 || !isfinite(host.layer.cornerRadius) ||
        !isfinite(self.bounds.origin.x) || !isfinite(self.bounds.origin.y)) return NO;
    self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences = NO;
    BOOL valid = YES;
    [CATransaction begin];
    @try {
        if (!self->_AxsHomeBackdropGlassTestNative_filtersConfigured)
            [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:style];
        [self AxsHomeBackdropGlassTestNative_updateForHostView:host
            preferredStyle:style sourceView:nil];
        if (valid) {
            // Original Aperture path hides only this private foreground surface.
            self.AxsHomeBackdropGlassTestNative_foregroundView.hidden = YES;
            self.AxsHomeBackdropGlassTestNative_foregroundView.alpha = 0.0;
        }
    } @catch (__unused NSException *exception) {
        valid = NO;
    } @finally {
        [CATransaction commit];
    }
    return valid;
}

- (BOOL)axs_homeBackdropNativeReady {
    if (![NSThread isMainThread] || !_AxsHomeBackdropGlassTestNative_filtersConfigured ||
        !self.AxsHomeBackdropGlassTestNative_cachedShellPrepared || !self.AxsHomeBackdropGlassTestNative_cachedMeshEnabled ||
        self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences ||
        self.AxsHomeBackdropGlassTestNative_cachedUsesManualBackdrop || !self.AxsHomeBackdropGlassTestNative_cachedMeshTransform) return NO;
    CGSize size=self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !CGSizeEqualToSize(size,self.AxsHomeBackdropGlassTestNative_cachedMeshSize)) return NO;
    if (self.AxsHomeBackdropGlassTestNative_contentView.layer.superlayer!=self.layer ||
        self.AxsHomeBackdropGlassTestNative_backdropLayer.superlayer!=self.AxsHomeBackdropGlassTestNative_contentView.layer ||
        ![self.AxsHomeBackdropGlassTestNative_backdropLayer isKindOfClass:NSClassFromString(@"CABackdropLayer")]) return NO;
    double blur=self.blurRadiusOverride ? self.blurRadiusOverride.doubleValue :
        AxsHomeBackdropGlassTestNative_GlassBlur(self.AxsHomeBackdropGlassTestNative_cachedStyle,0,self.AxsHomeBackdropGlassTestNative_configurationNumbers);
    if (!AxsHomeBackdropGlassTestNativeFilterStructure(self.AxsHomeBackdropGlassTestNative_backdropLayer,self.AxsHomeBackdropGlassTestNative_cachedStyle==0 || self.backdropColorMatrixOverride.count==20,blur)) return NO;
    @try {
        id mesh=[self.AxsHomeBackdropGlassTestNative_backdropLayer valueForKey:@"meshTransform"];
        return AxsHomeBackdropGlassTestNativeAttachedMeshMatches(mesh,self.AxsHomeBackdropGlassTestNative_cachedMeshTransform);
    } @catch (NSException *exception) { (void)exception; return NO; }
}
- (void)axs_homeBackdropUpdateForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread]) return;
    self.layer.hidden=YES;
    CGSize size=self.bounds.size;
    if (!host || !isfinite(size.width) || !isfinite(size.height) || size.width<=1 || size.height<=1 ||
        !isfinite(host.layer.cornerRadius) || !isfinite(self.bounds.origin.x) || !isfinite(self.bounds.origin.y) ||
        (style!=0 && style!=1)) { _AxsHomeBackdropGlassTestNative_filtersConfigured=NO; return; }
    self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=NO;
    @try {
        if (!_AxsHomeBackdropGlassTestNative_filtersConfigured) [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:style];
        [self AxsHomeBackdropGlassTestNative_updateForHostView:host preferredStyle:style sourceView:nil];
        self.layer.hidden=![self axs_homeBackdropNativeReady];
    } @catch (NSException *exception) { (void)exception; _AxsHomeBackdropGlassTestNative_filtersConfigured=NO; self.layer.hidden=YES; }
}

- (BOOL)axs_updateAttachedHomeGlass {
    if (!NSThread.isMainThread || !self.layer.superlayer || self.layer.hidden ||
        ![CATransaction disableActions]) return NO;
    CGRect b=self.bounds;
    if (!isfinite(b.origin.x) || !isfinite(b.origin.y) || !isfinite(b.size.width) ||
        !isfinite(b.size.height) || b.size.width<=1 || b.size.height<=1 ||
        !isfinite(self.layer.cornerRadius)) return NO;
    @try {
        self.AxsHomeBackdropGlassTestNative_usesLockScreenCoverPreferences=NO;
        if (!_AxsHomeBackdropGlassTestNative_filtersConfigured)
            [self AxsHomeBackdropGlassTestNative_cc_installBackdropFiltersForStyle:1];
        [self AxsHomeBackdropGlassTestNative_updateForHostView:self preferredStyle:1 sourceView:nil];
        return !self.layer.hidden && [self axs_homeBackdropNativeReady];
    } @catch (__unused NSException *exception) {
        _AxsHomeBackdropGlassTestNative_filtersConfigured=NO;
        return NO;
    }
}

// Used only by explicit non-Dock route owners after an update readback failed.
// Cached geometry can still match after UIKit/CA has reset the live filter/mesh.
// Reinstall once in the same transaction; never enqueue retries or relax readiness.
- (BOOL)axs_homeBackdropRebuildForHost:(UIView *)host style:(NSInteger)style {
    if (![NSThread isMainThread] || !host || (style!=0 && style!=1)) return NO;
    _AxsHomeBackdropGlassTestNative_filtersConfigured=NO;
    self.AxsHomeBackdropGlassTestNative_cachedMeshSize=CGSizeZero;
    self.AxsHomeBackdropGlassTestNative_cachedShellPrepared=NO;
    [self axs_homeBackdropUpdateForHost:host style:style];
    return [self axs_homeBackdropNativeReady];
}

// ARC releases retained engine state in reverse declaration order.
@end
