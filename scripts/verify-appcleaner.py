#!/usr/bin/env python3
"""Portable source/contracts + real production C-policy tests, not a UIKit test.
Run from any working directory. Uses a temporary directory for native binaries.
"""
from pathlib import Path
import json
import os
import plistlib
import re
import shlex
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'Addons/HaogeSpringTwelveAppCleaner'
PREFIX = 'HaogeSpringTwelveAppCleaner'

def require(value, message):
    if not value:
        raise AssertionError(message)

files = [Path(p) for p in subprocess.check_output(
    ['rg', '--files', str(ADDON)], text=True).splitlines()]
units = sorted(p.name for p in files if p.suffix == '.m')
require(units == [PREFIX + name + '.m' for name in ('LockStore', 'Runtime', 'Safety', 'UI')],
        'exactly four namespaced production translation units, including Safety')
source = {str(p.relative_to(ADDON)): p.read_text() for p in files
          if p.suffix in {'.h', '.m', '.mk'}}
text = '\n'.join(source.values())
for pattern in (r'\b(?:SX|HTQ)\w*', r'\bsx_\w*', r'com\.iosdump',
                r'__attribute__\s*\(\(constructor', r'\+\s*\(void\)\s*load\b',
                r'\bclass_addMethod\b', r'\bkillall\b', r'\bNSUserDefaults\b',
                r'\bUIScreen\b'):
    require(not re.search(pattern, text), 'forbidden source pattern: ' + pattern)
classes = re.findall(r'@(?:interface|implementation)\s+(\w+)', text)
require(classes and all(c.startswith(PREFIX) for c in classes), 'class namespace')
make = (ROOT / 'Makefile').read_text()
require(make.count('include Addons/HaogeSpringTwelveAppCleaner/Addon.mk') == 1,
        'single-dylib addon include')
require('$(HaogeSpringTwelveAppCleaner_RUNTIME_FILES)' in make, 'runtime files wired')
require('$(HaogeSpringTwelveAppCleaner_INCLUDE_FLAGS)' in make, 'headers wired')
main = (ROOT / 'Hooks/HaogeSpringTwelveMain.xm').read_text()
require(main.count('haoge_springtwelve_appcleaner_bootstrap();') == 1,
        'exactly one explicit SpringBoard bootstrap')
plist = plistlib.loads((ROOT / 'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveMisc.plist').read_bytes())
items = plist['items'] if isinstance(plist, dict) else plist
switches = [x for x in items if x.get('key') == 'appSwitcherCleanerEnabled']
require(len(switches) == 1, 'exactly one host switch')
switch = switches[0]
require(switch.get('default') is False and switch.get('defaults') == 'com.haoge.springtwelve'
        and switch.get('cell') == 'PSSwitchCell', 'host-domain default-OFF switch')
contract = json.loads((ROOT / 'scripts/preferences-contract.json').read_text())
require('appSwitcherCleanerEnabled' in contract and len(contract) == 40, '40-key preference contract')
runtime = source['Sources/' + PREFIX + 'Runtime.m']
ui = source['Sources/' + PREFIX + 'UI.m']
safety = source['Sources/' + PREFIX + 'Safety.m']
store = source['Sources/' + PREFIX + 'LockStore.m']
request = runtime.split('static void haoge_springtwelve_appcleaner_request(BOOL ready) {', 1)[1].split('\n}\n', 1)[0]
require(request.index('haoge_springtwelve_appcleaner_epochInvalidate(') < request.index('dispatch_async('),
        'B1 invalidates immediately before UI queue hop')
require('haoge_springtwelve_appcleaner_beganEpoch = haoge_springtwelve_appcleaner_generation()' in ui
        and 'haoge_springtwelve_appcleaner_policySameGeneration(' in ui, 'B1 gesture generation guard')
require('haoge_springtwelve_appcleaner_policyStateHealthy(' in store, 'B3 whole-state validation wired')
for required in ('scroll.dragging', 'scroll.decelerating', 'scroll.tracking',
                 'transitionCoordinator', 'CGRectIntersection(', 'hitTest:',
                 'haoge_springtwelve_appcleaner_lifecycleAllows(',
                 'haoge_springtwelve_appcleaner_policyInteraction('):
    require(required in safety, 'B2 actual UIKit safety sampling: ' + required)
for selector in ('viewWillAppear:', 'viewDidAppear:', 'viewWillDisappear:'):
    require('"' + selector + '"' in runtime, 'B2 lifecycle hook: ' + selector)
require('haoge_springtwelve_appcleaner_exiting = YES' in runtime, 'unknown appearance starts fail-closed')
require(runtime.count('haoge_springtwelve_appcleaner_ownerSafe(owner)') >= 2,
        'B2 clean entry and each commit revalidate interaction')
require(ui.count('haoge_springtwelve_appcleaner_ownerSafe(') >= 3,
        'B2 button display/tap/delayed commit share safety gate')
require(PREFIX + 'Safety.m' in source['Addon.mk'], 'Safety translation unit wired into production target')
policy = ADDON / 'Sources' / (PREFIX + 'Policy.h')
test = ROOT / 'tests/haoge-appcleaner-policy-tests.c'
require(policy.is_file() and test.is_file(), 'real production policy and portable tests')
require('HaogeSpringTwelveAppCleanerPolicy.h' in test.read_text(), 'test includes production header')
compiler = shlex.split(os.environ['CC']) if os.environ.get('CC') else [shutil.which('clang') or shutil.which('cc') or 'cc']
test_files = sorted(Path(p) for p in subprocess.check_output(
    ['rg', '--files', str(ROOT / 'tests')], text=True).splitlines()
    if Path(p).name.startswith('haoge-appcleaner-') and Path(p).name.endswith('-tests.c'))
require(test in test_files, 'main production policy test included')
with tempfile.TemporaryDirectory(prefix='haoge-appcleaner-') as temporary:
    for opt in ('-Os', '-Oz'):
        for unit in test_files:
            binary = Path(temporary) / (unit.stem + opt[1:])
            command = compiler + [opt, '-std=c11', '-Wall', '-Wextra', '-Werror', '-pthread',
                                  str(unit), '-lm', '-o', str(binary)]
            subprocess.run(command, check=True, cwd=ROOT)
            subprocess.run([str(binary)], check=True, cwd=ROOT)
print('PASS AppCleaner: namespaced single-dylib wiring, default-OFF contract, production C policy at -Os/-Oz')
print('NOT PROVEN: Foundation storage, UIKit/notification scheduling, private selectors, full RootHide link, or device behavior')
