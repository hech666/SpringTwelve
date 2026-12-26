ARCHS = arm64e
include ../../HaogeSpringTwelveBuild.mk
include $(THEOS)/makefiles/common.mk
TOOL_NAME = kayokod
kayokod_FILES = KayokoDaemon.m
kayokod_CFLAGS = -fobjc-arc -DTHEOS_LEAN_AND_MEAN -I$(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/Preferences
kayokod_FRAMEWORKS = Foundation
kayokod_CODESIGN_FLAGS = -Sentitlements.plist
kayokod_INSTALL_PATH = /usr/libexec
ifeq ($(FINALPACKAGE),1)
kayokod_CFLAGS += -Oz -g0 -flto
kayokod_LDFLAGS += -flto -Wl,-dead_strip
endif

include $(THEOS_MAKE_PATH)/tool.mk

after-kayokod-stage::
	mkdir -p $(THEOS_STAGING_DIR)/Library/LaunchDaemons $(THEOS_STAGING_DIR)/Library/libSandy
	cp $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/layout/Library/LaunchDaemons/codes.aurora.kayokod.plist $(THEOS_STAGING_DIR)/Library/LaunchDaemons/
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
	plutil -replace Program -string $(THEOS_PACKAGE_INSTALL_PREFIX)/usr/libexec/kayokod $(THEOS_STAGING_DIR)/Library/LaunchDaemons/codes.aurora.kayokod.plist
endif
	cp $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/layout/Library/libSandy/Kayoko.plist $(THEOS_STAGING_DIR)/Library/libSandy/
	mkdir -p $(THEOS_STAGING_DIR)/usr/share/doc/com.haoge.springtwelve
	cp $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/COPYING $(THEOS_STAGING_DIR)/usr/share/doc/com.haoge.springtwelve/Kayoko-COPYING
	cp $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/UPSTREAM-README.md $(THEOS_STAGING_DIR)/usr/share/doc/com.haoge.springtwelve/Kayoko-UPSTREAM-README.md
