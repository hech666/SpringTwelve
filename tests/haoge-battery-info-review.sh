#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OUT=${HAOGE_BATTERY_INFO_TEST_OUT:-/var/minis/workspace/settingscollection-battery-evidence/info-review-build}
TC=${HAOGE_BATTERY_INFO_TEST_TOOLCHAINS:-/var/minis/shared/toolchains}
mkdir -p "$OUT"
clang -std=c11 -Wall -Wextra -Werror -pedantic "$ROOT/tests/haoge-battery-info-policy-tests.c" -lm -o "$OUT/info-policy-tests"
"$OUT/info-policy-tests" > "$OUT/host-tests.log"
cat "$OUT/host-tests.log"
"$TC/arm64e-modern/clang++" -x objective-c -target arm64e-apple-ios15.0 -isysroot "$TC/sdks/iPhoneOS16.5.sdk" -I "$ROOT/Sources" -I "$TC/theos/vendor/include" -std=gnu11 -Wall -Wextra -Werror -Os -fobjc-arc -fobjc-arc-exceptions -fobjc-exceptions -fexceptions -fblocks -c "$ROOT/Sources/HaogeSpringTwelveBatteryInfo.m" -o "$OUT/Info.o" > "$OUT/objc-compile.log" 2>&1
printf '%s\n' 'PASS strict Apple SDK Objective-C arm64e object compilation'
python3 "$ROOT/tests/haoge-battery-info-contract-tests.py" "$OUT/Info.o" > "$OUT/contract-tests.log"
cat "$OUT/contract-tests.log"
sha256sum "$ROOT/Sources/HaogeSpringTwelveBatteryInfo.m" "$ROOT/Sources/HaogeSpringTwelveBatteryInfo.h" "$ROOT/Sources/HaogeSpringTwelveBatteryPolicy.h" > "$OUT/source-sha256.txt"
