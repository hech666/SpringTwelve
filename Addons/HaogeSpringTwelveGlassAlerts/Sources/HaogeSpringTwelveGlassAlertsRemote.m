#import "HaogeSpringTwelveGlassAlertsRemote.h"
#import "HaogeSpringTwelveGlassAlertsShared.h"
#import "HaogeSpringTwelveGlassAlertsOverlay.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <float.h>
#import <math.h>

// Evidence: analysis/arm64/disassembly.txt. Addresses in comments are arm64.
// No preference writes, authorization logic, or inactive liquid renderer.
typedef struct {
    NSUInteger kind;          // original encoding Q; 1 CoreLocation, 2 AuthKit
    CGFloat height;           // initial full card height
    CGFloat buttonsTop;       // ceil(header maxY) + 10
    CGFloat buttonHeight;     // kind 1:48, kind 2:50 (not shared ButtonHeight)
    CGFloat buttonSpacing;    // fixed 8 (not shared ButtonSpacing)
    CGFloat nativeWidth;
} HaogeSpringTwelveGlassAlertsRemoteLayout;

static char HaogeSpringTwelveGlassAlertsRemoteHostKey;

static id HaogeSpringTwelveGlassAlertsRemoteGet(id object, NSString *name) {
    SEL sel=NSSelectorFromString(name);
    return object && [object respondsToSelector:sel]
        ? ((id (*)(id,SEL))objc_msgSend)(object,sel) : nil;
}
// Original 0x13e84 includes identity in descendant membership.
static BOOL HaogeSpringTwelveGlassAlertsRemoteDescends(UIView *view, UIView *ancestor) {
    for (UIView *v=view; v; v=v.superview) if (v==ancestor) return YES;
    return NO;
}
// Original 0x173b8; no fallback matching by substring or bundle prefix.
static NSInteger HaogeSpringTwelveGlassAlertsRemoteKindForItem(id item) {
    Class cls=NSClassFromString(@"SBUserNotificationAlert");
    if (!cls || ![item isKindOfClass:cls]) return 0;
    id identifier=HaogeSpringTwelveGlassAlertsRemoteGet(item,@"extensionIdentifier");
    if (![identifier isKindOfClass:NSString.class]) return 0;
    if ([identifier isEqualToString:@"com.apple.corelocation.CoreLocationVanillaWhenInUseAuthPromptPlugin"]) return 1;
    if ([identifier isEqualToString:@"com.apple.AuthKitUI.AKSecondFactorAlert"]) return 2;
    return 0;
}
// Original 0x17208. Enabled is fixed YES in this no-settings build.
static NSInteger HaogeSpringTwelveGlassAlertsRemoteKind(UIAlertController *alert) {
    NSInteger major=NSProcessInfo.processInfo.operatingSystemVersion.majorVersion;
    Class cls=NSClassFromString(@"_SBAlertController");
    if (!HaogeSpringTwelveGlassAlertsIsSpringBoard() || major<15 || major>17 || !cls ||
        ![alert isKindOfClass:cls] || alert.preferredStyle!=UIAlertControllerStyleAlert ||
        ![alert respondsToSelector:NSSelectorFromString(@"_dismissAnimated:triggeringAction:")]) return 0;
    return HaogeSpringTwelveGlassAlertsRemoteKindForItem(HaogeSpringTwelveGlassAlertsRemoteGet(alert,@"alertItem"));
}
BOOL HaogeSpringTwelveGlassAlertsIsRemoteAlert(UIAlertController *alert) {
    return alert && HaogeSpringTwelveGlassAlertsRemoteKind(alert)!=0;
}
// Original 0x18bb4: child traversal only, depth<=8, exact item identity.
static UIViewController *HaogeSpringTwelveGlassAlertsRemoteFindController(UIViewController *root,id item,NSUInteger depth) {
    if (depth>8) return nil;
    Class cls=NSClassFromString(@"_SBSUICFUserNotificationContentHostViewController");
    for (UIViewController *child in root.childViewControllers) {
        if (cls && [child isKindOfClass:cls] &&
            HaogeSpringTwelveGlassAlertsRemoteGet(child,@"userNotification")==item &&
            HaogeSpringTwelveGlassAlertsRemoteKindForItem(item)) return child;
        UIViewController *match=HaogeSpringTwelveGlassAlertsRemoteFindController(child,item,depth+1);
        if (match) return match;
    }
    return nil;
}
// Original 0x12670: preserve fminnm/fmaxnm using C fmin/fmax.
static CGRect HaogeSpringTwelveGlassAlertsRemoteCardFrame(CGRect bounds,CGRect safe,CGFloat nativeWidth,CGFloat height) {
    if (!isfinite(nativeWidth)||!isfinite(height)||nativeWidth<=0||height<=0||
        !isfinite(safe.size.width)||!isfinite(safe.size.height)||safe.size.width<=0||safe.size.height<=0) return CGRectZero;
    CGFloat ix=fmin(safe.size.width*.25,12),iy=fmin(safe.size.height*.25,12);
    CGFloat width=fmin(nativeWidth+58,safe.size.width-2*ix);
    CGFloat h=fmin(height,safe.size.height-2*iy);
    CGFloat x=fmax(CGRectGetMinX(safe)+ix,fmin(CGRectGetMidX(bounds)-width*.5,CGRectGetMaxX(safe)-ix-width));
    CGFloat y=fmax(CGRectGetMinY(safe)+iy,fmin(CGRectGetMidY(bounds)-h*.5,CGRectGetMaxY(safe)-iy-h));
    return CGRectMake(x,y,width,h);
}

@interface HaogeSpringTwelveGlassAlertsRemoteButton : HaogeSpringTwelveGlassAlertsButton
@end
@implementation HaogeSpringTwelveGlassAlertsRemoteButton
// Original 0x11748.
- (CGRect)titleRectForContentRect:(CGRect)rect {
    return CGRectInset(rect,MIN(CGRectGetWidth(rect)*.25,16),MIN(CGRectGetHeight(rect)*.25,10));
}
@end

@interface HaogeSpringTwelveGlassAlertsRemoteContentHost : NSObject
@property(nonatomic,weak) UIAlertController *alertController;
@property(nonatomic,weak) UIView *outerView;
@property(nonatomic,strong) UIVisualEffectView *cardView;
@property(nonatomic,strong) UIView *cardTintView;
@property(nonatomic,strong) NSLayoutConstraint *outerHeightConstraint;
@property(nonatomic,strong) NSArray<HaogeSpringTwelveGlassAlertsRemoteButton *> *glassButtons;
@property(nonatomic) CGFloat cardHeight;
@property(nonatomic,strong) UIScrollView *nativeContentScrollView;
@property(nonatomic,strong) UIScrollView *buttonScrollView;
@property(nonatomic,weak) UIView *nativeGroup;
@property(nonatomic,weak) UIView *nativeHeader;
@property(nonatomic,weak) UIViewController *remoteController;
@property(nonatomic,weak) UIView *nativeBackdrop;
@property(nonatomic,weak) UIView *nativeActions;
@property(nonatomic,strong) NSArray<NSLayoutConstraint *> *originalGroupConstraints;
@property(nonatomic) CGRect originalGroupFrame;
@property(nonatomic) CGSize originalRemotePreferredSize;
@property(nonatomic) UIViewAutoresizing originalGroupAutoresizingMask;
@property(nonatomic) BOOL originalGroupTranslates;
@property(nonatomic) BOOL originalBackdropHidden;
@property(nonatomic) BOOL originalActionsHidden;
@property(nonatomic) NSUInteger originalGroupIndex;
@property(nonatomic) HaogeSpringTwelveGlassAlertsRemoteLayout remoteLayout;
@property(nonatomic) BOOL updatingLayout;
@property(nonatomic) BOOL installing;
@property(nonatomic) BOOL installed;
@property(nonatomic) BOOL dismissing;
- (void)haoge_springtwelve_glassalerts_updateCardPosition;
- (void)haoge_springtwelve_glassalerts_updateButtons;
- (void)haoge_springtwelve_glassalerts_actionTapped:(HaogeSpringTwelveGlassAlertsRemoteButton *)sender;
- (BOOL)haoge_springtwelve_glassalerts_installWithOuterView:(UIView *)outer group:(UIView *)group backdrop:(UIView *)backdrop actions:(UIView *)actions header:(UIView *)header remoteController:(UIViewController *)controller layout:(HaogeSpringTwelveGlassAlertsRemoteLayout)layout;
- (void)haoge_springtwelve_glassalerts_restoreNativeContent;
@end

@implementation HaogeSpringTwelveGlassAlertsRemoteContentHost
// Property synthesis preserves the original strong/weak ownership shown by
// 0x14378..0x14698; there are no additional observers or dealloc side effects.

// Original 0x11804..0x124f8.
- (void)haoge_springtwelve_glassalerts_updateCardPosition {
    if (!self.installed || self.dismissing || !self.outerView.window || !self.cardView || self.updatingLayout) return;
    self.updatingLayout=YES;
    UIWindow *window=self.outerView.window;
    [self haoge_springtwelve_glassalerts_updateButtons];
    HaogeSpringTwelveGlassAlertsRemoteLayout layout=self.remoteLayout;
    CGFloat nativeWidth=layout.nativeWidth;
    CGFloat groupHeight=CGRectGetHeight(self.originalGroupFrame);
    CGFloat preferredHeight=self.remoteController.preferredContentSize.height;
    CGFloat originalPreferredHeight=self.originalRemotePreferredSize.height;
    if (isfinite(preferredHeight)&&preferredHeight>0&&isfinite(originalPreferredHeight)&&originalPreferredHeight>0)
        groupHeight=fmax(groupHeight+preferredHeight-originalPreferredHeight,1);
    CGRect groupFrame=self.nativeGroup.frame;
    CGRect resizedGroup=CGRectMake(groupFrame.origin.x,groupFrame.origin.y,nativeWidth,groupHeight);
    if (!CGRectEqualToRect(groupFrame,resizedGroup)) self.nativeGroup.frame=resizedGroup;
    [self.nativeGroup layoutIfNeeded];
    CGFloat headerHeight=ceil(CGRectGetMaxY([self.nativeHeader convertRect:self.nativeHeader.bounds toView:self.nativeGroup]));
    if (!(headerHeight>0) || !isfinite(headerHeight)) headerHeight=layout.buttonsTop-10;
    CGRect safe=UIEdgeInsetsInsetRect(window.bounds,window.safeAreaInsets);
    CGFloat width=CGRectGetWidth(HaogeSpringTwelveGlassAlertsRemoteCardFrame(window.bounds,safe,nativeWidth,headerHeight));
    CGFloat inset=MIN(width*.125,29),buttonWidth=fmax(width-2*inset,1);
    CGFloat titleWidth=fmax(buttonWidth-32,1),buttonsHeight=0;
    for (HaogeSpringTwelveGlassAlertsRemoteButton *button in self.glassButtons) {
        CGFloat textHeight=[button.titleLabel sizeThatFits:CGSizeMake(titleWidth,DBL_MAX)].height;
        CGFloat h=MAX(layout.buttonHeight,ceil(textHeight)+20);
        button.frame=CGRectMake(inset,buttonsHeight,buttonWidth,h);
        buttonsHeight+=h+layout.buttonSpacing;
    }
    if (self.glassButtons.count) buttonsHeight-=layout.buttonSpacing;
    CGFloat footer=layout.kind==1?32:14;
    CGFloat buttonsTop=headerHeight+10;
    CGRect windowCard=HaogeSpringTwelveGlassAlertsRemoteCardFrame(window.bounds,safe,nativeWidth,buttonsTop+buttonsHeight+footer);
    self.cardHeight=CGRectGetHeight(windowCard);
    CGFloat buttonsVisible=MIN(buttonsHeight,MAX(0,self.cardHeight-10-footer-1));
    CGFloat nativeVisible=MIN(headerHeight,MAX(0,self.cardHeight-10-buttonsVisible-footer));
    if (fabs(self.outerHeightConstraint.constant-self.cardHeight)>.5) self.outerHeightConstraint.constant=self.cardHeight;
    CGRect cardFrame=[window convertRect:windowCard toView:self.outerView];
    if (!CGRectEqualToRect(self.cardView.frame,cardFrame)) self.cardView.frame=cardFrame;
    CGFloat contentWidth=MIN(nativeWidth,width);
    self.nativeContentScrollView.frame=CGRectMake(MAX(0,(width-contentWidth)*.5),0,contentWidth,nativeVisible);
    CGPoint groupOrigin=layout.kind==1?CGPointZero:CGPointMake(MAX(0,(width-nativeWidth)*.5),0);
    self.nativeGroup.frame=(CGRect){groupOrigin,CGSizeMake(nativeWidth,groupHeight)};
    self.nativeContentScrollView.contentSize=CGSizeMake(nativeWidth,headerHeight);
    self.nativeContentScrollView.scrollEnabled=(headerHeight>nativeVisible+.5 || nativeWidth>contentWidth+.5);
    CGPoint offset=self.nativeContentScrollView.contentOffset;
    CGPoint clamped=CGPointMake(MIN(MAX(offset.x,0),MAX(0,nativeWidth-contentWidth)),MIN(MAX(offset.y,0),MAX(0,headerHeight-nativeVisible)));
    if (!CGPointEqualToPoint(offset,clamped)) self.nativeContentScrollView.contentOffset=clamped;
    self.buttonScrollView.frame=CGRectMake(0,nativeVisible+10,width,buttonsVisible);
    self.buttonScrollView.contentSize=CGSizeMake(width,buttonsHeight);
    self.buttonScrollView.scrollEnabled=buttonsHeight>buttonsVisible+.5;
    if (layout.kind!=1) {
        for (HaogeSpringTwelveGlassAlertsRemoteButton *button in self.glassButtons) {
            CGRect f=button.frame;f.origin.y=buttonsTop;button.frame=f;
            buttonsTop+=CGRectGetHeight(f)+layout.buttonSpacing;
        }
    }
    self.nativeBackdrop.hidden=YES;
    self.nativeActions.hidden=YES;
    HaogeSpringTwelveGlassAlertsConfigureMaterial(self.cardView,self.cardTintView,self.outerView.traitCollection,HaogeSpringTwelveGlassAlertsDefaultNumber(@"CardRadius"));
    self.updatingLayout=NO;
}

// Original 0x12880..0x130b4. Action-button association is deliberately shared
// with the parent setEnabled: hook; the remote-host association remains private.
- (void)haoge_springtwelve_glassalerts_updateButtons {
    NSArray<UIAlertAction *> *actions=self.alertController.actions;
    BOOL rebuild=self.glassButtons.count!=actions.count;
    if (!rebuild) {
        for (NSUInteger i=0;i<actions.count;i++) if (self.glassButtons[i].alertAction!=actions[i]) {rebuild=YES;break;}
    }
    if (rebuild) {
        for (HaogeSpringTwelveGlassAlertsRemoteButton *button in self.glassButtons) {
            if (objc_getAssociatedObject(button.alertAction,HaogeSpringTwelveGlassAlertsActionButtonKey)==button)
                objc_setAssociatedObject(button.alertAction,HaogeSpringTwelveGlassAlertsActionButtonKey,nil,OBJC_ASSOCIATION_ASSIGN);
            [button removeFromSuperview];
        }
        NSMutableArray *buttons=[NSMutableArray arrayWithCapacity:actions.count];
        for (UIAlertAction *action in actions) {
            HaogeSpringTwelveGlassAlertsRemoteButton *button=[HaogeSpringTwelveGlassAlertsRemoteButton buttonWithType:UIButtonTypeCustom];
            button.translatesAutoresizingMaskIntoConstraints=YES;
            button.alertAction=action;
            button.titleLabel.numberOfLines=0;
            button.titleLabel.textAlignment=NSTextAlignmentCenter;
            button.titleLabel.adjustsFontSizeToFitWidth=NO;
            [button addTarget:self action:@selector(haoge_springtwelve_glassalerts_actionTapped:) forControlEvents:UIControlEventTouchUpInside];
            UIView *container=self.buttonScrollView?:self.cardView.contentView;
            [container addSubview:button];
            objc_setAssociatedObject(action,HaogeSpringTwelveGlassAlertsActionButtonKey,button,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [buttons addObject:button];
        }
        self.glassButtons=buttons;
    }
    UIAlertAction *emphasized=self.alertController.preferredAction;
    if (![actions containsObject:emphasized]) {
        for (UIAlertAction *action in actions.reverseObjectEnumerator) {
            if (action.style==UIAlertActionStyleDefault) {emphasized=action;break;}
        }
    }
    UIFont *base=[UIFont systemFontOfSize:HaogeSpringTwelveGlassAlertsDefaultNumber(@"ButtonFontSize") weight:UIFontWeightSemibold];
    UIFont *font=[[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledFontForFont:base compatibleWithTraitCollection:self.outerView.traitCollection];
    for (HaogeSpringTwelveGlassAlertsRemoteButton *button in self.glassButtons) {
        UIAlertAction *action=button.alertAction;
        [button setTitle:action.title forState:UIControlStateNormal];
        button.accessibilityLabel=action.title;
        button.titleLabel.font=font;
        button.glassActionStyle=action.style;
        button.glassEmphasized=action==emphasized;
        button.enabled=action.enabled;
        [button haoge_springtwelve_glassalerts_refreshGlassAppearance];
        UIView *container=self.buttonScrollView?:self.cardView.contentView;
        [container bringSubviewToFront:button];
    }
}

// Original 0x13274..0x13444: forwards via the system's triggeringAction path,
// never invokes a captured handler directly or fabricates a permission result.
- (void)haoge_springtwelve_glassalerts_actionTapped:(HaogeSpringTwelveGlassAlertsRemoteButton *)sender {
    if (self.dismissing || !sender.enabled) return;
    UIAlertController *alert=self.alertController;
    UIAlertAction *action=sender.alertAction;
    SEL dismiss=NSSelectorFromString(@"_dismissAnimated:triggeringAction:");
    if (!alert||!action||![alert.actions containsObject:action]||![alert respondsToSelector:dismiss]) return;
    self.dismissing=YES;
    for (HaogeSpringTwelveGlassAlertsRemoteButton *button in self.glassButtons) button.enabled=NO;
    ((void (*)(id,SEL,BOOL,id))objc_msgSend)(alert,dismiss,YES,action);
}

// Original 0x134b0..0x13d00.
- (BOOL)haoge_springtwelve_glassalerts_installWithOuterView:(UIView *)outer group:(UIView *)group backdrop:(UIView *)backdrop actions:(UIView *)actions header:(UIView *)header remoteController:(UIViewController *)controller layout:(HaogeSpringTwelveGlassAlertsRemoteLayout)layout {
    if (self.installing||self.installed||!outer.window||!outer.superview||group.superview!=outer||!layout.kind||!(layout.height>0)||!(layout.buttonHeight>0)) return NO;
    self.installing=YES;
    self.outerView=outer;
    self.cardHeight=layout.height;
    self.remoteLayout=layout;
    self.nativeGroup=group;
    self.nativeHeader=header;
    self.remoteController=controller;
    self.nativeBackdrop=backdrop;
    self.nativeActions=actions;
    self.originalGroupFrame=group.frame;
    self.originalRemotePreferredSize=controller.preferredContentSize;
    self.originalGroupIndex=[outer.subviews indexOfObjectIdenticalTo:group];
    self.originalGroupAutoresizingMask=group.autoresizingMask;
    self.originalGroupTranslates=group.translatesAutoresizingMaskIntoConstraints;
    self.originalBackdropHidden=backdrop.hidden;
    self.originalActionsHidden=actions.hidden;
    UIVisualEffectView *card=[[UIVisualEffectView alloc] initWithEffect:nil];
    card.frame=CGRectMake(0,0,layout.nativeWidth+58,layout.height);
    card.clipsToBounds=YES;
    self.cardView=card;
    UIView *tint=[[UIView alloc] initWithFrame:card.bounds];
    tint.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    tint.userInteractionEnabled=NO;
    tint.backgroundColor=UIColor.clearColor;
    self.cardTintView=tint;
    [card.contentView addSubview:tint];
    NSMutableArray<NSLayoutConstraint *> *constraints=[NSMutableArray array];
    for (UIView *owner=outer;owner;owner=owner.superview) {
        for (NSLayoutConstraint *constraint in owner.constraints) {
            id first=constraint.firstItem,second=constraint.secondItem;
            id firstView=[first isKindOfClass:UILayoutGuide.class]?((UILayoutGuide *)first).owningView:first;
            id secondView=[second isKindOfClass:UILayoutGuide.class]?((UILayoutGuide *)second).owningView:second;
            BOOL a=[firstView isKindOfClass:UIView.class]&&HaogeSpringTwelveGlassAlertsRemoteDescends(firstView,group);
            BOOL b=[secondView isKindOfClass:UIView.class]&&HaogeSpringTwelveGlassAlertsRemoteDescends(secondView,group);
            if (constraint.active&&a!=b&&first&&second) [constraints addObject:constraint];
        }
    }
    self.originalGroupConstraints=constraints;
    [NSLayoutConstraint deactivateConstraints:constraints];
    NSLayoutConstraint *height=[outer.heightAnchor constraintEqualToConstant:layout.height];
    height.active=YES;
    self.outerHeightConstraint=height;
    [outer addSubview:card];
    group.translatesAutoresizingMaskIntoConstraints=YES;
    group.autoresizingMask=UIViewAutoresizingNone;
    if (layout.kind==1) {
        UIScrollView *native=[[UIScrollView alloc] initWithFrame:card.bounds];
        native.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
        native.alwaysBounceVertical=NO;
        native.alwaysBounceHorizontal=NO;
        [card.contentView addSubview:native];
        [native addSubview:group];
        self.nativeContentScrollView=native;
        UIScrollView *buttons=[[UIScrollView alloc] initWithFrame:CGRectZero];
        buttons.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
        buttons.alwaysBounceVertical=NO;
        buttons.showsVerticalScrollIndicator=NO;
        [card.contentView addSubview:buttons];
        self.buttonScrollView=buttons;
    } else {
        [card.contentView addSubview:group];
    }
    group.frame=CGRectMake(29,0,layout.nativeWidth,CGRectGetHeight(self.originalGroupFrame));
    backdrop.hidden=YES;
    actions.hidden=YES;
    self.installed=YES;
    self.installing=NO;
    [self haoge_springtwelve_glassalerts_updateCardPosition];
    [card layoutIfNeeded];
    return YES;
}

// Original 0x13f4c..0x142e8. Reinsert before restoring constraints, and only
// restore native visibility while both captured weak hierarchy nodes survive.
- (void)haoge_springtwelve_glassalerts_restoreNativeContent {
    if (!self.installed||self.installing) return;
    self.installed=NO;
    self.outerHeightConstraint.active=NO;
    UIView *group=self.nativeGroup,*outer=self.outerView;
    if (group&&outer) {
        [outer insertSubview:group atIndex:MIN(self.originalGroupIndex,outer.subviews.count)];
        group.translatesAutoresizingMaskIntoConstraints=self.originalGroupTranslates;
        group.autoresizingMask=self.originalGroupAutoresizingMask;
        group.frame=self.originalGroupFrame;
        self.nativeBackdrop.hidden=self.originalBackdropHidden;
        self.nativeActions.hidden=self.originalActionsHidden;
        [NSLayoutConstraint activateConstraints:self.originalGroupConstraints];
        [outer setNeedsLayout];
    }
    for (HaogeSpringTwelveGlassAlertsRemoteButton *button in self.glassButtons) {
        if (objc_getAssociatedObject(button.alertAction,HaogeSpringTwelveGlassAlertsActionButtonKey)==button)
            objc_setAssociatedObject(button.alertAction,HaogeSpringTwelveGlassAlertsActionButtonKey,nil,OBJC_ASSOCIATION_ASSIGN);
    }
    [self.cardView removeFromSuperview];
    self.glassButtons=nil;
    self.originalGroupConstraints=nil;
    self.cardView=nil;
    self.nativeContentScrollView=nil;
    self.buttonScrollView=nil;
}
@end

// Original 0x1777c..0x18314; no broad UI tree heuristics are substituted.
BOOL HaogeSpringTwelveGlassAlertsInstallRemote(UIAlertController *alert) {
    if (!HaogeSpringTwelveGlassAlertsIsRemoteAlert(alert)) return NO;
    HaogeSpringTwelveGlassAlertsRemoteContentHost *existing=objc_getAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey);
    if (existing.dismissing) return NO; // coalesced retry must not re-enter dismissal
    HaogeSpringTwelveGlassAlertsRemoveOverlay(alert); // parent-owned original 0x18a34
    if (existing) {
        if (existing.installed) [existing haoge_springtwelve_glassalerts_updateCardPosition];
        return existing.installed;
    }
    NSInteger kind=HaogeSpringTwelveGlassAlertsRemoteKind(alert);
    NSArray<UIAlertAction *> *alertActions=alert.actions;
    if (!kind||!alertActions.count) return NO;
    id item=HaogeSpringTwelveGlassAlertsRemoteGet(alert,@"alertItem");
    UIViewController *remote=HaogeSpringTwelveGlassAlertsRemoteFindController(alert,item,0);
    if (!remote.isViewLoaded) return NO;
    for (UIAlertAction *action in alertActions) {
        if (!action.title.length || HaogeSpringTwelveGlassAlertsRemoteGet(action,@"_contentViewController")) return NO;
    }
    UIView *root=alert.view,*remoteView=remote.view;
    if (!root.window||!root.superview||remoteView.window!=root.window||!HaogeSpringTwelveGlassAlertsRemoteDescends(remoteView,root)) return NO;
    Class groupClass=NSClassFromString(@"_UIAlertControllerInterfaceActionGroupView");
    Class headerClass=NSClassFromString(@"_UIInterfaceActionGroupHeaderScrollView");
    Class actionsClass=NSClassFromString(@"_UIInterfaceActionRepresentationsSequenceView");
    if (!groupClass||!headerClass||!actionsClass) return NO;
    UIView *group=nil,*header=nil;
    for (UIView *v=remoteView.superview;v&&v!=root;v=v.superview) {
        if (!header&&[v isKindOfClass:headerClass]) header=v;
        if ([v isKindOfClass:groupClass]) {group=v;break;}
    }
    UIView *outer=group.superview;
    id backdrop=HaogeSpringTwelveGlassAlertsRemoteGet(group,@"backgroundView");
    id actions=HaogeSpringTwelveGlassAlertsRemoteGet(group,@"actionSequenceView");
    if (!outer||!header||![backdrop isKindOfClass:UIView.class]||![actions isKindOfClass:actionsClass]||
        !HaogeSpringTwelveGlassAlertsRemoteDescends(backdrop,group)||!HaogeSpringTwelveGlassAlertsRemoteDescends(actions,group)) return NO;
    CGFloat nativeWidth=CGRectGetWidth(group.bounds);
    CGFloat headerHeight=ceil(CGRectGetMaxY([header convertRect:header.bounds toView:group]));
    if (!isfinite(nativeWidth)||nativeWidth<=0||!isfinite(headerHeight)||headerHeight<=0||
        !(CGRectGetHeight(remoteView.bounds)>0)||!(CGRectGetHeight(((UIView *)actions).bounds)>0)) return NO;
    CGFloat preferred=remote.preferredContentSize.height;
    if (preferred>0&&isfinite(preferred) &&
        (CGRectGetHeight(remoteView.bounds)+.5<preferred||CGRectGetHeight(header.bounds)+.5<preferred)) return NO;
    CGFloat buttonHeight=kind==1?48:50;
    CGFloat top=headerHeight+10;
    CGFloat total=top+alertActions.count*buttonHeight+(alertActions.count-1)*8+(kind==1?32:14);
    if (kind==2) {
        UIWindow *window=root.window;
        CGRect safe=UIEdgeInsetsInsetRect(window.bounds,window.safeAreaInsets);
        CGRect frame=HaogeSpringTwelveGlassAlertsRemoteCardFrame(window.bounds,safe,nativeWidth,total);
        if (CGRectGetHeight(frame)+.5<total) return NO;
    }
    HaogeSpringTwelveGlassAlertsRemoteLayout layout={kind,total,top,buttonHeight,8,nativeWidth};
    HaogeSpringTwelveGlassAlertsRemoteContentHost *host=[HaogeSpringTwelveGlassAlertsRemoteContentHost new];
    host.alertController=alert;
    objc_setAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey,host,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (![host haoge_springtwelve_glassalerts_installWithOuterView:outer group:group backdrop:backdrop actions:actions header:header remoteController:remote layout:layout]) {
        objc_setAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey,nil,OBJC_ASSOCIATION_ASSIGN);
        return NO;
    }
    return YES;
}
void HaogeSpringTwelveGlassAlertsRestoreRemote(UIAlertController *alert) {
    HaogeSpringTwelveGlassAlertsRemoteContentHost *host=objc_getAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey);
    [host haoge_springtwelve_glassalerts_restoreNativeContent];
    objc_setAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey,nil,OBJC_ASSOCIATION_ASSIGN);
}
BOOL HaogeSpringTwelveGlassAlertsRemoteIsDismissing(UIAlertController *alert) {
    HaogeSpringTwelveGlassAlertsRemoteContentHost *host=objc_getAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey);
    return host.dismissing;
}
void HaogeSpringTwelveGlassAlertsLayoutRemote(UIAlertController *alert) {
    HaogeSpringTwelveGlassAlertsRemoteContentHost *host=objc_getAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey);
    if (host.dismissing) return;
    if (host) [host haoge_springtwelve_glassalerts_updateCardPosition];
    else if (alert.isViewLoaded && alert.view.window) (void)HaogeSpringTwelveGlassAlertsInstallRemote(alert);
}
// Original viewWillDisappear: sets this before invoking its saved IMP (0x1678c).
void HaogeSpringTwelveGlassAlertsBeginRemoteDismissal(UIAlertController *alert) {
    HaogeSpringTwelveGlassAlertsRemoteContentHost *host=objc_getAssociatedObject(alert,&HaogeSpringTwelveGlassAlertsRemoteHostKey);
    host.dismissing=YES;
}
