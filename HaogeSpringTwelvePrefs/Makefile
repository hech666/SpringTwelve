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

# Area-screenshot preference controllers live in the Settings Collection bundle.
HaogeSpringTwelvePrefs_FILES += $(wildcard ../Addons/HaogeSpringTwelveSnapper/Preferences/*.m)
HaogeSpringTwelvePrefs_CFLAGS += -I../Addons/HaogeSpringTwelveSnapper/Preferences
$(foreach source,$(wildcard ../Addons/HaogeSpringTwelveSnapper/Preferences/*.m),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra))


# Kayoko settings run inside the existing Settings Collection preference bundle.
HaogeSpringTwelvePrefs_FILES += ../Addons/HaogeSpringTwelveKayoko/Preferences/HaogeSpringTwelveKayokoPrefsController.m
HaogeSpringTwelvePrefs_CFLAGS += -I../Addons/HaogeSpringTwelveKayoko/Preferences
$(eval ../Addons/HaogeSpringTwelveKayoko/Preferences/HaogeSpringTwelveKayokoPrefsController.m_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra)

ifeq ($(FINALPACKAGE),1)
HaogeSpringTwelvePrefs_CFLAGS += -Oz
endif

include $(THEOS_MAKE_PATH)/bundle.mk

# The Kayoko controller loads this plist by name from the shared prefs bundle.
after-HaogeSpringTwelvePrefs-stage::
	cp ../Addons/HaogeSpringTwelveKayoko/Preferences/Resources/Kayoko.plist $(THEOS_STAGING_DIR)$(HaogeSpringTwelvePrefs_INSTALL_PATH)/HaogeSpringTwelvePrefs.bundle/
