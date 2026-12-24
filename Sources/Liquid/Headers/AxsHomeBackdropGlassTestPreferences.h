#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct {
    BOOL enabled;
    BOOL dockEnabled;
    BOOL quickActionsEnabled;
    BOOL bannerEnabled;
    BOOL searchPillEnabled;
    BOOL widgetEnabled;
    BOOL folderEnabled;
    BOOL dynamicIslandEnabled;
    BOOL dynamicIslandGlowEnabled;
    BOOL volumeHUDEnabled;
    BOOL appDataPanelEnabled;
    BOOL touchFlowPanelEnabled;
    CGFloat refractionThickness;
    CGFloat dispersion;
    CGFloat blur;
} AxsHomeBackdropGlassTestSettings;

FOUNDATION_EXPORT AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestCurrentSettings(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestStartPreferenceObserver(void);

NS_ASSUME_NONNULL_END
