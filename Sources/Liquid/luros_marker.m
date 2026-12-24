#import <Foundation/Foundation.h>
#import <os/log.h>

// 加载标记：供 Luros 的 luros_package_confirm_loaded 在 SpringBoard 中确认已加载。
#ifndef LUROS_BUILD_ID
#define LUROS_BUILD_ID "local"
#endif

__attribute__((constructor)) static void LurosLiquidEffectMarker(void) {
    os_log_t log = os_log_create("com.axs.home-backdrop-glass-test", "loaded");
    os_log(log, "LurosLoaded %{public}s", LUROS_BUILD_ID);
}
