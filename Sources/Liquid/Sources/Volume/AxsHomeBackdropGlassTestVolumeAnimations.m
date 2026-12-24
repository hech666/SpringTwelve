#import "AxsHomeBackdropGlassTestVolumeAnimations.h"
#import "AxsHomeBackdropGlassTestVolumeView.h"
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>

static const void *AxsHomeBackdropGlassTestVolumeLayerStateKey=&AxsHomeBackdropGlassTestVolumeLayerStateKey;
static NSString * const AxsHomeBackdropGlassTestVolumeBoundsSourceKey=@"ly_volume_glass_bounds";
static NSString * const AxsHomeBackdropGlassTestVolumePositionSourceKey=@"ly_volume_glass_position";
static NSString * const AxsHomeBackdropGlassTestVolumeOpacitySourceKey=@"ly_volume_glass_opacity";
static NSString * const AxsHomeBackdropGlassTestVolumeOwnedPrefix=@"AxsHomeBackdropGlassTestVolume.motion.";

@interface AxsHomeBackdropGlassTestVolumeMotionPlan ()
@property(nonatomic, strong, nullable) CAAnimation *sourceTiming;
@property(nonatomic) BOOL hasSourceTiming;
@property(nonatomic,strong,nullable) CAAnimation *positionAnimation;
@property(nonatomic,strong,nullable) CAAnimation *opacityAnimation;
@end

@interface AxsHomeBackdropGlassTestVolumeLayerState : NSObject
@property(nonatomic) CGSize lastSize;
@property(nonatomic) BOOL hasLastSize;
@property(nonatomic, weak) CALayer *sourceIdentity;
@property(nonatomic, strong) NSMutableSet<NSString *> *ownedKeys;
@property(nonatomic) BOOL hasOriginalGeometry;
@property(nonatomic) CGRect originalBounds;
@property(nonatomic) CGPoint originalPosition;
@property(nonatomic) CGFloat originalCornerRadius;
@property(nonatomic, weak) UIView *ownerRoot;
@property(nonatomic, strong) CAAnimation *originalAnimation;
@property(nonatomic, strong) CAAnimation *normalizedAnimation;
@property(nonatomic) CGSize normalizationSize;
@property(nonatomic, strong) NSMutableDictionary *tokens;
@property(nonatomic, strong) NSMutableDictionary *signatures;
@property(nonatomic, strong) NSMutableDictionary<NSString *,CAAnimation *> *cachedSources;
@property(nonatomic, strong, nullable) CAAnimation *positionAnimation;
@property(nonatomic, strong, nullable) CAAnimation *opacityAnimation;
@property(nonatomic) BOOL wroteBounds, wrotePosition, wroteRadius;
@property(nonatomic) CGRect writtenBounds;
@property(nonatomic) CGPoint writtenPosition;
@property(nonatomic) CGFloat writtenRadius;
@end
@implementation AxsHomeBackdropGlassTestVolumeLayerState
- (instancetype)init { if ((self=[super init])) { _ownedKeys=[NSMutableSet set]; _tokens=[NSMutableDictionary dictionary]; _signatures=[NSMutableDictionary dictionary]; _cachedSources=[NSMutableDictionary dictionary]; } return self; }
@end

static NSHashTable<CALayer *> *AxsHomeBackdropGlassTestVolumeTouched;
static BOOL AxsHomeBackdropGlassTestVolumeValidSize(CGSize s) {
    return isfinite(s.width) && isfinite(s.height) && s.width>0.0 && s.height>0.0;
}
static CGSize AxsHomeBackdropGlassTestVolumeLiveSize(CALayer *layer) {
    CALayer *p=layer.presentationLayer;
    CGSize s=(p ?: layer).bounds.size;
    return AxsHomeBackdropGlassTestVolumeValidSize(s) ? s : CGSizeZero;
}
static AxsHomeBackdropGlassTestVolumeLayerState *AxsHomeBackdropGlassTestVolumeState(CALayer *layer, BOOL create) {
    AxsHomeBackdropGlassTestVolumeLayerState *s=objc_getAssociatedObject(layer,AxsHomeBackdropGlassTestVolumeLayerStateKey);
    if (!s && create) { s=[AxsHomeBackdropGlassTestVolumeLayerState new]; s.originalBounds=layer.bounds; s.originalPosition=layer.position; s.originalCornerRadius=layer.cornerRadius; s.hasOriginalGeometry=YES;
        if (!AxsHomeBackdropGlassTestVolumeTouched) AxsHomeBackdropGlassTestVolumeTouched=[NSHashTable weakObjectsHashTable];
        [AxsHomeBackdropGlassTestVolumeTouched addObject:layer]; objc_setAssociatedObject(layer,AxsHomeBackdropGlassTestVolumeLayerStateKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return s;
}
static NSArray<NSString *> *AxsHomeBackdropGlassTestVolumeSizeKeyPaths(void) {
    /* Exact __const arrays at 0x825c8 / 0x825e0 / 0x82640 / 0x82670. */
    return @[@"bounds",@"bounds.size",@"frame"];
}
static BOOL AxsHomeBackdropGlassTestVolumeIsSizePath(NSString *path) {
    return [AxsHomeBackdropGlassTestVolumeSizeKeyPaths() containsObject:path];
}
static BOOL AxsHomeBackdropGlassTestVolumeMatchesPaths(CAAnimation *animation, NSArray<NSString *> *paths, BOOL groups) {
    if ([animation isKindOfClass:CAPropertyAnimation.class] &&
        [paths containsObject:((CAPropertyAnimation *)animation).keyPath ?: @""]) return YES;
    if (groups && [animation isKindOfClass:CAAnimationGroup.class]) {
        /* The selector helpers test direct group members; geometry rewrite recurses later. */
        for (CAAnimation *child in ((CAAnimationGroup *)animation).animations ?: @[])
            if ([child isKindOfClass:CAPropertyAnimation.class] && [paths containsObject:((CAPropertyAnimation *)child).keyPath ?: @""]) return YES;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestVolumeSizeFromValue(id value, CGSize *out) {
    if (![value isKindOfClass:NSValue.class] || !out) return NO;
    const char *t=[value objCType];
    if (strcmp(t,@encode(CGSize))==0) *out=[value CGSizeValue];
    else if (strcmp(t,@encode(CGRect))==0) *out=[value CGRectValue].size;
    else return NO;
    return isfinite(out->width) && isfinite(out->height);
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeFindSizeAnimation(CAAnimation *animation, CGSize *from, CGSize *to) {
    if (!animation) return nil;
    if ([animation isKindOfClass:CAAnimationGroup.class]) {
        for (CAAnimation *child in ((CAAnimationGroup *)animation).animations ?: @[]) {
            CAAnimation *found=AxsHomeBackdropGlassTestVolumeFindSizeAnimation(child,from,to);
            if (found) return animation;
        }
        return nil;
    }
    if (![animation isKindOfClass:CAPropertyAnimation.class] ||
        !AxsHomeBackdropGlassTestVolumeIsSizePath(((CAPropertyAnimation *)animation).keyPath ?: @"")) return nil;
    CGSize a=CGSizeZero,b=CGSizeZero; BOOL gotA=NO,gotB=NO;
    if ([animation isKindOfClass:CABasicAnimation.class]) {
        CABasicAnimation *basic=(CABasicAnimation *)animation;
        gotA=AxsHomeBackdropGlassTestVolumeSizeFromValue(basic.fromValue,&a);
        gotB=AxsHomeBackdropGlassTestVolumeSizeFromValue(basic.toValue,&b);
    } else if ([animation isKindOfClass:CAKeyframeAnimation.class]) {
        NSArray *values=((CAKeyframeAnimation *)animation).values;
        if (values.count) { gotA=AxsHomeBackdropGlassTestVolumeSizeFromValue(values.firstObject,&a); gotB=AxsHomeBackdropGlassTestVolumeSizeFromValue(values.lastObject,&b); }
    }
    if (gotA && from) *from=a; if (gotB && to) *to=b; return animation;
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeChooseAnimation(CALayer *layer, NSArray<NSString *> *paths, BOOL groups) {
    CAAnimation *group=nil;
    for (NSString *key in layer.animationKeys.copy ?: @[]) {
        if ([key hasPrefix:AxsHomeBackdropGlassTestVolumeOwnedPrefix]) continue;
        CAAnimation *a=[layer animationForKey:key];
        if ([a isKindOfClass:CAAnimationGroup.class]) { if (!group && AxsHomeBackdropGlassTestVolumeMatchesPaths(a,paths,YES)) group=a; }
        else if (AxsHomeBackdropGlassTestVolumeMatchesPaths(a,paths,NO)) return a;
    }
    return groups ? group : nil;
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeSizeAnimationOnLayer(CALayer *layer, CGSize *from, CGSize *to) {
    CAAnimation *selected=AxsHomeBackdropGlassTestVolumeChooseAnimation(layer,AxsHomeBackdropGlassTestVolumeSizeKeyPaths(),YES);
    if (selected) AxsHomeBackdropGlassTestVolumeFindSizeAnimation(selected,from,to);
    return selected;
}
static CAAnimation *AxsHomeBackdropGlassTestVolumePositionAnimationOnLayer(CALayer *layer) {
    return AxsHomeBackdropGlassTestVolumeChooseAnimation(layer,@[@"position"],YES);
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeOpacityAnimationOnLayer(CALayer *layer) {
    return AxsHomeBackdropGlassTestVolumeChooseAnimation(layer,@[@"opacity"],NO);
}


static UIView *AxsHomeBackdropGlassTestVolumeNormalizeWrapper(UIView *material, UIView *wrapper) {
    if (wrapper) return wrapper;
    for (UIView *p=material.superview;p;p=p.superview) {
        NSString *name=NSStringFromClass(p.class);
        if ([name isEqualToString:@"SBElasticSliderMaterialWrapperView"] ||
            [name isEqualToString:@"_CCUIBaseSliderContentView"]) return p;
    }
    return nil;
}
static CALayer *AxsHomeBackdropGlassTestVolumeFindAnimatedLayer(UIView *material, UIView *wrapper) {
    CALayer *w=wrapper.layer,*m=material.layer;
    if (w && (AxsHomeBackdropGlassTestVolumeSizeAnimationOnLayer(w,NULL,NULL) || AxsHomeBackdropGlassTestVolumePositionAnimationOnLayer(w))) return w;
    if (m && (AxsHomeBackdropGlassTestVolumeSizeAnimationOnLayer(m,NULL,NULL) || AxsHomeBackdropGlassTestVolumePositionAnimationOnLayer(m))) return m;
    return w ?: m;
}

static CGSize AxsHomeBackdropGlassTestVolumeRootFromSize(UIView *material, UIView *wrapper, CALayer *source, CAAnimation *a, CGSize animFrom) {
    CGSize live=AxsHomeBackdropGlassTestVolumeLiveSize(source);
    (void)a; CGSize requested=wrapper ? wrapper.bounds.size : material.frame.size;
    AxsHomeBackdropGlassTestVolumeLayerState *state=AxsHomeBackdropGlassTestVolumeState(source,YES);
    if (state.sourceIdentity && state.sourceIdentity!=source) state.hasLastSize=NO; state.sourceIdentity=source;
    /* A repeated volume-button event can replace the native animation while
     * its presentation layer is mid-flight. Prefer the new source animation's
     * own start geometry over the previous model target; otherwise the glass
     * starts from a stale size and visibly catches up one change later. */
    if (a && AxsHomeBackdropGlassTestVolumeValidSize(animFrom)) return animFrom;
    if (a && AxsHomeBackdropGlassTestVolumeValidSize(live)) return live;
    if (state.hasLastSize && AxsHomeBackdropGlassTestVolumeValidSize(state.lastSize)) return state.lastSize;
    if (AxsHomeBackdropGlassTestVolumeValidSize(requested)) return requested;
    if (AxsHomeBackdropGlassTestVolumeValidSize(animFrom)) return animFrom;
    return live;
}
static BOOL AxsHomeBackdropGlassTestVolumeWrapperDelegate(CALayer *);
static CAAnimation *AxsHomeBackdropGlassTestVolumeNormalize(CAAnimation *, CALayer *);
AxsHomeBackdropGlassTestVolumeMotionPlan *AxsHomeBackdropGlassTestVolumeBuildMotionPlan(UIView *material, UIView *wrapper, UIView *hudRoot) {
    AxsHomeBackdropGlassTestVolumeMotionPlan *plan=[AxsHomeBackdropGlassTestVolumeMotionPlan new];

    if (!material) return plan;
    wrapper=AxsHomeBackdropGlassTestVolumeNormalizeWrapper(material,wrapper);
    AxsHomeBackdropGlassTestVolumeState(material.layer,YES).ownerRoot=hudRoot;
    if (wrapper) AxsHomeBackdropGlassTestVolumeState(wrapper.layer,YES).ownerRoot=hudRoot;
    CALayer *source=AxsHomeBackdropGlassTestVolumeFindAnimatedLayer(material,wrapper);
    plan.sourceLayer=source;
    if (!source) return plan;
    CGSize animFrom=CGSizeZero,animTo=CGSizeZero;
    CAAnimation *sourceAnimation=AxsHomeBackdropGlassTestVolumeSizeAnimationOnLayer(source,&animFrom,&animTo);
    plan.sourceTiming=sourceAnimation;
    CAAnimation *normalized=AxsHomeBackdropGlassTestVolumeNormalize(sourceAnimation,source);
    AxsHomeBackdropGlassTestVolumeFindSizeAnimation(normalized,&animFrom,&animTo);
    plan.hasSourceTiming=(sourceAnimation!=nil);
    CGSize from=AxsHomeBackdropGlassTestVolumeRootFromSize(material,wrapper,source,sourceAnimation,animFrom);
    CGSize to=material.frame.size; /* Original constructor uses source material.frame; never hudRoot.frame. */
    if (!AxsHomeBackdropGlassTestVolumeValidSize(to)) to=wrapper ? wrapper.frame.size : AxsHomeBackdropGlassTestVolumeLiveSize(source);
    plan.positionAnimation=AxsHomeBackdropGlassTestVolumePositionAnimationOnLayer(source);
    plan.opacityAnimation=AxsHomeBackdropGlassTestVolumeOpacityAnimationOnLayer(source);
    CGSize presentation=AxsHomeBackdropGlassTestVolumeLiveSize(source);
    if (fabs(from.width-to.width)<=.25 && fabs(from.height-to.height)<=.25 &&
        (fabs(presentation.width-to.width)>.25 || fabs(presentation.height-to.height)>.25)) from=presentation;
    plan.fromSize=from; plan.toSize=to;
    UIView *radiusBoundary=wrapper ?: hudRoot;
    CGFloat radius=material.layer.cornerRadius;
    for (UIView *p=material.superview;p && p!=radiusBoundary;p=p.superview) if (p.layer.cornerRadius>0) { radius=p.layer.cornerRadius; break; }
    CGFloat capFrom=MIN(material.bounds.size.width,material.bounds.size.height)*.5;
    CGFloat capTo=MIN(to.width,to.height)*.5;
    if (radius<=0 && radiusBoundary) radius=radiusBoundary.layer.cornerRadius;
    /* 21ef8 clamps positive ancestor radius to half-short-edge; zero uses capsule.
       Wrapper path must always yield positive half-short-edge radius. */
    plan.fromRadius=capFrom>0 ? (radius>0 ? MIN(radius,capFrom) : capFrom) : 0;
    if (wrapper && capTo>0) plan.toRadius=capTo;
    else plan.toRadius=capTo>0 ? MIN(plan.fromRadius,capTo) : 0;
    plan.hasSizeTransition=AxsHomeBackdropGlassTestVolumeValidSize(from) && AxsHomeBackdropGlassTestVolumeValidSize(to) &&
        (fabs(from.width-to.width)>.25 || fabs(from.height-to.height)>.25);
    if (plan.hasSizeTransition && sourceAnimation) plan.sizeAnimation=normalized;
    AxsHomeBackdropGlassTestVolumeLayerState *state=AxsHomeBackdropGlassTestVolumeState(source,YES);
    state.sourceIdentity=source;
    if (AxsHomeBackdropGlassTestVolumeValidSize(to)) { state.lastSize=to; state.hasLastSize=YES; }
    return plan;
}

static NSString *AxsHomeBackdropGlassTestVolumeOwnedKey(NSString *suffix) { return [AxsHomeBackdropGlassTestVolumeOwnedPrefix stringByAppendingString:suffix]; }
static void AxsHomeBackdropGlassTestVolumeAdd(CALayer *layer, CAAnimation *animation, NSString *key) {
    if (!layer || !animation) return;
    AxsHomeBackdropGlassTestVolumeLayerState *state=AxsHomeBackdropGlassTestVolumeState(layer,YES);
    NSString *signature=[animation valueForKey:@"AxsHomeBackdropGlassTestVolume.signature"];
    CAAnimation *installed=[layer animationForKey:key];
    if (signature && [state.signatures[key] isEqual:signature] && installed &&
        [[installed valueForKey:@"AxsHomeBackdropGlassTestVolume.token"] isEqual:state.tokens[key]]) return;
    CAAnimation *copy=[animation copy];
    NSString *token=NSUUID.UUID.UUIDString;
    [copy setValue:token forKey:@"AxsHomeBackdropGlassTestVolume.token"];
    state.tokens[key]=token; if (signature) state.signatures[key]=signature;
    [state.ownedKeys addObject:key]; [layer addAnimation:copy forKey:key];
}


@implementation AxsHomeBackdropGlassTestVolumeMotionPlan
@end

@protocol AxsHomeBackdropGlassTestVolumeMotionTargets <NSObject>
@property(nonatomic,readonly) NSArray<CALayer *> *axs_homeBackdropVolumeAnimationLayers;
@end

/* 236f8: wrapper additive values are deltas against the model bounds, not
 * absolute sizes. Preserve the group and all its relative media timing. */
static CAAnimation *AxsHomeBackdropGlassTestVolumeRewriteWrapper(CAAnimation *input, CGSize baseSize) {
    CAAnimation *c=[input copy]; c.delegate=nil;
    if ([c isKindOfClass:CAAnimationGroup.class]) {
        NSMutableArray *out=[NSMutableArray array];
        for (CAAnimation *child in ((CAAnimationGroup *)c).animations)
            [out addObject:AxsHomeBackdropGlassTestVolumeRewriteWrapper(child,baseSize)];
        ((CAAnimationGroup *)c).animations=out; return c;
    }
    if (![c isKindOfClass:CAPropertyAnimation.class]) return c;
    CAPropertyAnimation *property=(CAPropertyAnimation *)c;
    if (!property.additive || ![@[@"bounds",@"bounds.size"] containsObject:property.keyPath ?: @""]) return c;
    id (^absolute)(id)=^id(id value) {
        if (![value isKindOfClass:NSValue.class]) return value;
        if (strcmp([value objCType],@encode(CGSize))==0) { CGSize v=[value CGSizeValue]; return [NSValue valueWithCGSize:CGSizeMake(v.width+baseSize.width,v.height+baseSize.height)]; }
        if (strcmp([value objCType],@encode(CGRect))==0) { CGRect v=[value CGRectValue]; v.origin=CGPointZero; v.size.width+=baseSize.width; v.size.height+=baseSize.height; return [NSValue valueWithCGRect:v]; } return value;
    };
    if ([c isKindOfClass:CABasicAnimation.class]) { CABasicAnimation *b=(CABasicAnimation *)c; if (b.fromValue) b.fromValue=absolute(b.fromValue); if (b.toValue) b.toValue=absolute(b.toValue); b.byValue=nil; }
    if ([c isKindOfClass:CAKeyframeAnimation.class]) { NSMutableArray *v=[NSMutableArray array]; for (id x in ((CAKeyframeAnimation *)c).values) [v addObject:absolute(x)]; ((CAKeyframeAnimation *)c).values=v; }
    property.additive=NO; property.cumulative=NO; return c;
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeNormalize(CAAnimation *a, CALayer *layer) {
    if (!a) return nil;
    if (!AxsHomeBackdropGlassTestVolumeWrapperDelegate(layer)) return a;
    AxsHomeBackdropGlassTestVolumeLayerState *s=AxsHomeBackdropGlassTestVolumeState(layer,YES);
    if (s.originalAnimation==a && CGSizeEqualToSize(s.normalizationSize,layer.bounds.size)) return s.normalizedAnimation;
    CAAnimation *result=AxsHomeBackdropGlassTestVolumeRewriteWrapper(a,layer.bounds.size);
    s.originalAnimation=a; s.normalizationSize=layer.bounds.size; s.normalizedAnimation=result; return result;
}

/* 258e4: internal bounds discard origin; internal position is half size. */
static id AxsHomeBackdropGlassTestVolumeValue(CGSize s, NSString *path) {
    if ([path isEqualToString:@"cornerRadius"]) return @(MIN(s.width,s.height)*.5);
    if ([path isEqualToString:@"position"]) return [NSValue valueWithCGPoint:CGPointMake(s.width*.5,s.height*.5)];
    if ([path isEqualToString:@"bounds.size"]) return [NSValue valueWithCGSize:s];
    return [NSValue valueWithCGRect:(CGRect){CGPointZero,s}];
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeConvert(CAAnimation *a, NSString *path, CGSize from, CGSize to) {
    if (!a) return nil;
    if ([a isKindOfClass:CAAnimationGroup.class]) {
        CAAnimationGroup *g=[(CAAnimationGroup *)a copy]; NSMutableArray *out=[NSMutableArray array];
        for (CAAnimation *child in g.animations) { CAAnimation *v=AxsHomeBackdropGlassTestVolumeConvert(child,path,from,to); if (v) [out addObject:v]; }
        if (!out.count) return nil; g.animations=out; g.delegate=nil; return g;
    }
    if (![a isKindOfClass:CAPropertyAnimation.class] || !AxsHomeBackdropGlassTestVolumeIsSizePath(((CAPropertyAnimation *)a).keyPath)) return nil;
    CAPropertyAnimation *c=[(CAPropertyAnimation *)a copy]; c.keyPath=path; c.additive=NO; c.delegate=nil;
    if ([c isKindOfClass:CABasicAnimation.class]) {
        CABasicAnimation *b=(CABasicAnimation *)c; CGSize f=from,t=to;
        AxsHomeBackdropGlassTestVolumeSizeFromValue(b.fromValue,&f); AxsHomeBackdropGlassTestVolumeSizeFromValue(b.toValue,&t);
        b.fromValue=AxsHomeBackdropGlassTestVolumeValue(f,path); b.toValue=AxsHomeBackdropGlassTestVolumeValue(t,path); b.byValue=nil;
    } else if ([c isKindOfClass:CAKeyframeAnimation.class]) {
        CAKeyframeAnimation *k=(CAKeyframeAnimation *)c; NSMutableArray *values=[NSMutableArray array];
        for (id value in k.values) { CGSize size=to; if (!AxsHomeBackdropGlassTestVolumeSizeFromValue(value,&size)) return nil; [values addObject:AxsHomeBackdropGlassTestVolumeValue(size,path)]; }
        if (!values.count) [values addObjectsFromArray:@[AxsHomeBackdropGlassTestVolumeValue(from,path),AxsHomeBackdropGlassTestVolumeValue(to,path)]];
        k.path=NULL; k.values=values;
    } else return nil;
    return c;
}
static CAAnimation *AxsHomeBackdropGlassTestVolumeRadiusAnimation(CAAnimation *source, double from, double to) {
    if (!source) return nil; /* 2470c/2483c, not a fabricated duration. */
    if ([source isKindOfClass:CAAnimationGroup.class]) {
        CAAnimationGroup *g=[(CAAnimationGroup *)source copy]; NSMutableArray *children=[NSMutableArray array];
        for (CAAnimation *child in g.animations) { CAAnimation *r=AxsHomeBackdropGlassTestVolumeRadiusAnimation(child,from,to); if (r) [children addObject:r]; }
        if (!children.count) return nil; g.animations=children; g.delegate=nil; return g;
    }
    if ([source isKindOfClass:CAKeyframeAnimation.class]) {
        CAKeyframeAnimation *k=[(CAKeyframeAnimation *)source copy]; NSMutableArray *values=[NSMutableArray array];
        for (id value in k.values) { CGSize size=CGSizeZero; [values addObject:AxsHomeBackdropGlassTestVolumeSizeFromValue(value,&size) ? @(MAX(0,MIN(size.width,size.height))*.5) : @(from)]; }
        if (!values.count) [values addObjectsFromArray:@[@(from),@(to)]]; else if (values.count==1) [values addObject:@(to)];
        k.keyPath=@"cornerRadius"; k.values=values; k.path=NULL; k.delegate=nil; return k;
    }
    CABasicAnimation *b=[source isKindOfClass:CABasicAnimation.class] ? [(CABasicAnimation *)source copy] : [CABasicAnimation animationWithKeyPath:@"cornerRadius"];
    b.keyPath=@"cornerRadius"; b.fromValue=@(from); b.toValue=@(to); b.byValue=nil; b.delegate=nil;
    if (![source isKindOfClass:CABasicAnimation.class]) { b.duration=source.duration; b.beginTime=source.beginTime; b.speed=source.speed; b.timeOffset=source.timeOffset; b.repeatCount=source.repeatCount; b.repeatDuration=source.repeatDuration; b.autoreverses=source.autoreverses; b.fillMode=source.fillMode; b.removedOnCompletion=source.removedOnCompletion; b.timingFunction=source.timingFunction; }
    return b;
}
static void AxsHomeBackdropGlassTestVolumeRemove(CALayer *layer, NSString *suffix) {
    NSString *key=AxsHomeBackdropGlassTestVolumeOwnedKey(suffix);
    AxsHomeBackdropGlassTestVolumeLayerState *s=AxsHomeBackdropGlassTestVolumeState(layer,NO);
    CAAnimation *a=[layer animationForKey:key];
    if (a && [[a valueForKey:@"AxsHomeBackdropGlassTestVolume.token"] isEqual:s.tokens[key]]) [layer removeAnimationForKey:key];
    [s.ownedKeys removeObject:key]; [s.tokens removeObjectForKey:key]; [s.signatures removeObjectForKey:key];
}
static BOOL AxsHomeBackdropGlassTestVolumeWrapperDelegate(CALayer *layer) {
    id delegate=layer.delegate; if (![delegate isKindOfClass:UIView.class]) return NO;
    Class elastic=NSClassFromString(@"SBElasticSliderMaterialWrapperView"), content=NSClassFromString(@"_CCUIBaseSliderContentView");
    if (elastic && [delegate isKindOfClass:elastic]) return YES;
    for (UIView *v=((UIView *)delegate).superview;v;v=v.superview) {
        if (elastic && [v isKindOfClass:elastic]) return YES;
        if (content && [v isKindOfClass:content]) return NO;
    }
    return NO;
}
static void AxsHomeBackdropGlassTestVolumeSync(CALayer *source, CALayer *target, CAAnimation *animation, NSString *suffix) {
    NSString *key=AxsHomeBackdropGlassTestVolumeOwnedKey(suffix);
    AxsHomeBackdropGlassTestVolumeLayerState *state=AxsHomeBackdropGlassTestVolumeState(target,YES);
    CAAnimation *installed=[target animationForKey:key];
    if (!animation) { AxsHomeBackdropGlassTestVolumeRemove(target,suffix); [state.cachedSources removeObjectForKey:suffix]; return; }
    if (state.cachedSources[suffix]==animation && installed && [[installed valueForKey:@"AxsHomeBackdropGlassTestVolume.token"] isEqual:state.tokens[key]]) return;
    CAAnimation *copy=[animation copy];
    if (AxsHomeBackdropGlassTestVolumeWrapperDelegate(source)) copy.delegate=nil;
    CFTimeInterval now=CACurrentMediaTime();
    CFTimeInterval sourceNow=source ? [source convertTime:now fromLayer:nil] : now;
    CFTimeInterval targetNow=target ? [target convertTime:now fromLayer:nil] : now;
    CFTimeInterval begin=copy.beginTime;
    if (begin>0.0 && isfinite(begin) && isfinite(sourceNow)) {
        CFTimeInterval elapsed=(sourceNow-begin)*copy.speed+copy.timeOffset;
        if (elapsed>=0.0 && isfinite(elapsed)) {
            copy.beginTime=targetNow;
            copy.timeOffset=elapsed;
        } else {
            copy.beginTime=targetNow+(begin-sourceNow);
        }
    } else {
        /* UIKit often exposes an already-running implicit animation with a
         * zero beginTime. Start the copy on the target's current local clock,
         * never at a fresh absolute epoch. */
        copy.beginTime=targetNow;
    }
    [copy setValue:[NSString stringWithFormat:@"%p",animation] forKey:@"AxsHomeBackdropGlassTestVolume.signature"];
    AxsHomeBackdropGlassTestVolumeAdd(target,copy,key); state.cachedSources[suffix]=animation;
}

void AxsHomeBackdropGlassTestVolumeApplyMotionPlan(AxsHomeBackdropGlassTestVolumeMotionPlan *plan, UIView *material, UIView *wrapper, UIView *hudRoot, AxsHomeBackdropGlassTestVolumeView *glass) {
    if (!NSThread.isMainThread || !plan || !material || !glass) return;
    CALayer *root=((UIView *)glass).layer, *source=plan.sourceLayer;
    AxsHomeBackdropGlassTestVolumeLayerState *rootState=AxsHomeBackdropGlassTestVolumeState(root,YES); rootState.ownerRoot=hudRoot;
    if (plan.hasSizeTransition && plan.sizeAnimation) {
        NSArray<NSString *> *paths=@[@"cornerRadius"];
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        @try { root.cornerRadius=plan.toRadius; rootState.writtenRadius=root.cornerRadius; rootState.wroteRadius=YES;
            for (NSString *path in paths) { CAAnimation *a=[path isEqualToString:@"cornerRadius"] ? AxsHomeBackdropGlassTestVolumeRadiusAnimation(plan.sizeAnimation,plan.fromRadius,plan.toRadius) : AxsHomeBackdropGlassTestVolumeConvert(plan.sizeAnimation,path,plan.fromSize,plan.toSize);
                if (!a) { AxsHomeBackdropGlassTestVolumeRemove(root,path); continue; }
                if (a.beginTime!=0 && source) a.beginTime=[root convertTime:a.beginTime fromLayer:source];
                [a setValue:[NSString stringWithFormat:@"%p:%@:%g:%g:%g:%g",plan.sizeAnimation,path,plan.fromSize.width,plan.fromSize.height,plan.toSize.width,plan.toSize.height] forKey:@"AxsHomeBackdropGlassTestVolume.signature"];
                AxsHomeBackdropGlassTestVolumeAdd(root,a,AxsHomeBackdropGlassTestVolumeOwnedKey(path));
            }
        } @finally { [CATransaction commit]; }
    } else { AxsHomeBackdropGlassTestVolumeRemove(root,@"bounds"); AxsHomeBackdropGlassTestVolumeRemove(root,@"cornerRadius"); }
    [CATransaction begin]; [CATransaction setDisableActions:YES]; root.cornerRadius=plan.toRadius; rootState.writtenRadius=root.cornerRadius; rootState.wroteRadius=YES; [CATransaction commit];
    AxsHomeBackdropGlassTestVolumeSync(source,root,AxsHomeBackdropGlassTestVolumeSizeAnimationOnLayer(source,NULL,NULL),@"rootBounds");
    AxsHomeBackdropGlassTestVolumeSync(material.layer,root,plan.positionAnimation,@"rootPosition");
    AxsHomeBackdropGlassTestVolumeSync(material.layer,root,plan.opacityAnimation,@"rootOpacity");
    /* Only renderer-declared targets participate. No layout-wide sublayer scaling. */
    NSArray<CALayer *> *targets=[(id<AxsHomeBackdropGlassTestVolumeMotionTargets>)glass axs_homeBackdropVolumeAnimationLayers] ?: @[];
    NSHashTable<CALayer *> *seen=[NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
    for (CALayer *layer in targets) {
        if (!layer || layer==root || [seen containsObject:layer]) continue; [seen addObject:layer];
        AxsHomeBackdropGlassTestVolumeLayerState *s=AxsHomeBackdropGlassTestVolumeState(layer,YES); s.ownerRoot=hudRoot;
        if (!plan.hasSizeTransition || !plan.sizeAnimation) { AxsHomeBackdropGlassTestVolumeRemove(layer,@"bounds"); AxsHomeBackdropGlassTestVolumeRemove(layer,@"position"); AxsHomeBackdropGlassTestVolumeRemove(layer,@"cornerRadius"); continue; }
        for (NSString *path in @[@"bounds",@"position",@"cornerRadius"]) {
            CAAnimation *a=[path isEqualToString:@"cornerRadius"] ? AxsHomeBackdropGlassTestVolumeRadiusAnimation(plan.sizeAnimation,plan.fromRadius,plan.toRadius) : AxsHomeBackdropGlassTestVolumeConvert(plan.sizeAnimation,path,plan.fromSize,plan.toSize);
            if (!a) { AxsHomeBackdropGlassTestVolumeRemove(layer,path); continue; }
            if (a.beginTime!=0 && source) a.beginTime=[layer convertTime:a.beginTime fromLayer:source];
            CGFloat sx=plan.toSize.width>0?layer.bounds.size.width/plan.toSize.width:1, sy=plan.toSize.height>0?layer.bounds.size.height/plan.toSize.height:1;
            [a setValue:[NSString stringWithFormat:@"%p:%@:%g:%g:%g:%g",plan.sizeAnimation,path,sx,sy,plan.fromSize.width,plan.toSize.height] forKey:@"AxsHomeBackdropGlassTestVolume.signature"];
            AxsHomeBackdropGlassTestVolumeAdd(layer,a,AxsHomeBackdropGlassTestVolumeOwnedKey(path));
        }
    }
    /* 23fd4: inverse only an additive basic cornerRadius source, all three values. */
    NSMutableArray<CALayer *> *native=[NSMutableArray array]; if (material.layer) [native addObject:material.layer]; if (wrapper.layer && wrapper.layer!=material.layer) [native addObject:wrapper.layer];
    for (CALayer *layer in native) {
        AxsHomeBackdropGlassTestVolumeLayerState *s=AxsHomeBackdropGlassTestVolumeState(layer,YES); s.ownerRoot=hudRoot; CABasicAnimation *original=nil;
        for (NSString *key in layer.animationKeys.copy) { if ([key hasPrefix:AxsHomeBackdropGlassTestVolumeOwnedPrefix] || [key isEqualToString:@"ly_volume_capsule_corner_radius"] || [key isEqualToString:@"ly_volume_native_corner_compensation"]) continue; CAAnimation *a=[layer animationForKey:key];
            if ([a isKindOfClass:CABasicAnimation.class] && ((CABasicAnimation *)a).additive && [((CABasicAnimation *)a).keyPath isEqualToString:@"cornerRadius"]) { original=(CABasicAnimation *)a; break; } }
        if (!original || !AxsHomeBackdropGlassTestVolumeWrapperDelegate(layer)) { AxsHomeBackdropGlassTestVolumeRemove(layer,@"nativeCornerCompensation"); continue; }
        CABasicAnimation *copy=[original copy]; copy.delegate=nil;
        if ([original.fromValue isKindOfClass:NSNumber.class]) copy.fromValue=@(-[original.fromValue doubleValue]);
        if ([original.toValue isKindOfClass:NSNumber.class]) copy.toValue=@(-[original.toValue doubleValue]);
        if ([original.byValue isKindOfClass:NSNumber.class]) copy.byValue=@(-[original.byValue doubleValue]);
        [copy setValue:[NSString stringWithFormat:@"%p",original] forKey:@"AxsHomeBackdropGlassTestVolume.signature"];
        AxsHomeBackdropGlassTestVolumeAdd(layer,copy,AxsHomeBackdropGlassTestVolumeOwnedKey(@"nativeCornerCompensation"));
    }
}

void AxsHomeBackdropGlassTestVolumeRestoreMotionTree(UIView *root) {
    if (!root || !NSThread.isMainThread) return;
    NSMutableArray<CALayer *> *layers=[NSMutableArray arrayWithObject:root.layer];
    for (CALayer *l in AxsHomeBackdropGlassTestVolumeTouched.allObjects) if (AxsHomeBackdropGlassTestVolumeState(l,NO).ownerRoot==root) [layers addObject:l];
    NSHashTable *seen=[NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try { for (NSUInteger i=0;i<layers.count;i++) {
        CALayer *l=layers[i]; if ([seen containsObject:l]) continue; [seen addObject:l];
        [layers addObjectsFromArray:l.sublayers.copy ?: @[]]; if (l.mask) [layers addObject:l.mask];
        AxsHomeBackdropGlassTestVolumeLayerState *s=AxsHomeBackdropGlassTestVolumeState(l,NO); if (!s) continue;
        for (NSString *key in s.ownedKeys.copy) { CAAnimation *a=[l animationForKey:key]; if (a && [[a valueForKey:@"AxsHomeBackdropGlassTestVolume.token"] isEqual:s.tokens[key]]) [l removeAnimationForKey:key]; }
        if (s.wroteBounds && CGRectEqualToRect(l.bounds,s.writtenBounds)) l.bounds=s.originalBounds;
        if (s.wrotePosition && CGPointEqualToPoint(l.position,s.writtenPosition)) l.position=s.originalPosition;
        if (s.wroteRadius && l.cornerRadius==s.writtenRadius) l.cornerRadius=s.originalCornerRadius;
        objc_setAssociatedObject(l,AxsHomeBackdropGlassTestVolumeLayerStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestVolumeTouched removeObject:l];
    }} @finally { [CATransaction commit]; }
}
