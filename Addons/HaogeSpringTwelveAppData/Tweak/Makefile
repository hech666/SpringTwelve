ARCHS = arm64e
include ../../../HaogeSpringTwelveBuild.mk
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AppData
AD_APPDATA_ROOT := $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveAppData
AD_APPDATA_FILES := $(shell rg --files $(AD_APPDATA_ROOT)/AppData/Classes $(AD_APPDATA_ROOT)/AppData/Vendors -g '*.m')
AD_APPDATA_INCLUDE_DIRS := $(sort $(dir $(shell rg --files $(AD_APPDATA_ROOT)/AppData/Classes $(AD_APPDATA_ROOT)/AppData/Vendors)))
AppData_FILES = $(AD_APPDATA_ROOT)/AppData/AppData.xm $(AD_APPDATA_FILES)
AppData_CFLAGS = -fobjc-arc -Wno-error -include $(AD_APPDATA_ROOT)/BuildPrefix.pch $(addprefix -I,$(AD_APPDATA_INCLUDE_DIRS)) -I$(AD_APPDATA_ROOT)/AppData -I$(THEOS)/include
AppData_CCFLAGS = -std=gnu++14
AppData_FRAMEWORKS = UIKit Foundation QuartzCore CoreGraphics CoreLocation PhotosUI ImageIO
AppData_PRIVATE_FRAMEWORKS = CoreServices
AppData_LIBRARIES = z
include $(THEOS_MAKE_PATH)/tweak.mk

after-AppData-stage::
	mkdir -p "$(THEOS_STAGING_DIR)/Library/Application Support/AppData"
	cp -a "$(AD_APPDATA_ROOT)/layout/Library/Application Support/AppData/Resources.bundle" "$(THEOS_STAGING_DIR)/Library/Application Support/AppData/"
	mkdir -p "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries"
	cp "$(AD_APPDATA_ROOT)/layout/Library/MobileSubstrate/DynamicLibraries/AppData.plist" "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/AppData.plist"
