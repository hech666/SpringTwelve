ARCHS = arm64e
include ../../../../HaogeSpringTwelveBuild.mk
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = KayokoHelper
KayokoHelper_FILES = KayokoHelper.m ../../Manager/PasteboardManager.m ../../Manager/PasteboardItem.m ../../Manager/KayokoClipboardExecutor.m ../../Manager/KayokoHistoryStore.m ../../Utils/ImageUtil.m
KayokoHelper_CFLAGS = -fobjc-arc -DTHEOS_LEAN_AND_MEAN -I$(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/include
KayokoHelper_FRAMEWORKS = UIKit
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  KayokoHelper_LIBRARIES += roothide sandy
  KayokoHelper_LDFLAGS += -L$(THEOS_PROJECT_DIR)/Addons/HaogeSpringTwelveKayoko/lib
endif

include $(THEOS_MAKE_PATH)/tweak.mk
