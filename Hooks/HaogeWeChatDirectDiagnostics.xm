#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#include <atomic>
#import "HaogeSpringTwelveSwitches.h"
#import "HaogeSpringTwelvePreferences.h"

static NSString * const HaogeWeChatDirectRecordingEnabledKey = @"haoge_springtwelve_voipRecordingEnabled";

// WeChat 8.0.69 direct-call phase 1 is deliberately observation-only. It
// records state transitions, never calls a private selector, and never starts
// the realtime helper. A voice message or ordinary media session must not be
// mistaken for a call until a stable target-specific signal is known.
static BOOL HaogeWeChatDirectEnabled(void) {
    return HaogeSpringTwelveOn(HaogeWeChatDirectRecordingEnabledKey);
}

// The container log is authoritative. The old global path is only a best-effort
// mirror; neither sandbox grants nor configuration values are changed here.
static NSString *HaogeWeChatDirectDiagnosticsPath(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/HaogeCallRecorder/Diagnostics/HaogeWeChat-direct-diagnostics.log"];
}

static BOOL HaogeWeChatDirectAppend(NSString *path, NSData *data, NSError **error) {
    NSFileManager *manager = NSFileManager.defaultManager;
    if (![manager createDirectoryAtPath:path.stringByDeletingLastPathComponent
           withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:error]) return NO;
    NSDictionary *attributes = [manager attributesOfItemAtPath:path error:NULL];
    if ([attributes[NSFileSize] unsignedLongLongValue] + data.length > 131072) {
        NSString *previous = [path stringByAppendingString:@".previous"];
        if ([manager fileExistsAtPath:previous] && ![manager removeItemAtPath:previous error:error]) return NO;
        if (![manager moveItemAtPath:path toPath:previous error:error]) return NO;
    }
    if (![manager fileExistsAtPath:path]) {
        if (![[NSData data] writeToFile:path options:NSDataWritingAtomic error:error]) return NO;
        if (![manager setAttributes:@{NSFilePosixPermissions:@0600} ofItemAtPath:path error:error]) return NO;
    }
    NSFileHandle *file = [NSFileHandle fileHandleForWritingToURL:[NSURL fileURLWithPath:path] error:error];
    if (!file) return NO;
    @try {
        BOOL result = [file seekToEndReturningOffset:NULL error:error] && [file writeData:data error:error];
        BOOL closed = [file closeAndReturnError:result ? error : NULL];
        return result && closed;
    } @catch (__unused NSException *exception) {
        @try { [file closeAndReturnError:NULL]; } @catch (__unused NSException *ignored) {}
        if (error) *error = [NSError errorWithDomain:@"com.haoge.springtwelve.diagnostics" code:1 userInfo:nil];
        return NO;
    }
}

// Only infrastructure health may bypass the opt-in gate. No audio state,
// controller classes or runtime enumeration may use this entry point directly.
static void HaogeWeChatDirectEmit(NSString *message, BOOL detail) {
    static dispatch_queue_t writer;
    static std::atomic_uint pending(0);
    static dispatch_once_t once;
    dispatch_once(&once, ^{ writer = dispatch_queue_create("com.haoge.springtwelve.wechat-diagnostics", DISPATCH_QUEUE_SERIAL); });
    if (pending.fetch_add(1) >= 256) { pending.fetch_sub(1); return; }
    dispatch_async(writer, ^{
      @autoreleasepool {
       @try {
        if (detail && !HaogeWeChatDirectEnabled()) return;
        NSLog(@"[HaogeWeChatDirect] %@", message);
        static BOOL useCache, mirrorChecked, mirrorAvailable;
        NSString *cache = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Caches/HaogeCallRecorder/Diagnostics/HaogeWeChat-direct-diagnostics.log"];
        NSString *local = useCache ? cache : HaogeWeChatDirectDiagnosticsPath();
        NSData *line = [[NSString stringWithFormat:@"%.3f %@\n", NSDate.date.timeIntervalSince1970, message] dataUsingEncoding:NSUTF8StringEncoding];
        NSError *error = nil;
        BOOL written = HaogeWeChatDirectAppend(local, line, &error);
        if (!written && !useCache) {
            NSString *failure = [NSString stringWithFormat:@"local-documents-failed domain=%@ code=%ld; trying-container-cache", error.domain ?: @"unknown", (long)error.code];
            NSLog(@"[HaogeWeChatDirect] %@", failure);
            NSData *fallback = [[NSString stringWithFormat:@"%.3f %@\n%@", NSDate.date.timeIntervalSince1970, failure, [[NSString alloc] initWithData:line encoding:NSUTF8StringEncoding]] dataUsingEncoding:NSUTF8StringEncoding];
            error = nil;
            written = HaogeWeChatDirectAppend(cache, fallback, &error);
            if (written) { useCache = YES; local = cache; }
        }
        if (!written) NSLog(@"[HaogeWeChatDirect] local-write-failed domain=%@ code=%ld", error.domain ?: @"unknown", (long)error.code);
        if (!mirrorChecked || mirrorAvailable) {
            NSError *mirrorError = nil;
            mirrorAvailable = HaogeWeChatDirectAppend(@"/var/mobile/Documents/CallRecordings/Diagnostics/HaogeWeChat-direct-diagnostics.log", line, &mirrorError);
            if (!mirrorChecked || !mirrorAvailable) {
                NSString *health = [NSString stringWithFormat:@"%.3f global-mirror writable=%d domain=%@ code=%ld; container-log-primary\n", NSDate.date.timeIntervalSince1970, mirrorAvailable, mirrorError.domain ?: @"none", (long)mirrorError.code];
                NSLog(@"[HaogeWeChatDirect] %@", health);
                if (written) HaogeWeChatDirectAppend(local, [health dataUsingEncoding:NSUTF8StringEncoding], NULL);
            }
            mirrorChecked = YES;
        }
       } @catch (__unused NSException *exception) {
            NSLog(@"[HaogeWeChatDirect] writer-exception code=1");
       } @finally { pending.fetch_sub(1); }
      }
    });
}

static void HaogeWeChatDirectStatus(NSString *message) {
    HaogeWeChatDirectEmit(message, NO);
}

static void HaogeWeChatDirectLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static void HaogeWeChatDirectLog(NSString *format, ...) {
    if (!HaogeWeChatDirectEnabled()) return;
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    HaogeWeChatDirectEmit(message, YES);
}

static void HaogeWeChatDirectPreferenceStatus(NSString *reason) {
    // File access is attempted only at startup/preferences-change/foreground,
    // never from an audio hook. Log no settings dictionary or container paths.
    NSError *readError = nil, *parseError = nil;
    NSData *data = [NSData dataWithContentsOfFile:haoge_springtwelve_preferencesPath() options:0 error:&readError];
    id decoded = data ? [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:&parseError] : nil;
    BOOL dictionary = [decoded isKindOfClass:NSDictionary.class];
    id fileKey = dictionary ? decoded[HaogeWeChatDirectRecordingEnabledKey] : nil;
    id effectiveKey = [[HaogeSpringTwelveConfig haoge_springtwelve_shared] haoge_springtwelve_valueForKey:HaogeWeChatDirectRecordingEnabledKey defaultValue:nil];
    NSString *keyKind = !effectiveKey ? @"missing" : ([effectiveKey respondsToSelector:@selector(boolValue)] ? @"boolean-compatible" : @"invalid");
    HaogeWeChatDirectStatus([NSString stringWithFormat:@"prefs reason=%@ fileRead=%d dictionary=%d fileKeyPresent=%d effectiveKey=%@ enabled=%d readDomain=%@ readCode=%ld parseDomain=%@ parseCode=%ld", reason, data != nil, dictionary, fileKey != nil, keyKind, HaogeWeChatDirectEnabled(), readError.domain ?: @"none", (long)readError.code, parseError.domain ?: @"none", (long)parseError.code]);
}

static NSString *HaogeWeChatDirectTopController(void) {
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *candidate in ((UIWindowScene *)scene).windows) {
            if (candidate.isKeyWindow && !candidate.hidden) { window = candidate; break; }
        }
        if (window) break;
    }
    if (!window) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *candidate in ((UIWindowScene *)scene).windows) {
                if (!candidate.hidden && candidate.alpha > 0.01 && candidate.rootViewController) { window = candidate; break; }
            }
            if (window) break;
        }
    }
    UIViewController *controller = window.rootViewController;
    for (NSUInteger depth = 0; controller && depth < 12; ++depth) {
        UIViewController *next = controller.presentedViewController;
        if (!next && [controller isKindOfClass:UINavigationController.class])
            next = [(UINavigationController *)controller visibleViewController];
        if (!next && [controller isKindOfClass:UITabBarController.class])
            next = [(UITabBarController *)controller selectedViewController];
        if (!next || next == controller) break;
        controller = next;
    }
    return controller ? NSStringFromClass(controller.class) : @"<none>";
}

static NSString *HaogeWeChatDirectPorts(NSArray<AVAudioSessionPortDescription *> *ports) {
    NSMutableArray *types = [NSMutableArray array];
    for (AVAudioSessionPortDescription *port in ports) {
        if (port.portType.length) [types addObject:port.portType];
    }
    return types.count ? [types componentsJoinedByString:@","] : @"<none>";
}

static void HaogeWeChatDirectAudioSnapshot(NSString *reason) {
    if (!HaogeWeChatDirectEnabled()) return;
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ HaogeWeChatDirectAudioSnapshot(reason); });
        return;
    }
    AVAudioSession *session = AVAudioSession.sharedInstance;
    AVAudioSessionRouteDescription *route = session.currentRoute;
    HaogeWeChatDirectLog(@"audio reason=%@ otherAudio=%d inputAvailable=%d category=%@ mode=%@ inputs=%@ outputs=%@ top=%@",
                         reason ?: @"unknown", session.isOtherAudioPlaying, session.isInputAvailable,
                         session.category ?: @"<none>", session.mode ?: @"<none>",
                         HaogeWeChatDirectPorts(route.inputs), HaogeWeChatDirectPorts(route.outputs),
                         HaogeWeChatDirectTopController());
}

static void HaogeWeChatDirectEnumerateCandidates(void) {
    if (!HaogeWeChatDirectEnabled()) return;
    int count = objc_getClassList(NULL, 0);
    if (count <= 0) return;
    Class *classes = (Class *)malloc(sizeof(Class) * (NSUInteger)count);
    if (!classes) return;
    int capacity = count;
    count = MIN(objc_getClassList(classes, capacity), capacity);
    NSUInteger logged = 0;
    NSArray *terms = @[@"voip", @"voice", @"video", @"call", @"rtc", @"audio"];
    for (int i = 0; i < count && logged < 160; ++i) {
        NSString *name = NSStringFromClass(classes[i]);
        NSString *folded = name.lowercaseString;
        BOOL match = NO;
        for (NSString *term in terms) if ([folded containsString:term]) { match = YES; break; }
        if (!match) continue;
        NSMutableArray *selectors = [NSMutableArray array];
        unsigned int methodCount = 0;
        Method *methods = class_copyMethodList(classes[i], &methodCount);
        for (unsigned int m = 0; m < methodCount && selectors.count < 32; ++m) {
            SEL selector = method_getName(methods[m]);
            NSString *selectorName = NSStringFromSelector(selector);
            NSString *selectorFolded = selectorName.lowercaseString;
            for (NSString *term in terms) {
                if ([selectorFolded containsString:term]) { [selectors addObject:selectorName]; break; }
            }
        }
        free(methods);
        if (selectors.count) {
            HaogeWeChatDirectLog(@"candidate class=%@ selectors=%@", name, selectors);
            ++logged;
        }
    }
    free(classes);
    HaogeWeChatDirectLog(@"candidate enumeration complete classes=%d matched=%lu", count, (unsigned long)logged);
}

static void HaogeWeChatDirectObservePreferenceState(NSString *reason) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ HaogeWeChatDirectObservePreferenceState(reason); });
        return;
    }
    static BOOL wasEnabled, enumerated;
    static NSUInteger generation;
    HaogeWeChatDirectPreferenceStatus(reason);
    BOOL enabled = HaogeWeChatDirectEnabled();
    if (enabled != wasEnabled) ++generation;
    if (enabled && !wasEnabled && !enumerated) {
        NSUInteger scheduledGeneration = generation;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (generation != scheduledGeneration || !HaogeWeChatDirectEnabled()) return;
            enumerated = YES;
            HaogeWeChatDirectEnumerateCandidates();
            HaogeWeChatDirectAudioSnapshot(@"enabled-enumeration");
        });
    }
    wasEnabled = enabled;
    HaogeWeChatDirectAudioSnapshot(reason);
}

%group HaogeWeChatDirectDiagnostics
%hook AVAudioSession
- (BOOL)setActive:(BOOL)active error:(NSError **)error {
    BOOL result = %orig;
    if (!HaogeWeChatDirectEnabled()) return result;
    HaogeWeChatDirectLog(@"setActive active=%d result=%d error=%ld", active, result, !result && error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setActive");
    return result;
}
- (BOOL)setActive:(BOOL)active withOptions:(AVAudioSessionSetActiveOptions)options error:(NSError **)error {
    BOOL result = %orig;
    if (!HaogeWeChatDirectEnabled()) return result;
    HaogeWeChatDirectLog(@"setActiveOptions active=%d options=%lu result=%d error=%ld", active, (unsigned long)options, result, !result && error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setActive-options");
    return result;
}
- (BOOL)setCategory:(AVAudioSessionCategory)category mode:(AVAudioSessionMode)mode options:(AVAudioSessionCategoryOptions)options error:(NSError **)error {
    BOOL result = %orig;
    if (!HaogeWeChatDirectEnabled()) return result;
    HaogeWeChatDirectLog(@"setCategory category=%@ mode=%@ options=%lu result=%d error=%ld", category, mode, (unsigned long)options, result, !result && error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setCategory");
    return result;
}
- (BOOL)setMode:(AVAudioSessionMode)mode error:(NSError **)error {
    BOOL result = %orig;
    if (!HaogeWeChatDirectEnabled()) return result;
    HaogeWeChatDirectLog(@"setMode mode=%@ result=%d error=%ld", mode, result, !result && error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setMode");
    return result;
}
%end
%end

%ctor {
    @autoreleasepool {
        NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
        NSString *process = NSProcessInfo.processInfo.processName;
        if (![bundleID isEqualToString:@"com.tencent.xin"] &&
            ![process isEqualToString:@"WeChat"] &&
            ![process isEqualToString:@"MicroMessenger"]) return;
        // This minimal marker deliberately precedes both the audio class and
        // opt-in checks, so a missing preference cannot hide successful injection.
        HaogeWeChatDirectStatus([NSString stringWithFormat:@"bootstrap-v2 loaded version=%@ build=%@ audioClass=%d", NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"<none>", NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] ?: @"<none>", NSClassFromString(@"AVAudioSession") != Nil]);
        if (NSClassFromString(@"AVAudioSession")) { %init(HaogeWeChatDirectDiagnostics); }
        dispatch_async(dispatch_get_main_queue(), ^{
            // Always install observers. Their detailed output still checks the
            // original default-OFF switch, including queued work after opt-out.
            [NSNotificationCenter.defaultCenter addObserverForName:HaogeSpringTwelvePreferencesChanged object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                HaogeWeChatDirectObservePreferenceState(@"preferences-changed");
            }];
            for (NSNotificationName name in @[AVAudioSessionRouteChangeNotification,
                                               AVAudioSessionInterruptionNotification,
                                               AVAudioSessionSilenceSecondaryAudioHintNotification,
                                               UIApplicationDidBecomeActiveNotification,
                                               UIApplicationWillResignActiveNotification]) {
                [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    if ([note.name isEqualToString:UIApplicationDidBecomeActiveNotification]) {
                        [[HaogeSpringTwelveConfig haoge_springtwelve_shared] haoge_springtwelve_reload];
                        HaogeWeChatDirectObservePreferenceState(@"foreground");
                    }
                    HaogeWeChatDirectLog(@"notification name=%@", note.name);
                    HaogeWeChatDirectAudioSnapshot(note.name);
                }];
            }
            HaogeWeChatDirectObservePreferenceState(@"initial");
        });
    }
}
