ARCHS = arm64e
include ../../../../HaogeSpringTwelveBuild.mk
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = KayokoCore
KayokoCore_FILES = KayokoCore.m $(wildcard Views/*.m) ../../Manager/PasteboardManager.m ../../Manager/PasteboardItem.m ../../Manager/KayokoClipboardExecutor.m ../../Manager/KayokoHistoryStore.m ../../Utils/ImageUtil.m
KayokoCore_CFLAGS = -fobjc-arc -DTHEOS_LEAN_AND_MEAN
KayokoCore_FRAMEWORKS = UIKit
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
  KayokoCore_LIBRARIES += roothide
endif

include $(THEOS_MAKE_PATH)/tweak.mk
