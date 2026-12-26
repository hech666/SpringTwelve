include HaogeSpringTwelveBuild.mk
THEOS_PACKAGE_SCHEME ?= roothide
INSTALL_TARGET_PROCESSES = SpringBoard MobilePhone

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HaogeSpringTwelve liquideffectUIKit
# Main injection remains unchanged; the WeChat-only probe is an isolated subproject.
include Addons/HaogeSpringTwelveKayoko/HaogeSpringTwelveKayokoAddon.mk
HaogeSpringTwelve_FILES = $(wildcard Hooks/*.xm Sources/*.m Sources/*.mm) $(wildcard Addons/HaogeSpringTwelveSnapper/Sources/*.m) $(HaogeSpringTwelveKayoko_RUNTIME_FILES)
HaogeSpringTwelve_CFLAGS = -fobjc-arc -DTHEOS_LEAN_AND_MEAN -I$(THEOS)/include -I$(THEOS_PROJECT_DIR)/Sources -I$(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveSnapper/Sources $(HaogeSpringTwelveKayoko_INCLUDE_FLAGS) -g0 -flto
$(foreach source,$(wildcard Addons/HaogeSpringTwelveSnapper/Sources/*.m),$(eval $(source)_CFLAGS += -Wno-error=deprecated-declarations))
HaogeSpringTwelve_LDFLAGS = -flto -Wl,-dead_strip
# Preserve the standalone recorder's visible compatibility warnings, scoped to imported files.
Hooks/HaogeCallRecording.xm_CFLAGS += -Wall -Wextra -Wno-error=deprecated-declarations -Wno-error=unused-parameter
Hooks/HaogeRecordings.xm_CFLAGS += -Wall -Wextra -Wno-error=deprecated-declarations -Wno-error=unused-parameter
Sources/HaogeCallRecorderRecordingAccess.mm_CFLAGS += -Wall -Wextra -Wno-error=deprecated-declarations -Wno-error=unused-parameter
Sources/HaogeCallRecorderWeChatBridge.mm_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror
HaogeSpringTwelve_CCFLAGS = -std=gnu++17
# Imported modules keep their own ownership/exception semantics; recorder flags are unchanged.
Sources/HaogeSpringTwelveMotionX.mm_CFLAGS += -fno-objc-arc -fobjc-exceptions -fcxx-exceptions -fexceptions -fblocks -Wno-unused-parameter
$(foreach source,$(wildcard Sources/HaogeSpringTwelveI27*.mm),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fcxx-exceptions -fexceptions -fblocks))
# Guard builds keep their independent -Os/-Oz test switch.
HAOGE_SPRINGTWELVE_GUARD_OPT ?= z
ifneq ($(filter s z,$(HAOGE_SPRINGTWELVE_GUARD_OPT)),$(HAOGE_SPRINGTWELVE_GUARD_OPT))
$(error HAOGE_SPRINGTWELVE_GUARD_OPT must be s or z)
endif
# Keep runtime ABI validation and Objective-C exception cleanup in both variants.
Sources/Liquid/Sources/AxsWidgetBackgroundRenderer.m_CFLAGS += -fobjc-exceptions -fexceptions
Sources/HaogeSpringTwelveSettingsGuards.m_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror -O$(HAOGE_SPRINGTWELVE_GUARD_OPT)
Sources/HaogeSpringTwelveActivation.m_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror -O$(HAOGE_SPRINGTWELVE_GUARD_OPT)
# The battery device-info module remains inside this same injection target.
$(foreach source,$(wildcard Sources/HaogeSpringTwelveBattery*.m),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror))
HaogeSpringTwelve_FRAMEWORKS = UIKit QuartzCore CoreGraphics CoreFoundation Foundation AVFoundation CoreTelephony Contacts CallKit CoreMedia Photos Accelerate Security WebKit AudioToolbox CoreImage NaturalLanguage
HaogeSpringTwelve_LIBRARIES = substrate
include Addons/HaogeSpringTwelveAppData/HaogeSpringTwelveAppDataAddon.mk
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  HaogeSpringTwelve_LIBRARIES += roothide sandy
  HaogeSpringTwelve_LDFLAGS += -L$(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/lib
endif

# TouchFlow remains a source addon inside the existing dylib, not a second package.
include Addons/HaogeSpringTwelveTouchFlow/HaogeSpringTwelveTouchFlowAddon.mk
HaogeSpringTwelve_FILES += $(HaogeSpringTwelveTouchFlow_RUNTIME_FILES)
HaogeSpringTwelve_CFLAGS += $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)
$(foreach source,$(HaogeSpringTwelveTouchFlow_RUNTIME_FILES),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra))

# Liquid Glass main library: merged into the collection dylib, never a separate liquideffect.dylib.
LIQUID_DIR = Sources/Liquid
HaogeSpringTwelve_FILES += \
    $(LIQUID_DIR)/Hooks/AxsHomeBackdropGlassTestHooks.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestPreferences.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestNativeOverlay.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestAperture.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestApertureGainMap.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestApertureGlow.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestAperturePackageLayers.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestWidget.m \
    $(LIQUID_DIR)/Sources/AxsWidgetBackgroundRenderer.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestFolder.m \
    $(LIQUID_DIR)/Sources/Volume/AxsHomeBackdropGlassTestRh15Volume.m \
    $(LIQUID_DIR)/Sources/Volume/AxsHomeBackdropGlassTestVolumeView.m \
    $(LIQUID_DIR)/Sources/Volume/AxsHomeBackdropGlassTestVolumeAnimations.m \
    $(LIQUID_DIR)/Sources/Native/AxsHomeBackdropGlassTestNativeView.m \
    $(LIQUID_DIR)/Sources/Native/AxsHomeBackdropGlassTestNativeConfiguration.m \
    $(LIQUID_DIR)/Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestAppData.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestTouchFlowPanel.m \
    $(LIQUID_DIR)/luros_marker.m
HAOGE_LIQUID_INCLUDE_FLAGS = -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Headers -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Sources -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Sources/Native -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Sources/Volume -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/PrivateHeaders
HaogeSpringTwelve_CFLAGS += $(HAOGE_LIQUID_INCLUDE_FLAGS) -Wno-unused-parameter -Wno-unused-function -Wno-unused-variable -Wno-deprecated-declarations
HaogeSpringTwelve_FRAMEWORKS += IOSurface
Sources/Liquid/Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m_CFLAGS += -fno-objc-arc

# Liquid Glass UIKit pieces stay in their own dylib with the com.apple.UIKit filter.
liquideffectUIKit_FILES = \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestUIKitEntry.m \
    $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestUIKitPreferences.m \
    $(LIQUID_DIR)/Sources/Keyboard/AxsHomeBackdropGlassTestRh15Keyboard.m \
    $(LIQUID_DIR)/Sources/Controls/AxsHomeBackdropGlassTestUIKitControls.m \
    $(LIQUID_DIR)/Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.m \
    $(LIQUID_DIR)/Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeConfiguration.m \
    $(LIQUID_DIR)/Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m
liquideffectUIKit_CFLAGS = -fobjc-arc -fblocks $(HAOGE_LIQUID_INCLUDE_FLAGS) -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Sources/UIKitNative -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Sources/Keyboard -I$(THEOS_PROJECT_DIR)/$(LIQUID_DIR)/Sources/Controls -Wno-unused-parameter -Wno-unused-function -Wno-unused-variable -Wno-deprecated-declarations
liquideffectUIKit_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics CoreImage QuartzCore
liquideffectUIKit_LIBRARIES = substrate
Sources/Liquid/Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m_CFLAGS += -fno-objc-arc
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  liquideffectUIKit_LIBRARIES += roothide
endif

# Size-optimized release builds. Keep the tested widget, recording and
# mesh paths at their existing optimization level.
ifeq ($(FINALPACKAGE),1)
  HaogeSpringTwelve_CFLAGS += -Oz
  HAOGE_KEEP_OS := Hooks/HaogeCallRecording.xm Hooks/HaogeRecordings.xm $(wildcard Sources/HaogeCallRecorder*.mm Sources/HaogeCallRecorder*.m) \
      $(LIQUID_DIR)/Sources/AxsHomeBackdropGlassTestWidget.m $(LIQUID_DIR)/Sources/AxsWidgetBackgroundRenderer.m \
      $(LIQUID_DIR)/Sources/Native/AxsHomeBackdropGlassTestNativeMesh.m $(LIQUID_DIR)/Sources/UIKitNative/AxsHomeBackdropGlassTestUIKitNativeMesh.m
  $(foreach source,$(HAOGE_KEEP_OS),$(eval $(source)_CFLAGS += -Os))
  liquideffectUIKit_CFLAGS += -Oz -g0 -flto
  liquideffectUIKit_LDFLAGS += -flto -Wl,-dead_strip
endif

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += HaogeSpringTwelvePrefs PowerHelper HaogeRealtimeHelper HaogeWeChatDirect Addons/HaogeSpringTwelveKayoko/Daemon
include $(THEOS_MAKE_PATH)/aggregate.mk
