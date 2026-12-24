#pragma once
#import <Foundation/Foundation.h>

// SpringBoard is the sole writer; Settings only reads this diagnostic domain.
// A separate suite prevents normal full-snapshot settings saves erasing logs.
static inline NSUserDefaults *AxsHomeBackdropGlassTestDiagnosticStore(void) {
    return [[NSUserDefaults alloc] initWithSuiteName:
        @"com.axs.home-backdrop-glass-test.diagnostics"];
}
static inline NSString *AxsHomeBackdropGlassTestDiagnosticLogKey(void) {
    return @"apertureLog";
}
enum { AxsHomeBackdropGlassTestDiagnosticTextLimit = 96 * 1024 };
