# Addon source manifest only: include BEFORE the future host's tweak.mk / bundle.mk.
# This fragment creates NO target, package, filter, subproject, CI, or install action.
# Keep this entire `source` tree under e.g. Addons/HaogeSpringTwelveTouchFlow/.
HaogeSpringTwelveTouchFlow_ADDON_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
HaogeSpringTwelveTouchFlow_SHARED_FILES := \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowActionCatalog.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowPanelModel.m
HaogeSpringTwelveTouchFlow_RUNTIME_FILES := \
  $(HaogeSpringTwelveTouchFlow_SHARED_FILES) \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Hooks/HaogeSpringTwelveTouchFlowBootstrap.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Hooks/HaogeSpringTwelveTouchFlowHooks.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowConfig.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowGestures.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowActions.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowExtendedActions.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources/HaogeSpringTwelveTouchFlowPanel.m
HaogeSpringTwelveTouchFlow_PREFERENCES_FILES := \
  $(HaogeSpringTwelveTouchFlow_SHARED_FILES) \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Preferences/HaogeSpringTwelveTouchFlowRootListController.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Preferences/HaogeSpringTwelveTouchFlowBindingController.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Preferences/HaogeSpringTwelveTouchFlowPanelSettings.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Preferences/HaogeSpringTwelveTouchFlowActionPickerController.m \
  $(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Preferences/HaogeSpringTwelveTouchFlowStorage.m
HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS := \
  -I$(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Headers \
  -I$(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Sources \
  -I$(HaogeSpringTwelveTouchFlow_ADDON_DIR)/Preferences

# Future integration EXAMPLE (replace target placeholders; do not apply to host 83):
# FUTURE_RUNTIME_FILES += $(HaogeSpringTwelveTouchFlow_RUNTIME_FILES)
# FUTURE_RUNTIME_CFLAGS += -fobjc-arc $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)
# FUTURE_RUNTIME_FRAMEWORKS += UIKit Foundation CoreFoundation QuartzCore
# FUTURE_RUNTIME_LIBRARIES += substrate
# FUTURE_PREFS_FILES += $(HaogeSpringTwelveTouchFlow_PREFERENCES_FILES)
# FUTURE_PREFS_CFLAGS += -fobjc-arc $(HaogeSpringTwelveTouchFlow_INCLUDE_FLAGS)
# FUTURE_PREFS_FRAMEWORKS += UIKit Foundation CoreFoundation
# FUTURE_PREFS_PRIVATE_FRAMEWORKS += Preferences
# Hooks/*.m MUST be explicitly included; an old Hooks/*.xm wildcard will miss them.
# Preferences must NOT compile Config/Gestures/Actions/ExtendedActions/Panel/Bootstrap/Hooks.
# Link the two SHARED_FILES once in each separate target, never twice within one target.
# No SDK, ARCHS, scheme, deployment target, version, or package settings are chosen here.
# Future SpringBoard host startup calls haoge_springtwelve_touchflow_bootstrap();
# Future host Preferences detail uses HaogeSpringTwelveTouchFlowRootListController.
