#!/usr/bin/env python3
"""Source-structure acceptance only; never builds/loads/runs an iOS binary.

Pins are from exact SettingsCollection 5.2.0-82 source (parent
214c7cd1061ab26e45e5784432883df69d670915, tree
4f264b067c6d161b968bd5d3ce797b706ba949f6). Runtime audio, Darwin sender
identity, signatures, entitlements and device compatibility are NOT proven.
"""
from pathlib import Path
import argparse
import hashlib
import json
import plistlib
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
# Deliberately independent of the candidate's own manifest; portable to CI.
BASELINE82 = {
    'HaogeRealtimeHelper/HaogeCallRecorderPCM.cpp': 'fa4b86b8a3157556b9d93ac1b12fee32812b47d64eb474ef1770982a37642022',
    'HaogeRealtimeHelper/HaogeCallRecorderPCM.h': '210465b970b853a07559ca81a36636924d710e7e603e1d26d7147ee5027c0714',
    'HaogeRealtimeHelper/HaogeCallRecorderRealtime.mm': 'bf196ce9b12b642fa3bda67135c6646e3696e20824c40e1c471cefee4525c0a2',
    'HaogeRealtimeHelper/HaogeCallRecorderValidation.h': 'df1db2a49d95824f574fc1f5a7b62849d115fc0980019ec5d6c3fe5271e87083',
    'HaogeRealtimeHelper/Makefile': '70c6be842ef4bac7712bac3cd2858e1af79ae72c6c4591950e4bca97353aff56',
    'HaogeRealtimeHelper/entitlements.plist': '8179e6921467000438f487ec7979223f1954518003c88831f3ed208563043ec3',
    'HaogeRealtimeHelper/host-test.cpp': '7738dd36a10e7a470b2a3faf9c6bfd0e4bbd9f93ed42ec7ae4dc09f23c482ff6',
    'HaogeRealtimeHelper/relink.sh': '6b7f36e9adad563bc7d55298dcf7afc97e2ac73fc32734e8c110d9e7f276f863',
    'HaogeRealtimeHelper/stage-relink.py': '25519e114d57368f4075b63e106db7192fd4dab44f2dcc5c51674d78cc059471',
    'HaogeSpringTwelve.plist': '491518ed572965173cda1d0634865bcdf8eafe9224f089021c27afb2ea714073',
    'Hooks/HaogeRecordings.xm': '6b3717d6077f4ed15af9334c92794201dd3e9f9ec37397a83c1df89b176cfbfe',
    'MP3Helper/LAME-COPYING': 'bfe4a52dc4645385f356a8e83cc54216a293e3b6f1cb4f79f5fc0277abf937fd',
    'MP3Helper/README.md': '07db184a79da67efaba48d887adaf60f3e6c40353dbcec3c6d73761ced27623e',
    'MP3Helper/build-lame-macos.sh': '5bf43582f3caf4d2f21d1610ac5672e40413489d5edf9cfc3a8e972270b420a3',
    'MP3Helper/vendor/lame-3.100.tar.gz': 'ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e',
    'Sources/HaogeCallRecorderControl.h': '9d1d7717d4981e2f6edd9ec7d915f1f053e8dd6855caa9e116cf85960f65277c',
    'Sources/HaogeCallRecorderFileName.h': '22e114084d238836e1695f3e65d6963b09198067877e7232e9976d4f852b038d',
    'Sources/HaogeCallRecorderNamingContext.h': '79974453414e0fb0eaa72987ae80d7a67d1135b9b756114fcaf98c3436104a48',
    'Sources/HaogeCallRecorderPaths.h': '054898a45cf45f3dde63f16a55f3f1eb78d294de6a5667ee9b1f10bbcc109d67',
    'Sources/HaogeCallRecorderPlaybackSession.h': '6c72d631cfa0090372551b5c34593e2962e44745b6d36edab4c65ae240798326',
    'Sources/HaogeCallRecorderRecordingAccess.h': '6cb2f5a9b1b966eaadb148c866375fa02bc173a0a318ff6725ff454d44c479a0',
    'Sources/HaogeCallRecorderRecordingAccess.mm': '956d835c26dc6ff11f07fbb8e71538dda697299a3827a02322d3e8e3114bf32d',
    'Sources/HaogeCallRecorderVoIPPolicy.h': 'afd2f2a9500599571b6ce0aa810f583308440be96a38bbbcd2b1bd1c9d62d690',
    'Sources/HaogeCallRecorderWeChatNamingContext.h': '124b77e981f728c3a33b2052204725598ea3c968c201ac05c12b612bfcfcd4b9',
    'Sources/HaogeSpringTwelvePreferences.h': 'e6bb2aedf46e23857d1d4111999ee28edc3799149d1f337fab8b79cfdcff6994',
    'scripts/preferences-contract.json': '4d339901ace7da48eac21c20f1b1bd26d6c8cba7c3c74450bfa66149f27973d6',
}
errors = []
checks = 0

def require(ok, message):
    global checks
    checks += 1
    if not ok:
        errors.append(message)

def text(path):
    p = ROOT / path
    if not p.is_file():
        errors.append('missing required file: ' + path)
        return ''
    return p.read_text(encoding='utf-8')

def code(s):
    # Keep string literals intact; remove comments so a comment cannot satisfy a guard.
    pattern = r'("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')|//[^\n]*|/\*.*?\*/'
    return re.sub(pattern, lambda m: m.group(1) or '', s, flags=re.S)

def compact(s):
    return re.sub(r'\s+', '', code(s))

def between(s, begin, end):
    if begin not in s:
        errors.append('missing block: ' + begin)
        return ''
    value = s.split(begin, 1)[1]
    if end not in value:
        errors.append('missing block end: ' + end)
        return ''
    return value.split(end, 1)[0]

def contains(s, *markers):
    for marker in markers:
        require(marker in s, 'missing structural guard: ' + marker)

def verify():
    for name, expected in BASELINE82.items():
        p = ROOT / name
        data = p.read_bytes() if p.is_file() and not p.is_symlink() else b''
        if name == 'scripts/preferences-contract.json' and data:
            # The sole new AppCleaner setting is additive; retain the exact-82
            # digest for every original setting instead of replacing its pin.
            values = json.loads(data)
            require(values.pop('appSwitcherCleanerEnabled', None) == {
                'cell':'PSSwitchCell', 'defaults':'com.haoge.springtwelve', 'default':False
            }, 'AppCleaner is the sole permitted default-OFF contract addition')
            data = (json.dumps(values, indent=2) + '\n').encode()
        require(bool(data) and hashlib.sha256(data).hexdigest() == expected,
                '82 SHA-256 changed or missing (original contract projection): ' + name)
    hook = text('Hooks/HaogeCallRecording.xm')
    # The modified coordinator is not byte-identical. Pin its shared worker and
    # tokenized control function separately; do not mislabel the whole hook unchanged.
    for begin, end, digest in [
        ('@interface HaogeCallRecorderRecordingWorker', '@interface HaogeCallRecorderCallRecorder', 'fd59f36875cf9785caa80b2d330bd32ee48d06bd047a02a2b08124f942d51da5'),
        ('static int HaogeCallRecorderWriteControl', '// One independent', '181b7c8bae4280ef07d79716eb39175ec6dae7d7305c7003a6e5577025c2b72f'),
    ]:
        segment = begin + between(hook, begin, end)
        require(hashlib.sha256(segment.encode()).hexdigest() == digest, '82 shared worker/control span changed: ' + begin)
    client = text('HaogeWeChatDirect/HaogeWeChatDirect.xm')
    bridge = text('Sources/HaogeCallRecorderWeChatBridge.mm')
    text('Sources/HaogeCallRecorderWeChatBridge.h')
    protocol = text('Sources/HaogeWeChatDirectProtocol.h')
    make = code(text('Makefile'))
    target = code(text('HaogeWeChatDirect/Makefile'))
    hc, cc, bc = compact(hook), compact(client), compact(bridge)
    filter_path = ROOT / 'HaogeWeChatDirect/HaogeWeChatDirect.plist'
    if filter_path.is_file():
        require(plistlib.loads(filter_path.read_bytes()) == {'Filter': {'Bundles': ['com.tencent.xin']}},
                'direct Filter must be exactly the single WeChat bundle, no Executables/Classes/global injection')
    else:
        require(False, 'missing WeChat-only Filter')
    require(re.search(r'^TWEAK_NAME\s*=\s*HaogeWeChatDirect\s*$', target, re.M), 'independent direct tweak target')
    require(re.search(r'^HaogeWeChatDirect_FILES\s*=\s*HaogeWeChatDirect\.xm\s*$', target, re.M), 'direct target only compiles its own lifecycle client')
    contains(target, 'internal', '-fobjc-arc', '-I../Sources', 'AVFAudio')
    require('HaogeRealtimeHelper' not in target and 'HaogeCallRecording.xm' not in target, 'no worker/coordinator compiled into WeChat')
    require(re.search(r'^SUBPROJECTS\s*\+=.*\bHaogeWeChatDirect\b', make, re.M), 'top-level aggregate includes independent direct target')
    require(make.count('include $(THEOS_MAKE_PATH)/aggregate.mk') == 1, 'one aggregate include, preserve existing subprojects')
    require(make.count('include $(THEOS_MAKE_PATH)/tweak.mk') == 1, 'one main tweak include')
    contains(make, 'HaogeSpringTwelvePrefs', 'PowerHelper', 'HaogeRealtimeHelper', 'Sources/*.mm')
    require('HaogeWeChatDirect/' not in make.split('HaogeSpringTwelve_FILES', 1)[-1].split('\n', 1)[0], 'client is not in the main dylib source list')

    key = 'haoge_springtwelve_voipRecordingEnabled'
    page = plistlib.loads((ROOT / 'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelvePhone.plist').read_bytes())
    items = {item['key']: item for item in page['items'] if 'key' in item}
    require(key in items and items[key].get('default') is False and items[key].get('defaults') == 'com.haoge.springtwelve', 'original VoIP UI key remains default OFF')
    contract = json.loads(text('scripts/preferences-contract.json'))
    require(contract.get(key, {}).get('default') is False, 'original preference contract remains default OFF')
    contains(hc, 'HaogeSpringTwelveOn(HaogeCallRecorderVoIPRecordingEnabledKey)',
             'setEnabled:HaogeCallRecorderVoIPEnabled()')
    for forbidden in ('NSUserDefaults', 'CFPreferences', 'HaogeSpringTwelvePreferences', 'dictionaryWithContentsOfFile', 'HaogeCallRecorderRealtime', 'AudioUnit', 'ATAudioTap', 'AudioQueue', 'posix_spawn'):
        require(forbidden not in code(client), 'client must be lifecycle-only, no preference/audio/worker access: ' + forbidden)
    require(re.findall(r'%hook\s+(\w+)', code(client)) == ['AVAudioSession'], 'only AVAudioSession is hooked')
    methods = re.findall(r'-\s*\(BOOL\)\s*(set\w+:[^{]+)\{([^{}]*)\}', code(client))
    require(len(methods) >= 4, 'AVAudioSession original-success hook coverage')
    for signature, body in methods:
        body = compact(body)
        contains(body, 'BOOLresult=%orig;', 'if(result)[[HaogeWeChatDirectClient', 'returnresult;')
        require(body.index('%orig') < body.index('if(result)') if '%orig' in body and 'if(result)' in body else False,
                'original result must gate callback: ' + signature)
    contains(cc, '_audioActive&&!_interrupted', 'AVAudioSessionCategoryPlayAndRecord',
             'AVAudioSessionModeVoiceChat', 'AVAudioSessionModeVideoChat',
             'DISPATCH_QUEUE_SERIAL', 'HAOGE_WECHAT_DIRECT_SETTLE_SECONDS',
             'generation!=client->_generation', 'if(!_authorized||_reported)return;',
             'if(!_reported)return;', 'nonce:_nonce', 'nonce:client->_nonce',
             'HAOGE_WECHAT_DIRECT_HEARTBEAT_SECONDS', 'dispatch_source_set_event_handler',
             'value==1', 'code==NOTIFY_STATUS_OK', 'AVAudioSessionInterruptionNotification',
             'AVAudioSessionMediaServicesWereLostNotification', 'AVAudioSessionMediaServicesWereResetNotification')
    stop_client = compact(between(client, '- (void)haoge_wechat_stop:', '- (void)haoge_wechat_enabledChanged'))
    require(stop_client.find('HaogeWeChatDirectWireStopped') < stop_client.find('_nonce=0') and '_nonce=0' in stop_client,
            'client publishes stop with original nonce before clearing it')
    for name in ('HAOGE_WECHAT_DIRECT_EVENT', 'HAOGE_WECHAT_DIRECT_ENABLED', 'HAOGE_WECHAT_DIRECT_HELLO'):
        contains(protocol, name)
    contains(bc, 'proc_pidpath(pid,path,', 'KERN_PROC_PID', 'info->kp_proc.p_pid==pid',
             'info->kp_proc.p_stat!=SZOMB', 'info->kp_eproc.e_ucred.cr_uid==501',
             'info->kp_eproc.e_pcred.p_ruid==501', 'CFBundleIdentifier', 'com.tencent.xin',
             'before.kp_proc.p_starttime.tv_sec!=after.kp_proc.p_starttime.tv_sec',
             'before.kp_proc.p_starttime.tv_usec!=after.kp_proc.p_starttime.tv_usec',
             'a.pid==b.pid&&a.seconds==b.seconds&&a.micros==b.micros',
             '[selfsetEnabled:NO]', 'dispatch_assert_queue(_queue)', 'haoge_wechat_direct_unpack',
             'HaogeWeChatDirectValidate((pid_t)pid,&identity)', 'if(!_enabled)',
             'HAOGE_WECHAT_DIRECT_LEASE_SECONDS', 'NSProcessInfo.processInfo.systemUptime',
             '[_retiredcontainsObject:@(session)]')
    receive = compact(between(bridge, '- (void)haoge_callrecorder_receive:', '- (void)haoge_callrecorder_expire'))
    require(receive.find('HaogeWeChatDirectValidate') < receive.find('if(hello)') < receive.find('_handler(YES,session)'), 'validate live PID before hello or start delivery')
    stop_guard = 'if(_active&&session==_session&&HaogeWeChatDirectSameIdentity(identity,_identity))'
    contains(receive, stop_guard, 'status==HaogeWeChatDirectWireStopped')
    heart = between(receive, 'if(_active){', 'if(!HaogeWeChatDirectSameIdentity')
    contains(heart, 'session==_session&&HaogeWeChatDirectSameIdentity(identity,_identity)', '_lastSeen=', 'return;')
    require('_handler(' not in heart, 'heartbeat never starts a second worker')
    require(not any(word in code(bridge) for word in ('posix_spawn', 'AudioQueueNewInput', 'ATAudioTap', 'kill(')), 'bridge cannot spawn/capture/signal an audio worker')

    contains(hc, 'HaogeCallRecorderSessionSourceWeChatDirect=3', 'HaogeCallRecorderSessionSourceCellular=1',
             'HaogeCallRecorderSessionSourceVoIP=2', 'HaogeCallRecorderRecordingWorker*_haoge_callrecorder_worker;',
             'initWithQueue:self->_haoge_callrecorder_queue', 'haoge_callrecorder_directSession:sessionactive:active')
    direct = compact(between(hook, '- (void)haoge_callrecorder_directSession:(uint64_t)session active:(BOOL)active {', '- (void)haoge_callrecorder_nativeConflictDuringDirect {'))
    contains(direct, '_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect&&_haoge_callrecorder_directOwner==session',
             '_haoge_callrecorder_directCandidate!=session', '_haoge_callrecorder_active||_haoge_callrecorder_finishing',
             'HaogeCallRecorderSystemAudioOwnerNative', 'HaogeCallRecorderSystemAudioOwnerUnknown',
             'self->_haoge_callrecorder_directOwner=session;', 'self->_haoge_callrecorder_directRequested=YES;',
             '[selfhaoge_callrecorder_startLocked];')
    start = compact(between(hook, '- (void)haoge_callrecorder_startLocked {', '- (void)haoge_callrecorder_stopLockedWithReason:'))
    contains(start, 'BOOLdirectRequest=_haoge_callrecorder_directRequested;',
             '(voipRequest||directRequest)?HaogeCallRecorderVoIPEnabled():HaogeSpringTwelveOn(@"callRecordingEnabled")',
             'if(_haoge_callrecorder_active||_haoge_callrecorder_finishing||!preferenceEnabled)',
             'directRequest?HaogeCallRecorderSessionSourceWeChatDirect:',
             'HaogeCallRecorderResolveHelper(@"HaogeCallRecorderRealtime")', 'HaogeCallRecorderSpawn(helper,@[output],&pid)')
    require(hc.count('HaogeCallRecorderRecordingWorker*worker=[HaogeCallRecorderRecordingWorkernew]') == 1, 'one shared worker allocation site')
    require(hc.count('HaogeCallRecorderSpawn(helper,@[output],&pid)') == 1, 'one coordinator worker spawn call')
    require(hc.count('if(_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect)return;') >= 2,
            'CallKit snapshot and individual events cannot stop direct owner')
    contains(hc, 'if(self->_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect){if(status==1)',
             'self->_haoge_callrecorder_directOwner=0;', 'HaogeCallRecorderPublishWeChatRecording')

    # Scan source inputs, not generated CI toolchains/packages. A verifier is not
    # a package-content audit; the parent's separate package check remains required.
    paths = subprocess.check_output([
        'rg', '--files', '--hidden', '-g', '!.git/**', '-g', '!.theos*/**',
        '-g', '!packages/**', '-g', '!artifacts/**', '-g', '!**/.build/**', str(ROOT)
    ], text=True).splitlines()
    forbidden_magic = {b'\x7fELF', b'\xcf\xfa\xed\xfe', b'\xfe\xed\xfa\xcf',
                       b'\xce\xfa\xed\xfe', b'\xfe\xed\xfa\xce', b'\xca\xfe\xba\xbe',
                       b'\xbe\xba\xfe\xca', b'\xca\xfe\xba\xbf', b'\xbf\xba\xfe\xca'}
    for name in paths:
        path = Path(name)
        rel = path.relative_to(ROOT).as_posix()
        require(path.suffix.lower() not in {'.dylib', '.o', '.a', '.so', '.deb', '.ipa'}, 'forbidden binary input: ' + rel)
        with path.open('rb') as f:
            header = f.read(8)
        require(header[:4] not in forbidden_magic and not header.startswith(b'!<arch>'), 'binary magic in source tree: ' + rel)
        if path.suffix in {'.xm', '.mm', '.m', '.h', '.c', '.cpp', '.plist'}:
            source = path.read_text(encoding='utf-8')
            require(not re.search(r'RainCall|com\.rain\.raincall|MUtoolRecord|MUtoolMixer', code(source), re.I), 'third-party sample/name/notification in executable source: ' + rel)
    ci = text('.github/workflows/build.yml')
    contains(ci, 'tests/haoge-wechat-direct-tests.c', 'scripts/verify-wechat-direct.py',
             'python3 scripts/verify-callkit-recording.py', 'python3 scripts/verify-haoge-recording.py',
             'HaogeCallRecorderPCM.cpp HaogeRealtimeHelper/host-test.cpp', 'sh build.sh roothide')


def main():
    global ROOT
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=ROOT, help='source checkout to verify (read-only)')
    args = parser.parse_args()
    ROOT = args.root.resolve()
    try:
        verify()
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        errors.append('cannot complete required check: ' + str(exc))
    if errors:
        for error in errors:
            print('FAIL:', error, file=sys.stderr)
        print(f'FAIL structural verifier: {len(errors)} failures / {checks} checks', file=sys.stderr)
        return 1
    print(f'PASS WeChat direct structural verifier: {checks} checks; {len(BASELINE82)-1} exact-82 file SHA pins + original-82 contract projection + 2 shared-worker/control spans')
    print('PASS source-only: default OFF, WeChat-only target, original-success lifecycle hooks, live claimed-PID checks, lease/session stop isolation and one worker')
    print('NOT PROVEN: authenticated Darwin sender, iOS compilation/linking, injection, audio, routing, permissions or real-device behavior; no iOS sample was run')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
