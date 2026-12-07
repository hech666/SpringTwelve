#!/usr/bin/env python3
"""GlassAlerts default-ON/lifetime latch: static contract + real Bootstrap.m host.

Darwin: strict Foundation-only native executable, one process per scenario.
Other systems: explicit native SKIP, never a runtime PASS. Optional --ios-sdk
compiles actual Bootstrap and fixture to iOS objects only (no linking/running).
No production code, existing CI, or preference contract is written.
"""
import argparse
import hashlib
import json
from pathlib import Path
import platform
import plistlib
import re
import shlex
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent.parent
ADDON = Path('Addons/HaogeSpringTwelveGlassAlerts')
BOOT = ADDON / 'Hooks/HaogeSpringTwelveGlassAlertsBootstrap.m'
HEADER = ADDON / 'Headers/HaogeSpringTwelveGlassAlertsAddon.h'
CONFIG = Path('Sources/HaogeSpringTwelveConfig.h')
PREFS = Path('HaogeSpringTwelvePrefs/HaogeSpringTwelveMiscListController.m')
UI = Path('HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveMisc.plist')
CONTRACT = Path('scripts/preferences-contract.json')
FIXTURE = Path('tests/glassalerts-switch-host.m')
BASE39_SHA = '4d339901ace7da48eac21c20f1b1bd26d6c8cba7c3c74450bfa66149f27973d6'
SCENARIOS = ('missing', 'yes', 'no', 'number0', 'number1', 'string-zero',
             'string-no', 'array', 'dictionary', 'null', 'nil-result', 'off-on',
             'on-off', 'before-ready', 'active-first', 'empty-process',
             'wrong-bundle', 'wrong-process', 'late-wrong-bundle')
SHIM = '''#pragma once
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
FOUNDATION_EXPORT NSString * const UIApplicationDidFinishLaunchingNotification;
FOUNDATION_EXPORT NSString * const UIApplicationDidBecomeActiveNotification;
'''
IDENTITY = '''#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface HGAHostBundle : NSObject
+ (instancetype)mainBundle;
@property (readonly, copy) NSString *bundleIdentifier;
@end
@interface HGAHostProcessInfo : NSObject
+ (instancetype)processInfo;
@property (readonly, copy) NSString *processName;
@end
// Foundation must be parsed BEFORE these local aliases.
#define NSBundle HGAHostBundle
#define NSProcessInfo HGAHostProcessInfo
'''


def require(ok, message):
    if not ok:
        raise ValueError(message)


def code(text):
    pattern = r'("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')|//[^\n]*|/\*.*?\*/'
    return re.sub(pattern, lambda m: m.group(1) or '', text, flags=re.S)


def compact(text):
    return re.sub(r'\s+', '', code(text))


def body(text, marker):
    """Extract a brace-balanced production function/method for structural guards."""
    text = code(text)
    require(marker in text, 'missing function: ' + marker)
    start = text.index('{', text.index(marker))
    depth = 0
    for i in range(start, len(text)):
        if text[i] == '{':
            depth += 1
        elif text[i] == '}':
            depth -= 1
            if depth == 0:
                return compact(text[start + 1:i])
    raise ValueError('unclosed function: ' + marker)


def static(root):
    text = (root / BOOT).read_text()
    c = compact(text)
    request = body(text, 'static void haoge_springtwelve_glassalerts_requestInstall(')
    bootstrap = body(text, 'void haoge_springtwelve_glassalerts_bootstrap(')
    require(request.startswith('dispatch_async(dispatch_get_main_queue(),^{'),
            'install request must begin on async main queue')
    markers = ('if(!haoge_springtwelve_glassalerts_isSpringBoard())return;',
               'if(applicationReady)haoge_springtwelve_glassalerts_applicationReady=YES;',
               'if(!haoge_springtwelve_glassalerts_applicationReady)return;',
               'dispatch_once(&installOnce,^{',
               'idvalue=[[HaogeSpringTwelveConfighaoge_springtwelve_shared]'
               'haoge_springtwelve_valueForKey:@"glassAlertsEnabled"defaultValue:@YES];',
               'BOOLenabled=![valueisKindOfClass:NSNumber.class]||[valueboolValue];',
               'if(!enabled)return;', 'HaogeSpringTwelveGlassAlertsInstallHooks();')
    positions = []
    for marker in markers:
        require(marker in request, 'missing install guard: ' + marker)
        positions.append(request.index(marker))
    require(positions == sorted(positions), 'ready/process/once/read/enable/install order changed')
    require(c.count('haoge_springtwelve_valueForKey:') == 1 and
            c.count('HaogeSpringTwelveGlassAlertsInstallHooks();') == 1,
            'read/install must each have exactly one call site')
    identity = body(text, 'static BOOL haoge_springtwelve_glassalerts_isSpringBoard(')
    require(identity == 'if(![NSBundle.mainBundle.bundleIdentifierisEqualToString:'
            '@"com.apple.springboard"])returnNO;NSString*process=NSProcessInfo.processInfo.processName;'
            'return!process.length||[processisEqualToString:@"SpringBoard"];', 'SB-only identity guard changed')
    require(bootstrap.startswith('if(!haoge_springtwelve_glassalerts_isSpringBoard())return;') and
            'dispatch_once(&observerOnce,^{' in bootstrap, 'bootstrap identity/observer once missing')
    for marker in ('UIApplicationDidFinishLaunchingNotification', 'UIApplicationDidBecomeActiveNotification',
                   'addObserverForName:nameobject:nilqueue:nilusingBlock:',
                   'haoge_springtwelve_glassalerts_requestInstall(YES);'):
        require(marker in bootstrap, 'launch/active observer contract missing: ' + marker)
    for forbidden in ('constructor', 'UIApplication.', 'sharedApplication', 'UIWindow', 'UIScreen',
                      'method_exchangeImplementations', 'NSUserDefaults', 'CFPreferences'):
        require(forbidden not in code(text), 'early UIKit/config access: ' + forbidden)
    require('HaogeSpringTwelveConfig' not in bootstrap and 'InstallHooks' not in bootstrap,
            'bootstrap itself must only register observers')
    items = plistlib.loads((root / UI).read_bytes())['items']
    matches = [i for i, item in enumerate(items) if item.get('key') == 'glassAlertsEnabled']
    require(len(matches) == 1, 'exactly one glass switch required')
    index = matches[0]
    switch = items[index]
    require(switch.get('cell') == 'PSSwitchCell' and switch.get('default') is True and
            switch.get('defaults') == 'com.haoge.springtwelve', 'UI default/domain mismatch')
    require(index > 0 and items[index-1].get('cell') == 'PSGroupCell' and
            items[index-1].get('label') == '玻璃弹窗' and
            '注销' in items[index-1].get('footerText', '') and
            (index+1 == len(items) or items[index+1].get('cell') == 'PSGroupCell'),
            'switch must be an independent respring-labelled group')
    contract = json.loads((root / CONTRACT).read_text())
    require(contract.pop('glassAlertsEnabled', None) ==
            {'cell': 'PSSwitchCell', 'defaults': 'com.haoge.springtwelve', 'default': True},
            'new preference contract mismatch')
    projection = (json.dumps(contract, ensure_ascii=False, indent=2) + '\n').encode()
    require(len(contract) == 39 and hashlib.sha256(projection).hexdigest() == BASE39_SHA,
            'original 39-key contract hash changed after removal of new key')
    prefs = (root / PREFS).read_text()
    read = body(prefs, '- (id)readPreferenceValue:')
    require(read.startswith('if([[specifierpropertyForKey:@"defaults"]isEqual:'
            'HaogeSpringTwelvePreferencesDomain]&&[[specifierpropertyForKey:@"key"]'
            'isEqual:@"glassAlertsEnabled"]){idvalue=haoge_springtwelve_readPreferences()'
            '[@"glassAlertsEnabled"];return@(![valueisKindOfClass:NSNumber.class]||[valueboolValue]);}'),
            'Prefs must scope to main-domain glass key with same NSNumber fallback')
    write = body(prefs, '- (void)setPreferenceValue:')
    require('glassAlertsEnabled' not in write and write.endswith('[supersetPreferenceValue:valuespecifier:specifier];'),
            'glass writes must remain on existing superclass storage path')
    print('PASS static: default ON, NSNumber fallback, SB-only async ready/once latch, Prefs parity, original 39-key SHA')


def command(argv, timeout=60):
    print('+ ' + shlex.join([str(a) for a in argv]), flush=True)
    result = subprocess.run([str(a) for a in argv], capture_output=True, text=True, timeout=timeout)
    if result.stdout:
        print(result.stdout, end='' if result.stdout.endswith('\n') else '\n', flush=True)
    if result.stderr:
        print(result.stderr, file=sys.stderr, end='' if result.stderr.endswith('\n') else '\n', flush=True)
    require(result.returncode == 0, 'command failed (exit %d): %s' % (result.returncode, argv[0]))
    return result.stdout


def compile_host(root, tmp, clang, sdk, ios=False):
    include = tmp / 'include'
    (include / 'UIKit').mkdir(parents=True)
    (include / 'UIKit/UIKit.h').write_text(SHIM)
    identity = include / 'HostIdentity.h'
    identity.write_text(IDENTITY)
    flags = ['-Wall', '-Wextra', '-Werror', '-fobjc-arc', '-fblocks', '-std=gnu11',
             '-isysroot', str(sdk), '-I', str(include), '-I', str(root / HEADER.parent),
             '-I', str(root / CONFIG.parent)]
    if ios:
        flags += ['-target', 'arm64-apple-ios13.0']
    obj, dep = tmp / 'bootstrap.o', tmp / 'bootstrap.d'
    command([clang, *flags, '-include', identity, '-MMD', '-MF', dep,
             '-c', root / BOOT, '-o', obj])
    deps = dep.read_text().replace('\\\n', '')
    paths = {str(Path(p).resolve()) for p in shlex.split(deps.partition(':')[2])}
    for path in (root / BOOT, root / HEADER, root / CONFIG, include / 'UIKit/UIKit.h', identity):
        require(str(path.resolve()) in paths, 'header provenance missing: ' + str(path))
    require(not any('/UIKit.framework/' in p for p in paths), 'real UIKit leaked into host')
    print('PASS provenance: actual Bootstrap.m, Addon.h, Config.h; only identity and UIKit notification declarations shimmed')
    fixture_obj = tmp / 'fixture.o'
    command([clang, *flags, '-c', root / FIXTURE, '-o', fixture_obj])
    if ios:
        print('PASS iOS OBJECT COMPILE ONLY: Bootstrap + fixture; NOT linked, NOT executed; native runtime remains SKIP')
        return
    binary = tmp / 'glassalerts-host'
    command([clang, *flags, obj, fixture_obj, '-framework', 'Foundation', '-o', binary])
    for scenario in SCENARIOS:
        output = command([binary, scenario], timeout=15)
        require(output.startswith('PASS ' + scenario + ' '), 'missing native result: ' + scenario)
    print('PASS native Foundation host: %d isolated processes, actual production Bootstrap.m' % len(SCENARIOS))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source-root', type=Path, default=ROOT)
    parser.add_argument('--ios-sdk', type=Path, help='optional non-Darwin iPhoneOS SDK for object-only syntax audit')
    parser.add_argument('--clang', default='clang', help='compiler for optional iOS object check only')
    args = parser.parse_args()
    root = args.source_root.resolve()
    tracked = (BOOT, HEADER, CONFIG, PREFS, UI, CONTRACT, FIXTURE, Path('scripts/verify-glassalerts-switch.py'))
    raw = {p: (root / p).read_bytes() for p in tracked}
    for path, data in raw.items():
        print('SHA256 %s %s' % (path, hashlib.sha256(data).hexdigest()), flush=True)
    static(root)
    with tempfile.TemporaryDirectory(prefix='glassalerts-switch-host-') as directory:
        tmp = Path(directory)
        if platform.system() == 'Darwin':
            require(shutil.which('xcrun') is not None, 'Darwin requires Xcode CLT; host NOT run')
            clang = command(['xcrun', '--find', 'clang']).strip()
            sdk = command(['xcrun', '--sdk', 'macosx', '--show-sdk-path']).strip()
            compile_host(root, tmp, clang, sdk)
        else:
            print('SKIP native Foundation host: %s is not Darwin; native host NOT executed.' % platform.system(), flush=True)
            if args.ios_sdk:
                require(args.ios_sdk.is_dir(), '--ios-sdk directory missing')
                compile_host(root, tmp, args.clang, args.ios_sdk.resolve(), ios=True)
    for path, before in raw.items():
        require((root / path).read_bytes() == before, 'source changed during test: ' + str(path))
    print('PASS source fingerprints unchanged; no production code or CI written')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        print('FAIL ' + str(exc), file=sys.stderr)
        sys.exit(1)
