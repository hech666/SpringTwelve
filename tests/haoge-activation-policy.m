// Portable C host mocks of the SAME inline helpers used by production.
// No UIKit, Objective-C runtime, Substrate, or dispatch execution is claimed.
#define HAOGE_SPRINGTWELVE_ACTIVATION_INTERNAL 1
#include "../Sources/HaogeSpringTwelveActivation.h"
#include <stdio.h>
#include <stdlib.h>

static unsigned haoge_springtwelve_activation_test_count;
static void haoge_springtwelve_activation_check(int passed, const char *label) {
    ++haoge_springtwelve_activation_test_count;
    if (!passed) {
        fprintf(stderr, "FAIL activation: %s\n", label);
        exit(1);
    }
}

struct HaogeSpringTwelveActivationMockAlert {
    int enabled;
    size_t actionCount;
    const char *normalizedText;
    const char *localizedText;
    int visible;
    int dismissing;
    int pending;
    const char *lowercaseCloseTitle;
    int actionEnabled;
    int signature;
};

static int haoge_springtwelve_activation_mock_check(
    struct HaogeSpringTwelveActivationMockAlert alert) {
    return haoge_springtwelve_activation_should_dismiss(
        alert.enabled, alert.actionCount,
        haoge_springtwelve_activation_text_matches(alert.normalizedText, alert.localizedText),
        alert.visible, alert.dismissing, alert.pending,
        haoge_springtwelve_activation_close_title_matches(alert.lowercaseCloseTitle),
        alert.actionEnabled, alert.signature);
}

int haoge_springtwelve_activation_run_host_tests(void) {
    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_process_kind("Setup") ==
            HaogeSpringTwelveActivationProcessSetup, "exact Setup");
    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_process_kind("SpringBoard") ==
            HaogeSpringTwelveActivationProcessSpringBoard, "exact SpringBoard");
    const char *otherProcesses[] = {NULL, "", "setup", "springboard", "SetupHelper",
        "SpringBoardServices", "com.apple.springboard", "MobilePhone", "Preferences"};
    for (size_t index = 0; index < sizeof(otherProcesses) / sizeof(otherProcesses[0]); ++index)
        haoge_springtwelve_activation_check(
            haoge_springtwelve_activation_process_kind(otherProcesses[index]) ==
                HaogeSpringTwelveActivationProcessNone, "non-target process");

    const char *phrases[] = {"需要激活", "需要啟用", "activation required", "activation is required"};
    for (size_t index = 0; index < sizeof(phrases) / sizeof(phrases[0]); ++index)
        haoge_springtwelve_activation_check(
            haoge_springtwelve_activation_text_matches(phrases[index], NULL), "exact phrase");
    const char *nonPhrases[] = {NULL, "", "activation", "activation required now",
        "not activation required", "activation required!", "activation_required", "需要激活设备",
        "需要啟用。", "激活锁", "activation lock", "activation required\n"};
    for (size_t index = 0; index < sizeof(nonPhrases) / sizeof(nonPhrases[0]); ++index)
        haoge_springtwelve_activation_check(
            !haoge_springtwelve_activation_text_matches(nonPhrases[index], "activation_required"),
            "no fuzzy wording or unresolved localization");
    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_text_matches("activation necessaire", "activation necessaire"),
        "exact localized wording");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_text_matches("activation necessaire!", "activation necessaire"),
        "no localized prefix match");

    const char *closeTitles[] = {"关闭", "關閉", "close"};
    for (size_t index = 0; index < sizeof(closeTitles) / sizeof(closeTitles[0]); ++index)
        haoge_springtwelve_activation_check(
            haoge_springtwelve_activation_close_title_matches(closeTitles[index]), "exact Close");
    const char *notClose[] = {NULL, "", "ok", "cancel", "done", "close now", " close", "close "};
    for (size_t index = 0; index < sizeof(notClose) / sizeof(notClose[0]); ++index)
        haoge_springtwelve_activation_check(
            !haoge_springtwelve_activation_close_title_matches(notClose[index]), "no other action");

    // Opaque mock class identities: subclass/different class is not the exact class.
    const char target = 1, other = 2;
    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_should_skip_setup(1, &target, &target), "exact Setup target");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_should_skip_setup(0, &target, &target), "OFF Setup forwards");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_should_skip_setup(1, &other, &target), "non-target Setup forwards");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_should_skip_setup(1, NULL, NULL), "missing Setup class forwards");

    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_signature_parts_match(3, "B", "@", ":", "#", "B", "#"),
        "Setup decision ABI");
    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_signature_parts_match(3, "@", "@", ":", "#", "@", "#"),
        "Setup fallback ABI");
    haoge_springtwelve_activation_check(
        haoge_springtwelve_activation_signature_parts_match(3, "v", "@", ":", "@", "v", "@"),
        "dismiss ABI");
    const char *badTypes[] = {NULL, "", "c", "B", "#", "^@", "@?", "r@"};
    for (size_t index = 0; index < sizeof(badTypes) / sizeof(badTypes[0]); ++index)
        haoge_springtwelve_activation_check(
            !haoge_springtwelve_activation_signature_parts_match(
                3, "v", "@", ":", badTypes[index], "v", "@"), "dismiss argument rejected");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_signature_parts_match(4, "v", "@", ":", "@", "v", "@"),
        "wrong argument count");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_signature_parts_match(3, "@", "@", ":", "@", "v", "@"),
        "wrong return type");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_signature_parts_match(3, "v", "#", ":", "@", "v", "@"),
        "wrong receiver type");
    haoge_springtwelve_activation_check(
        !haoge_springtwelve_activation_signature_parts_match(3, "v", "@", "@", "@", "v", "@"),
        "wrong selector type");

    struct HaogeSpringTwelveActivationMockAlert valid =
        {1, 1, "activation required", NULL, 1, 0, 0, "close", 1, 1};
    haoge_springtwelve_activation_check(haoge_springtwelve_activation_mock_check(valid), "valid alert");
    // Mutate exactly one input at a time; every production gate is necessary.
    for (unsigned index = 0; index < 11; ++index) {
        struct HaogeSpringTwelveActivationMockAlert changed = valid;
        switch (index) {
            case 0: changed.enabled = 0; break;
            case 1: changed.actionCount = 0; break;
            case 2: changed.actionCount = 2; break;
            case 3: changed.normalizedText = "activation lock"; break;
            case 4: changed.visible = 0; break;
            case 5: changed.dismissing = 1; break;
            case 6: changed.pending = 1; break;
            case 7: changed.lowercaseCloseTitle = "cancel"; break;
            case 8: changed.actionEnabled = 0; break;
            case 9: changed.signature = 0; break;
            case 10: changed.lowercaseCloseTitle = NULL; break;
        }
        haoge_springtwelve_activation_check(!haoge_springtwelve_activation_mock_check(changed),
                                            "single failed gate leaves alert alone");
    }
    // Model the snapshot observed by queued work, not its value at enqueue time.
    valid.enabled = 0;
    haoge_springtwelve_activation_check(!haoge_springtwelve_activation_mock_check(valid),
                                        "OFF before async inspection");
    valid.enabled = 1;
    valid.pending = 1;
    haoge_springtwelve_activation_check(!haoge_springtwelve_activation_mock_check(valid),
                                        "pending blocks duplicate inspection");
    valid.pending = 0;
    haoge_springtwelve_activation_check(haoge_springtwelve_activation_mock_check(valid),
                                        "future event after pending cleared");
    printf("PASS %u production activation helper checks (host policy mocks only)\n",
           haoge_springtwelve_activation_test_count);
    return 0;
}

// Portable CI entry point; no generated stub or symbol-renaming flag is needed.
#ifdef HAOGE_SPRINGTWELVE_ACTIVATION_TEST_MAIN
int main(void) {
    return haoge_springtwelve_activation_run_host_tests();
}
#endif
