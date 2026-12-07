#import "HaogeSpringTwelveAppCleanerInternal.h"
#import <QuartzCore/QuartzCore.h>

static BOOL haoge_springtwelve_appcleaner_finiteRect(CGRect rect) {
    return !CGRectIsNull(rect) && !CGRectIsInfinite(rect) && isfinite(rect.origin.x) &&
        isfinite(rect.origin.y) && isfinite(rect.size.width) && isfinite(rect.size.height) &&
        rect.size.width > 0 && rect.size.height > 0;
}
static BOOL haoge_springtwelve_appcleaner_nodeIdle(UIView *view, UIGestureRecognizer *allowed) {
    if ([view isKindOfClass:UIScrollView.class]) {
        UIScrollView *scroll = (UIScrollView *)view;
        if (scroll.dragging || scroll.decelerating || scroll.tracking || scroll.zooming || scroll.zoomBouncing) {
            haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagScrollBusy);
            return NO;
        }
    }
    for (UIGestureRecognizer *gesture in view.gestureRecognizers) {
        if (![gesture isKindOfClass:UIGestureRecognizer.class]) return NO;
        if (gesture != allowed && (gesture.state == UIGestureRecognizerStateBegan ||
                                  gesture.state == UIGestureRecognizerStateChanged)) {
            haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagGestureBusy);
            return NO;
        }
    }
    return YES;
}
static BOOL haoge_springtwelve_appcleaner_layerStable(UIView *view) {
    CALayer *layer = view.layer;
    if (layer.animationKeys.count || !CATransform3DIsAffine(layer.transform)) return NO;
    CGAffineTransform transform = CATransform3DGetAffineTransform(layer.transform);
    if (!isfinite(transform.a) || !isfinite(transform.d) || transform.a <= 0 || transform.d <= 0 ||
        fabs(transform.b) > 0.0001 || fabs(transform.c) > 0.0001) return NO;
    CALayer *presentation = layer.presentationLayer;
    if (presentation && (!haoge_springtwelve_appcleaner_finiteRect(presentation.frame) ||
        fabs(presentation.frame.origin.x-layer.frame.origin.x) > 0.5 ||
        fabs(presentation.frame.origin.y-layer.frame.origin.y) > 0.5 ||
        fabs(presentation.frame.size.width-layer.frame.size.width) > 0.5 ||
        fabs(presentation.frame.size.height-layer.frame.size.height) > 0.5)) return NO;
    return YES;
}
BOOL haoge_springtwelve_appcleaner_cardSafe(UIView *view, UIGestureRecognizer *allowed) {
    if (!haoge_springtwelve_appcleaner_active() || ![view isKindOfClass:UIView.class]) return NO;
    @try {
        UIWindow *window = view.window;
        if (!window || window.hidden || window.alpha < 0.95 ||
            UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return NO;
        NSUInteger responderDepth = 0;
        for (UIResponder *responder = view; responder; responder = responder.nextResponder) {
            if (++responderDepth > 64) return NO;
            if ([responder isKindOfClass:UIViewController.class]) {
                UIViewController *controller = (UIViewController *)responder;
                if (controller.transitionCoordinator || controller.isBeingPresented || controller.isBeingDismissed ||
                    controller.isMovingToParentViewController || controller.isMovingFromParentViewController) return NO;
                Class switcher = NSClassFromString(@"SBFluidSwitcherViewController");
                if (switcher && [controller isKindOfClass:switcher] &&
                    !haoge_springtwelve_appcleaner_lifecycleAllows(controller)) return NO;
            }
        }
        CGRect original = [view convertRect:view.bounds toView:window];
        if (!haoge_springtwelve_appcleaner_finiteRect(original) ||
            !haoge_springtwelve_appcleaner_finiteRect(window.bounds)) return NO;
        CGRect visible = CGRectIntersection(original, window.bounds);
        UIView *ancestor = view;
        NSUInteger depth = 0;
        while (ancestor) {
            if (++depth > 64 || ancestor.hidden || ancestor.alpha < 0.95 ||
                !haoge_springtwelve_appcleaner_nodeIdle(ancestor, allowed)) return NO;
            if (!haoge_springtwelve_appcleaner_layerStable(ancestor)) {
                haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagLayerUnstable);
                return NO;
            }
            if (ancestor.clipsToBounds) {
                CGRect clip = [ancestor convertRect:ancestor.bounds toView:window];
                if (!haoge_springtwelve_appcleaner_finiteRect(clip)) return NO;
                visible = CGRectIntersection(visible, clip);
            }
            ancestor = ancestor.superview;
        }
        NSMutableArray<UIView *> *pending = [NSMutableArray arrayWithObject:view];
        NSUInteger visited = 0;
        while (pending.count) {
            UIView *node = pending.lastObject;
            [pending removeLastObject];
            if (++visited > 4096 || !haoge_springtwelve_appcleaner_nodeIdle(node, allowed)) return NO;
            [pending addObjectsFromArray:node.subviews];
        }
        if (!haoge_springtwelve_appcleaner_finiteRect(visible)) return NO;
        UIView *hit = [window hitTest:CGPointMake(CGRectGetMidX(visible), CGRectGetMidY(visible)) withEvent:nil];
        BOOL hitVisible = hit == view || [hit isDescendantOfView:view];
        BOOL safe = haoge_springtwelve_appcleaner_policyInteraction(YES, hitVisible, YES, YES, NO, NO, NO,
            original.size.width * original.size.height, visible.size.width * visible.size.height);
        if (!safe) haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagOccluded);
        return safe;
    } @catch (__unused NSException *exception) { return NO; }
}
BOOL haoge_springtwelve_appcleaner_ownerSafe(UIViewController *owner) {
    if (!haoge_springtwelve_appcleaner_active() || ![owner isKindOfClass:UIViewController.class] ||
        !haoge_springtwelve_appcleaner_lifecycleAllows(owner)) return NO;
    @try {
        if (!owner.isViewLoaded) return NO;
        NSUInteger depth = 0;
        for (UIViewController *current = owner; current; current = current.parentViewController) {
            if (++depth > 32 || current.isBeingPresented || current.isBeingDismissed ||
                current.isMovingToParentViewController || current.isMovingFromParentViewController ||
                current.transitionCoordinator || current.presentedViewController) return NO;
        }
        UIView *view = owner.view;
        if (!haoge_springtwelve_appcleaner_cardSafe(view, nil)) return NO;
        id value = haoge_springtwelve_appcleaner_object(owner, "visibleItemContainers");
        NSArray *cards = haoge_springtwelve_appcleaner_snapshot([value isKindOfClass:NSDictionary.class] ? [value allValues] : value);
        if (!cards.count) return NO;
        UIWindow *window = view.window;
        CGFloat width = window.bounds.size.width, height = window.bounds.size.height;
        if (!isfinite(width) || !isfinite(height) || width <= 0 || height <= 0) return NO;
        BOOL centered = NO;
        for (id candidate in cards) {
            if (![candidate isKindOfClass:UIView.class]) return NO;
            UIView *card = candidate;
            if (card.window != window || card.hidden || card.alpha < 0.95) continue;
            CGRect frame = [card convertRect:card.bounds toView:window];
            if (!haoge_springtwelve_appcleaner_finiteRect(frame)) return NO;
            CGFloat ratio = frame.size.width / width;
            if (ratio > 0.73) return NO; // Still reject expanded/fullscreen transitions.
            BOOL overview = haoge_springtwelve_appcleaner_policyOverviewCard(width, height,
                frame.origin.x, frame.origin.y, frame.size.width, frame.size.height);
            // A neighbour may be clipped or hit-test to the foreground card. Do not
            // require EVERY overlapping card to be unoccluded. One independently
            // safe foreground card is required; global scroll/transition checks above remain.
            BOOL safe = overview && haoge_springtwelve_appcleaner_cardSafe(card, nil);
            centered = haoge_springtwelve_appcleaner_policyAccumulateFront(centered, overview, safe);
        }
        haoge_springtwelve_appcleaner_note(centered ? HaogeSpringTwelveAppCleanerDiagFrontSafe :
            HaogeSpringTwelveAppCleanerDiagNoFront);
        return centered;
    } @catch (__unused NSException *exception) { return NO; }
}
