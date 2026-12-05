#pragma once
#include <stdbool.h>
#include <stdint.h>

// Only event hints cross this channel. No names, numbers, UUIDs or audio.
// The receiving SpringBoard validates the live PID and retains final authority.
#define HAOGE_WECHAT_DIRECT_EVENT "com.haoge.springtwelve.wechat-direct.event"
#define HAOGE_WECHAT_DIRECT_ENABLED "com.haoge.springtwelve.wechat-direct.enabled"
#define HAOGE_WECHAT_DIRECT_HELLO "com.haoge.springtwelve.wechat-direct.loaded"
#define HAOGE_WECHAT_DIRECT_HEARTBEAT_SECONDS 2
#define HAOGE_WECHAT_DIRECT_LEASE_SECONDS 8
#define HAOGE_WECHAT_DIRECT_SETTLE_SECONDS 1

enum HaogeWeChatDirectWireStatus {
    HaogeWeChatDirectWireActive = 1,
    HaogeWeChatDirectWireStopped = 2
};
static inline uint64_t haoge_wechat_direct_packet(uint32_t pid, uint32_t nonce, unsigned status) {
    if (!pid || pid > INT32_MAX || !nonce || nonce > 0x3fffffffU ||
        (status != HaogeWeChatDirectWireActive && status != HaogeWeChatDirectWireStopped)) return 0;
    return ((uint64_t)pid << 32) | ((uint64_t)nonce << 2) | status;
}
static inline bool haoge_wechat_direct_unpack(uint64_t packet, uint32_t *pid, uint64_t *session, unsigned *status) {
    uint32_t p = (uint32_t)(packet >> 32), n = (uint32_t)packet >> 2;
    unsigned s = (unsigned)(packet & 3U);
    if (!p || p > INT32_MAX || !n ||
        (s != HaogeWeChatDirectWireActive && s != HaogeWeChatDirectWireStopped)) return false;
    if (pid) *pid = p;
    if (session) *session = packet & ~UINT64_C(3);
    if (status) *status = s;
    return true;
}
