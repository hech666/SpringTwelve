#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
// Fixed-default remote path recovered from arm64 0x17208/0x176c4.
// Parent must call these on the main thread from its UIAlertController hooks.
FOUNDATION_EXPORT BOOL HaogeSpringTwelveGlassAlertsIsRemoteAlert(UIAlertController *alert);
FOUNDATION_EXPORT BOOL HaogeSpringTwelveGlassAlertsInstallRemote(UIAlertController *alert);
FOUNDATION_EXPORT void HaogeSpringTwelveGlassAlertsRestoreRemote(UIAlertController *alert);
FOUNDATION_EXPORT void HaogeSpringTwelveGlassAlertsLayoutRemote(UIAlertController *alert);
// Call before saved viewWillDisappear: IMP; restore only after disappearance.
FOUNDATION_EXPORT void HaogeSpringTwelveGlassAlertsBeginRemoteDismissal(UIAlertController *alert);
FOUNDATION_EXPORT BOOL HaogeSpringTwelveGlassAlertsRemoteIsDismissing(UIAlertController *alert);
// Parent-owned equivalent of original 0x18a34: restore NiceCaller collection,
// remove only its ordinary overlay association/view, unhide alert.view, set
// alpha=1, and bring alert.view to front. Called before remote installation.
FOUNDATION_EXPORT void HaogeSpringTwelveGlassAlertsRemoveOverlay(UIAlertController *alert);
NS_ASSUME_NONNULL_END
