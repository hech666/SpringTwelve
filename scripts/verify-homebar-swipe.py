#!/usr/bin/env python3
"""Structural regression checks, not an iOS gesture execution test."""
from pathlib import Path
import re
R = Path(__file__).resolve().parent.parent
s = (R / 'Hooks/HaogeSpringTwelveHomeBarSwipe.xm').read_text()
assert s.count('%ctor') == 1
assert '%hook SBHomeGesturePanGestureRecognizer' in s
assert '%hook SBHomeGestureFinalDestinationSwitcherModifier' in s
assert 'isSubclassOfClass:UIPanGestureRecognizer.class' in s
assert 'method_getNumberOfArguments(method) != 2' in s
assert 'strcmp(result, "B") == 0 || strcmp(result, "c") == 0' in s
pan = re.search(r'- \(BOOL\)_shouldBegin \{(.*?)\n\}', s, re.S).group(1)
assert pan.count('%orig') == 1
assert pan.index('%orig') < pan.index('HaogeSpringTwelveOn(@"disableBottomHomeBarSwipe")')
assert 'if (!allowed || !HaogeSpringTwelveOn(@"disableBottomHomeBarSwipe")) return allowed;' in pan
assert 'translationInView:pan.view' in pan and 'velocityInView:pan.view' in pan
assert 'haoge_springtwelve_homeBarRejectHorizontal(true, movement.x, movement.y,' in pan
assert 'velocity.x, velocity.y)) return NO;' in pan
assert pan.rstrip().endswith('return allowed;')
final = re.search(r'- \(NSInteger\)currentFinalDestination \{(.*?)\n\}', s, re.S).group(1)
assert final.count('%orig') == 1 and 'destination == 1 || destination == 2' in final
assert 'return 0;' in final and final.rstrip().endswith('return destination;')
ctor=s[s.index('%ctor'):]
assert '@"com.apple.springboard"' in ctor and '@"SpringBoard"' in ctor
assert 'if (HaogeSpringTwelveHomeBarPanMethodMatches(pan))' in ctor
assert 'if (HaogeSpringTwelveHomeBarSwipeMethodMatches(target))' in ctor
assert 'HaogeSpringTwelveOn(' not in ctor
for forbidden in ('%hook UIView', '%hook UIPanGestureRecognizer', 'setState:', 'setEnabled:', 'setAnimationsEnabled:', 'removeAllAnimations', 'NSUserDefaults', 'writeToFile:', 'hideHomeBar'):
    assert forbidden not in s, forbidden
print('PASS homebar structure: SB-only, ABI-guarded pre-begin horizontal veto, original once, live old key, independent final guard, no global gesture/animation changes (not device tests)')
