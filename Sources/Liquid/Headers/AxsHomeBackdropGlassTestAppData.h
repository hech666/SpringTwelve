#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Refresh all currently attached AppData panel glass instances. Main thread only. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestAppDataRefresh(void);
/* Generic UIVisualEffectView panel host, reusing the AppData panel glass path. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestPanelGlassApplyHost(UIVisualEffectView *host);
/* Gesture (TouchFlow) panel host; gated by the touchFlowPanelEnabled switch. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestPanelGlassApplyGesture(UIVisualEffectView *host);

NS_ASSUME_NONNULL_END