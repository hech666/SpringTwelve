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

# AppData settings are hosted in the existing collection preference bundle.
APPDATA_ADDON = ../Addons/HaogeSpringTwelveAppData
APPDATA_PREF_CLASSES = $(wildcard $(APPDATA_ADDON)/AppDataPrefs/Classes/*.m $(APPDATA_ADDON)/AppDataPrefs/Classes/Cells/*.m $(APPDATA_ADDON)/AppDataPrefs/Classes/Controllers/*.m)
HaogeSpringTwelvePrefs_FILES += $(APPDATA_ADDON)/AppDataPrefs/ADPreferencesController.m $(APPDATA_ADDON)/AppData/Classes/Helpers/ADSettings.m $(APPDATA_ADDON)/AppData/Classes/Helpers/ADAppearance.m $(APPDATA_ADDON)/AppData/Classes/Helpers/ADHelper.m $(APPDATA_PREF_CLASSES)
HaogeSpringTwelvePrefs_CFLAGS += -I$(APPDATA_ADDON)/AppData -I$(APPDATA_ADDON)/AppData/Classes/Helpers -I$(APPDATA_ADDON)/AppDataPrefs -I$(APPDATA_ADDON)/AppDataPrefs/Classes -I$(APPDATA_ADDON)/AppDataPrefs/Classes/Cells -I$(APPDATA_ADDON)/AppDataPrefs/Classes/Controllers
$(foreach source,$(APPDATA_ADDON)/AppDataPrefs/ADPreferencesController.m $(APPDATA_ADDON)/AppData/Classes/Helpers/ADSettings.m $(APPDATA_ADDON)/AppData/Classes/Helpers/ADAppearance.m $(APPDATA_ADDON)/AppData/Classes/Helpers/ADHelper.m $(APPDATA_PREF_CLASSES),$(eval $(source)_CFLAGS += -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -Wall -Wextra))

include $(THEOS_MAKE_PATH)/bundle.mk

# The Kayoko controller loads this plist by name from the shared prefs bundle.
after-HaogeSpringTwelvePrefs-stage::
	cp ../Addons/HaogeSpringTwelveKayoko/Preferences/Resources/Kayoko.plist $(THEOS_STAGING_DIR)$(HaogeSpringTwelvePrefs_INSTALL_PATH)/HaogeSpringTwelvePrefs.bundle/
	cp ../Addons/HaogeSpringTwelveAppData/AppDataPrefs/Resources/AppData@2x.png ../Addons/HaogeSpringTwelveAppData/AppDataPrefs/Resources/AppData@3x.png $(THEOS_STAGING_DIR)$(HaogeSpringTwelvePrefs_INSTALL_PATH)/HaogeSpringTwelvePrefs.bundle/
