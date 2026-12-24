#!/usr/bin/env python3
"""Check reconstructed hook scope and disabled-state passthrough, not runtime UI."""
from pathlib import Path
import re
R=Path(__file__).resolve().parent.parent
s=(R/'Hooks/HaogeSpringTwelveAirDrop.xm').read_text()
assert re.findall(r'^%hook (\S+)',s,re.M)==['UIActivityViewController','UISUIActivityViewControllerConfiguration']
assert s.count('%ctor')==1 and s.count('%orig')==11
methods=re.findall(r'- \(([^)]+)\)([^\n]+) \{(.*?)\n\}',s,re.S)
assert len(methods)==11
for result,decl,body in methods:
    assert body.count('%orig')==1,decl
    assert 'HaogeSpringTwelveAirDrop' in body or 'haoge_springtwelve_airDropExclusions' in body,decl
for result,decl,body in methods:
    if decl.startswith('init'):
        assert body.index('%orig') < body.index('HaogeSpringTwelveAirDrop'),decl
    if decl.startswith(('viewDidLoad','viewWillAppear:','encodeWithCoder:')):
        assert body.index('HaogeSpringTwelveAirDrop') < body.index('%orig'),decl
    if decl=='shouldSkipPeopleSuggestions':
        assert 'if (HaogeSpringTwelveAirDropEnabled()) return YES;' in body
    if decl.startswith('setShouldSkipPeopleSuggestions:'):
        assert '%orig(HaogeSpringTwelveAirDropEnabled() ? YES : skip);' in body
assert 'return HaogeSpringTwelveOn(@"hideAirDrop");' in s
ctor=s[s.index('%ctor'):]
assert '@available(iOS 16.0, *)' in ctor
assert 'HaogeSpringTwelveOn' not in ctor and 'HaogeSpringTwelveAirDropEnabled()' not in ctor
load='dlopen("/System/Library/PrivateFrameworks/ShareSheet.framework/ShareSheet", RTLD_LAZY)'
assert load in ctor and ctor.index(load) < ctor.index('Class activity =') < ctor.index('Class people =')
assert 'if (!activity) return' not in ctor
assert 'if (activity && HaogeSpringTwelveAirDropMethodMatches(activity' in ctor
assert 'if (HaogeSpringTwelveAirDropMethodMatches(people' in ctor
for process in ['replayd','backboardd','druid','pasted']: assert '@"'+process+'"' in ctor
for forbidden in ['NSUserDefaults','writeToFile:', '%hook UIView','setHidden:', 'kill(', 'system(', 'popen(']:assert forbidden not in s
assert 'BOOL' in s and 'method_getNumberOfArguments' in s and 'method_getArgumentType' in s
mk=(R/'Makefile').read_text()
assert re.findall(r'^TWEAK_NAME\s*=\s*(.+)',mk,re.M)==['HaogeSpringTwelve liquideffectUIKit']
assert 'Hooks/*.xm' in mk
print('PASS AirDrop integration: 11 original hook points, original-call ordering, old exclusions preserved, default-off shared key, private ABI guards, no extra dylib or daemon hooks (not UI/device test)')
