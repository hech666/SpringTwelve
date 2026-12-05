include ../HaogeSpringTwelveBuild.mk
THEOS_PACKAGE_SCHEME ?= roothide
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HaogeWeChatDirect
HaogeWeChatDirect_FILES = HaogeWeChatDirect.xm
HaogeWeChatDirect_CFLAGS = -fobjc-arc -fblocks -Wall -Wextra -Werror -I../Sources
HaogeWeChatDirect_CCFLAGS = -std=gnu++17
HaogeWeChatDirect_FRAMEWORKS = Foundation CoreFoundation AVFAudio
HaogeWeChatDirect_LOGOS_DEFAULT_GENERATOR = internal
include $(THEOS_MAKE_PATH)/tweak.mk
