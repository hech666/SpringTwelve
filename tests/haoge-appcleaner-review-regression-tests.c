/* Real production primitive/decision tests, NOT NSNotification, Foundation I/O or UIKit execution. */
#include "../Addons/HaogeSpringTwelveAppCleaner/Sources/HaogeSpringTwelveAppCleanerPolicy.h"
#include "../Addons/HaogeSpringTwelveAppCleaner/Sources/HaogeSpringTwelveAppCleanerEpoch.h"
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static unsigned assertions;
static void expect(bool value, const char *label) {
    assertions++;
    if (!value) { fprintf(stderr, "FAIL %s\n", label); exit(1); }
}
static HaogeSpringTwelveAppCleanerEpoch concurrent;
static void *notify_many(void *unused) {
    (void)unused;
    for (unsigned i = 0; i < 5000; i++)
        haoge_springtwelve_appcleaner_epochInvalidate(&concurrent);
    return NULL;
}
int main(void) {
    for (unsigned header = 0; header < 2; header++) {
        for (size_t count = 0; count < 5; count++) {
            for (size_t valid = 0; valid < 6; valid++) {
                expect(haoge_springtwelve_appcleaner_policyStateHealthy(header, count, valid)
                    == (header && count == valid), "whole file rejects any malformed member");
            }
        }
    }
    expect(!haoge_springtwelve_appcleaner_policyStateHealthy(true, 2, 1), "valid header plus mixed array rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(false, "com.example.keep", 16), "non-string rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, NULL, 1), "null storage rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, "", 0), "empty ID rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, "a\0b", 3), "embedded NUL rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, "a/b", 3), "slash rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, "a b", 3), "space rejected");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, "a\xff", 2), "non-ASCII rejected");
    char maximum[513]; memset(maximum, 'a', sizeof(maximum));
    expect(haoge_springtwelve_appcleaner_policyIdentifier(true, maximum, 512), "maximum ID accepted");
    expect(!haoge_springtwelve_appcleaner_policyIdentifier(true, maximum, 513), "oversized ID rejected");
    struct { double area, visible; bool geometry; } cases[] = {
        {100,100,true}, {100,95,true}, {100,94.999,false}, {100,0,false},
        {0,100,false}, {-1,100,false}, {NAN,100,false}, {100,NAN,false},
        {INFINITY,100,false}, {100,INFINITY,false}
    };
    for (unsigned mask = 0; mask < 128; mask++) {
        for (size_t i = 0; i < sizeof(cases)/sizeof(cases[0]); i++) {
            bool actual = haoge_springtwelve_appcleaner_policyInteraction(
                mask&1, mask&2, mask&4, mask&8, mask&16, mask&32, mask&64,
                cases[i].area, cases[i].visible);
            expect(actual == (mask == 15 && cases[i].geometry),
                "interaction requires known visible stable appeared and no scroll/gesture/transition");
        }
    }
    bool exiting = true; /* unknown initial controller, never unlock via layout */
    exiting = haoge_springtwelve_appcleaner_policyLifecycle(exiting, false, false, false);
    expect(exiting, "layout does not unlock unknown appearance");
    exiting = haoge_springtwelve_appcleaner_policyLifecycle(exiting, true, false, false);
    expect(exiting, "willAppear still locked during entrance");
    exiting = haoge_springtwelve_appcleaner_policyLifecycle(exiting, false, false, true);
    expect(!exiting, "didAppear unlocks stable lifecycle");
    exiting = haoge_springtwelve_appcleaner_policyLifecycle(exiting, false, true, false);
    expect(exiting, "willDisappear latches exit");
    exiting = haoge_springtwelve_appcleaner_policyLifecycle(exiting, false, false, false);
    expect(exiting, "later layout cannot resurrect button during exit");
    exiting = haoge_springtwelve_appcleaner_policyLifecycle(exiting, false, false, true);
    expect(!exiting, "real reappearance unlocks again");

    HaogeSpringTwelveAppCleanerEpoch epoch = {0};
    uint64_t click = haoge_springtwelve_appcleaner_epochRead(&epoch);
    /* No queued UI refresh is run before checking the old clean. */
    haoge_springtwelve_appcleaner_epochInvalidate(&epoch); /* delivered OFF */
    haoge_springtwelve_appcleaner_epochInvalidate(&epoch); /* delivered ON */
    expect(!haoge_springtwelve_appcleaner_policySameGeneration(click,
        haoge_springtwelve_appcleaner_epochRead(&epoch)), "busy queue cannot revive old clean");
    uint64_t began = haoge_springtwelve_appcleaner_epochRead(&epoch);
    expect(haoge_springtwelve_appcleaner_policySameGeneration(began, began), "unchanged gesture epoch accepted");
    haoge_springtwelve_appcleaner_epochInvalidate(&epoch);
    expect(!haoge_springtwelve_appcleaner_policySameGeneration(began,
        haoge_springtwelve_appcleaner_epochRead(&epoch)), "old gesture invalid after preference event");
    pthread_t threads[8];
    for (unsigned i = 0; i < 8; i++) expect(pthread_create(&threads[i], NULL, notify_many, NULL) == 0, "thread created");
    for (unsigned i = 0; i < 8; i++) expect(pthread_join(threads[i], NULL) == 0, "thread joined");
    expect(haoge_springtwelve_appcleaner_epochRead(&concurrent) == 40000, "no lost concurrent invalidation");
    printf("PASS AppCleaner review regression: %u assertions, 40000 atomic invalidations; primitive/model only, not UIKit/Foundation I/O\n", assertions);
    return 0;
}
