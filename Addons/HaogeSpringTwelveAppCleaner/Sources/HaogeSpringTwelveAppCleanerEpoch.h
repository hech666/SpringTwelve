#pragma once
#include <stdatomic.h>
#include <stdint.h>
typedef struct { atomic_uint_fast64_t value; } HaogeSpringTwelveAppCleanerEpoch;
static inline uint64_t haoge_springtwelve_appcleaner_epochRead(HaogeSpringTwelveAppCleanerEpoch *epoch) {
    return atomic_load_explicit(&epoch->value, memory_order_acquire);
}
static inline void haoge_springtwelve_appcleaner_epochInvalidate(HaogeSpringTwelveAppCleanerEpoch *epoch) {
    atomic_fetch_add_explicit(&epoch->value, 1, memory_order_acq_rel);
}
