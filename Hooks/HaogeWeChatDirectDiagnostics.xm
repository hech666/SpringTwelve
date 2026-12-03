#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import "HaogeSpringTwelveSwitches.h"

static NSString * const HaogeWeChatDirectRecordingEnabledKey = @"haoge_springtwelve_voipRecordingEnabled";

// WeChat 8.0.69 direct-call phase 1 is deliberately observation-only. It
// records state transitions, never calls a private selector, and never starts
// the realtime helper. A voice message or ordinary media session must not be
// mistaken for a call until a stable target-specific signal is known.
static BOOL HaogeWeChatDirectEnabled(void) {
    return HaogeSpringTwelveOn(HaogeWeChatDirectRecordingEnabledKey);
}

static NSString *HaogeWeChatDirectDiagnosticsPath(void) {
    return @"/var/mobile/Documents/CallRecordings/Diagnostics/HaogeWeChat-direct-diagnostics.log";
}

static void HaogeWeChatDirectLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static void HaogeWeChatDirectLog(NSString *format, ...) {
    if (!HaogeWeChatDirectEnabled()) return;
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"[HaogeWeChatDirect] %@", message);
    @synchronized (NSFileManager.class) {
        NSString *path = HaogeWeChatDirectDiagnosticsPath();
        NSString *directory = path.stringByDeletingLastPathComponent;
        NSFileManager *manager = NSFileManager.defaultManager;
        if (![manager createDirectoryAtPath:directory withIntermediateDirectories:YES
                                 attributes:@{NSFilePosixPermissions:@0700} error:NULL]) return;
        NSDictionary *attributes = [manager attributesOfItemAtPath:path error:NULL];
        if ([attributes[NSFileSize] unsignedLongLongValue] > 131072) {
            NSString *previous = [path stringByAppendingString:@".previous"];
            [manager removeItemAtPath:previous error:NULL];
            [manager moveItemAtPath:path toPath:previous error:NULL];
        }
        if (![manager fileExistsAtPath:path])
            [manager createFileAtPath:path contents:nil attributes:@{NSFilePosixPermissions:@0600}];
        NSFileHandle *file = [NSFileHandle fileHandleForWritingAtPath:path];
        @try {
            [file seekToEndOfFile];
            NSString *line = [NSString stringWithFormat:@"%.3f %@\n", NSDate.date.timeIntervalSince1970, message];
            [file writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [file closeFile];
        } @catch (__unused NSException *exception) { [file closeFile]; }
    }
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
    count = objc_getClassList(classes, count);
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

%group HaogeWeChatDirectDiagnostics
%hook AVAudioSession
- (BOOL)setActive:(BOOL)active error:(NSError **)error {
    BOOL result = %orig;
    HaogeWeChatDirectLog(@"setActive active=%d result=%d error=%ld", active, result, error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setActive");
    return result;
}
- (BOOL)setActive:(BOOL)active withOptions:(AVAudioSessionSetActiveOptions)options error:(NSError **)error {
    BOOL result = %orig;
    HaogeWeChatDirectLog(@"setActiveOptions active=%d options=%lu result=%d error=%ld", active, (unsigned long)options, result, error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setActive-options");
    return result;
}
- (BOOL)setCategory:(AVAudioSessionCategory)category mode:(AVAudioSessionMode)mode options:(AVAudioSessionCategoryOptions)options error:(NSError **)error {
    BOOL result = %orig;
    HaogeWeChatDirectLog(@"setCategory category=%@ mode=%@ options=%lu result=%d error=%ld", category, mode, (unsigned long)options, result, error && *error ? (long)(*error).code : 0L);
    HaogeWeChatDirectAudioSnapshot(@"setCategory");
    return result;
}
- (BOOL)setMode:(AVAudioSessionMode)mode error:(NSError **)error {
    BOOL result = %orig;
    HaogeWeChatDirectLog(@"setMode mode=%@ result=%d error=%ld", mode, result, error && *error ? (long)(*error).code : 0L);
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
        if (!NSClassFromString(@"AVAudioSession")) return;
        %init(HaogeWeChatDirectDiagnostics);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!HaogeWeChatDirectEnabled()) return;
            HaogeWeChatDirectLog(@"loaded bundle=%@ process=%@ version=%@ build=%@",
                                 bundleID ?: @"<none>", process ?: @"<none>",
                                 NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"<none>",
                                 NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] ?: @"<none>");
            for (NSNotificationName name in @[AVAudioSessionRouteChangeNotification,
                                               AVAudioSessionInterruptionNotification,
                                               AVAudioSessionSilenceSecondaryAudioHintNotification,
                                               UIApplicationDidBecomeActiveNotification,
                                               UIApplicationWillResignActiveNotification]) {
                [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    HaogeWeChatDirectLog(@"notification name=%@", note.name);
                    HaogeWeChatDirectAudioSnapshot(note.name);
                }];
            }
            HaogeWeChatDirectAudioSnapshot(@"initial");
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                HaogeWeChatDirectEnumerateCandidates();
                HaogeWeChatDirectAudioSnapshot(@"delayed-enumeration");
            });
        });
    }
}
