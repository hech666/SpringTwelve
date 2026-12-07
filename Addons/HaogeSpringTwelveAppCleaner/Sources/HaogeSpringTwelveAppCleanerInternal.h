#pragma once
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "HaogeSpringTwelveAppCleanerPolicy.h"
@class CAEmitterLayer;

typedef NS_ENUM(NSUInteger, HaogeSpringTwelveAppCleanerDiagnostic) {
    HaogeSpringTwelveAppCleanerDiagEnabled, HaogeSpringTwelveAppCleanerDiagCardLayout,
    HaogeSpringTwelveAppCleanerDiagControllerLayout, HaogeSpringTwelveAppCleanerDiagWillAppear,
    HaogeSpringTwelveAppCleanerDiagDidAppear, HaogeSpringTwelveAppCleanerDiagWillDisappear,
    HaogeSpringTwelveAppCleanerDiagMissingLifecycle, HaogeSpringTwelveAppCleanerDiagNotAppeared,
    HaogeSpringTwelveAppCleanerDiagScrollBusy, HaogeSpringTwelveAppCleanerDiagGestureBusy,
    HaogeSpringTwelveAppCleanerDiagLayerUnstable, HaogeSpringTwelveAppCleanerDiagOccluded,
    HaogeSpringTwelveAppCleanerDiagNoFront, HaogeSpringTwelveAppCleanerDiagFrontSafe,
    HaogeSpringTwelveAppCleanerDiagPanRejected, HaogeSpringTwelveAppCleanerDiagButtonVisible,
    HaogeSpringTwelveAppCleanerDiagCount
};
void haoge_springtwelve_appcleaner_note(HaogeSpringTwelveAppCleanerDiagnostic code);

FOUNDATION_EXPORT NSString *const haoge_springtwelve_appcleaner_stateChanged;
BOOL haoge_springtwelve_appcleaner_validIdentifier(id value);
BOOL haoge_springtwelve_appcleaner_active(void); // main thread only; checks live host snapshot
NSUInteger haoge_springtwelve_appcleaner_generation(void);
id haoge_springtwelve_appcleaner_object(id object, const char *name);
NSArray *haoge_springtwelve_appcleaner_snapshot(id value);
NSArray<NSString *> *haoge_springtwelve_appcleaner_identifiers(id layout);
BOOL haoge_springtwelve_appcleaner_canClean(id owner);
BOOL haoge_springtwelve_appcleaner_ownerSafe(UIViewController *owner);
BOOL haoge_springtwelve_appcleaner_cardSafe(UIView *view, UIGestureRecognizer *allowed);
BOOL haoge_springtwelve_appcleaner_lifecycleAllows(UIViewController *owner);
void haoge_springtwelve_appcleaner_clean(id owner);
void haoge_springtwelve_appcleaner_refreshTracked(void);
void haoge_springtwelve_appcleaner_trackCard(UIView *view);
void haoge_springtwelve_appcleaner_trackController(UIViewController *controller);

@interface HaogeSpringTwelveAppCleanerLockStore : NSObject {
@private
    NSMutableSet<NSString *> *haoge_springtwelve_appcleaner_locked;
    NSString *haoge_springtwelve_appcleaner_path;
    BOOL haoge_springtwelve_appcleaner_healthy;
}
+ (instancetype)haoge_springtwelve_appcleaner_shared;
- (BOOL)haoge_springtwelve_appcleaner_ready;
- (BOOL)haoge_springtwelve_appcleaner_locked:(NSString *)identifier;
- (BOOL)haoge_springtwelve_appcleaner_toggle:(NSArray<NSString *> *)identifiers;
@end

@interface HaogeSpringTwelveAppCleanerCard : NSObject <UIGestureRecognizerDelegate> {
@public
    __weak UIView *haoge_springtwelve_appcleaner_view;
    __weak UIImageView *haoge_springtwelve_appcleaner_icon;
    __weak UIPanGestureRecognizer *haoge_springtwelve_appcleaner_pan;
    NSArray<NSString *> *haoge_springtwelve_appcleaner_beganIdentifiers;
    BOOL haoge_springtwelve_appcleaner_armed;
    NSUInteger haoge_springtwelve_appcleaner_beganEpoch;
}
- (void)haoge_springtwelve_appcleaner_refresh;
- (void)haoge_springtwelve_appcleaner_pull:(UIPanGestureRecognizer *)pan;
@end

@interface HaogeSpringTwelveAppCleanerButton : UIButton {
@public
    __weak id haoge_springtwelve_appcleaner_owner;
    CAEmitterLayer *haoge_springtwelve_appcleaner_emitter;
    NSUInteger haoge_springtwelve_appcleaner_actionToken;
    BOOL haoge_springtwelve_appcleaner_busy;
}
- (void)haoge_springtwelve_appcleaner_cancel;
- (void)haoge_springtwelve_appcleaner_press;
- (void)haoge_springtwelve_appcleaner_release;
- (void)haoge_springtwelve_appcleaner_tap;
@end

@interface HaogeSpringTwelveAppCleanerController : NSObject {
@public
    __weak UIViewController *haoge_springtwelve_appcleaner_controller;
    __weak HaogeSpringTwelveAppCleanerButton *haoge_springtwelve_appcleaner_button;
    BOOL haoge_springtwelve_appcleaner_exiting;
}
- (void)haoge_springtwelve_appcleaner_refresh;
- (void)haoge_springtwelve_appcleaner_hide;
@end
