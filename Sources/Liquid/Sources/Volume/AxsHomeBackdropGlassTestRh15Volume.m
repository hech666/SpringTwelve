#import "AxsHomeBackdropGlassTestRh15Volume.h"
#import "AxsHomeBackdropGlassTestVolumeView.h"
#import "AxsHomeBackdropGlassTestVolumeAnimations.h"
#import "../../Headers/AxsHomeBackdropGlassTestPreferences.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

/* Material-first port of Liquidify 1db08/1e198/1e328/1e474/1f224. */
static char AxsHomeBackdropGlassTestRh15VolumeStateKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15VolumeMaterials;
static BOOL AxsHomeBackdropGlassTestRh15VolumeInstalled;
static BOOL AxsHomeBackdropGlassTestRh15VolumeBusy;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestRh15VolumePendingObjects;
static BOOL AxsHomeBackdropGlassTestRh15VolumeReconcileScheduled;
static BOOL AxsHomeBackdropGlassTestRh15VolumeDrainingReconciles;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeEvents;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeMatches;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeFailures;
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeRestores;
static NSMutableDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestRh15VolumeFailureReasons;
static NSString *AxsHomeBackdropGlassTestRh15VolumeLastFailure;
static NSDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestRh15VolumeNumbers;

@class AxsHomeBackdropGlassTestRh15VolumeSnapshot;
@interface AxsHomeBackdropGlassTestRh15VolumeState : NSObject
@property(nonatomic,weak) UIView *material;
@property(nonatomic,weak) UIView *wrapper;
@property(nonatomic,weak) UIView *hudRoot;
@property(nonatomic,weak) UIView *hostParent;
@property(nonatomic,strong) AxsHomeBackdropGlassTestVolumeView *glass;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestRh15VolumeSnapshot *> *snapshots;
@property(nonatomic) BOOL active;
@property(nonatomic) BOOL restoring;
- (BOOL)axs_homeBackdropRh15VolumeRestore;
@end
@interface AxsHomeBackdropGlassTestRh15VolumeSnapshot : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic) BOOL hidden;
@property(nonatomic) BOOL masksToBounds;
@property(nonatomic) CACornerMask maskedCorners;
@property(nonatomic) CGFloat cornerRadius;
@property(nonatomic,copy) NSString *cornerCurve;
@property(nonatomic) BOOL ownsHidden;
@end
@implementation AxsHomeBackdropGlassTestRh15VolumeSnapshot @end

static void AxsHomeBackdropGlassTestRh15VolumeFail(NSString *reason) {
    ++AxsHomeBackdropGlassTestRh15VolumeFailures;
    AxsHomeBackdropGlassTestRh15VolumeLastFailure=reason;
    if (!AxsHomeBackdropGlassTestRh15VolumeFailureReasons)
        AxsHomeBackdropGlassTestRh15VolumeFailureReasons=[NSMutableDictionary dictionary];
    NSUInteger n=[AxsHomeBackdropGlassTestRh15VolumeFailureReasons[reason] unsignedIntegerValue];
    AxsHomeBackdropGlassTestRh15VolumeFailureReasons[reason]=@(n+1);
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeIsKind(UIView *view,NSString *name) {
    Class cls=NSClassFromString(name);
    return view && cls && [view isKindOfClass:cls];
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeIsMaterial(UIView *view) {
    Class cls=NSClassFromString(@"MTMaterialView");
    return view && cls && object_getClass(view)==cls;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeIsOwnedView(UIView *view) {
    return [view isKindOfClass:AxsHomeBackdropGlassTestVolumeView.class];
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeIsWrapper(UIView *view) {
    return AxsHomeBackdropGlassTestRh15VolumeIsKind(view,@"SBElasticSliderMaterialWrapperView") ||
        AxsHomeBackdropGlassTestRh15VolumeIsKind(view,@"_CCUIBaseSliderContentView");
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeContains(UIView *ancestor,UIView *view) {
    return ancestor && view && (ancestor==view || [view isDescendantOfView:ancestor]);
}
static UIView *AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(UIView *material) {
    for (UIView *p=material.superview;p;p=p.superview)
        if (AxsHomeBackdropGlassTestRh15VolumeIsWrapper(p)) return p;
    return nil;
}
/* 21300 recursively qualifies only the relevant wrapper subtree. */
static BOOL AxsHomeBackdropGlassTestRh15VolumeRootQualifier(UIView *view) {
    if (!view || AxsHomeBackdropGlassTestRh15VolumeIsOwnedView(view)) return NO;
    if (AxsHomeBackdropGlassTestRh15VolumeIsKind(view,@"SBElasticSliderView") ||
        AxsHomeBackdropGlassTestRh15VolumeIsKind(view,@"SBElasticVolumeSliderView") ||
        [view.accessibilityIdentifier isEqualToString:@"sb-volume-hud"]) return YES;
    for (UIView *child in view.subviews.copy)
        if (AxsHomeBackdropGlassTestRh15VolumeRootQualifier(child)) return YES;
    return NO;
}
/* 1e788..1eaac: ignore our glass when building logical sibling indexes.
 * A direct wrapper material must immediately precede its qualified HUD branch.
 * Other routes are CCUI or a same-sized rounded clipping parent. */
static BOOL AxsHomeBackdropGlassTestRh15VolumeEligibleMaterial(UIView *material) {
    UIView *parent=material.superview;
    if (AxsHomeBackdropGlassTestRh15VolumeIsKind(parent,@"SBElasticSliderMaterialWrapperView")) {
        NSUInteger logical=0,materialIndex=NSNotFound,rootIndex=NSNotFound;
        for (UIView *child in parent.subviews.copy) {
            if ([child isKindOfClass:AxsHomeBackdropGlassTestNativeView.class]) continue;
            if (child==material) materialIndex=logical;
            if (rootIndex==NSNotFound && AxsHomeBackdropGlassTestRh15VolumeRootQualifier(child)) rootIndex=logical;
            ++logical;
        }
        return materialIndex!=NSNotFound && rootIndex!=NSNotFound && materialIndex+1==rootIndex;
    }
    if (AxsHomeBackdropGlassTestRh15VolumeIsKind(parent,@"_CCUIBaseSliderContentView")) return YES;
    if (!parent || !parent.layer.masksToBounds || !(parent.layer.cornerRadius>0.0)) return NO;
    CGSize a=parent.bounds.size,b=material.bounds.size;
    return fabs(a.width-b.width)<=1.0 && fabs(a.height-b.height)<=1.0;
}
/* Port of 1ec20: walk upward from the material's parent. A material-wrapper
 * root qualifies only through 21300; slider roots return directly. */
static UIView *AxsHomeBackdropGlassTestRh15VolumeHUDRootForMaterial(UIView *material) {
    for (UIView *p=material.superview;p;p=p.superview) {
        if (AxsHomeBackdropGlassTestRh15VolumeIsKind(p,@"SBElasticSliderMaterialWrapperView") &&
            AxsHomeBackdropGlassTestRh15VolumeRootQualifier(p)) return p;
        if (AxsHomeBackdropGlassTestRh15VolumeIsKind(p,@"SBElasticSliderView") ||
            AxsHomeBackdropGlassTestRh15VolumeIsKind(p,@"SBElasticVolumeSliderView")) return p;
    }
    return nil;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeCropExcluded(UIView *material,UIView *root) {
    /* Recovered 1ed00: stop before the qualified root; reject only if a
     * masksToBounds ancestor is more than 1pt smaller in either dimension. */
    if (!material || !root) return NO;
    CGSize size=material.bounds.size;
    for (UIView *p=material.superview;p && p!=root;p=p.superview) {
        if (!p.layer.masksToBounds) continue;
        CGSize clip=p.bounds.size;
        if (!isfinite(clip.width)||!isfinite(clip.height)) continue;
        if (clip.width+1.0<size.width || clip.height+1.0<size.height) return YES;
    }
    return NO;
}
static AxsHomeBackdropGlassTestRh15VolumeState *AxsHomeBackdropGlassTestRh15VolumeStateForMaterial(UIView *material) {
    return material ? objc_getAssociatedObject(material,&AxsHomeBackdropGlassTestRh15VolumeStateKey) : nil;
}
static AxsHomeBackdropGlassTestRh15VolumeSnapshot *AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(
        AxsHomeBackdropGlassTestRh15VolumeState *state,UIView *view,BOOL capture) {
    for (AxsHomeBackdropGlassTestRh15VolumeSnapshot *s in state.snapshots)
        if (s.view==view) return s;
    if (!capture || !view) return nil;
    AxsHomeBackdropGlassTestRh15VolumeSnapshot *s=[AxsHomeBackdropGlassTestRh15VolumeSnapshot new];
    s.view=view; s.hidden=view.hidden;
    CALayer *layer=view.layer;
    s.cornerRadius=layer.cornerRadius; s.masksToBounds=layer.masksToBounds;
    s.maskedCorners=layer.maskedCorners;
    s.cornerCurve=layer.cornerCurve ?: kCACornerCurveCircular;
    [state.snapshots addObject:s];
    return s;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeRestoreSnapshot(AxsHomeBackdropGlassTestRh15VolumeSnapshot *s) {
    UIView *view=s.view;
    if (!view) return YES;
    BOOL ok=YES;
    /* Restores are our writes, not a request from the system to re-show stock.
     * In particular a stale snapshot may still belong to an active owner. */
    ++AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites;
    @try {
        view.hidden=s.hidden;
        view.layer.cornerRadius=s.cornerRadius;
        view.layer.masksToBounds=s.masksToBounds;
        view.layer.maskedCorners=s.maskedCorners;
        view.layer.cornerCurve=s.cornerCurve ?: kCACornerCurveCircular;
        s.ownsHidden=NO;
    } @catch (__unused NSException *e) { ok=NO; }
    @finally { --AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites; }
    return ok;
}
@implementation AxsHomeBackdropGlassTestRh15VolumeState
- (void)dealloc {
    /* The owner association is weak in the registry, but the superview also
     * retains glass. Releasing a material must not strand that sibling view.
     * Never capture the deallocating state in the off-main cleanup block. */
    NSArray<AxsHomeBackdropGlassTestRh15VolumeSnapshot *> *snapshots=_snapshots.copy;
    UIView *glass=_glass;
    UIView *motionRoot=_hudRoot ?: _wrapper;
    void (^cleanup)(void)=^{
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        @try {
            for (AxsHomeBackdropGlassTestRh15VolumeSnapshot *s in snapshots.reverseObjectEnumerator)
                AxsHomeBackdropGlassTestRh15VolumeRestoreSnapshot(s);
            [glass removeFromSuperview];
            if (motionRoot) AxsHomeBackdropGlassTestVolumeRestoreMotionTree(motionRoot);
        } @catch (__unused NSException *e) { }
        @finally { [CATransaction commit]; }
    };
    if (NSThread.isMainThread) cleanup();
    else dispatch_async(dispatch_get_main_queue(),cleanup);
}
- (BOOL)axs_homeBackdropRh15VolumeRestore {
    self.active=NO;
    if (self.restoring) return NO;
    self.restoring=YES;
    BOOL complete=YES;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        for (AxsHomeBackdropGlassTestRh15VolumeSnapshot *s in self.snapshots.reverseObjectEnumerator)
            if (!AxsHomeBackdropGlassTestRh15VolumeRestoreSnapshot(s)) complete=NO;
        [self.glass removeFromSuperview];
        UIView *motionRoot=self.hudRoot ?: self.wrapper ?: self.material;
        if (motionRoot) AxsHomeBackdropGlassTestVolumeRestoreMotionTree(motionRoot);
    } @catch (__unused NSException *e) { complete=NO; }
    @finally { [CATransaction commit]; self.restoring=NO; }
    if (complete) {
        [self.snapshots removeAllObjects];
        ++AxsHomeBackdropGlassTestRh15VolumeRestores;
    }
    return complete;
}
@end
static AxsHomeBackdropGlassTestRh15VolumeSnapshot *AxsHomeBackdropGlassTestRh15VolumeHiddenSnapshot(UIView *view) {
    for (UIView *material in AxsHomeBackdropGlassTestRh15VolumeMaterials.allObjects) {
        AxsHomeBackdropGlassTestRh15VolumeState *state=AxsHomeBackdropGlassTestRh15VolumeStateForMaterial(material);
        if (!state || !state.active) continue;
        for (AxsHomeBackdropGlassTestRh15VolumeSnapshot *s in state.snapshots)
            if (s.view==view && s.ownsHidden) return s;
    }
    return nil;
}
static void AxsHomeBackdropGlassTestRh15VolumeSetHiddenOwned(
        AxsHomeBackdropGlassTestRh15VolumeSnapshot *snapshot,BOOL hidden) {
    UIView *view=snapshot.view;
    if (!view) return;
    ++AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites;
    @try {
        if (hidden) {
            if (view.hidden) return;
            snapshot.ownsHidden=YES;
            view.hidden=YES;
        } else {
            BOOL owned=snapshot.ownsHidden;
            snapshot.ownsHidden=NO;
            if (owned && view.hidden) view.hidden=snapshot.hidden;
        }
    } @finally { --AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites; }
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeEnabled(void) {
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    return AxsHomeBackdropGlassTestRh15VolumeInstalled && settings.enabled && settings.volumeHUDEnabled;
}
static void AxsHomeBackdropGlassTestRh15VolumeApplySettings(AxsHomeBackdropGlassTestSettings settings) {
    double t=isfinite(settings.refractionThickness)?fmin(1.0,fmax(0.0,settings.refractionThickness)):.5;
    double d=isfinite(settings.dispersion)?fmin(1.0,fmax(0.0,settings.dispersion)):.5;
    double b=isfinite(settings.blur)?fmin(1.0,fmax(0.0,settings.blur)):.5;
    /* Original main passes 4*b; the shared renderer applies its OS factor. */
    AxsHomeBackdropGlassTestRh15VolumeNumbers=@{@"blurRadius":@(4.0*b),
        @"refractionStrength":@(40.0*d),@"refractionEdgeDistance":@(1.0+22.0*t),
        @"refractionOuterEdgeDistance":@2.0,@"meshCornerResolution":@12.0};
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeFiniteFrame(CGRect frame) {
    return isfinite(frame.origin.x)&&isfinite(frame.origin.y)&&
        isfinite(frame.size.width)&&isfinite(frame.size.height)&&
        frame.size.width>1.0&&frame.size.height>1.0&&
        frame.size.width<=1024.0&&frame.size.height<=1024.0;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeBorderFlag(UIView *reference) {
    CGSize size=reference.bounds.size;
    if (!isfinite(size.width)||!isfinite(size.height)||size.width<=1.0||size.height<=1.0) return NO;
    CGFloat longer=MAX(size.width,size.height),shorter=MIN(size.width,size.height);
    return shorter>0.0 && longer/shorter<=5.0;
}
static NSArray<UIView *> *AxsHomeBackdropGlassTestRh15VolumeCollectMaterials(UIView *root) {
    NSMutableArray<UIView *> *result=[NSMutableArray array];
    if (!root) return result;
    NSMutableArray<UIView *> *queue=[NSMutableArray arrayWithObject:root];
    NSUInteger cursor=0,budget=1024;
    while (cursor<queue.count && budget--) {
        UIView *view=queue[cursor++];
        if (AxsHomeBackdropGlassTestRh15VolumeIsOwnedView(view)) continue;
        if (AxsHomeBackdropGlassTestRh15VolumeIsMaterial(view)) { [result addObject:view]; continue; }
        for (UIView *child in view.subviews.copy) { if (queue.count>=1024) break; [queue addObject:child]; }
    }
    return result;
}
static void AxsHomeBackdropGlassTestRh15VolumeReconcileMaterial(UIView *material);
static void AxsHomeBackdropGlassTestRh15VolumeReconcileMaterialTree(UIView *root) {
    for (UIView *material in AxsHomeBackdropGlassTestRh15VolumeCollectMaterials(root))
        AxsHomeBackdropGlassTestRh15VolumeReconcileMaterial(material);
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeCompetes(UIView *candidate,UIView *primary,UIView *root,UIView *wrapper) {
    if (!candidate||candidate==primary||!AxsHomeBackdropGlassTestRh15VolumeIsMaterial(candidate)||!root||
        !wrapper||!AxsHomeBackdropGlassTestRh15VolumeIsKind(wrapper,@"SBElasticSliderMaterialWrapperView")||
        candidate.window!=root.window) return NO;
    /* Original 1f224: collect within the elastic material wrapper. A candidate's
     * immediate parent must be that wrapper or one of the two slider classes;
     * compare candidate bounds to that immediate parent's bounds (x19 in
     * 1feac/1fef0/1ff10), not to the primary or to the outer wrapper. */
    UIView *parent=candidate.superview;
    BOOL acceptedParent=parent==wrapper ||
        AxsHomeBackdropGlassTestRh15VolumeIsKind(parent,@"SBElasticSliderView") ||
        AxsHomeBackdropGlassTestRh15VolumeIsKind(parent,@"SBElasticVolumeSliderView");
    if (!acceptedParent) return NO;
    CGSize child=candidate.bounds.size,reference=parent.bounds.size;
    return isfinite(child.width)&&isfinite(child.height)&&
        isfinite(reference.width)&&isfinite(reference.height)&&
        fabs(child.width-reference.width)<=1.0&&fabs(child.height-reference.height)<=1.0;
}

static void AxsHomeBackdropGlassTestRh15VolumeCleanup(UIView *material);
static BOOL AxsHomeBackdropGlassTestRh15VolumePlaceGlass(
        UIView *material,UIView *root,UIView *parent,AxsHomeBackdropGlassTestVolumeView *glass) {
    if (!material||!root||!parent||material.superview!=parent||!glass) return NO;
    if (!(root==parent || AxsHomeBackdropGlassTestRh15VolumeContains(root,parent))) return NO;
    NSUInteger materialIndex=[parent.subviews indexOfObjectIdenticalTo:material];
    if (materialIndex==NSNotFound) return NO;
    NSUInteger rootIndex=root.superview==parent?[parent.subviews indexOfObjectIdenticalTo:root]:NSNotFound;
    if (rootIndex!=NSNotFound && materialIndex>=rootIndex) return NO;
    if (glass.superview==parent) {
        NSUInteger glassIndex=[parent.subviews indexOfObjectIdenticalTo:glass];
        if (glassIndex!=NSNotFound && glassIndex>materialIndex &&
            (rootIndex==NSNotFound || glassIndex<rootIndex)) return YES;
        [glass removeFromSuperview];
        materialIndex=[parent.subviews indexOfObjectIdenticalTo:material];
        rootIndex=root.superview==parent?[parent.subviews indexOfObjectIdenticalTo:root]:NSNotFound;
        if (materialIndex==NSNotFound || (rootIndex!=NSNotFound&&materialIndex>=rootIndex)) return NO;
    } else if (glass.superview) {
        [glass removeFromSuperview];
    }
    /* Insert immediately after the material. Siblings above it (fill/icons)
     * retain their order and remain above glass; the HUD root is never raised. */
    [parent insertSubview:glass atIndex:materialIndex+1];
    NSUInteger gi=[parent.subviews indexOfObjectIdenticalTo:glass];
    rootIndex=root.superview==parent?[parent.subviews indexOfObjectIdenticalTo:root]:NSNotFound;
    return gi!=NSNotFound&&gi>materialIndex&&(rootIndex==NSNotFound||gi<rootIndex);
}
static void AxsHomeBackdropGlassTestRh15VolumeRestoreStaleSnapshots(
        AxsHomeBackdropGlassTestRh15VolumeState *state,NSSet<UIView *> *retained,
        UIView *primary,UIView *wrapper) {
    NSArray *all=state.snapshots.copy;
    for (AxsHomeBackdropGlassTestRh15VolumeSnapshot *snapshot in all) {
        UIView *view=snapshot.view;
        if (!view||view==primary||view==wrapper||[retained containsObject:view]) continue;
        AxsHomeBackdropGlassTestRh15VolumeRestoreSnapshot(snapshot);
        [state.snapshots removeObjectIdenticalTo:snapshot];
    }
}
static void AxsHomeBackdropGlassTestRh15VolumeCleanup(UIView *material) {
    AxsHomeBackdropGlassTestRh15VolumeState *state=AxsHomeBackdropGlassTestRh15VolumeStateForMaterial(material);
    if (!state) return;
    BOOL restored=[state axs_homeBackdropRh15VolumeRestore];
    if (restored) objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestRh15VolumeStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else AxsHomeBackdropGlassTestRh15VolumeFail(@"native-restore-pending");
}
/* Original23e94 with214cc snapshot before each first mutation. */
static void AxsHomeBackdropGlassTestRh15VolumePrepareNativeShape(
        AxsHomeBackdropGlassTestRh15VolumeState *state,UIView *view,CGFloat radius) {
    if (!view || AxsHomeBackdropGlassTestRh15VolumeIsOwnedView(view)) return;
    AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,view,YES);
    CALayer *layer=view.layer;
    layer.cornerRadius=MAX(0.0,radius); layer.masksToBounds=YES;
    layer.maskedCorners=kCALayerMinXMinYCorner|kCALayerMaxXMinYCorner|kCALayerMinXMaxYCorner|kCALayerMaxXMaxYCorner;
    UIView *wrapper=AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(view);
    BOOL elastic=AxsHomeBackdropGlassTestRh15VolumeIsKind(view,@"SBElasticSliderMaterialWrapperView") ||
        AxsHomeBackdropGlassTestRh15VolumeIsKind(wrapper,@"SBElasticSliderMaterialWrapperView");
    layer.cornerCurve=elastic?kCACornerCurveCircular:kCACornerCurveContinuous;
}
static void AxsHomeBackdropGlassTestRh15VolumeReconcileMaterial(UIView *material) {
    if (!material) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weak=material;
        dispatch_async(dispatch_get_main_queue(),^{ UIView *strong=weak; if (strong) AxsHomeBackdropGlassTestRh15VolumeReconcileMaterial(strong); });
        return;
    }
    if (AxsHomeBackdropGlassTestRh15VolumeBusy) return;
    AxsHomeBackdropGlassTestRh15VolumeBusy=YES;
    ++AxsHomeBackdropGlassTestRh15VolumeEvents;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        AxsHomeBackdropGlassTestRh15VolumeState *state=AxsHomeBackdropGlassTestRh15VolumeStateForMaterial(material);
        if (!AxsHomeBackdropGlassTestRh15VolumeEnabled()) { AxsHomeBackdropGlassTestRh15VolumeCleanup(material); return; }
        if (!AxsHomeBackdropGlassTestRh15VolumeIsMaterial(material)) {
            if (state) AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
            return;
        }
        if (!AxsHomeBackdropGlassTestRh15VolumeMaterials)
            AxsHomeBackdropGlassTestRh15VolumeMaterials=[NSHashTable weakObjectsHashTable];
        if (![AxsHomeBackdropGlassTestRh15VolumeMaterials containsObject:material]) {
            [AxsHomeBackdropGlassTestRh15VolumeMaterials addObject:material];
            ++AxsHomeBackdropGlassTestRh15VolumeMatches;
        }
        if (!material.window || !material.superview) {
            AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
            return;
        }
        UIView *wrapper=AxsHomeBackdropGlassTestRh15VolumeWrapperForMaterial(material);
        UIView *root=AxsHomeBackdropGlassTestRh15VolumeHUDRootForMaterial(material);
        if (!root && state && state.wrapper==wrapper &&
            AxsHomeBackdropGlassTestRh15VolumeContains(state.hudRoot,material)) {
            /* Original retained-owner branch: keep the known tuple while the
             * same owner remains in the same upward ancestry. */
            root=state.hudRoot;
        }
        if (!root || AxsHomeBackdropGlassTestRh15VolumeCropExcluded(material,root) ||
            material.window!=root.window || !AxsHomeBackdropGlassTestRh15VolumeFiniteFrame(material.frame)) {
            if (state) AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
            return;
        }
        UIView *parent=material.superview;
        if (!state && !AxsHomeBackdropGlassTestRh15VolumeEligibleMaterial(material)) return;
        if (state && (state.wrapper!=wrapper || state.hudRoot!=root || state.hostParent!=parent ||
                      state.glass.superview!=parent)) {
            AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
            state=AxsHomeBackdropGlassTestRh15VolumeStateForMaterial(material);
            if (state) return; /* Explicit rollback is pending; do not adopt a new owner. */
        }
        AxsHomeBackdropGlassTestRh15VolumeSnapshot *oldPrimary=
            AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,material,NO);
        if (material.hidden && !(state && oldPrimary.ownsHidden)) {
            if (state) AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
            return;
        }
        AxsHomeBackdropGlassTestVolumeMotionPlan *plan=nil;
        @try { plan=AxsHomeBackdropGlassTestVolumeBuildMotionPlan(material,wrapper,root); }
        @catch (__unused NSException *e) {
            AxsHomeBackdropGlassTestRh15VolumeFail(@"motion-plan-exception");
            return; /* Plan precedes all native/renderer mutations. */
        }
        if (!plan) { AxsHomeBackdropGlassTestRh15VolumeFail(@"motion-plan-unavailable"); return; }
        if (!state) {
            AxsHomeBackdropGlassTestVolumeView *glass=
                [AxsHomeBackdropGlassTestVolumeView axs_homeBackdropCreateWithFrame:material.frame];
            if (!glass) { AxsHomeBackdropGlassTestRh15VolumeFail(@"renderer-factory-unavailable"); return; }
            state=[AxsHomeBackdropGlassTestRh15VolumeState new];
            state.material=material; state.wrapper=wrapper; state.hudRoot=root; state.hostParent=parent;
            state.glass=glass; state.snapshots=[NSMutableArray array];
            objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestRh15VolumeStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (!AxsHomeBackdropGlassTestRh15VolumeMaterials)
                AxsHomeBackdropGlassTestRh15VolumeMaterials=[NSHashTable weakObjectsHashTable];
            [AxsHomeBackdropGlassTestRh15VolumeMaterials addObject:material];
            glass.userInteractionEnabled=NO; glass.isAccessibilityElement=NO; glass.accessibilityElementsHidden=YES;
        }
        AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,material,YES);
        AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,wrapper,YES);
        NSMutableSet<UIView *> *shaped=[NSMutableSet set];
        if (AxsHomeBackdropGlassTestRh15VolumeIsWrapper(parent)) {
            AxsHomeBackdropGlassTestRh15VolumePrepareNativeShape(state,parent,plan.toRadius);
            [shaped addObject:parent];
            CGSize size=parent.bounds.size;
            for (UIView *child in parent.subviews.copy) {
                if (AxsHomeBackdropGlassTestRh15VolumeIsOwnedView(child)) continue;
                CGSize c=child.bounds.size;
                if (fabs(c.width-size.width)>1.0 || fabs(c.height-size.height)>1.0) continue;
                AxsHomeBackdropGlassTestRh15VolumePrepareNativeShape(state,child,plan.toRadius);
                [shaped addObject:child];
            }
        }
        NSArray<UIView *> *treeMaterials=
            AxsHomeBackdropGlassTestRh15VolumeIsKind(wrapper,@"SBElasticSliderMaterialWrapperView") ?
            AxsHomeBackdropGlassTestRh15VolumeCollectMaterials(wrapper) : @[];
        NSMutableOrderedSet<UIView *> *competitors=[NSMutableOrderedSet orderedSet];
        for (UIView *candidate in treeMaterials)
            if (candidate!=material && AxsHomeBackdropGlassTestRh15VolumeCompetes(candidate,material,root,wrapper)) {
                [competitors addObject:candidate];
                AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,candidate,YES);
            }
        NSMutableSet<UIView *> *retained=[NSMutableSet setWithArray:competitors.array];
        [retained unionSet:shaped];
        AxsHomeBackdropGlassTestRh15VolumeRestoreStaleSnapshots(state,retained,material,wrapper);
        CGRect frame=material.frame; /* 1f2d8: source material frame, not HUD-root bounds. */
        if (!AxsHomeBackdropGlassTestRh15VolumePlaceGlass(material,root,parent,state.glass)) {
            AxsHomeBackdropGlassTestRh15VolumeFail(@"material-order-rejected");
            AxsHomeBackdropGlassTestRh15VolumeCleanup(material); return;
        }
        if (!CGRectEqualToRect(state.glass.frame,frame)) state.glass.frame=frame;
        if (![state.glass.AxsHomeBackdropGlassTestNative_configurationNumbers isEqualToDictionary:AxsHomeBackdropGlassTestRh15VolumeNumbers])
            state.glass.AxsHomeBackdropGlassTestNative_configurationNumbers=AxsHomeBackdropGlassTestRh15VolumeNumbers;
        UIView *reference=wrapper ?: material;
        BOOL border=AxsHomeBackdropGlassTestRh15VolumeBorderFlag(reference);
        UIColor *fill=border ? UIColor.clearColor : [UIColor colorWithWhite:1.0 alpha:0.08];
        [state.glass axs_homeBackdropVolumeConfigureDirectionalBorder:border fillColor:fill];
        state.glass.overrideUserInterfaceStyle=material.traitCollection.userInterfaceStyle;
        /* 2012c precedes 20444: construct the mesh with its correct radius on
         * the first update, not after the following lifecycle callback. */
        state.glass.layer.cornerRadius=MAX(0.0,plan.toRadius);
        state.glass.layer.maskedCorners=wrapper ? (kCALayerMinXMinYCorner|kCALayerMaxXMinYCorner|kCALayerMinXMaxYCorner|kCALayerMaxXMaxYCorner) : material.layer.maskedCorners;
        state.glass.layer.cornerCurve=wrapper ? wrapper.layer.cornerCurve : material.layer.cornerCurve;
        state.active=YES;
        if (![state.glass axs_homeBackdropVolumeUpdate]) {
            state.active=NO; AxsHomeBackdropGlassTestRh15VolumeFail(@"renderer-core-update-exception");
            AxsHomeBackdropGlassTestRh15VolumeCleanup(material); return;
        }
        AxsHomeBackdropGlassTestVolumeApplyMotionPlan(plan,material,wrapper,root,state.glass);
        /* Competitors are journaled independently. The primary stock material
         * is also hidden, only after renderer update and motion application. */
        for (UIView *candidate in competitors.array) {
            AxsHomeBackdropGlassTestRh15VolumeSnapshot *snapshot=
                AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,candidate,NO);
            if (snapshot && !snapshot.hidden) AxsHomeBackdropGlassTestRh15VolumeSetHiddenOwned(snapshot,YES);
        }
        AxsHomeBackdropGlassTestRh15VolumeSnapshot *primarySnapshot=
            AxsHomeBackdropGlassTestRh15VolumeSnapshotFor(state,material,NO);
        if (primarySnapshot && !primarySnapshot.hidden)
            AxsHomeBackdropGlassTestRh15VolumeSetHiddenOwned(primarySnapshot,YES);
        state.active=YES;
    } @catch (__unused NSException *e) {
        AxsHomeBackdropGlassTestRh15VolumeFail(@"material-reconcile-exception");
        AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
    } @finally { [CATransaction commit]; AxsHomeBackdropGlassTestRh15VolumeBusy=NO; }
}

/* Callbacks reconcile only a material or the nearest related wrapper branch;
 * no UIApplication/window sweep, timer, or speculative selector is used. */
static void AxsHomeBackdropGlassTestRh15VolumeReconcileObject(id object) {
    if (![object isKindOfClass:UIView.class]) return;
    UIView *view=object;
    if (AxsHomeBackdropGlassTestRh15VolumeIsMaterial(view)) {
        AxsHomeBackdropGlassTestRh15VolumeReconcileMaterial(view); return;
    }
    UIView *wrapper=nil;
    for (UIView *p=view;p;p=p.superview) {
        if (AxsHomeBackdropGlassTestRh15VolumeIsWrapper(p)) { wrapper=p; break; }
    }
    if (!wrapper) return;
    AxsHomeBackdropGlassTestRh15VolumeReconcileMaterialTree(wrapper);
}

typedef NS_ENUM(NSUInteger,AxsHomeBackdropGlassTestRh15VolumeHookKind) {
    AxsHomeBackdropGlassTestRh15VolumeHookNone,
    AxsHomeBackdropGlassTestRh15VolumeHookObject,
    AxsHomeBackdropGlassTestRh15VolumeHookBool,
    AxsHomeBackdropGlassTestRh15VolumeHookCGFloat,
    AxsHomeBackdropGlassTestRh15VolumeHookCGRect,
    AxsHomeBackdropGlassTestRh15VolumeHookCGPoint
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestRh15VolumeHookKind kind;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
    NSUInteger attempts;
    const char *failure;
} AxsHomeBackdropGlassTestRh15VolumeHook;
static AxsHomeBackdropGlassTestRh15VolumeHook AxsHomeBackdropGlassTestRh15VolumeHooks[]={
    {"MTMaterialView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"MTMaterialView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"MTMaterialView","setHidden:",AxsHomeBackdropGlassTestRh15VolumeHookBool,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"MTMaterialView","setFrame:",AxsHomeBackdropGlassTestRh15VolumeHookCGRect,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"MTMaterialView","setBounds:",AxsHomeBackdropGlassTestRh15VolumeHookCGRect,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"MTMaterialView","setCenter:",AxsHomeBackdropGlassTestRh15VolumeHookCGPoint,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderMaterialWrapperView","_setContinuousCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderMaterialWrapperView","setContinuousCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderMaterialWrapperView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderMaterialWrapperView","didAddSubview:",AxsHomeBackdropGlassTestRh15VolumeHookObject,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderMaterialWrapperView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderMaterialWrapperView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderView","setContinuousSliderCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticSliderView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticVolumeSliderView","setContinuousSliderCornerRadius:",AxsHomeBackdropGlassTestRh15VolumeHookCGFloat,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticVolumeSliderView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticVolumeSliderView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"SBElasticVolumeSliderView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"_CCUIBaseSliderContentView","didMoveToWindow",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"_CCUIBaseSliderContentView","didAddSubview:",AxsHomeBackdropGlassTestRh15VolumeHookObject,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"_CCUIBaseSliderContentView","layoutSubviews",AxsHomeBackdropGlassTestRh15VolumeHookNone,NULL,NULL,NULL,NULL,NO,0,NULL},
    {"_CCUIBaseSliderContentView","layoutSublayersOfLayer:",AxsHomeBackdropGlassTestRh15VolumeHookObject,NULL,NULL,NULL,NULL,NO,0,NULL}
};
static NSUInteger AxsHomeBackdropGlassTestRh15VolumeHookCount=
    sizeof(AxsHomeBackdropGlassTestRh15VolumeHooks)/sizeof(AxsHomeBackdropGlassTestRh15VolumeHooks[0]);
static BOOL AxsHomeBackdropGlassTestRh15VolumeHookSignature(Method method,AxsHomeBackdropGlassTestRh15VolumeHookKind kind) {
    char ret[32]={0},arg[128]={0};
    method_getReturnType(method,ret,sizeof(ret));
    if (ret[0]!='v'||method_getNumberOfArguments(method)!=(kind==AxsHomeBackdropGlassTestRh15VolumeHookNone?2:3)) return NO;
    if (kind==AxsHomeBackdropGlassTestRh15VolumeHookNone) return YES;
    method_getArgumentType(method,2,arg,sizeof(arg));
    switch (kind) {
        case AxsHomeBackdropGlassTestRh15VolumeHookObject: return arg[0]=='@';
        case AxsHomeBackdropGlassTestRh15VolumeHookBool: return arg[0]=='B'||arg[0]=='c'||arg[0]=='C';
        case AxsHomeBackdropGlassTestRh15VolumeHookCGFloat: return strcmp(arg,@encode(CGFloat))==0;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGRect: return strcmp(arg,@encode(CGRect))==0;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGPoint: return strcmp(arg,@encode(CGPoint))==0;
        case AxsHomeBackdropGlassTestRh15VolumeHookNone: return YES;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeOwnsSelector(Class cls,SEL selector) {
    unsigned int count=0; Method *methods=class_copyMethodList(cls,&count); BOOL found=NO;
    for (unsigned int i=0;i<count;++i) if (method_getName(methods[i])==selector) { found=YES; break; }
    free(methods); return found;
}
static void AxsHomeBackdropGlassTestRh15VolumeScheduleReconcile(id object) {
    if (![object isKindOfClass:UIView.class]) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weakView=object;
        dispatch_async(dispatch_get_main_queue(),^{ UIView *view=weakView; if (view) AxsHomeBackdropGlassTestRh15VolumeScheduleReconcile(view); });
        return;
    }
    if (!AxsHomeBackdropGlassTestRh15VolumePendingObjects)
        AxsHomeBackdropGlassTestRh15VolumePendingObjects=[NSHashTable weakObjectsHashTable];
    [AxsHomeBackdropGlassTestRh15VolumePendingObjects addObject:object];
    if (AxsHomeBackdropGlassTestRh15VolumeReconcileScheduled || AxsHomeBackdropGlassTestRh15VolumeDrainingReconciles) return;
    AxsHomeBackdropGlassTestRh15VolumeReconcileScheduled=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        AxsHomeBackdropGlassTestRh15VolumeReconcileScheduled=NO;
        if (AxsHomeBackdropGlassTestRh15VolumeDrainingReconciles) return;
        AxsHomeBackdropGlassTestRh15VolumeDrainingReconciles=YES;
        NSArray<UIView *> *objects=AxsHomeBackdropGlassTestRh15VolumePendingObjects.allObjects.copy ?: @[];
        [AxsHomeBackdropGlassTestRh15VolumePendingObjects removeAllObjects];
        for (UIView *view in objects) AxsHomeBackdropGlassTestRh15VolumeReconcileObject(view);
        /* Discard callbacks generated by this batch; native changes arriving
         * after the batch schedule a fresh single coalesced reconciliation. */
        [AxsHomeBackdropGlassTestRh15VolumePendingObjects removeAllObjects];
        AxsHomeBackdropGlassTestRh15VolumeDrainingReconciles=NO;
    });
}
static void AxsHomeBackdropGlassTestRh15VolumeHookAfter(id object) {
    if (!object||AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites) return;
    AxsHomeBackdropGlassTestRh15VolumeScheduleReconcile(object);
}
static BOOL AxsHomeBackdropGlassTestRh15VolumeInstallHook(AxsHomeBackdropGlassTestRh15VolumeHook *hook) {
    if (hook->installed) return YES;
    ++hook->attempts;
    Class cls=NSClassFromString([NSString stringWithUTF8String:hook->className]);
    if (!cls) { hook->failure="class-unavailable"; return NO; }
    if (![cls isSubclassOfClass:UIView.class]) { hook->failure="not-a-view-class"; return NO; }
    SEL selector=sel_registerName(hook->selectorName);
    Method method=class_getInstanceMethod(cls,selector);
    if (!method) { hook->failure="selector-unavailable"; return NO; }
    if (!AxsHomeBackdropGlassTestRh15VolumeHookSignature(method,hook->kind)) { hook->failure="signature-mismatch"; return NO; }
    IMP prior=method_getImplementation(method); const char *types=method_getTypeEncoding(method);
    if (!prior||!types) { hook->failure="missing-implementation"; return NO; }
    /* Materialize inherited IMP on the exact class: calling the saved IMP from
     * its trampoline preserves its original implementation and super chain. */
    if (!AxsHomeBackdropGlassTestRh15VolumeOwnsSelector(cls,selector)) {
        if (!class_addMethod(cls,selector,prior,types)) { hook->failure="cannot-materialize-inherited-method"; return NO; }
        method=class_getInstanceMethod(cls,selector);
        if (!method) { hook->failure="materialized-method-missing"; return NO; }
    }
    hook->owner=cls; hook->selector=selector; hook->original=prior;
    IMP replacement=NULL;
    switch (hook->kind) {
        case AxsHomeBackdropGlassTestRh15VolumeHookNone:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object) {
                ((void(*)(id,SEL))hook->original)(object,hook->selector);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            }); break;
        case AxsHomeBackdropGlassTestRh15VolumeHookObject:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,__unsafe_unretained id value) {
                ((void(*)(id,SEL,id))hook->original)(object,hook->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(value);
            }); break;
        case AxsHomeBackdropGlassTestRh15VolumeHookBool:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,BOOL value) {
                BOOL delivered=value;
                if (!AxsHomeBackdropGlassTestRh15VolumeInternalHiddenWrites &&
                    AxsHomeBackdropGlassTestRh15VolumeIsMaterial(object)) {
                    AxsHomeBackdropGlassTestRh15VolumeSnapshot *owned=
                        AxsHomeBackdropGlassTestRh15VolumeHiddenSnapshot(object);
                    if (owned) {
                        /* Keep the native view suppressed while preserving the
                         * system's latest intended visibility for explicit restore. */
                        owned.hidden=value;
                        if (!value) delivered=YES;
                    }
                }
                ((void(*)(id,SEL,BOOL))hook->original)(object,hook->selector,delivered);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            }); break;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGFloat:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,CGFloat value) {
                ((void(*)(id,SEL,CGFloat))hook->original)(object,hook->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            }); break;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGRect:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,CGRect value) {
                ((void(*)(id,SEL,CGRect))hook->original)(object,hook->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            }); break;
        case AxsHomeBackdropGlassTestRh15VolumeHookCGPoint:
            replacement=imp_implementationWithBlock(^(__unsafe_unretained id object,CGPoint value) {
                ((void(*)(id,SEL,CGPoint))hook->original)(object,hook->selector,value);
                AxsHomeBackdropGlassTestRh15VolumeHookAfter(object);
            }); break;
    }
    if (!replacement) { hook->failure="trampoline-create-failed"; return NO; }
    hook->replacement=replacement; method_setImplementation(method,replacement);
    hook->installed=YES; hook->failure=NULL; return YES;
}
static void AxsHomeBackdropGlassTestRh15VolumeInstallHooks(void) {
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestRh15VolumeHookCount;++i)
        AxsHomeBackdropGlassTestRh15VolumeInstallHook(&AxsHomeBackdropGlassTestRh15VolumeHooks[i]);
}
static void AxsHomeBackdropGlassTestRh15VolumeRunMain(dispatch_block_t block) {
    if (NSThread.isMainThread) block(); else dispatch_async(dispatch_get_main_queue(),block);
}
static void AxsHomeBackdropGlassTestRh15VolumeRefreshMain(void) {
    AxsHomeBackdropGlassTestRh15VolumeInstallHooks();
    AxsHomeBackdropGlassTestRh15VolumeApplySettings(AxsHomeBackdropGlassTestCurrentSettings());
    /* Refresh only material owners observed by the recovered callbacks. */
    for (UIView *material in AxsHomeBackdropGlassTestRh15VolumeMaterials.allObjects.copy)
        AxsHomeBackdropGlassTestRh15VolumeReconcileMaterial(material);
}
void AxsHomeBackdropGlassTestRh15VolumeInstall(void) {
    AxsHomeBackdropGlassTestRh15VolumeRunMain(^{
        AxsHomeBackdropGlassTestRh15VolumeInstalled=YES;
        AxsHomeBackdropGlassTestRh15VolumeRefreshMain();
    });
}
void AxsHomeBackdropGlassTestRh15VolumeRefresh(void) {
    AxsHomeBackdropGlassTestRh15VolumeRunMain(^{
        if (!AxsHomeBackdropGlassTestRh15VolumeInstalled) AxsHomeBackdropGlassTestRh15VolumeInstalled=YES;
        AxsHomeBackdropGlassTestRh15VolumeRefreshMain();
    });
}
void AxsHomeBackdropGlassTestRh15VolumeUninstall(void) {
    AxsHomeBackdropGlassTestRh15VolumeRunMain(^{
        AxsHomeBackdropGlassTestRh15VolumeInstalled=NO;
        for (UIView *material in AxsHomeBackdropGlassTestRh15VolumeMaterials.allObjects.copy)
            AxsHomeBackdropGlassTestRh15VolumeCleanup(material);
    });
}
static NSDictionary *AxsHomeBackdropGlassTestRh15VolumeStatusMain(void) {
    NSUInteger installed=0,attempts=0,failures=0,active=0;
    NSMutableArray *hookList=[NSMutableArray array];
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestRh15VolumeHookCount;++i) {
        AxsHomeBackdropGlassTestRh15VolumeHook *hook=&AxsHomeBackdropGlassTestRh15VolumeHooks[i];
        installed+=hook->installed?1:0; attempts+=hook->attempts;
        failures+=(hook->failure&&hook->attempts)?1:0;
        [hookList addObject:@{@"class":[NSString stringWithUTF8String:hook->className],
            @"selector":[NSString stringWithUTF8String:hook->selectorName],@"installed":@(hook->installed),
            @"attempts":@(hook->attempts),@"failure":hook->failure?[NSString stringWithUTF8String:hook->failure]:@""}];
    }
    for (UIView *material in AxsHomeBackdropGlassTestRh15VolumeMaterials.allObjects) {
        AxsHomeBackdropGlassTestRh15VolumeState *state=AxsHomeBackdropGlassTestRh15VolumeStateForMaterial(material);
        if (state&&state.active) ++active;
    }
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    return @{@"installed":@(AxsHomeBackdropGlassTestRh15VolumeInstalled),
        @"enabled":@(settings.enabled&&settings.volumeHUDEnabled),@"hookCount":@(AxsHomeBackdropGlassTestRh15VolumeHookCount),
        @"hooksInstalled":@(installed),@"hookAttempts":@(attempts),@"hookFailures":@(failures),@"hooks":hookList,
        @"events":@(AxsHomeBackdropGlassTestRh15VolumeEvents),@"matchedMaterials":@(AxsHomeBackdropGlassTestRh15VolumeMatches),
        @"activeAttachments":@(active),@"rendererActive":@(active),@"failures":@(AxsHomeBackdropGlassTestRh15VolumeFailures),
        @"failureReasons":[AxsHomeBackdropGlassTestRh15VolumeFailureReasons copy]?:@{},
        @"restores":@(AxsHomeBackdropGlassTestRh15VolumeRestores),@"lastFailure":AxsHomeBackdropGlassTestRh15VolumeLastFailure?:@"",
        @"renderer":@"AxsHomeBackdropGlassTestVolumeView",@"ownership":@"MTMaterialView-associated"};
}
NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh15VolumeStatus(void) {
    __block NSDictionary *snapshot=nil;
    void (^read)(void)=^{ snapshot=AxsHomeBackdropGlassTestRh15VolumeStatusMain(); };
    if (NSThread.isMainThread) read(); else dispatch_sync(dispatch_get_main_queue(),read);
    return snapshot?:@{};
}
