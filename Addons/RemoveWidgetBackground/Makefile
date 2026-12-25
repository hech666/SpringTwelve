include ../../HaogeSpringTwelveBuild.mk
THEOS_PACKAGE_SCHEME ?= roothide
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = RemoveWidgetBackground
RemoveWidgetBackground_FILES = RemoveWidgetBackground.x
RemoveWidgetBackground_CFLAGS = -fobjc-arc -fblocks
RemoveWidgetBackground_FRAMEWORKS = UIKit Foundation CoreFoundation
RemoveWidgetBackground_LIBRARIES = substrate
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  RemoveWidgetBackground_LIBRARIES += roothide
endif

include $(THEOS_MAKE_PATH)/tweak.mk
