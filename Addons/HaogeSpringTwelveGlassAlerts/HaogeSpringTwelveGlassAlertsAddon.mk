# Source-only addon: add fixed-default reconstructed glass alerts to this host.
# Included by the existing 5.2.0-89 main Makefile before tweak.mk; no new
# target, package, preference domain, control, filter, CI or installation action.
HaogeSpringTwelveGlassAlerts_ADDON_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
HaogeSpringTwelveGlassAlerts_RUNTIME_FILES := \
  $(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Hooks/HaogeSpringTwelveGlassAlertsBootstrap.m \
  $(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Sources/HaogeSpringTwelveGlassAlertsHooks.m \
  $(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Sources/HaogeSpringTwelveGlassAlertsOverlay.m \
  $(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Sources/HaogeSpringTwelveGlassAlertsRemote.m \
  $(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Sources/HaogeSpringTwelveGlassAlertsShared.m
HaogeSpringTwelveGlassAlerts_INCLUDE_FLAGS := \
  -I$(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Headers \
  -I$(HaogeSpringTwelveGlassAlerts_ADDON_DIR)/Sources
