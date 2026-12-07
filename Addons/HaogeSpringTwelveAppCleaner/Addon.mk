# Source manifest only; this addon is part of the host dylib (no new target/package).
HaogeSpringTwelveAppCleaner_ADDON_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
HaogeSpringTwelveAppCleaner_RUNTIME_FILES := \
  $(HaogeSpringTwelveAppCleaner_ADDON_DIR)/Sources/HaogeSpringTwelveAppCleanerRuntime.m \
  $(HaogeSpringTwelveAppCleaner_ADDON_DIR)/Sources/HaogeSpringTwelveAppCleanerLockStore.m \
  $(HaogeSpringTwelveAppCleaner_ADDON_DIR)/Sources/HaogeSpringTwelveAppCleanerUI.m \
  $(HaogeSpringTwelveAppCleaner_ADDON_DIR)/Sources/HaogeSpringTwelveAppCleanerSafety.m
HaogeSpringTwelveAppCleaner_INCLUDE_FLAGS := \
  -I$(HaogeSpringTwelveAppCleaner_ADDON_DIR)/Headers \
  -I$(HaogeSpringTwelveAppCleaner_ADDON_DIR)/Sources
# Host supplies -fobjc-arc, Sources include path, Foundation/UIKit/QuartzCore, substrate.
# Host explicitly calls haoge_springtwelve_appcleaner_bootstrap(); no constructor here.
