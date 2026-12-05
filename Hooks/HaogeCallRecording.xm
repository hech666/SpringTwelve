#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <CoreTelephony/CTCallCenter.h>
#import <CoreTelephony/CTCall.h>
#import <CallKit/CallKit.h>
#import <AVFoundation/AVFoundation.h>
#import <dlfcn.h>
#import <errno.h>
#import <fcntl.h>
#import <signal.h>
#import <spawn.h>
#import <stdlib.h>
#import <sys/stat.h>
#import <sys/wait.h>
#import <unistd.h>
#import "HaogeCallRecorderPaths.h"
#import "HaogeSpringTwelvePreferences.h"
#import "HaogeSpringTwelveSwitches.h"
#import "HaogeCallRecorderControl.h"
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#import "HaogeCallRecorderNamingContext.h"
#import "HaogeCallRecorderWeChatNamingContext.h"
#pragma clang diagnostic pop
#import "HaogeCallRecorderVoIPPolicy.h"
#import "HaogeCallRecorderWeChatBridge.h"

// The system call metadata is a collision guard, not a contact-name fallback.
// Read on the main queue and never identify a person or inspect WeChat storage.
typedef NS_ENUM(NSUInteger, HaogeCallRecorderSystemAudioOwner) {
    HaogeCallRecorderSystemAudioOwnerNone,
    HaogeCallRecorderSystemAudioOwnerWeChat,
    HaogeCallRecorderSystemAudioOwnerNative,
    HaogeCallRecorderSystemAudioOwnerUnknown
};
static HaogeCallRecorderSystemAudioOwner HaogeCallRecorderReadSystemAudioOwner(void) {
    @try {
        static void *framework; static dispatch_once_t once;
        dispatch_once(&once, ^{ framework = dlopen("/System/Library/PrivateFrameworks/TelephonyUtilities.framework/TelephonyUtilities", RTLD_LAZY | RTLD_LOCAL); });
        if (!framework) return HaogeCallRecorderSystemAudioOwnerUnknown;
        id center=HaogeCallRecorderNamingObject(NSClassFromString(@"TUCallCenter"), @"sharedInstance");
        id calls=HaogeCallRecorderNamingObject(center, @"currentCalls");
        if (![calls isKindOfClass:NSArray.class]) return HaogeCallRecorderSystemAudioOwnerUnknown;
        if (![calls count]) return HaogeCallRecorderSystemAudioOwnerNone;
        BOOL verifiedWeChat=[calls count]==1;
        for (id call in calls) {
            if (![call isKindOfClass:NSClassFromString(@"TUCall")]) return HaogeCallRecorderSystemAudioOwnerUnknown;
            id provider=HaogeCallRecorderNamingObject(call,@"provider"); BOOL native=YES;
            if (![provider isKindOfClass:NSClassFromString(@"TUCallProvider")] ||
                !HaogeCallRecorderNamingBool(provider,@"isTelephonyProvider",&native)) return HaogeCallRecorderSystemAudioOwnerUnknown;
            if (native) return HaogeCallRecorderSystemAudioOwnerNative;
            BOOL connected=NO, conference=YES;
            id bundle=HaogeCallRecorderNamingObject(provider,@"bundleIdentifier");
            verifiedWeChat=verifiedWeChat && [bundle isKindOfClass:NSString.class] && [bundle isEqualToString:@"com.tencent.xin"] &&
                HaogeCallRecorderNamingBool(call,@"isConnected",&connected) && connected &&
                HaogeCallRecorderNamingBool(call,@"isConferenced",&conference) && !conference;
        }
        return verifiedWeChat ? HaogeCallRecorderSystemAudioOwnerWeChat : HaogeCallRecorderSystemAudioOwnerUnknown;
    } @catch (__unused NSException *exception) { return HaogeCallRecorderSystemAudioOwnerUnknown; }
}


static int HaogeCallRecorderWriteControl(NSString *readyPath, BOOL aborting) {
    NSString *path = [readyPath.stringByDeletingPathExtension stringByAppendingPathExtension:@"control"];
    int directory = open(path.stringByDeletingLastPathComponent.fileSystemRepresentation, O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    if (directory < 0) return errno;
    NSString *temporary = [path.lastPathComponent stringByAppendingFormat:@".%@", NSUUID.UUID.UUIDString];
    int code = haoge_control_write(directory, path.lastPathComponent.fileSystemRepresentation, temporary.fileSystemRepresentation, aborting ? HaogeControlAbort : HaogeControlNormal);
    close(directory); return code;
}

// One independent dual-tap realtime PCM -> LAME worker. No CAF/mixer pipeline.

typedef void (*HaogeCallRecorderCTCallback)(CFNotificationCenterRef, void *, CFStringRef, const void *, CFDictionaryRef);
typedef CFNotificationCenterRef (*HaogeCallRecorderCTGetDefault)(void);
typedef void (*HaogeCallRecorderCTAddObserver)(CFNotificationCenterRef, const void *, HaogeCallRecorderCTCallback,
                                               CFStringRef, const void *, CFNotificationSuspensionBehavior);

// Deprecated public cellular API is retained only as a second event source on
// supported iOS 15/16 devices; this deliberately does not enable VoIP capture.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static void HaogeCallRecorderRecordLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static void HaogeCallRecorderRecordLog(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"%@ %@", @"[HaogeCallRecorder:Record]", message);
    @synchronized (NSFileManager.class) {
        NSString *directory = [haoge_callrecorder_recordingDirectory() stringByAppendingPathComponent:@"Diagnostics"];
        NSFileManager *manager = NSFileManager.defaultManager;
        if (![manager createDirectoryAtPath:directory withIntermediateDirectories:YES
                                attributes:@{NSFilePosixPermissions: @0700} error:NULL]) return;
        NSString *path = [directory stringByAppendingPathComponent:@"HaogeCallRecorder-recording.log"];
        NSDictionary *attributes = [manager attributesOfItemAtPath:path error:NULL];
        if ([attributes[NSFileSize] unsignedLongLongValue] > 65536) {
            NSString *previous = [path stringByAppendingString:@".previous"];
            [manager removeItemAtPath:previous error:NULL];
            [manager moveItemAtPath:path toPath:previous error:NULL];
        }
        if (![manager fileExistsAtPath:path]) [manager createFileAtPath:path contents:nil attributes:@{NSFilePosixPermissions: @0600}];
        NSFileHandle *file = [NSFileHandle fileHandleForWritingAtPath:path];
        @try {
            [file seekToEndOfFile];
            NSString *line = [NSString stringWithFormat:@"%.3f %@\n", NSDate.date.timeIntervalSince1970, message];
            [file writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [file closeFile];
        } @catch (__unused NSException *exception) { [file closeFile]; }
    }
}

static CFStringRef HaogeCallRecorderCallStatusNotification;

typedef NS_ENUM(NSUInteger, HaogeCallRecorderSessionSource) {
    HaogeCallRecorderSessionSourceNone = 0,
    HaogeCallRecorderSessionSourceCellular = 1,
    HaogeCallRecorderSessionSourceVoIP = 2,
    HaogeCallRecorderSessionSourceWeChatDirect = 3,
};

static BOOL HaogeCallRecorderHasActiveCellular(CTCallCenter *center) {
    if (!center) return YES; // No native-call knowledge: fail closed for VoIP.
    for (CTCall *call in center.currentCalls)
        if (![call.callState isEqualToString:CTCallStateDisconnected]) return YES;
    return NO;
}

static BOOL HaogeCallRecorderVoIPEnabled(void) {
    return HaogeSpringTwelveOn(HaogeCallRecorderVoIPRecordingEnabledKey);
}

@interface HaogeCallRecorderRecordingIndicator : NSObject
@property(nonatomic, strong) UIWindow *haoge_callrecorder_window;
@property(nonatomic, strong) UILabel *haoge_callrecorder_label;
@property(nonatomic, strong) NSTimer *haoge_callrecorder_hideTimer;
@property(nonatomic) NSUInteger haoge_callrecorder_textVersion;
- (void)haoge_callrecorder_showRecording;
- (void)haoge_callrecorder_showSaved;
- (void)haoge_callrecorder_showFailure:(NSString *)reason;
@end

@implementation HaogeCallRecorderRecordingIndicator

- (void)haoge_callrecorder_ensureWindow {
    if (self.haoge_callrecorder_window) return;
    CGRect screen = UIScreen.mainScreen.bounds;
    CGFloat width = MIN(142.0, MAX(116.0, screen.size.width - 24.0));
    CGRect frame = CGRectMake(screen.size.width - width - 8.0, 5.0, width, 30.0);
    UIWindowScene *targetScene = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:UIWindowScene.class] && scene.activationState == UISceneActivationStateForegroundActive) {
            targetScene = (UIWindowScene *)scene;
            break;
        }
    }
    UIWindow *window = targetScene ? [[UIWindow alloc] initWithWindowScene:targetScene] : [[UIWindow alloc] initWithFrame:frame];
    window.frame = frame;
    window.windowLevel = UIWindowLevelStatusBar + 2.0;
    window.backgroundColor = [UIColor clearColor];
    window.userInteractionEnabled = NO;
    UIViewController *controller = [UIViewController new];
    controller.view.backgroundColor = [UIColor clearColor];
    window.rootViewController = controller;
    UILabel *label = [[UILabel alloc] initWithFrame:window.bounds];
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    label.textAlignment = NSTextAlignmentCenter;
    label.font = [UIFont boldSystemFontOfSize:12.0];
    label.textColor = UIColor.whiteColor;
    label.layer.cornerRadius = 9.0;
    label.layer.masksToBounds = YES;
    [controller.view addSubview:label];
    self.haoge_callrecorder_window = window;
    self.haoge_callrecorder_label = label;
}

- (void)haoge_callrecorder_showText:(NSString *)text color:(UIColor *)color hideAfter:(NSTimeInterval)delay {
    if (![NSThread isMainThread]) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf haoge_callrecorder_showText:text color:color hideAfter:delay]; });
        return;
    }
    [self.haoge_callrecorder_hideTimer invalidate];
    [self haoge_callrecorder_ensureWindow];
    NSUInteger textVersion = ++self.haoge_callrecorder_textVersion;
    [self.haoge_callrecorder_window.layer removeAllAnimations];
    self.haoge_callrecorder_label.text = text;
    self.haoge_callrecorder_label.backgroundColor = color;
    self.haoge_callrecorder_window.hidden = NO;
    self.haoge_callrecorder_window.alpha = 1.0;
    if (delay > 0.0) {
        __weak typeof(self) weakSelf = self;
        self.haoge_callrecorder_hideTimer = [NSTimer scheduledTimerWithTimeInterval:delay repeats:NO block:^(__unused NSTimer *timer) {
            if (weakSelf.haoge_callrecorder_textVersion != textVersion) return;
            [UIView animateWithDuration:0.25 animations:^{ weakSelf.haoge_callrecorder_window.alpha = 0.0; }
                             completion:^(__unused BOOL finished) {
                if (weakSelf.haoge_callrecorder_textVersion == textVersion) weakSelf.haoge_callrecorder_window.hidden = YES;
            }];
        }];
    }
}

- (void)haoge_callrecorder_showRecording {
    [self haoge_callrecorder_showText:@"● 录音中" color:[UIColor colorWithRed:0.78 green:0.08 blue:0.08 alpha:0.94] hideAfter:0.0];
}
- (void)haoge_callrecorder_showSaved {
    [self haoge_callrecorder_showText:@"录音已保存" color:[UIColor colorWithRed:0.10 green:0.48 blue:0.20 alpha:0.94] hideAfter:2.5];
}
- (void)haoge_callrecorder_showFailure:(NSString *)reason {
    NSString *text = reason.length ? [NSString stringWithFormat:@"录音失败：%@", reason] : @"录音失败";
    [self haoge_callrecorder_showText:text color:[UIColor colorWithRed:0.72 green:0.30 blue:0.04 alpha:0.94] hideAfter:3.0];
}
@end

// Signal and waitpid share one lock, so a reaped PID can never be signalled
// after the kernel has recycled it. Escalation runs even after UI state clears.
@interface HaogeCallRecorderRecordingWorker : NSObject
@property(nonatomic) pid_t haoge_callrecorder_pid;
@property(nonatomic, copy) NSString *haoge_callrecorder_readyPath;
@property(nonatomic) BOOL haoge_callrecorder_stopSent;
@property(nonatomic) BOOL haoge_callrecorder_abortRequested;
@property(nonatomic) NSTimeInterval haoge_callrecorder_stopTime;
- (void)haoge_callrecorder_requestStop;
- (void)haoge_callrecorder_requestAbort;
- (int)haoge_callrecorder_wait:(pid_t *)result;
@end
@implementation HaogeCallRecorderRecordingWorker
- (void)haoge_callrecorder_requestStop {
    @synchronized (self) {
        if (self.haoge_callrecorder_pid <= 0 || self.haoge_callrecorder_stopTime > 0) return;
        self.haoge_callrecorder_stopTime = NSProcessInfo.processInfo.systemUptime;
        int code=HaogeCallRecorderWriteControl(self.haoge_callrecorder_readyPath, NO);
        self.haoge_callrecorder_stopSent=code==0;
        BOOL ready=[NSFileManager.defaultManager fileExistsAtPath:self.haoge_callrecorder_readyPath];
        HaogeCallRecorderRecordLog(@"normal-stop control errno=%d ready=%d",code,ready);
        // SIGINT is fallback only; a successful file handshake does not depend on signal disposition.
        if(code && ready){errno=0;int rc=kill(self.haoge_callrecorder_pid,SIGINT);int e=rc?errno:0;HaogeCallRecorderRecordLog(@"stop fallback SIGINT rc=%d errno=%d",rc,e);}
    }
}
- (void)haoge_callrecorder_requestAbort {
    @synchronized(self) {
        if(self.haoge_callrecorder_pid<=0)return;
        self.haoge_callrecorder_stopTime=NSProcessInfo.processInfo.systemUptime;
        self.haoge_callrecorder_abortRequested=YES;
        int code=HaogeCallRecorderWriteControl(self.haoge_callrecorder_readyPath, YES);
        self.haoge_callrecorder_stopSent=code==0;
        errno=0;int rc=kill(self.haoge_callrecorder_pid,SIGTERM);int e=rc?errno:0;
        HaogeCallRecorderRecordLog(@"abort control errno=%d SIGTERM rc=%d errno=%d",code,rc,e);
    }
}
- (int)haoge_callrecorder_wait:(pid_t *)result {
    int status = 0;
    BOOL sentTerm = NO, sentKill = NO;
    for (;;) {
        @synchronized (self) {
            pid_t pid = self.haoge_callrecorder_pid;
            pid_t value = waitpid(pid, &status, WNOHANG);
            if (value == pid || (value < 0 && errno != EINTR)) {
                self.haoge_callrecorder_pid = 0;
                if (result) *result = value;
                return status;
            }
            NSTimeInterval age = self.haoge_callrecorder_stopTime > 0 ? NSProcessInfo.processInfo.systemUptime - self.haoge_callrecorder_stopTime : 0;
            if(self.haoge_callrecorder_stopTime>0 && !self.haoge_callrecorder_stopSent){
                int code=HaogeCallRecorderWriteControl(self.haoge_callrecorder_readyPath,self.haoge_callrecorder_abortRequested);
                self.haoge_callrecorder_stopSent=code==0;
            }
            if (age > 60.0 && !sentTerm) { self.haoge_callrecorder_abortRequested=YES;self.haoge_callrecorder_stopSent=HaogeCallRecorderWriteControl(self.haoge_callrecorder_readyPath,YES)==0;errno=0;int rc=kill(pid,SIGTERM);HaogeCallRecorderRecordLog(@"escalate SIGTERM rc=%d errno=%d",rc,rc?errno:0);sentTerm=YES; }
            if (age > 65.0 && !sentKill) { errno=0;int rc=kill(pid,SIGKILL);HaogeCallRecorderRecordLog(@"escalate SIGKILL rc=%d errno=%d",rc,rc?errno:0);sentKill=YES; }
        }
        usleep(100000);
    }
}
@end

@interface HaogeCallRecorderCallRecorder : NSObject <CXCallObserverDelegate> {
@public
    dispatch_queue_t _haoge_callrecorder_queue;
    HaogeCallRecorderRecordingWorker *_haoge_callrecorder_worker;
    NSString *_haoge_callrecorder_statusPath;
    NSUInteger _haoge_callrecorder_generation;
    BOOL _haoge_callrecorder_active, _haoge_callrecorder_finishing, _haoge_callrecorder_failed;
    NSTimeInterval _haoge_callrecorder_startedAt;
    HaogeCallRecorderRecordingIndicator *_haoge_callrecorder_indicator;
    CTCallCenter *_haoge_callrecorder_cellularCenter;
    HaogeCallRecorderNamingContext *_haoge_callrecorder_namingContext;
    HaogeCallRecorderWeChatNamingContext *_haoge_callrecorder_wechatNamingContext;
    HaogeCallRecorderVoIPPolicy *_haoge_callrecorder_voipPolicy;
    CXCallObserver *_haoge_callrecorder_voipObserver;
    BOOL _haoge_callrecorder_voipRequested;
    BOOL _haoge_callrecorder_cellularStartRequested;
    dispatch_source_t _haoge_callrecorder_snapshotTimer;
    NSString *_haoge_callrecorder_snapshotSignature;
    NSTimeInterval _haoge_callrecorder_snapshotLogTime;
    HaogeCallRecorderSessionSource _haoge_callrecorder_source;
    HaogeCallRecorderWeChatBridge *_haoge_callrecorder_wechatBridge;
    uint64_t _haoge_callrecorder_directCandidate, _haoge_callrecorder_directOwner;
    BOOL _haoge_callrecorder_directRequested;
}
+ (instancetype)haoge_callrecorder_shared;
- (void)haoge_callrecorder_installTelephonyObserver;
- (void)haoge_callrecorder_handleCallStatus:(int)status;
- (void)haoge_callrecorder_startLocked;
- (void)haoge_callrecorder_handleVoIPCall:(CXCall *)call;
- (void)haoge_callrecorder_applyVoIPAction:(HaogeCallRecorderVoIPAction)action;
- (void)haoge_callrecorder_updateSnapshotTimerLocked;
- (void)haoge_callrecorder_reconcileSnapshotLocked:(NSString *)reason;
- (void)haoge_callrecorder_stopLockedWithReason:(NSString *)reason;
- (void)haoge_callrecorder_directSession:(uint64_t)session active:(BOOL)active;
- (void)haoge_callrecorder_nativeConflictDuringDirect;
@end

static void HaogeCallRecorderCallNotification(CFNotificationCenterRef center, void *observer,
                                             CFStringRef name, const void *object, CFDictionaryRef userInfo);

static NSString *HaogeCallRecorderResolveHelper(NSString *name) {
    NSString *path = haoge_callrecorder_resourcePath([@"/usr/local/bin/" stringByAppendingString:name]);
    if (path.length && access(path.fileSystemRepresentation, X_OK) == 0) return path;
    return nil;
}

static int HaogeCallRecorderSpawn(NSString *path, NSArray<NSString *> *arguments, pid_t *pidOut) {
    if (!path.length || !pidOut || arguments.count == 0) return EINVAL;
    NSMutableArray<NSString *> *argvStrings = [NSMutableArray arrayWithObject:path];
    [argvStrings addObjectsFromArray:arguments];
    char **argv = (char **)calloc(argvStrings.count + 1, sizeof(char *));
    if (!argv) return ENOMEM;
    for (NSUInteger i = 0; i < argvStrings.count; i++) argv[i] = (char *)argvStrings[i].fileSystemRepresentation;
    pid_t pid = 0;
    // Match the original coordinator: do not inherit SpringBoard's injection
    // environment into the entitled standalone audio worker.
    posix_spawn_file_actions_t actions;
    int actionError = posix_spawn_file_actions_init(&actions);
    BOOL actionsInitialized = actionError == 0;
    NSString *diagnostics = [haoge_callrecorder_recordingDirectory() stringByAppendingPathComponent:@"Diagnostics"];
    [NSFileManager.defaultManager createDirectoryAtPath:diagnostics withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:NULL];
    NSString *log = [diagnostics stringByAppendingPathComponent:@"HaogeCallRecorder-helpers.log"];
    int logFD = open(log.fileSystemRepresentation, O_WRONLY | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (!actionError && logFD >= 0) actionError = posix_spawn_file_actions_adddup2(&actions, logFD, STDERR_FILENO);
    int error = actionError ? actionError : posix_spawn(&pid, path.fileSystemRepresentation, &actions, NULL, argv, NULL);
    if (actionsInitialized) posix_spawn_file_actions_destroy(&actions);
    if (logFD >= 0) close(logFD);
    free(argv);
    if (!error) *pidOut = pid;
    return error;
}

@implementation HaogeCallRecorderCallRecorder

+ (instancetype)haoge_callrecorder_shared {
    static HaogeCallRecorderCallRecorder *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ instance = [self new]; });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _haoge_callrecorder_queue = dispatch_queue_create("com.haoge.springtwelve.recording.call-recording", DISPATCH_QUEUE_SERIAL);
        _haoge_callrecorder_indicator = [HaogeCallRecorderRecordingIndicator new];
        _haoge_callrecorder_voipPolicy = [HaogeCallRecorderVoIPPolicy new];
        [[NSNotificationCenter defaultCenter] addObserver:self
            selector:@selector(haoge_callrecorder_preferencesChanged:)
            name:HaogeSpringTwelvePreferencesChanged object:nil];
    }
    return self;
}

- (void)haoge_callrecorder_preferencesChanged:(NSNotification *)notification {
    dispatch_async(_haoge_callrecorder_queue, ^{
        if (!HaogeSpringTwelveOn(@"callRecordingEnabled") && self->_haoge_callrecorder_active &&
            self->_haoge_callrecorder_source == HaogeCallRecorderSessionSourceCellular)
            [self haoge_callrecorder_stopLockedWithReason:@"设置已关闭"];
        [self->_haoge_callrecorder_wechatBridge setEnabled:HaogeCallRecorderVoIPEnabled()];
        if (!HaogeCallRecorderVoIPEnabled()) {
            [self->_haoge_callrecorder_voipPolicy haoge_callrecorder_resetAttempts];
            if (self->_haoge_callrecorder_active && (self->_haoge_callrecorder_source == HaogeCallRecorderSessionSourceVoIP || self->_haoge_callrecorder_source == HaogeCallRecorderSessionSourceWeChatDirect))
                [self haoge_callrecorder_stopLockedWithReason:@"微信通话录音已关闭"];
        }
        [self haoge_callrecorder_updateSnapshotTimerLocked];
        if (HaogeCallRecorderVoIPEnabled()) [self haoge_callrecorder_reconcileSnapshotLocked:@"preference-enabled"];
    });
}

- (void)haoge_callrecorder_updateSnapshotTimerLocked {
    BOOL enabled=HaogeCallRecorderVoIPEnabled();
    if (!enabled) {
        if (_haoge_callrecorder_snapshotTimer) {
            dispatch_source_cancel(_haoge_callrecorder_snapshotTimer);
            _haoge_callrecorder_snapshotTimer=nil;
        }
        _haoge_callrecorder_snapshotSignature=nil;
        return;
    }
    if (_haoge_callrecorder_snapshotTimer) return;
    _haoge_callrecorder_snapshotTimer=dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,0,0,_haoge_callrecorder_queue);
    dispatch_source_set_timer(_haoge_callrecorder_snapshotTimer,dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),5*NSEC_PER_SEC,NSEC_PER_SEC);
    __weak typeof(self) weakSelf=self;
    dispatch_source_set_event_handler(_haoge_callrecorder_snapshotTimer,^{
        HaogeCallRecorderCallRecorder *recorder=weakSelf;
        if (recorder) [recorder haoge_callrecorder_reconcileSnapshotLocked:@"periodic"];
    });
    dispatch_resume(_haoge_callrecorder_snapshotTimer);
}

- (void)haoge_callrecorder_reconcileSnapshotLocked:(NSString *)reason {
    if (!HaogeCallRecorderVoIPEnabled() || !_haoge_callrecorder_voipObserver) return;
    NSArray<CXCall *> *calls=_haoge_callrecorder_voipObserver.calls ?: @[];
    NSMutableSet<NSUUID *> *active=[NSMutableSet set];
    NSMutableArray<NSString *> *parts=[NSMutableArray array];
    for (CXCall *call in calls) {
        if (![call isKindOfClass:CXCall.class] || ![call.UUID isKindOfClass:NSUUID.class]) continue;
        BOOL connected=call.hasConnected && !call.hasEnded;
        [parts addObject:[NSString stringWithFormat:@"%@:%d:%d",call.UUID.UUIDString,connected,call.hasEnded]];
        if (connected) [active addObject:call.UUID];
    }
    [parts sortUsingSelector:@selector(compare:)];
    NSString *signature=[parts componentsJoinedByString:@","];
    BOOL changed=![_haoge_callrecorder_snapshotSignature isEqualToString:signature];
    if (changed) _haoge_callrecorder_snapshotSignature=signature;
    if (changed || NSDate.date.timeIntervalSince1970-_haoge_callrecorder_snapshotLogTime>=60.) {
        HaogeCallRecorderRecordLog(@"CallKit snapshot reason=%@ calls=%lu connected=%lu changed=%d",reason,(unsigned long)calls.count,(unsigned long)active.count,changed);
        _haoge_callrecorder_snapshotLogTime=NSDate.date.timeIntervalSince1970;
    }
    if (_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect) return; // Its own live session lease owns stop.
    if (!calls.count) return; // An empty CallKit snapshot is not proof that no call is active.
    if (active.count) [self haoge_callrecorder_updateSnapshotTimerLocked];
    [_haoge_callrecorder_voipPolicy haoge_callrecorder_updateConnectedUUIDs:active];
    BOOL cellular=HaogeCallRecorderHasActiveCellular(_haoge_callrecorder_cellularCenter);
    HaogeCallRecorderVoIPAction action=[_haoge_callrecorder_voipPolicy
        haoge_callrecorder_reconcileActiveUUIDs:active cellular:cellular enabled:YES];
    if (action==HaogeCallRecorderVoIPActionStop && _haoge_callrecorder_source==HaogeCallRecorderSessionSourceVoIP)
        [self haoge_callrecorder_stopLockedWithReason:@"CallKit 状态消失或音源冲突"];
    if (active.count==1 && !cellular && !_haoge_callrecorder_active && !_haoge_callrecorder_finishing) {
        NSUUID *uuid=active.anyObject;
        HaogeCallRecorderVoIPAction start=[_haoge_callrecorder_voipPolicy
            haoge_callrecorder_observeUUID:uuid connected:YES ended:NO cellular:NO enabled:YES];
        if (start==HaogeCallRecorderVoIPActionStart)
            [self haoge_callrecorder_applyVoIPAction:start];
    }
}

- (void)haoge_callrecorder_installTelephonyObserver {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dispatch_async(_haoge_callrecorder_queue, ^{
            __weak typeof(self) weakBridgeSelf=self;
            self->_haoge_callrecorder_wechatBridge=[[HaogeCallRecorderWeChatBridge alloc]
                initWithQueue:self->_haoge_callrecorder_queue handler:^(BOOL active,uint64_t session) {
                    [weakBridgeSelf haoge_callrecorder_directSession:session active:active];
                } log:^(NSString *message) { HaogeCallRecorderRecordLog(@"WeChat bridge %@",message); }];
            [self->_haoge_callrecorder_wechatBridge setEnabled:HaogeCallRecorderVoIPEnabled()];
        });
        _haoge_callrecorder_cellularCenter = [CTCallCenter new];
        __weak typeof(self) weakSelf = self;
        _haoge_callrecorder_cellularCenter.callEventHandler = ^(CTCall *call) {
            HaogeCallRecorderCallRecorder *recorder = weakSelf;
            if (!recorder) return;
            NSString *state = [call.callState copy];
            NSString *namingID = [call.callID copy];
            BOOL namingMultiple = recorder->_haoge_callrecorder_cellularCenter.currentCalls.count > 1;
            dispatch_async(recorder->_haoge_callrecorder_queue, ^{
                [recorder->_haoge_callrecorder_namingContext haoge_callrecorder_observeID:namingID state:state multiple:namingMultiple];
                [recorder->_haoge_callrecorder_namingContext haoge_callrecorder_sample:recorder->_haoge_callrecorder_cellularCenter];
            });
            // No callID, phone number, address or contact details are logged.
            BOOL connected = [state isEqualToString:CTCallStateConnected];
            BOOL ended = [state isEqualToString:CTCallStateDisconnected];
            HaogeCallRecorderRecordLog(@"cellular event connected=%d ended=%d", connected, ended);
            if (connected) [recorder haoge_callrecorder_handleCallStatus:1];
            else if (ended) {
                BOOL otherConnected = NO;
                for (CTCall *current in recorder->_haoge_callrecorder_cellularCenter.currentCalls) {
                    if ([current.callState isEqualToString:CTCallStateConnected]) { otherConnected = YES; break; }
                }
                if (!otherConnected) [recorder haoge_callrecorder_handleCallStatus:5];
            }
        };
        HaogeCallRecorderRecordLog(@"module loaded; cellular fallback installed; enabled=%d", HaogeSpringTwelveOn(@"callRecordingEnabled"));
        if (NSClassFromString(@"CXCallObserver")) {
            _haoge_callrecorder_voipObserver = [CXCallObserver new];
            [_haoge_callrecorder_voipObserver setDelegate:self queue:_haoge_callrecorder_queue];
            dispatch_async(_haoge_callrecorder_queue, ^{
                [self haoge_callrecorder_updateSnapshotTimerLocked];
                if (HaogeCallRecorderVoIPEnabled()) [self haoge_callrecorder_reconcileSnapshotLocked:@"observer-installed"];
            });
            HaogeCallRecorderRecordLog(@"CallKit observer installed; voipEnabled=%d", HaogeCallRecorderVoIPEnabled());
        }
        void *handle = dlopen("/System/Library/Frameworks/CoreTelephony.framework/CoreTelephony", RTLD_LAZY | RTLD_LOCAL);
        HaogeCallRecorderCTGetDefault getDefault = handle ? (HaogeCallRecorderCTGetDefault)dlsym(handle, "CTTelephonyCenterGetDefault") : NULL;
        HaogeCallRecorderCTAddObserver addObserver = handle ? (HaogeCallRecorderCTAddObserver)dlsym(handle, "CTTelephonyCenterAddObserver") : NULL;
        CFStringRef *statusName = handle ? (CFStringRef *)dlsym(handle, "kCTCallStatusChangeNotification") : NULL;
        HaogeCallRecorderCallStatusNotification = statusName ? *statusName : NULL;
        if (!getDefault || !addObserver || !HaogeCallRecorderCallStatusNotification) {
            HaogeCallRecorderRecordLog(@"CoreTelephony observer unavailable");
            return;
        }
        CFNotificationCenterRef center = getDefault();
        addObserver(center, NULL, (HaogeCallRecorderCTCallback)HaogeCallRecorderCallNotification,
                    HaogeCallRecorderCallStatusNotification, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        HaogeCallRecorderRecordLog(@"CoreTelephony observer installed");
    });
}

- (void)callObserver:(CXCallObserver *)observer callChanged:(CXCall *)call {
    (void)observer;
    [self haoge_callrecorder_handleVoIPCall:call];
}

- (void)haoge_callrecorder_handleVoIPCall:(CXCall *)call {
    if (![call isKindOfClass:CXCall.class] || !call.UUID) return;
    [_haoge_callrecorder_wechatNamingContext haoge_callrecorder_sampleCalls:_haoge_callrecorder_voipObserver.calls];
    if (_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect) return;
    BOOL connected=call.hasConnected, ended=call.hasEnded;
    NSMutableSet<NSUUID *> *active=[NSMutableSet set];
    for (CXCall *current in _haoge_callrecorder_voipObserver.calls) {
        if ([current isKindOfClass:CXCall.class] && current.UUID && current.hasConnected && !current.hasEnded)
            [active addObject:current.UUID];
    }
    if (connected && !ended) [active addObject:call.UUID];
    [_haoge_callrecorder_voipPolicy haoge_callrecorder_updateConnectedUUIDs:active];
    NSSet<CTCall *> *ctSnapshot=_haoge_callrecorder_cellularCenter.currentCalls;
    NSInteger ctCount=_haoge_callrecorder_cellularCenter ? (ctSnapshot ? (NSInteger)ctSnapshot.count : -1) : -2;
    BOOL cellular=HaogeCallRecorderHasActiveCellular(_haoge_callrecorder_cellularCenter);
    BOOL enabled=HaogeCallRecorderVoIPEnabled();
    HaogeCallRecorderVoIPAction action=[_haoge_callrecorder_voipPolicy
        haoge_callrecorder_observeUUID:call.UUID connected:connected ended:ended cellular:cellular enabled:enabled];
    HaogeCallRecorderVoIPAction reconcile=[_haoge_callrecorder_voipPolicy
        haoge_callrecorder_reconcileActiveUUIDs:active cellular:cellular enabled:enabled];
    if (reconcile==HaogeCallRecorderVoIPActionStop) action=reconcile;
    HaogeCallRecorderRecordLog(@"CallKit event connected=%d ended=%d voipEnabled=%d cellularActive=%d ctCalls=%ld active=%lu action=%ld",connected,ended,enabled,cellular,(long)ctCount,(unsigned long)active.count,(long)action);
    if (action==HaogeCallRecorderVoIPActionStart) {
        [self haoge_callrecorder_applyVoIPAction:action];
    } else if (action==HaogeCallRecorderVoIPActionStop && _haoge_callrecorder_source==HaogeCallRecorderSessionSourceVoIP) {
        [self haoge_callrecorder_stopLockedWithReason:@"CallKit 通话结束或音源冲突"];
    }
}

- (void)haoge_callrecorder_applyVoIPAction:(HaogeCallRecorderVoIPAction)action {
    if (action!=HaogeCallRecorderVoIPActionStart) return;
    _haoge_callrecorder_voipRequested=YES;
    [self haoge_callrecorder_startLocked];
    _haoge_callrecorder_voipRequested=NO;
    if (!_haoge_callrecorder_voipPolicy.haoge_callrecorder_sessionStarted)
        [_haoge_callrecorder_voipPolicy haoge_callrecorder_clearPendingSession];
}

- (void)haoge_callrecorder_directSession:(uint64_t)session active:(BOOL)active {
    if (!active) {
        if (_haoge_callrecorder_directCandidate==session) _haoge_callrecorder_directCandidate=0;
        if (_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect && _haoge_callrecorder_directOwner==session)
            [self haoge_callrecorder_stopLockedWithReason:@"微信音频会话结束或心跳超时"];
        return;
    }
    _haoge_callrecorder_directCandidate=session;
    if (!HaogeCallRecorderVoIPEnabled()) return;
    if (_haoge_callrecorder_active || _haoge_callrecorder_finishing) {
        // One helper only. A second trigger must not restart a recording or own its stop.
        HaogeCallRecorderRecordLog(@"WeChat direct trigger covered by existing worker source=%ld finishing=%d",(long)_haoge_callrecorder_source,_haoge_callrecorder_finishing);
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        HaogeCallRecorderSystemAudioOwner systemOwner=HaogeCallRecorderReadSystemAudioOwner();
        dispatch_async(self->_haoge_callrecorder_queue, ^{
            if (self->_haoge_callrecorder_directCandidate!=session || !HaogeCallRecorderVoIPEnabled() ||
                self->_haoge_callrecorder_active || self->_haoge_callrecorder_finishing) return;
            BOOL cellular=HaogeCallRecorderHasActiveCellular(self->_haoge_callrecorder_cellularCenter);
            // CT also reports some WeChat CallKit calls. Only a verified non-telephony
            // WeChat provider may disambiguate that; absent/unknown metadata never does.
            if (systemOwner==HaogeCallRecorderSystemAudioOwnerNative || systemOwner==HaogeCallRecorderSystemAudioOwnerUnknown ||
                (cellular && systemOwner!=HaogeCallRecorderSystemAudioOwnerWeChat)) {
                HaogeCallRecorderRecordLog(@"WeChat direct rejected: native/unknown owner=%lu ctActive=%d",(unsigned long)systemOwner,cellular);
                return;
            }
            self->_haoge_callrecorder_directOwner=session;
            self->_haoge_callrecorder_directRequested=YES;
            [self haoge_callrecorder_startLocked];
            self->_haoge_callrecorder_directRequested=NO;
        });
    });
}

- (void)haoge_callrecorder_nativeConflictDuringDirect {
    NSUInteger generation=_haoge_callrecorder_generation;
    dispatch_async(dispatch_get_main_queue(), ^{
        HaogeCallRecorderSystemAudioOwner owner=HaogeCallRecorderReadSystemAudioOwner();
        dispatch_async(self->_haoge_callrecorder_queue, ^{
            if (generation!=self->_haoge_callrecorder_generation || !self->_haoge_callrecorder_active ||
                self->_haoge_callrecorder_source!=HaogeCallRecorderSessionSourceWeChatDirect) return;
            if (owner==HaogeCallRecorderSystemAudioOwnerWeChat) {
                HaogeCallRecorderRecordLog(@"WeChat direct retained: CT duplicate of verified WeChat provider");
                return;
            }
            self->_haoge_callrecorder_cellularStartRequested=HaogeSpringTwelveOn(@"callRecordingEnabled");
            [self haoge_callrecorder_stopLockedWithReason:@"原生通话或无法确认的音源冲突"];
        });
    });
}

- (void)haoge_callrecorder_handleCallStatus:(int)status {
    dispatch_async(_haoge_callrecorder_queue, ^{
        NSSet<CTCall *> *ctSnapshot=self->_haoge_callrecorder_cellularCenter.currentCalls;
        NSInteger ctCount=self->_haoge_callrecorder_cellularCenter ? (ctSnapshot ? (NSInteger)ctSnapshot.count : -1) : -2;
        NSUInteger cxActive=0;
        for (CXCall *cx in self->_haoge_callrecorder_voipObserver.calls)
            if (cx.hasConnected && !cx.hasEnded) ++cxActive;
        HaogeCallRecorderRecordLog(@"telephony status=%d phoneEnabled=%d voipEnabled=%d ctCalls=%ld cxActive=%lu source=%ld",status,HaogeSpringTwelveOn(@"callRecordingEnabled"),HaogeCallRecorderVoIPEnabled(),(long)ctCount,(unsigned long)cxActive,(long)self->_haoge_callrecorder_source);
        if (self->_haoge_callrecorder_source==HaogeCallRecorderSessionSourceWeChatDirect) {
            if (status==1) [self haoge_callrecorder_nativeConflictDuringDirect];
            return; // Neither CT disconnect nor a duplicate CX event owns this session.
        }
        if (status == 1) {
            if (self->_haoge_callrecorder_source==HaogeCallRecorderSessionSourceVoIP && self->_haoge_callrecorder_active) {
                self->_haoge_callrecorder_cellularStartRequested=YES;
                [self haoge_callrecorder_stopLockedWithReason:@"蜂窝通话开始，切换录音来源"];
                return;
            }
            if (self->_haoge_callrecorder_finishing) self->_haoge_callrecorder_cellularStartRequested=YES;
            else [self haoge_callrecorder_startLocked];
            [self->_haoge_callrecorder_namingContext haoge_callrecorder_sample:self->_haoge_callrecorder_cellularCenter];
        } else if (status == 2 || status == 5) {
            // A rejected second call must not stop an already connected call.
            for (CTCall *current in self->_haoge_callrecorder_cellularCenter.currentCalls) {
                if ([current.callState isEqualToString:CTCallStateConnected]) {
                    HaogeCallRecorderRecordLog(@"end deferred: cellular call still connected");
                    return;
                }
            }
            if (self->_haoge_callrecorder_source == HaogeCallRecorderSessionSourceVoIP) return;
            [self haoge_callrecorder_stopLockedWithReason:nil];
        }
    });
}

- (void)haoge_callrecorder_probeGeneration:(NSUInteger)generation {
    if (generation != _haoge_callrecorder_generation || !_haoge_callrecorder_active) return;
    [_haoge_callrecorder_wechatNamingContext haoge_callrecorder_sampleCalls:_haoge_callrecorder_voipObserver.calls];
    [_haoge_callrecorder_namingContext haoge_callrecorder_sample:_haoge_callrecorder_cellularCenter];
    NSDictionary *attributes=[NSFileManager.defaultManager attributesOfItemAtPath:_haoge_callrecorder_statusPath error:NULL];
    NSString *value=[NSString stringWithContentsOfFile:_haoge_callrecorder_statusPath encoding:NSUTF8StringEncoding error:NULL];
    BOOL progress=value.longLongValue>0;
    NSTimeInterval now=NSDate.date.timeIntervalSince1970;
    NSDate *date=attributes[NSFileModificationDate];
    if (progress && date && now-date.timeIntervalSince1970<5.) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self->_haoge_callrecorder_indicator haoge_callrecorder_showRecording]; });
    } else if (now-_haoge_callrecorder_startedAt>6.) {
        _haoge_callrecorder_failed=YES;
        HaogeCallRecorderRecordLog(@"realtime helper has no recent paired PCM progress; aborting");
        [_haoge_callrecorder_worker haoge_callrecorder_requestAbort];
        _haoge_callrecorder_active=NO;_haoge_callrecorder_finishing=YES;
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),_haoge_callrecorder_queue, ^{ [self haoge_callrecorder_probeGeneration:generation]; });
}
- (void)haoge_callrecorder_startLocked {
    BOOL voipRequest=_haoge_callrecorder_voipRequested;
    BOOL directRequest=_haoge_callrecorder_directRequested;
    BOOL preferenceEnabled=(voipRequest || directRequest) ? HaogeCallRecorderVoIPEnabled() : HaogeSpringTwelveOn(@"callRecordingEnabled");
    if (_haoge_callrecorder_active || _haoge_callrecorder_finishing || !preferenceEnabled) {
        if (voipRequest) HaogeCallRecorderRecordLog(@"VoIP helper start rejected active=%d finishing=%d enabled=%d",_haoge_callrecorder_active,_haoge_callrecorder_finishing,preferenceEnabled);
        return;
    }
    if (voipRequest) [_haoge_callrecorder_voipPolicy haoge_callrecorder_markPendingAttempt];
    NSString *helper=HaogeCallRecorderResolveHelper(@"HaogeCallRecorderRealtime");
    NSString *directory=haoge_callrecorder_recordingDirectory();
    if (!helper || ![NSFileManager.defaultManager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:NULL]) {
        HaogeCallRecorderRecordLog(@"realtime helper unavailable or data directory unwritable");
        dispatch_async(dispatch_get_main_queue(), ^{ [self->_haoge_callrecorder_indicator haoge_callrecorder_showFailure:@"组件或目录不可用"]; });return;
    }
    NSString *name=[NSString stringWithFormat:@"HaogeSpringTwelve-%@.mp3",NSUUID.UUID.UUIDString];
    NSString *output=[directory stringByAppendingPathComponent:name];
    _haoge_callrecorder_statusPath=[[directory stringByAppendingPathComponent:@"Diagnostics"] stringByAppendingPathComponent:[name stringByAppendingString:@".status"]];
    pid_t pid=0;int error=HaogeCallRecorderSpawn(helper,@[output],&pid);
    if (error) {
        HaogeCallRecorderRecordLog(@"realtime spawn failed errno=%d",error);
        dispatch_async(dispatch_get_main_queue(), ^{ [self->_haoge_callrecorder_indicator haoge_callrecorder_showFailure:@"无法启动采集"]; });return;
    }
    HaogeCallRecorderRecordingWorker *worker=[HaogeCallRecorderRecordingWorker new];worker.haoge_callrecorder_pid=pid;
    worker.haoge_callrecorder_readyPath=[[directory stringByAppendingPathComponent:@"Diagnostics"] stringByAppendingPathComponent:[name stringByAppendingString:@".ready"]];
    _haoge_callrecorder_worker=worker;_haoge_callrecorder_active=YES;_haoge_callrecorder_failed=NO;
    _haoge_callrecorder_source = directRequest ? HaogeCallRecorderSessionSourceWeChatDirect : (_haoge_callrecorder_voipRequested ? HaogeCallRecorderSessionSourceVoIP : HaogeCallRecorderSessionSourceCellular);
    BOOL directWeChatSession=directRequest;
    if (_haoge_callrecorder_source==HaogeCallRecorderSessionSourceVoIP) {
        [_haoge_callrecorder_voipPolicy haoge_callrecorder_sessionStartedForUUID:_haoge_callrecorder_voipPolicy.haoge_callrecorder_pendingUUID];
        if (!_haoge_callrecorder_voipPolicy.haoge_callrecorder_sessionStarted) {
            _haoge_callrecorder_failed=YES;_haoge_callrecorder_active=NO;_haoge_callrecorder_finishing=YES;
            [_haoge_callrecorder_worker haoge_callrecorder_requestAbort];
            HaogeCallRecorderRecordLog(@"CallKit owner claim failed; helper aborted");
        }
    }
    _haoge_callrecorder_startedAt=NSDate.date.timeIntervalSince1970;
    HaogeCallRecorderNamingContext *namingContext=[HaogeCallRecorderNamingContext new];
    _haoge_callrecorder_namingContext=namingContext;
    HaogeCallRecorderWeChatNamingContext *wechatNamingContext = [[HaogeCallRecorderWeChatNamingContext alloc]
        initWithCalls:_haoge_callrecorder_voipObserver.calls
        owner:(_haoge_callrecorder_source == HaogeCallRecorderSessionSourceVoIP ?
            _haoge_callrecorder_voipPolicy.haoge_callrecorder_ownerUUID : nil)];
    _haoge_callrecorder_wechatNamingContext=wechatNamingContext;
    [namingContext haoge_callrecorder_sample:_haoge_callrecorder_cellularCenter];
    NSUInteger generation=++_haoge_callrecorder_generation;
    dispatch_async(dispatch_get_main_queue(), ^{ [self->_haoge_callrecorder_indicator haoge_callrecorder_showText:@"正在启动实时录音" color:[UIColor colorWithWhite:.12 alpha:.94] hideAfter:0.]; });
    [self haoge_callrecorder_probeGeneration:generation];
    HaogeCallRecorderRecordLog(@"one realtime helper spawned pid=%d source=%ld voipEnabled=%d phoneEnabled=%d",pid,(long)_haoge_callrecorder_source,HaogeCallRecorderVoIPEnabled(),HaogeSpringTwelveOn(@"callRecordingEnabled"));
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0), ^{
        pid_t waited=0;int status=[worker haoge_callrecorder_wait:&waited];
        dispatch_async(self->_haoge_callrecorder_queue, ^{
            if (generation!=self->_haoge_callrecorder_generation) return;
            BOOL stoppedNormally=!self->_haoge_callrecorder_active && !self->_haoge_callrecorder_failed;
            BOOL valid=stoppedNormally && waited==pid && WIFEXITED(status) && WEXITSTATUS(status)==0;
            struct stat info={};valid=valid && lstat(output.fileSystemRepresentation,&info)==0 && S_ISREG(info.st_mode) && info.st_size>0;
            if(valid){AVAudioFile *audio=[[AVAudioFile alloc]initForReading:[NSURL fileURLWithPath:output] error:NULL];valid=audio&&audio.length>0;}
            HaogeCallRecorderRecordLog(@"realtime waited=%d exit=%d signal=%d valid=%d",waited,WIFEXITED(status)?WEXITSTATUS(status):-1,WIFSIGNALED(status)?WTERMSIG(status):0,valid);
            NSDictionary *naming=[namingContext haoge_callrecorder_finish];
            NSDictionary *wechatNaming=[wechatNamingContext haoge_callrecorder_finish];
            if(valid) {
                @try {
                    if (directWeChatSession || [wechatNaming[@"wechat"] boolValue])
                        HaogeCallRecorderPublishWeChatRecording(output,wechatNaming[@"displayName"]);
                    else
                        HaogeCallRecorderPublishReadableRecording(output,naming[@"number"],naming[@"contact"]);
                } @catch (__unused NSException *namingException) {
                    // Name enrichment must never turn a valid recording into a failure.
                    HaogeCallRecorderRecordLog(@"readable naming unavailable; original recording retained");
                }
            }
            self->_haoge_callrecorder_namingContext=nil;
            self->_haoge_callrecorder_wechatNamingContext=nil;
            if (self->_haoge_callrecorder_source == HaogeCallRecorderSessionSourceVoIP)
                [self->_haoge_callrecorder_voipPolicy haoge_callrecorder_sessionStoppedForUUID:self->_haoge_callrecorder_voipPolicy.haoge_callrecorder_ownerUUID];
            BOOL restartCellular=self->_haoge_callrecorder_cellularStartRequested;
            self->_haoge_callrecorder_cellularStartRequested=NO;
            BOOL cellularConnected=NO;
            for (CTCall *current in self->_haoge_callrecorder_cellularCenter.currentCalls)
                if ([current.callState isEqualToString:CTCallStateConnected]) { cellularConnected=YES; break; }
            self->_haoge_callrecorder_directOwner=0;
            self->_haoge_callrecorder_source=HaogeCallRecorderSessionSourceNone;
            self->_haoge_callrecorder_worker=nil;self->_haoge_callrecorder_active=NO;self->_haoge_callrecorder_finishing=NO;
            if (restartCellular && cellularConnected && HaogeSpringTwelveOn(@"callRecordingEnabled"))
                [self haoge_callrecorder_startLocked];
            dispatch_async(dispatch_get_main_queue(), ^{
                if(valid)[self->_haoge_callrecorder_indicator haoge_callrecorder_showSaved];
                else [self->_haoge_callrecorder_indicator haoge_callrecorder_showFailure:@"实时采集未完成，请查诊断"];
            });
        });
    });
}
- (void)haoge_callrecorder_stopLockedWithReason:(NSString *)reason {
    if (!_haoge_callrecorder_active) return;
    _haoge_callrecorder_active=NO;_haoge_callrecorder_finishing=YES;
    [_haoge_callrecorder_namingContext haoge_callrecorder_finish];
    [_haoge_callrecorder_wechatNamingContext haoge_callrecorder_finish];
    [_haoge_callrecorder_worker haoge_callrecorder_requestStop];
    HaogeCallRecorderRecordLog(@"normal-stop control finalize requested %@",reason?:@"");
    dispatch_async(dispatch_get_main_queue(), ^{ [self->_haoge_callrecorder_indicator haoge_callrecorder_showText:@"正在完成MP3" color:[UIColor colorWithWhite:.12 alpha:.94] hideAfter:0.]; });
}

@end

static void HaogeCallRecorderCallNotification(CFNotificationCenterRef center, void *observer,
                                             CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)object;
    if (!userInfo || !HaogeCallRecorderCallStatusNotification ||
        !CFEqual(name, HaogeCallRecorderCallStatusNotification)) return;
    CFTypeRef value = CFDictionaryGetValue(userInfo, CFSTR("kCTCallStatus"));
    if (!value) return;
    int status = [(__bridge id)value intValue];
    [[HaogeCallRecorderCallRecorder haoge_callrecorder_shared] haoge_callrecorder_handleCallStatus:status];
}

%ctor {
    @autoreleasepool {
        if ([NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"])
            dispatch_async(dispatch_get_main_queue(), ^{
                [[HaogeCallRecorderCallRecorder haoge_callrecorder_shared] haoge_callrecorder_installTelephonyObserver];
            });
    }
}
#pragma clang diagnostic pop
