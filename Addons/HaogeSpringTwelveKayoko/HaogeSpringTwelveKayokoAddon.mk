# Experimental single-library integration: preserve runtime process guards in source.
HAOGE_KAYOKO_ROOT := $(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko
HaogeSpringTwelveKayoko_RUNTIME_FILES = $(wildcard $(HAOGE_KAYOKO_ROOT)/Tweak/Core/*.m $(HAOGE_KAYOKO_ROOT)/Tweak/Core/Views/*.m $(HAOGE_KAYOKO_ROOT)/Tweak/Helper/*.m $(HAOGE_KAYOKO_ROOT)/Manager/*.m $(HAOGE_KAYOKO_ROOT)/Utils/*.m)
HaogeSpringTwelveKayoko_INCLUDE_FLAGS = -I$(HAOGE_KAYOKO_ROOT)/Tweak/Core -I$(HAOGE_KAYOKO_ROOT)/Tweak/Core/Views -I$(HAOGE_KAYOKO_ROOT)/Tweak/Helper -I$(HAOGE_KAYOKO_ROOT)/Manager -I$(HAOGE_KAYOKO_ROOT)/Utils -I$(HAOGE_KAYOKO_ROOT)/Preferences -I$(HAOGE_KAYOKO_ROOT)/include
HaogeSpringTwelveKayoko_RUNTIME_SUBPROJECTS =
