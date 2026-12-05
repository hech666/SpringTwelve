/* Host-only C protocol tests; no Darwin APIs or iOS code is executed. */
#include "../Sources/HaogeWeChatDirectProtocol.h"
#include <inttypes.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>

static unsigned haoge_checks;
#define CHECK(expr) do { ++haoge_checks; if (!(expr)) { \
    fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #expr); \
    exit(EXIT_FAILURE); } } while (0)

static void haoge_reject(uint64_t packet) {
    uint32_t pid = 123;
    uint64_t session = UINT64_C(456);
    unsigned status = 789;
    CHECK(!haoge_wechat_direct_unpack(packet, &pid, &session, &status));
    CHECK(pid == 123 && session == UINT64_C(456) && status == 789);
    CHECK(!haoge_wechat_direct_unpack(packet, NULL, NULL, NULL));
}

int main(void) {
    const uint32_t pids[] = {1U, 2U, 501U, (uint32_t)INT32_MAX};
    const uint32_t nonces[] = {1U, 2U, 0x20000000U, 0x3fffffffU};
    const unsigned invalid_status[] = {0U, 3U, 4U, 255U, UINT_MAX};
    uint64_t sessions[16];
    size_t count = 0;
    _Static_assert(sizeof(uint64_t) == 8, "64-bit wire packet");
    CHECK(HAOGE_WECHAT_DIRECT_HEARTBEAT_SECONDS > 0);
    CHECK(HAOGE_WECHAT_DIRECT_LEASE_SECONDS > HAOGE_WECHAT_DIRECT_HEARTBEAT_SECONDS);
    CHECK(HAOGE_WECHAT_DIRECT_SETTLE_SECONDS > 0);
    CHECK(HaogeWeChatDirectWireActive == 1 && HaogeWeChatDirectWireStopped == 2);

    for (size_t i = 0; i < sizeof(pids) / sizeof(pids[0]); ++i) {
        for (size_t j = 0; j < sizeof(nonces) / sizeof(nonces[0]); ++j) {
            uint64_t active = haoge_wechat_direct_packet(pids[i], nonces[j], HaogeWeChatDirectWireActive);
            uint64_t stop = haoge_wechat_direct_packet(pids[i], nonces[j], HaogeWeChatDirectWireStopped);
            uint64_t expected = ((uint64_t)pids[i] << 32) | ((uint64_t)nonces[j] << 2);
            CHECK(active == (expected | UINT64_C(1)));
            CHECK(stop == (expected | UINT64_C(2)) && stop != active);
            for (unsigned state = 1; state <= 2; ++state) {
                uint32_t pid = 0;
                uint64_t session = 0;
                unsigned status = 0;
                uint64_t packet = state == 1 ? active : stop;
                CHECK(haoge_wechat_direct_unpack(packet, &pid, &session, &status));
                CHECK(pid == pids[i] && session == expected && status == state);
                CHECK(haoge_wechat_direct_unpack(packet, NULL, NULL, NULL));
                CHECK(haoge_wechat_direct_unpack(packet, &pid, NULL, NULL));
                CHECK(haoge_wechat_direct_unpack(packet, NULL, &session, NULL));
                CHECK(haoge_wechat_direct_unpack(packet, NULL, NULL, &status));
            }
            /* ACTIVE and STOP normalize to the same owner session. */
            CHECK((active & ~UINT64_C(3)) == (stop & ~UINT64_C(3)));
            for (size_t k = 0; k < count; ++k) CHECK(sessions[k] != expected);
            sessions[count++] = expected; /* Different PID or nonce cannot own its STOP. */
            haoge_reject(expected);       /* reserved status 0 */
            haoge_reject(expected | UINT64_C(3)); /* reserved status 3 */
        }
    }
    CHECK(haoge_wechat_direct_packet(1, 1, 1) == UINT64_C(0x100000005));
    CHECK(haoge_wechat_direct_packet(INT32_MAX, 0x3fffffffU, 2) == UINT64_C(0x7ffffffffffffffe));
    for (unsigned status = 1; status <= 2; ++status) {
        CHECK(haoge_wechat_direct_packet(0, 1, status) == 0);
        CHECK(haoge_wechat_direct_packet(0x80000000U, 1, status) == 0);
        CHECK(haoge_wechat_direct_packet(UINT32_MAX, 1, status) == 0);
        CHECK(haoge_wechat_direct_packet(1, 0, status) == 0);
        CHECK(haoge_wechat_direct_packet(1, 0x40000000U, status) == 0);
        CHECK(haoge_wechat_direct_packet(1, UINT32_MAX, status) == 0);
        haoge_reject(status); /* zero PID and nonce */
        haoge_reject((UINT64_C(1) << 32) | status); /* zero nonce */
        haoge_reject(UINT64_C(4) | status); /* zero PID */
        haoge_reject((UINT64_C(0x80000000) << 32) | UINT64_C(4) | status);
        haoge_reject((UINT64_C(0xffffffff) << 32) | UINT64_C(4) | status);
    }
    for (size_t i = 0; i < sizeof(invalid_status) / sizeof(invalid_status[0]); ++i)
        CHECK(haoge_wechat_direct_packet(501, 1, invalid_status[i]) == 0);
    haoge_reject(0);
    haoge_reject(UINT64_MAX);
    printf("PASS WeChat direct protocol: %u C checks (host-only, not iOS/device validation)\n", haoge_checks);
    return EXIT_SUCCESS;
}
