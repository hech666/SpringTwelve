# AppData sources compiled into the Settings Collection main dylib.
# Keep runtime hooks process-gated; the parent tweak has a broader filter.
HAOGE_APPDATA_ROOT := $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveAppData
HAOGE_APPDATA_FILES := $(shell rg --files $(HAOGE_APPDATA_ROOT)/AppData/Classes $(HAOGE_APPDATA_ROOT)/AppData/Vendors -g '*.m')
HAOGE_APPDATA_INCLUDE_DIRS := $(sort $(dir $(shell rg --files $(HAOGE_APPDATA_ROOT)/AppData/Classes $(HAOGE_APPDATA_ROOT)/AppData/Vendors)))
HAOGE_APPDATA_SOURCE_FILES := $(HAOGE_APPDATA_ROOT)/AppData/AppData.xm $(HAOGE_APPDATA_FILES)
HaogeSpringTwelve_FILES += $(HAOGE_APPDATA_SOURCE_FILES)
HaogeSpringTwelve_FRAMEWORKS += CoreLocation PhotosUI ImageIO
HaogeSpringTwelve_PRIVATE_FRAMEWORKS += CoreServices
HaogeSpringTwelve_LIBRARIES += z
$(foreach source,$(HAOGE_APPDATA_SOURCE_FILES),$(eval $(source)_CFLAGS += -fobjc-arc -include $(HAOGE_APPDATA_ROOT)/BuildPrefix.pch $(addprefix -I,$(HAOGE_APPDATA_INCLUDE_DIRS)) -I$(HAOGE_APPDATA_ROOT)/AppData -Wno-error))

after-HaogeSpringTwelve-stage::
	mkdir -p "$(THEOS_STAGING_DIR)/Library/Application Support/AppData"
	cp -a "$(HAOGE_APPDATA_ROOT)/layout/Library/Application Support/AppData/Resources.bundle" "$(THEOS_STAGING_DIR)/Library/Application Support/AppData/"
