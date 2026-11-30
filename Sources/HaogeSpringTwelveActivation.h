#pragma once

#ifdef __cplusplus
extern "C" {
#endif
// Called by the collection's constructor; this module has no constructor of its own.
__attribute__((visibility("default")))
void haoge_springtwelve_activation_start(void);
#ifdef __cplusplus
}
#endif

// Kept in one place so portable host mocks exercise the production decisions.
#ifdef HAOGE_SPRINGTWELVE_ACTIVATION_INTERNAL
#include <stddef.h>
#include <string.h>

enum HaogeSpringTwelveActivationProcess {
    HaogeSpringTwelveActivationProcessNone = 0,
    HaogeSpringTwelveActivationProcessSetup,
    HaogeSpringTwelveActivationProcessSpringBoard
};

static inline enum HaogeSpringTwelveActivationProcess
haoge_springtwelve_activation_process_kind(const char *name) {
    if (name && strcmp(name, "Setup") == 0)
        return HaogeSpringTwelveActivationProcessSetup;
    if (name && strcmp(name, "SpringBoard") == 0)
        return HaogeSpringTwelveActivationProcessSpringBoard;
    return HaogeSpringTwelveActivationProcessNone;
}

static inline int haoge_springtwelve_activation_signature_parts_match(
    size_t count, const char *result, const char *receiver, const char *command,
    const char *argument, const char *expectedResult, const char *expectedArgument) {
    return count == 3 && result && receiver && command && argument &&
        expectedResult && expectedArgument && strcmp(result, expectedResult) == 0 &&
        strcmp(receiver, "@") == 0 && strcmp(command, ":") == 0 &&
        strcmp(argument, expectedArgument) == 0;
}

// Inputs are UTF-8 after Foundation normalization, not substring/pattern matches.
static inline int haoge_springtwelve_activation_text_matches(
    const char *normalized, const char *localizedLowercase) {
    if (!normalized || !*normalized) return 0;
    // A missing localization may return its key. That is not activation wording.
    if (localizedLowercase && *localizedLowercase &&
        strcmp(localizedLowercase, "activation_required") != 0 &&
        strcmp(normalized, localizedLowercase) == 0) return 1;
    return strcmp(normalized, "需要激活") == 0 ||
        strcmp(normalized, "需要啟用") == 0 ||
        strcmp(normalized, "activation required") == 0 ||
        strcmp(normalized, "activation is required") == 0;
}

static inline int haoge_springtwelve_activation_close_title_matches(
    const char *lowercaseTitle) {
    return lowercaseTitle && (strcmp(lowercaseTitle, "关闭") == 0 ||
        strcmp(lowercaseTitle, "關閉") == 0 || strcmp(lowercaseTitle, "close") == 0);
}

static inline int haoge_springtwelve_activation_should_skip_setup(
    int enabled, const void *requested, const void *updateFinished) {
    return enabled && updateFinished && requested == updateFinished;
}

static inline int haoge_springtwelve_activation_should_dismiss(
    int enabled, size_t actionCount, int activationText, int visible,
    int dismissing, int pending, int closeTitle, int actionEnabled, int signature) {
    return enabled && actionCount == 1 && activationText && visible && !dismissing &&
        !pending && closeTitle && actionEnabled && signature;
}
#endif
