include HaogeSpringTwelveBuild.mk
THEOS_PACKAGE_SCHEME ?= roothide
INSTALL_TARGET_PROCESSES = SpringBoard MobilePhone

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HaogeSpringTwelve
# Main injection remains unchanged; the WeChat-only probe is an isolated subproject.
include Addons/HaogeSpringTwelveKayoko/HaogeSpringTwelveKayokoAddon.mk
include Addons/HaogeSpringTwelveAppData/HaogeSpringTwelveAppDataAddon.mk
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
# Size tuning is scoped to the new guards; old recorder and UI flags stay intact.
HAOGE_SPRINGTWELVE_GUARD_OPT ?= z
ifneq ($(filter s z,$(HAOGE_SPRINGTWELVE_GUARD_OPT)),$(HAOGE_SPRINGTWELVE_GUARD_OPT))
$(error HAOGE_SPRINGTWELVE_GUARD_OPT must be s or z)
endif
# Keep runtime ABI validation and Objective-C exception cleanup in both variants.
Sources/HaogeSpringTwelveSettingsGuards.m_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror -O$(HAOGE_SPRINGTWELVE_GUARD_OPT)
Sources/HaogeSpringTwelveActivation.m_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror -O$(HAOGE_SPRINGTWELVE_GUARD_OPT)
# The battery device-info module remains inside this same injection target.
$(foreach source,$(wildcard Sources/HaogeSpringTwelveBattery*.m),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra -Werror))
HaogeSpringTwelve_FRAMEWORKS = UIKit QuartzCore CoreGraphics CoreFoundation Foundation AVFoundation CoreTelephony Contacts CallKit CoreMedia Photos Accelerate Security WebKit AudioToolbox CoreImage NaturalLanguage
HaogeSpringTwelve_LIBRARIES = substrate
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  HaogeSpringTwelve_LIBRARIES += roothide sandy
  HaogeSpringTwelve_LDFLAGS += -L$(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/lib
endif

# TouchFlow remains a source addon inside the existing dylib, not a second package.
include Addons/HaogeSpringTwelveTouchFlow/HaogeSpringTwelveTouchFlowAddon.mk
HaogeSpringTwelve_FILES += $(HaogeSpringTwelveTouchFlow_RUNTIME_FILES)
HaogeSpringTwelve_CFLAGS += $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)
$(foreach source,$(HaogeSpringTwelveTouchFlow_RUNTIME_FILES),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra))

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += HaogeSpringTwelvePrefs PowerHelper HaogeRealtimeHelper HaogeWeChatDirect Addons/HaogeSpringTwelveKayoko/Daemon $(HaogeSpringTwelveAppData_RUNTIME_SUBPROJECTS)
include $(THEOS_MAKE_PATH)/aggregate.mk
