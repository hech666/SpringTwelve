ARCHS = arm64e
include ../HaogeSpringTwelveBuild.mk
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = HaogeSpringTwelvePrefs
HaogeSpringTwelvePrefs_FILES = $(wildcard *.m)
HaogeSpringTwelvePrefs_CFLAGS = -fobjc-arc -I../Sources -g0 -flto
HaogeSpringTwelvePrefs_LDFLAGS = -flto -Wl,-dead_strip
HaogeSpringTwelvePrefs_FRAMEWORKS = UIKit Foundation CoreFoundation
HaogeSpringTwelvePrefs_PRIVATE_FRAMEWORKS = Preferences
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  HaogeSpringTwelvePrefs_LIBRARIES += roothide
endif
HaogeSpringTwelvePrefs_INSTALL_PATH = /Library/PreferenceBundles

include ../Addons/HaogeSpringTwelveTouchFlow/HaogeSpringTwelveTouchFlowAddon.mk
HaogeSpringTwelvePrefs_FILES += $(HaogeSpringTwelveTouchFlow_PREFERENCES_FILES)
HaogeSpringTwelvePrefs_CFLAGS += $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)
$(foreach source,$(HaogeSpringTwelveTouchFlow_PREFERENCES_FILES),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra))

include $(THEOS_MAKE_PATH)/bundle.mk
