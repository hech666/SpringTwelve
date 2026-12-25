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
assert re.fullmatch(r'5\.2\.4-[1-9][0-9]*', field('Version'))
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
    assert {'cell':'PSLinkCell', 'label':'剪切板', 'detail':'HaogeSpringTwelveKayokoPrefsController'} in root_page['items']
    assert {'cell':'PSLinkCell', 'label':'杂七杂八', 'detail':'HaogeSpringTwelveMiscListController'} in root_page['items']
    assert {'cell':'PSLinkCell', 'label':'液态玻璃', 'detail':'HaogeSpringTwelveLiquidGlassListController'} in root_page['items']
    assert not any(x.get('label') in {'剪贴板管理','应用数据'} for x in root_page['items'])
    misc_page = plistlib.loads((bundle / 'HaogeSpringTwelveMisc.plist').read_bytes())
    assert any(x == {'cell':'PSSwitchCell','label':'上滑图标打开应用数据','key':'SwipeUpEnabled','defaults':'com.fouadraheb.appdata','default':True,'PostNotification':'com.fouadraheb.appdata.swipeup-preferences-changed'} for x in misc_page['items'])
    prefs = bundle / 'HaogeSpringTwelvePrefs'
    verify_macho(prefs)
    prefs_binary = prefs.read_bytes()
    assert b'ADPreferencesController' not in prefs_binary and b'ADSelectListTableViewController' not in prefs_binary
    assert not (bundle / 'AppData@2x.png').exists() and not (bundle / 'AppData@3x.png').exists()
    assert not list(root.rglob('AppDataPrefs.bundle')), 'Standalone AppData preference bundle must not be installed'
    for marker in (b'codes.aurora.kayoko.preferences', b'codes.aurora.kayoko.preferences.reload',
                   b'initWithSuiteName:', b'setPersistentDomain:forName:',
                   b'haoge_springtwelve_migrateLegacyKayokoPreferences',
                   b'HaogeSpringTwelveKayokoPrefsController',
                   b'HaogeSpringTwelveLiquidGlassListController',
                   b'com.axs.home-backdrop-glass-test',
                   b'AxsHomeBackdropGlassTestSliderCell'):
        assert marker in prefs_binary, ('Preference reader/writer missing from shared bundle', marker)

    dylibs = list(root.rglob('*.dylib'))
    expected_dylibs = {'HaogeSpringTwelve.dylib', 'HaogeWeChatDirect.dylib', 'liquideffectUIKit.dylib', 'RemoveWidgetBackground.dylib'}
    assert len(dylibs) == 4 and {p.name for p in dylibs} == expected_dylibs
    main_dylib = next(p for p in dylibs if p.name == 'HaogeSpringTwelve.dylib')
    probe_dylib = next(p for p in dylibs if p.name == 'HaogeWeChatDirect.dylib')
    liquid_ui_dylib = next(p for p in dylibs if p.name == 'liquideffectUIKit.dylib')
    rwb_dylib = next(p for p in dylibs if p.name == 'RemoveWidgetBackground.dylib')
    assert not list(root.rglob('liquideffect.dylib')), 'Liquid Glass main library must be merged into HaogeSpringTwelve.dylib'
    assert not list(root.rglob('liquideffect.plist')), 'Liquid Glass main filter must be merged into HaogeSpringTwelve.plist'
    assert not list(root.rglob('AxsHomeBackdropGlassTestPrefs.bundle')), 'Standalone Liquid Glass preference bundle must not be installed'
    liquid_filters = list(root.rglob('liquideffectUIKit.plist'))
    assert len(liquid_filters) == 1 and plistlib.loads(liquid_filters[0].read_bytes()) == {'Filter':{'Bundles':['com.apple.UIKit']}}
    rwb_filters = list(root.rglob('RemoveWidgetBackground.plist'))
    assert len(rwb_filters) == 1 and plistlib.loads(rwb_filters[0].read_bytes()) == {
        'Filter':{'Bundles':['com.apple.chronod', 'com.apple.springboard',
                             'com.apple.chrono.WidgetRenderer-Default', 'com.apple.chrono.WidgetRenderer-CarPlay']}}
    binary = main_dylib.read_bytes()
    for marker in (b'SBIconImageView', b'appDataDidSwipeUp:', b'ADDataViewController',
                   b'com.fouadraheb.appdata', b'ADVersionController',
                   b'com.fouadraheb.appdata.swipeup-preferences-changed', b'ADIconRenderHooks'):
        assert marker in binary, ('Merged AppData runtime missing from main dylib', marker)
    appdata_filters = list(root.rglob('AppData.plist'))
    assert not appdata_filters, 'AppData must use the main dylib injection filter when merged'
    appdata_resources = root / 'Library/Application Support/AppData/Resources.bundle'
    assert appdata_resources.is_dir() and len(list(appdata_resources.iterdir())) >= 20
    for marker in (b'ApelinLoaded', b'UIStatusBarWindow',
                   b'KayokoHistoryDidChangeNotification', b'codes.aurora.kayoko.core.show',
                   b'UIKeyboardAutocorrectionController', b'UISystemKeyboardDockController',
                   b'dictationItemButtonWasPressed', b'codes.aurora.kayoko.preferences.reload'):
        assert marker in binary, ('Merged Kayoko runtime missing from main dylib', marker)
    assert b'com.apple.springboard' in binary and b'SpringBoard' in binary, 'Kayoko Core process guard missing'
    assert b'KayokoCore.dylib' not in binary and b'KayokoHelper.dylib' not in binary
    assert not list(root.rglob('KayokoCore.dylib')) and not list(root.rglob('KayokoHelper.dylib'))
    assert not list(root.rglob('KayokoCore.plist')) and not list(root.rglob('KayokoHelper.plist'))
    loaded_main = set(power['macho_loaded_dylibs'](binary))
    assert any(name.endswith('/libsandy.dylib') for name in loaded_main), 'Merged Kayoko Helper Sandy dependency missing'
    assert b'@loader_path/.jbroot/usr/lib/libsandy.dylib' in binary
    for marker in (b'SSCoordinator', b'AxsAIPlugin', b'AxsOCREngine', b'AxsAnnotationViewController', b'AxsLongScreenshotCoordinator', b'AIBaseURL', b'AIAPIKey'):
        assert marker in binary, ('Area Screenshot module missing from main dylib', marker)
    assert not list(root.rglob('HaogeSpringTwelveSnapper.plist'))
    assert not list(root.rglob('Snapper4Resources.bundle'))
    verify_macho(probe_dylib)
    verify_macho(liquid_ui_dylib)
    verify_macho(rwb_dylib)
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
    for marker in (b'AxsHomeBackdropGlassTest', b'com.axs.home-backdrop-glass-test',
                   b'touchFlowPanelEnabled', b'dynamicIslandGlowEnabled', b'refractionThickness'):
        assert marker in binary, ('Liquid Glass module missing from the merged main dylib', marker)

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
    print('PASS merged AppData runtime in HaogeSpringTwelve.dylib + WeChat direct; no AppData.dylib/filter; shared toggle/resources and arm64e signatures/helper checks verified')
    print('PASS arm64e signatures, helper entitlements/mode, phone settings, icon, license, no user audio')
print('Package SHA256', hashlib.sha256(package.read_bytes()).hexdigest())
