#!/usr/bin/env python3
"""Verify the integrated HaogeSpringTwelve arm64e package and recording helper."""
from pathlib import Path
import hashlib, plistlib, re, runpy, struct, subprocess, sys, tarfile, tempfile

project = Path(__file__).resolve().parent.parent
power = runpy.run_path(str(project / 'scripts/verify-power-package.py'))
verify_macho = power['verify_macho']
package = Path(sys.argv[1]).resolve()
def field(name):
    return subprocess.check_output(['dpkg-deb', '-f', str(package), name], text=True).strip()
assert field('Package') == 'com.haoge.springtwelve'
assert field('Architecture') == 'iphoneos-arm64e'
assert re.fullmatch(r'5\.2\.0-[1-9][0-9]*', field('Version'))
assert field('Name') == '设置合集'
assert field('Description') == '多款桌面与电话小功能汇总，轻量自定义，原生风格。'

with tempfile.TemporaryDirectory(prefix='haoge-package-verify-') as folder:
    root = Path(folder)
    subprocess.run(['dpkg-deb', '-x', str(package), str(root)], check=True)
    power['verify_power_package'](package, root)
    bundles = list(root.rglob('HaogeSpringTwelvePrefs.bundle'))
    assert len(bundles) == 1
    bundle = bundles[0]
    subprocess.run([sys.executable, str(project / 'scripts/verify-preferences.py'), str(bundle)], check=True)
    kayoko_page = bundle / 'Kayoko.plist'
    assert kayoko_page.is_file(), 'Kayoko preference page missing from shared bundle'
    kayoko_items = plistlib.loads(kayoko_page.read_bytes()).get('items', [])
    assert any(x.get('key') == 'Enabled' and x.get('defaults') == 'codes.aurora.kayoko.preferences' for x in kayoko_items)
    assert any(x.get('key') == 'MaximumHistoryAmount' for x in kayoko_items)
    assert any(x.get('key') == 'ActivationMethod' for x in kayoko_items)
    assert {x.get('key') for x in kayoko_items if x.get('key')} == {'Enabled', 'MaximumHistoryAmount', 'ActivationMethod'}
    root_page = plistlib.loads((bundle / 'HaogeSpringTwelveRoot.plist').read_bytes())
    assert {'cell':'PSGroupCell', 'label':'剪贴板管理'} in root_page['items']
    assert {'cell':'PSLinkCell', 'label':'Kayoko 剪贴板管理', 'detail':'HaogeSpringTwelveKayokoPrefsController'} in root_page['items']
    prefs = bundle / 'HaogeSpringTwelvePrefs'
    verify_macho(prefs)
    prefs_binary = prefs.read_bytes()
    for marker in (b'codes.aurora.kayoko.preferences', b'codes.aurora.kayoko.preferences.reload',
                   b'initWithSuiteName:', b'setPersistentDomain:forName:',
                   b'haoge_springtwelve_migrateLegacyKayokoPreferences',
                   b'HaogeSpringTwelveKayokoPrefsController'):
        assert marker in prefs_binary, ('Kayoko preference reader/writer missing from shared bundle', marker)

    dylibs = list(root.rglob('*.dylib'))
    expected_dylibs = {'HaogeSpringTwelve.dylib', 'HaogeWeChatDirect.dylib',
                       'KayokoCore.dylib', 'KayokoHelper.dylib'}
    assert len(dylibs) == 4 and {p.name for p in dylibs} == expected_dylibs
    main_dylib = next(p for p in dylibs if p.name == 'HaogeSpringTwelve.dylib')
    probe_dylib = next(p for p in dylibs if p.name == 'HaogeWeChatDirect.dylib')
    kayoko_core = next(p for p in dylibs if p.name == 'KayokoCore.dylib')
    kayoko_helper = next(p for p in dylibs if p.name == 'KayokoHelper.dylib')
    verify_macho(kayoko_core)
    verify_macho(kayoko_helper)
    core_bytes = kayoko_core.read_bytes()
    for marker in (b'ApelinLoaded', b'UIStatusBarWindow',
                   b'KayokoHistoryDidChangeNotification', b'codes.aurora.kayoko.core.show'):
        assert marker in core_bytes, ('Kayoko Core runtime missing from its dedicated dylib', marker)
    helper_bytes = kayoko_helper.read_bytes()
    for marker in (b'UIKeyboardAutocorrectionController', b'UISystemKeyboardDockController',
                   b'dictationItemButtonWasPressed', b'codes.aurora.kayoko.preferences.reload'):
        assert marker in helper_bytes, ('Kayoko Helper runtime missing from its dedicated dylib', marker)
    core_filters = list(root.rglob('KayokoCore.plist'))
    helper_filters = list(root.rglob('KayokoHelper.plist'))
    assert len(core_filters) == len(helper_filters) == 1
    assert plistlib.loads(core_filters[0].read_bytes()) == {'Filter': {'Bundles': ['com.apple.springboard']}}
    assert plistlib.loads(helper_filters[0].read_bytes()) == {'Filter': {'Bundles': ['com.apple.UIKit']}}
    binary = main_dylib.read_bytes()
    assert b'KayokoCoreStartup' not in binary and b'KayokoHelperStartup' not in binary
    assert b'@loader_path/.jbroot/usr/lib/libsandy.dylib' not in binary, 'Sandy must not be a hard dependency of the collection main dylib'
    for marker in (b'SSCoordinator', b'AxsAIPlugin', b'AxsOCREngine', b'AxsAnnotationViewController', b'AxsLongScreenshotCoordinator', b'AIBaseURL', b'AIAPIKey'):
        assert marker in binary, ('Area Screenshot module missing from main dylib', marker)
    assert not list(root.rglob('HaogeSpringTwelveSnapper.plist'))
    assert not list(root.rglob('Snapper4Resources.bundle'))
    verify_macho(probe_dylib)
    probe_filters = list(root.rglob('HaogeWeChatDirect.plist'))
    assert len(probe_filters) == 1
    assert plistlib.loads(probe_filters[0].read_bytes()) == {'Filter':{'Bundles':['com.tencent.xin']}}
    probe_bytes = probe_dylib.read_bytes()
    for marker in (b'HaogeWeChatDirect',b'AVAudioSession',b'setActive:withOptions:error:',b'com.haoge.springtwelve.wechat-direct.event'):
        assert marker in probe_bytes, ('WeChat-only observer missing',marker)
    for forbidden in (b'ATAudioTap',b'AudioQueueNewInput',b'RainCall',b'com.rain.raincall',b'kTCCServiceMicrophone'):
        assert forbidden not in probe_bytes, ('Unexpected capture or third-party code in observer',forbidden)
    binary = main_dylib.read_bytes()
    assert b'HaogeCallRecorderWeChatBridge' in binary and b'proc_pidpath' in binary
    for marker in (b'HaogeCallRecorderCallRecorder', b'HaogeCallRecorderRecordingListViewController',
                   b'callRecordingEnabled', b'callRecordingListEnabled', b'captureReplaceFavoritesTab',
                   b'haoge_springtwelve_voipRecordingEnabled', b'HaogeCallRecorderVoIPPolicy',
                   b'callObserver:callChanged:', b'hasConnected', b'hasEnded',
                   b'HaogeCallRecorderRealtime'):
        assert marker in binary, ('recording code missing from the single tweak dylib', marker)
    for marker in (b'SBHomeGesturePanGestureRecognizer', b'_shouldBegin',
                   b'translationInView:', b'velocityInView:', b'disableBottomHomeBarSwipe',
                   b'SBHomeGestureFinalDestinationSwitcherModifier', b'currentFinalDestination'):
        assert marker in binary, ('home-bar early veto missing from the same injection dylib', marker)
    for marker in (b'hideAirDrop', b'UISUIActivityViewControllerConfiguration',
                   b'initWithActivityItemsConfiguration:', b'setExcludedActivityTypes:',
                   b'shouldSkipPeopleSuggestions', b'setShouldSkipPeopleSuggestions:'):
        assert marker in binary, ('AirDrop module missing from the same injection dylib', marker)
    for marker in (b'suppressBatteryServiceWarnings', b'suppressSoftwareUpdatePrompt',
                   b'BatteryUIResourceClass', b'getBatteryServiceSuggestion',
                   b'FLGroupViewModelImpl', b'softwareupdate',
                   b'suppressActivationPrompt', b'BuddyUpdateFinishedController',
                   b'controllerNeedsToRunForClass:', b'_createConditionalFlowItemForClass:',
                   b'_dismissWithAction:'):
        assert marker in binary, ('guard module missing from the same injection dylib', marker)
    assert b'AxsCallRecorder' not in binary
    for marker in (b'weTypeVoiceNoJump', b'com.tencent.wetype', b'WXKBURL_STARTVOICERECORD',
                   b'animationDisabled', b'objectForActivationSetting:', b'flagForActivationSetting:',
                   b'snapshotViewAfterScreenUpdates:'):
        assert marker in binary, ('WeType voice module missing from the single tweak dylib', marker)
    for marker in (b'ios27StatusBarEnabled', b'STUIStatusBarWifiSignalView', b'_batteryTextColor',
                   b'motionX120HzRecordingEnabled', b'RPMovieWriter', b'maximumFramesPerSecond',
                   b'startSessionWithPID:windowSize:systemRecording:contextIDs:outputHandler:didStartHandler:'):
        assert marker in binary, ('Misc module missing from the same injection dylib', marker)

    filters = list(root.rglob('HaogeSpringTwelve.plist'))
    assert len(filters) == 1
    assert plistlib.loads(filters[0].read_bytes()).get('Filter') == {
        'Mode': 'Any',
        'Bundles': ['com.apple.springboard', 'com.apple.mobilephone', 'com.apple.UIKit',
                    'com.apple.UserNotificationsUIServer', 'com.apple.springboard.SpringBoardOutofCallUI',
                    'com.apple.Preferences', 'com.apple.purplebuddy'],
        'Executables': ['druid', 'pasted', 'SpringBoard', 'backboardd', 'replayd'],
    }

    kayoko_profile = root / 'Library/libSandy/Kayoko.plist'
    assert kayoko_profile.is_file(), 'Kayoko Sandy profile missing'
    profile = plistlib.loads(kayoko_profile.read_bytes())
    assert '*' in profile.get('AllowedProcesses', [])
    paths = {x.get('path') for x in profile.get('Extensions', []) if x.get('type') == 'file'}
    assert '/var/mobile/Library/Preferences/codes.aurora.kayoko.preferences.plist' in paths
    assert '/var/mobile/Library/codes.aurora.kayoko' in paths
    kayoko_daemon = root / 'usr/libexec/kayokod'
    verify_macho(kayoko_daemon)
    assert (root / 'Library/LaunchDaemons/codes.aurora.kayokod.plist').is_file()

    helpers = list(root.rglob('HaogeCallRecorderRealtime'))
    assert len(helpers) == 1
    helper = helpers[0]
    verify_macho(helper)
    assert helper.stat().st_mode & 0o7777 == 0o755
    ldid = subprocess.check_output(['which','ldid'], text=True).strip()
    ent = plistlib.loads(subprocess.check_output([ldid, '-e', str(helper)]))
    for key in ('platform-application','com.apple.coreaudio.CanRecordWithoutSessionActivation',
                'com.apple.coreaudio.CanTapTelephony','com.apple.coreaudio.app-tap',
                'com.apple.coreaudio.private.SystemWideTap','com.apple.private.security.no-container'):
        assert ent.get(key) is True, key
    assert 'kTCCServiceMicrophone' in ent.get('com.apple.private.tcc.allow', [])

    licenses = list(root.rglob('LAME-COPYING'))
    assert len(licenses) == 1
    assert not list(root.rglob('libmp3lame.a')) and not list(root.rglob('lame-3.100.tar.gz'))
    assert not list(root.rglob('CallRecordings')) and not list(root.rglob('*.mp3'))
    icon = bundle / 'icon@2x.png'
    png = icon.read_bytes()
    assert png[:8] == b'\x89PNG\r\n\x1a\n' and struct.unpack_from('>II', png, 16) == (60,60)
    assert hashlib.sha256(png).hexdigest() == 'fc9b40bda6581f7fe60725ea16f648a8c6640254480268536b51ef5b929e1096'

    payload = subprocess.check_output(['dpkg-deb','--fsys-tarfile',str(package)])
    import io
    with tarfile.open(fileobj=io.BytesIO(payload), mode='r|*') as archive:
        for item in archive:
            assert item.uid == 0 and item.gid == 0, ('non-root package ownership', item.name)
    print('PASS one HaogeSpringTwelve injection dylib + separately signed realtime helper')
    print('PASS arm64e signatures, helper entitlements/mode, phone settings, icon, license, no user audio')
print('Package SHA256', hashlib.sha256(package.read_bytes()).hexdigest())
