#!/usr/bin/env python3
"""TouchFlow startup contract: static guards + actual Bootstrap.m / Foundation host.
Copy this file unchanged into source/scripts/. Python 3.8+, no third-party modules.
"""
import argparse
import hashlib
import os
from pathlib import Path
import platform
import re
import shlex
import shutil
import subprocess
import sys
import tempfile

ADDON = Path('Addons/HaogeSpringTwelveTouchFlow')
P = 'haoge_springtwelve_touchflow_'
G = 'HaogeSpringTwelveTouchFlowGestures'
C = 'HaogeSpringTwelveTouchFlowConfig'

# Keep strings as single tokens and discard comments, NOT text inside strings.
LEX = re.compile(r'//[^\n]*|/\*.*?\*/|@?"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|[A-Za-z_]\w*|\d+(?:\.\d+)?|&&|\|\||!=|==|->|[^\s]', re.S)
def tokens(text):
    return [m.group() for m in LEX.finditer(text)
            if not m.group().startswith(('//', '/*'))]

def close(ts, pos):
    pairs = {'(': ')', '[': ']', '{': '}'}
    stack = [pairs[ts[pos]]]
    for i in range(pos + 1, len(ts)):
        if ts[i] in pairs:
            stack.append(pairs[ts[i]])
        elif ts[i] in (')', ']', '}'):
            if ts[i] != stack.pop():
                raise ValueError('unbalanced Objective-C delimiter at token %d' % i)
            if not stack:
                return i
    raise ValueError('unclosed Objective-C delimiter at token %d' % pos)

def has(ts, seq):
    n = len(seq)
    return any(ts[i:i+n] == seq for i in range(len(ts)-n+1))

def objc_methods(text, cls):
    """Extract implementations only; prototypes/comments/formatting are irrelevant."""
    ts = tokens(text)
    start = next((i+3 for i in range(len(ts)-2)
                  if ts[i:i+3] == ['@', 'implementation', cls]), None)
    if start is None:
        raise ValueError('missing @implementation ' + cls)
    out = {}
    i = start
    while i < len(ts) and ts[i:i+2] != ['@', 'end']:
        if ts[i] in ('-', '+') and i+1 < len(ts) and ts[i+1] == '(':
            sign = ts[i]
            j = close(ts, i+1)+1
            selector = ts[j]
            k = j
            labels = []
            while k < len(ts) and ts[k] not in ('{', ';'):
                if k+1 < len(ts) and ts[k+1] == ':':
                    labels.append(ts[k] + ':')
                if ts[k] == '(':
                    k = close(ts, k)
                k += 1
            if labels:
                selector = ''.join(labels)
            if k < len(ts) and ts[k] == '{':
                end = close(ts, k)
                out[sign + selector] = ts[k+1:end]
                i = end+1
                continue
        i += 1
    return out

def c_function(text, name):
    ts = tokens(text)
    for i, t in enumerate(ts[:-1]):
        if t == name and ts[i+1] == '(':
            j = close(ts, i+1)+1
            if j < len(ts) and ts[j] == '{':
                return ts[j+1:close(ts, j)]
    raise ValueError('missing function definition ' + name)

def if_blocks(ts):
    """Yield braced and single-statement ifs, including their token positions."""
    for i in range(len(ts)-1):
        if ts[i:i+2] != ['if', '(']:
            continue
        end = close(ts, i+1)
        j = end+1
        if j >= len(ts):
            continue
        if ts[j] == '{':
            last = close(ts, j)
            body = ts[j+1:last]
        else:
            last = j
            while last < len(ts) and ts[last] != ';':
                if ts[last] in ('(', '[', '{'):
                    last = close(ts, last)
                last += 1
            body = ts[j:last+1]
        yield i, ts[i+2:end], body, last+1

def require(ok, where, message):
    if not ok:
        raise ValueError('%s: %s' % (where, message))

def check_contract(files):
    gestures = objc_methods(files['Gestures'], G)
    # Scope to initializers and self-helper calls: lazy haptics elsewhere are valid.
    init = gestures.get('-init')
    require(init is not None, 'Gestures.init', 'initializer not found; update analyzer after a deliberate refactor')
    todo, visited = ['-init'], set()
    while todo:
        key = todo.pop()
        if key in visited:
            continue
        visited.add(key)
        body = gestures[key]
        forbidden = {'UIImpactFeedbackGenerator', 'UIScreen', 'UIApplication', 'initWithStyle'}
        require(not forbidden.intersection(body), 'Gestures.' + key,
                'eager haptic/screen/application access reachable from init (86 crash regression)')
        for i in range(len(body)-2):
            if body[i:i+2] == ['[', 'self']:
                selector = body[i+2]
                # Current init helpers have no arguments; include the first label too.
                for candidate in gestures:
                    if candidate.startswith('-' + selector + ':') or candidate == '-' + selector:
                        todo.append(candidate)
    hooks = tokens(files['Hooks'])
    for cls in (G, 'HaogeSpringTwelveTouchFlowPanel'):
        for selector in (P+'shared', 'alloc', 'new'):
            require(not has(hooks, ['[', cls, selector]), 'Hooks',
                    '%s %s constructs a runtime singleton from a hook; use existing' % (cls, selector))
    refresh = gestures.get('-' + P + 'refresh', [])
    scan = [i for i, t in enumerate(refresh) if t in ('UIApplication', 'connectedScenes', 'windows')]
    require(bool(scan), 'Gestures.refresh', 'scan site not recognized; review static OFF analysis after refactor')
    gates = [(i, body, end) for i, cond, body, end in if_blocks(refresh)
             if P+'isEnabled' in cond and '!' in cond and has(body, ['return', ';'])]
    require(any(end <= min(scan) for _, _, end in gates), 'Gestures.refresh',
            'cannot prove an OFF early return before application/window scanning')
    for _, body, _ in gates:
        require(not {'UIApplication', 'connectedScenes', 'windows'}.intersection(body),
                'Gestures.refresh.OFF', 'OFF branch scans application/windows')
    claims = P+'claimedRecognizers'
    for body in (init, refresh):
        require(not has(body, [claims, 'removeAllObjects']), 'Gestures.refresh',
                'clears claimed sessions before their terminal callbacks')
    require(not any('bottomSessionKey' in t for t in refresh), 'Gestures.refresh',
            'refresh changes lifecycle ownership; claimed sessions must survive OFF/snapshot changes')
    update = gestures.get('-'+P+'updateClaimedBottom:ended:cancelled:', [])
    missing = [(i, end) for i, cond, body, end in if_blocks(update)
               if cond == ['!', 'session'] and body == ['return', 'NO', ';']]
    require(bool(missing), 'Gestures.updateClaimedBottom',
            'missing no-session fallback (or analyzer needs deliberate refactor support)')
    cutoff = missing[0][1]
    require(not has(update[cutoff:], ['return', 'NO', ';']), 'Gestures.updateClaimedBottom',
            'an owned session can return NO after eligibility/config changes, leaking terminal to original')
    cleanup = [(cond, body) for _, cond, body, _ in if_blocks(update)
               if 'ended' in cond and 'cancelled' in cond and '||' in cond
               and 'objc_setAssociatedObject' in body and 'nil' in body
               and P+'bottomSessionKey' in body and 'removeObject' in body]
    require(bool(cleanup), 'Gestures.updateClaimedBottom',
            'end OR cancel must release associated session and claimed-recognizer ownership')
    for suffix, ended, cancelled, orig in [('ended', 'YES', 'NO', 'Ended'), ('cancelled', 'NO', 'YES', 'Cancelled')]:
        body = c_function(files['Hooks'], P+suffix+'Hook')
        consume = [(i, end) for i, cond, stmt, end in if_blocks(body)
                   if P+'existing' in cond and P+'updateClaimedBottom' in cond
                   and has(cond, ['ended', ':', ended, 'cancelled', ':', cancelled])
                   and stmt == ['return', ';']]
        original = [i for i, t in enumerate(body) if t == P+'orig'+orig]
        require(bool(consume) and bool(original) and consume[0][1] <= original[0],
                'Hooks.'+suffix, 'must consume an owned terminal before original fallback, with correct flags')
    boot = tokens(files['Bootstrap'])
    require(not {'UIImpactFeedbackGenerator', 'UIScreen', 'UIApplication'}.intersection(boot),
            'Bootstrap', 'direct UIKit object access added to Foundation-only bootstrap')
    for name in ('Addon', 'Config', 'Preferences', 'Paths'):
        require(not re.search(r'^\s*#\s*(?:import|include)\s*[<"]UIKit', files[name], re.M),
                name+'.h', 'host uses the actual header; UIKit must not leak into this Foundation boundary')


def static_self_test(files):
    """Mutation-test the checks, without writing or changing any candidate file."""
    check_contract(files)
    decorated = dict(files)
    decorated['Gestures'] = '// initWithStyle UIKit misleading comment\n' + files['Gestures']
    check_contract(decorated)
    mutations = [
        ('eager-haptics', 'Gestures', '- (instancetype)init {',
         '- (instancetype)init { (void)[[UIImpactFeedbackGenerator alloc] initWithStyle:0];'),
        ('off-scan', 'Gestures', '- (void)haoge_springtwelve_touchflow_refresh {',
         '- (void)haoge_springtwelve_touchflow_refresh { (void)UIApplication.sharedApplication;'),
        ('hook-singleton', 'Hooks', P+'existing', P+'shared'),
        ('claimed-off-leak', 'Gestures', 'if (!session) return NO;',
         'if (!session) return NO; if (![self haoge_springtwelve_touchflow_allowed]) return NO;'),
        ('terminal-cancel-leak', 'Gestures', 'if (ended || cancelled)', 'if (ended && cancelled)'),
    ]
    tested = 0
    for label, key, old, new in mutations:
        if old not in files[key]:
            # Mutation anchors are illustrative, not a production-source contract.
            print('INFO mutation %s: anchor changed; not applied' % label)
            continue
        trial = dict(files)
        trial[key] = trial[key].replace(old, new, 1)
        try:
            check_contract(trial)
        except ValueError:
            tested += 1
        else:
            raise ValueError('analyzer self-test failed to reject mutation: ' + label)
    print('PASS static contracts; rejected %d applicable in-memory mutations' % tested)

MOCK_GESTURES = r'''#pragma once
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
FOUNDATION_EXPORT NSNotificationName const UIApplicationDidFinishLaunchingNotification;
FOUNDATION_EXPORT NSNotificationName const UIApplicationDidBecomeActiveNotification;
@interface HaogeSpringTwelveTouchFlowGestures : NSObject
+ (instancetype)haoge_springtwelve_touchflow_shared;
+ (instancetype)haoge_springtwelve_touchflow_existing;
- (void)haoge_springtwelve_touchflow_start;
@end
'''
ROOTLESS = '#pragma once\n#define ROOT_PATH_NS_VAR(path) (path)\n'

FIXTURE = r'''// Generated test double only. Bootstrap.m is compiled separately, unmodified.
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#import "HaogeSpringTwelveTouchFlowAddon.h"
#import "HaogeSpringTwelveTouchFlowConfig.h"
#import "HaogeSpringTwelveTouchFlowPreferences.h"
#import "HaogeSpringTwelveTouchFlowGestures.h"
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

NSNotificationName const UIApplicationDidFinishLaunchingNotification = @"UIApplicationDidFinishLaunchingNotification";
NSNotificationName const UIApplicationDidBecomeActiveNotification = @"UIApplicationDidBecomeActiveNotification";
static const char *scenario;
static BOOL enabled, mayStart;
static _Thread_local unsigned bootstrapDepth, notificationDepth;
static _Atomic unsigned observerAdds;
static _Atomic unsigned configShared, configInit, enabledReads, gestureShared, gestureInit, installs, starts;
static NSMutableArray<NSString *> *trace;
static NSBundle *testBundle;
static NSProcessInfo *testProcess;
static NSString *bundleValue, *processValue;
static IMP originalBundle, originalProcess, originalObserver, originalSelectorObserver;

static void fail(const char *reason) {
    fprintf(stderr, "FAIL %s: %s [config shared/init/read=%u/%u/%u gestures shared/init=%u/%u install=%u start=%u observers=%u]\n",
            scenario, reason, configShared, configInit, enabledReads, gestureShared, gestureInit,
            installs, starts, atomic_load(&observerAdds));
    fflush(stderr);
    exit(1);
}
static void check(BOOL condition, const char *reason) { if (!condition) fail(reason); }
static char mainQueueKey;
static void sideEffect(NSString *event) {
    // dispatch_main() in a CLI may retire its original pthread. Queue identity,
    // not NSThread identity, is the portable Foundation-host contract here.
    check(dispatch_get_specific(&mainQueueKey) == &mainQueueKey, "Config/runtime touched outside the main queue");
    check(!bootstrapDepth, "side effect on the bootstrap caller/loader stack");
    check(!notificationDepth, "side effect before notification-post stack returned");
    [trace addObject:event];
}
static void runtimeEffect(NSString *event) {
    sideEffect(event);
    check(mayStart && enabled, "runtime touched before readiness AND enabled");
}
@implementation HaogeSpringTwelveTouchFlowConfig
+ (instancetype)haoge_springtwelve_touchflow_shared {
    sideEffect(@"config.shared"); ++configShared;
    static HaogeSpringTwelveTouchFlowConfig *value;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ value = [self new]; });
    return value;
}
- (instancetype)init {
    sideEffect(@"config.init"); ++configInit;
    return [super init];
}
- (BOOL)haoge_springtwelve_touchflow_isEnabled {
    sideEffect(@"config.enabled"); ++enabledReads; return enabled;
}
- (id)haoge_springtwelve_touchflow_valueForKey:(NSString *)key defaultValue:(id)value { (void)key; return value; }
- (void)haoge_springtwelve_touchflow_reload { }
- (NSDictionary *)haoge_springtwelve_touchflow_snapshot { return @{}; }
@end
static HaogeSpringTwelveTouchFlowGestures *gestures;
@implementation HaogeSpringTwelveTouchFlowGestures
+ (instancetype)haoge_springtwelve_touchflow_existing { return gestures; }
+ (instancetype)haoge_springtwelve_touchflow_shared {
    runtimeEffect(@"gestures.shared"); ++gestureShared;
    check(gestureInit || (installs == 0 && starts == 0), "Gestures construction must precede hooks/start");
    static dispatch_once_t once;
    dispatch_once(&once, ^{ gestures = [self new]; });
    return gestures;
}
- (instancetype)init { runtimeEffect(@"gestures.init"); ++gestureInit; return [super init]; }
- (void)haoge_springtwelve_touchflow_start {
    runtimeEffect(@"gestures.start");
    check(gestureShared >= 1 && gestureInit == 1 && installs == 1 && starts == 0,
          "start order/count must be shared -> installHooks -> start, exactly once");
    ++starts;
}
@end
void haoge_springtwelve_touchflow_installHooks(void) {
    runtimeEffect(@"installHooks");
    check(gestureShared >= 1 && gestureInit == 1 && installs == 0 && starts == 0,
          "installHooks order/count must follow construction and precede start");
    ++installs;
}

static NSString *fakeBundle(id self, SEL selector) {
    return self == testBundle ? bundleValue : ((NSString *(*)(id, SEL))originalBundle)(self, selector);
}
static NSString *fakeProcess(id self, SEL selector) {
    return self == testProcess ? processValue : ((NSString *(*)(id, SEL))originalProcess)(self, selector);
}
static id observe(id self, SEL selector, NSNotificationName name, id object,
                  NSOperationQueue *queue, void (^block)(NSNotification *)) {
    atomic_fetch_add(&observerAdds, 1);
    return ((id (*)(id, SEL, NSNotificationName, id, NSOperationQueue *, void (^)(NSNotification *)))originalObserver)
           (self, selector, name, object, queue, block);
}
static void observeSelector(id self, SEL command, id observer, SEL selector,
                            NSNotificationName name, id object) {
    atomic_fetch_add(&observerAdds, 1);
    ((void (*)(id, SEL, id, SEL, NSNotificationName, id))originalSelectorObserver)
        (self, command, observer, selector, name, object);
}
static IMP replaceMethod(id object, SEL selector, IMP replacement) {
    Class cls = object_getClass(object);
    Method method = class_getInstanceMethod(cls, selector);
    check(method != NULL, "Foundation swizzle target missing");
    IMP original = method_getImplementation(method);
    if (!class_addMethod(cls, selector, replacement, method_getTypeEncoding(method)))
        method_setImplementation(class_getInstanceMethod(cls, selector), replacement);
    return original;
}
static void swizzle(void) {
    testBundle = NSBundle.mainBundle;
    testProcess = NSProcessInfo.processInfo;
    originalBundle = replaceMethod(testBundle, @selector(bundleIdentifier), (IMP)fakeBundle);
    originalProcess = replaceMethod(testProcess, @selector(processName), (IMP)fakeProcess);
    originalObserver = replaceMethod(NSNotificationCenter.defaultCenter,
        @selector(addObserverForName:object:queue:usingBlock:), (IMP)observe);
    originalSelectorObserver = replaceMethod(NSNotificationCenter.defaultCenter,
        @selector(addObserver:selector:name:object:), (IMP)observeSelector);
}
static void bootstrap(void) {
    ++bootstrapDepth;
    haoge_springtwelve_touchflow_bootstrap();
    --bootstrapDepth;
}
static void idle(void) {
    check(!gestureShared && !gestureInit && !installs && !starts,
          "runtime installed/constructed/started while it should remain idle");
}
static void running(void) {
    check(gestureShared >= 1 && gestureInit == 1 && installs == 1 && starts == 1,
          "expected one complete runtime startup");
}
static void post(NSNotificationName name) {
    unsigned before[] = {configShared, configInit, enabledReads, gestureShared, gestureInit, installs, starts};
    ++notificationDepth;
    [NSNotificationCenter.defaultCenter postNotificationName:name object:nil];
    --notificationDepth;
    unsigned after[] = {configShared, configInit, enabledReads, gestureShared, gestureInit, installs, starts};
    check(memcmp(before, after, sizeof(before)) == 0, "notification performed synchronous Config/runtime work");
}
static void later(dispatch_block_t block) { dispatch_async(dispatch_get_main_queue(), block); }
static void ready(NSNotificationName name) { mayStart = enabled; post(name); }
static void finish(void) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:trace options:0 error:NULL];
    NSString *events = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    printf("PASS %s config=%u/%u reads=%u gestures=%u/%u hooks=%u start=%u observers=%u trace=%s\n",
           scenario, configShared, configInit, enabledReads, gestureShared, gestureInit,
           installs, starts, atomic_load(&observerAdds), events.UTF8String);
    fflush(stdout); exit(0);
}
static BOOL named(const char *name) { return strcmp(scenario, name) == 0; }
static void enableAfterReady(void) {
    idle(); enabled = YES; mayStart = YES;
    post(HaogeSpringTwelveTouchFlowPreferencesChanged);
    later(^{ running(); finish(); });
}
static void runScenario(void) {
    if (named("offmain-bootstrap")) {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            bootstrap();
            // Main may process its queued Config read before this worker returns.
            // The requirement is async-to-main, not cross-thread wall-clock order.
            later(^{ idle(); ready(UIApplicationDidFinishLaunchingNotification);
                later(^{ running(); finish(); }); });
        });
        return;
    }
    if (named("wrong-bundle") || named("wrong-process") || named("missing-bundle")) {
        bootstrap();
        post(UIApplicationDidFinishLaunchingNotification);
        post(UIApplicationDidBecomeActiveNotification);
        post(HaogeSpringTwelveTouchFlowPreferencesChanged);
        later(^{
            idle(); check(!configShared && !configInit && !enabledReads && !atomic_load(&observerAdds),
                          "wrong identity caused Config access or observer registration"); finish();
        }); return;
    }
    idle(); check(configInit == 1, "independent Config initialization was not asynchronously scheduled");
    if (named("prelaunch-on")) {
        unsigned observers = atomic_load(&observerAdds);
        bootstrap(); bootstrap();
        check(atomic_load(&observerAdds) == observers, "bootstrap duplicated observers");
        post(HaogeSpringTwelveTouchFlowPreferencesChanged);
        later(^{ idle(); later(^{ idle(); finish(); }); });
    } else if (named("didfinish-on") || named("empty-process")) {
        ready(UIApplicationDidFinishLaunchingNotification);
        later(^{ running(); finish(); });
    } else if (named("off-hot-on")) {
        ready(UIApplicationDidFinishLaunchingNotification);
        later(^{ idle(); enabled = YES;
            later(^{ idle(); mayStart = YES; post(HaogeSpringTwelveTouchFlowPreferencesChanged);
                later(^{ running(); finish(); }); }); });
    } else if (named("notifications-once")) {
        unsigned observers = atomic_load(&observerAdds);
        for (unsigned i=0; i<4; ++i) {
            bootstrap(); ready(UIApplicationDidFinishLaunchingNotification);
            ready(UIApplicationDidBecomeActiveNotification); post(HaogeSpringTwelveTouchFlowPreferencesChanged);
        }
        later(^{ running(); check(atomic_load(&observerAdds) == observers, "duplicate startup observers");
            enabled = NO; post(HaogeSpringTwelveTouchFlowPreferencesChanged);
            later(^{ running(); enabled = YES; post(HaogeSpringTwelveTouchFlowPreferencesChanged);
                ready(UIApplicationDidBecomeActiveNotification); later(^{ running(); finish(); }); }); });
    } else if (named("late-no-ready")) {
        // No replay/polling assumption: injection without a ready event stays closed.
        post(HaogeSpringTwelveTouchFlowPreferencesChanged);
        later(^{ idle(); later(^{ idle(); later(^{ idle();
            ready(UIApplicationDidBecomeActiveNotification); later(^{ running(); finish(); }); }); }); });
    } else if (named("config-before-ready")) {
        enabled = YES; post(HaogeSpringTwelveTouchFlowPreferencesChanged);
        later(^{ idle(); enabled = NO; post(HaogeSpringTwelveTouchFlowPreferencesChanged);
            later(^{ idle(); ready(UIApplicationDidFinishLaunchingNotification);
                later(^{ enableAfterReady(); }); }); });
    } else if (named("off-before-drain")) {
        ready(UIApplicationDidFinishLaunchingNotification);
        enabled = NO; mayStart = NO; post(HaogeSpringTwelveTouchFlowPreferencesChanged);
        later(^{ enableAfterReady(); });
    } else fail("unknown scenario");
}
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2) { fprintf(stderr, "one scenario required\n"); return 2; }
        scenario = argv[1]; trace = [NSMutableArray array];
        enabled = !(named("off-hot-on") || named("config-before-ready"));
        bundleValue = named("wrong-bundle") ? @"com.example.not-springboard" : @"com.apple.springboard";
        if (named("missing-bundle")) bundleValue = nil;
        processValue = named("wrong-process") ? @"NotSpringBoard" : @"SpringBoard";
        if (named("empty-process")) processValue = @"";
        swizzle();
        dispatch_queue_set_specific(dispatch_get_main_queue(), &mainQueueKey, &mainQueueKey, NULL);
        if (!named("offmain-bootstrap")) {
            bootstrap(); idle();
            check(!configShared && !configInit && !enabledReads, "Config initialized synchronously by bootstrap");
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC),
                       dispatch_get_main_queue(), ^{ fail("main-queue watchdog expired"); });
        later(^{ @autoreleasepool { runScenario(); } });
    }
    dispatch_main();
}
'''

SCENARIOS = ('prelaunch-on', 'didfinish-on', 'off-hot-on', 'notifications-once',
             'offmain-bootstrap', 'wrong-bundle', 'wrong-process', 'missing-bundle',
             'empty-process', 'late-no-ready', 'config-before-ready', 'off-before-drain')


def emit_fixture(directory):
    directory.mkdir(parents=True, exist_ok=True)
    include = directory / 'include'
    include.mkdir(exist_ok=True)
    (include / (G+'.h')).write_text(MOCK_GESTURES, encoding='utf-8')
    (include / 'rootless.h').write_text(ROOTLESS, encoding='utf-8')
    fixture = directory / 'startup-host.m'
    fixture.write_text(FIXTURE, encoding='utf-8')
    return include, fixture


def command(argv, timeout=60):
    print('+ ' + shlex.join([str(v) for v in argv]), flush=True)
    try:
        result = subprocess.run([str(v) for v in argv], stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, text=True, timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        raise ValueError('subprocess timed out: %s' % argv[0]) from exc
    if result.stdout:
        print(result.stdout, end='' if result.stdout.endswith('\n') else '\n', flush=True)
    if result.stderr:
        print(result.stderr, end='' if result.stderr.endswith('\n') else '\n', file=sys.stderr, flush=True)
    require(result.returncode == 0, 'native', 'command failed with exit %d' % result.returncode)
    return result.stdout


def native(root):
    require(shutil.which('xcrun') is not None, 'native', 'Darwin requires Xcode command-line tools; native test NOT run')
    clang = command(['xcrun', '--find', 'clang']).strip()
    sdk = command(['xcrun', '--sdk', 'macosx', '--show-sdk-path']).strip()
    addon = root / ADDON
    with tempfile.TemporaryDirectory(prefix='touchflow85-host-') as tmp:
        tmp = Path(tmp)
        include, fixture = emit_fixture(tmp)
        bootstrap = addon / 'Hooks/HaogeSpringTwelveTouchFlowBootstrap.m'
        flags = ['-Wall', '-Wextra', '-Werror', '-fobjc-arc', '-fblocks', '-std=gnu11',
                 '-isysroot', sdk, '-I', str(include), '-I', str(addon/'Headers'), '-I', str(addon/'Sources')]
        obj, dep, binary = tmp/'bootstrap.o', tmp/'bootstrap.d', tmp/'startup-host'
        # Compile the ACTUAL production translation unit, not an included copy,
        # macro-renamed function, reimplementation, or preprocessed rewrite.
        command([clang, *flags, '-MMD', '-MF', dep, '-c', bootstrap, '-o', obj])
        dependencies = dep.read_text(encoding='utf-8').replace('\\\n', '')
        dep_paths = {str(Path(p).resolve()) for p in shlex.split(dependencies.partition(':')[2])}
        required = [bootstrap, include/(G+'.h'), include/'rootless.h',
                    addon/'Headers/HaogeSpringTwelveTouchFlowAddon.h',
                    addon/'Sources/HaogeSpringTwelveTouchFlowConfig.h',
                    addon/'Sources/HaogeSpringTwelveTouchFlowPreferences.h',
                    addon/'Sources/HaogeSpringTwelveTouchFlowPaths.h']
        for path in required:
            require(str(path.resolve()) in dep_paths, 'native includes', 'actual/shadow header not used: ' + str(path))
        require(str((addon/'Sources'/ (G+'.h')).resolve()) not in dep_paths,
                'native includes', 'UIKit Gestures.h was not shadowed')
        require(not any('/UIKit.framework/' in p or '/UIKit/' in p for p in dep_paths),
                'native includes', 'UIKit unexpectedly entered Foundation-only host')
        print('PASS header provenance: actual Addon/Config/Preferences/Paths; only Gestures/rootless mocked')
        command([clang, *flags, fixture, obj, '-framework', 'Foundation', '-o', binary])
        for scenario in SCENARIOS:
            output = command([binary, scenario], timeout=15)
            require(output.startswith('PASS '+scenario+' '), 'native', 'missing scenario success record: ' + scenario)
    print('PASS native Foundation host: %d isolated processes (production Bootstrap.m)' % len(SCENARIOS))


def locate_root(explicit):
    if explicit:
        candidates = [Path(explicit)]
    else:
        here = Path(__file__).resolve()
        candidates = [here.parent.parent, Path.cwd(),
                      here.parent.parent/'settingscollection-touchflow85/source']
    for candidate in candidates:
        candidate = candidate.resolve()
        if (candidate / ADDON / 'Hooks/HaogeSpringTwelveTouchFlowBootstrap.m').is_file():
            return candidate
    raise ValueError('source root not found; pass --source-root /absolute/path/to/source')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source-root', help='candidate source root (auto-detected after copying to scripts/)')
    parser.add_argument('--emit-fixture', type=Path, help='also write standalone mock headers/fixture for syntax-only auditing')
    args = parser.parse_args()
    root = locate_root(args.source_root)
    addon = root / ADDON
    paths = {
        'Bootstrap': addon/'Hooks/HaogeSpringTwelveTouchFlowBootstrap.m',
        'Hooks': addon/'Hooks/HaogeSpringTwelveTouchFlowHooks.m',
        'Gestures': addon/'Sources/HaogeSpringTwelveTouchFlowGestures.m',
        'Addon': addon/'Headers/HaogeSpringTwelveTouchFlowAddon.h',
        'Config': addon/'Sources/HaogeSpringTwelveTouchFlowConfig.h',
        'Preferences': addon/'Sources/HaogeSpringTwelveTouchFlowPreferences.h',
        'Paths': addon/'Sources/HaogeSpringTwelveTouchFlowPaths.h',
    }
    raw = {key: path.read_bytes() for key, path in paths.items()}
    print('Source root: ' + str(root), flush=True)
    for key, value in raw.items():
        print('SHA256 %s %s' % (key, hashlib.sha256(value).hexdigest()))
    files = {key: value.decode('utf-8') for key, value in raw.items()}
    static_self_test(files)
    if args.emit_fixture:
        target = args.emit_fixture.resolve()
        require(target != root and root not in target.parents, 'fixture output', 'must not emit fixtures inside the candidate source')
        emit_fixture(target)
        print('Fixture emitted: ' + str(target))
    if platform.system() == 'Darwin':
        native(root)
    else:
        print('SKIP native Foundation host: %s is not Darwin. Native host NOT executed; static checks only.' % platform.system())
    for key, path in paths.items():
        require(path.read_bytes() == raw[key], key, 'candidate changed during verification; rerun against a stable source tree')
    print('PASS candidate fingerprints unchanged; no production source was written')
    return 0

if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, UnicodeError) as exc:
        print('FAIL ' + str(exc), file=sys.stderr)
        sys.exit(1)
