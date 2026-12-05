%config(generator=internal);
#import <Foundation/Foundation.h>
#import <AVFAudio/AVFAudio.h>
#import <notify.h>
#import "HaogeWeChatDirectProtocol.h"
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include <errno.h>

// This is a lifecycle probe, never an audio recorder or a preferences reader.
@interface HaogeWeChatDirectClient : NSObject
+ (instancetype)haoge_wechat_shared;
- (void)haoge_wechat_activation:(BOOL)active session:(AVAudioSession *)session;
- (void)haoge_wechat_configuration:(AVAudioSession *)session;
@end
@implementation HaogeWeChatDirectClient {
    dispatch_queue_t _queue;
    dispatch_source_t _heartbeat;
    int _eventToken, _enabledToken, _helloToken;
    BOOL _audioActive, _interrupted, _authorized, _reported, _settling, _ready;
    NSString *_category, *_mode;
    uint32_t _nonce;
    NSUInteger _generation;
    NSTimeInterval _lastHello;
    NSString *_logPath;
    NSMutableArray<id> *_observers;
}
+ (instancetype)haoge_wechat_shared {
    static HaogeWeChatDirectClient *client; static dispatch_once_t once;
    dispatch_once(&once, ^{ client = [self new]; }); return client;
}
- (void)haoge_wechat_log:(NSString *)message {
    if (!_logPath) {
        NSString *library = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES).firstObject;
        NSString *folder = [library stringByAppendingPathComponent:@"Logs/HaogeSpringTwelve"];
        if (!folder || ![NSFileManager.defaultManager createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:NULL]) return;
        _logPath = [folder stringByAppendingPathComponent:@"HaogeWeChatDirect.log"];
    }
    NSData *line = [[NSString stringWithFormat:@"%.3f %@\n", NSProcessInfo.processInfo.systemUptime, message] dataUsingEncoding:NSUTF8StringEncoding];
    int fd = open(_logPath.fileSystemRepresentation, O_WRONLY|O_APPEND|O_CREAT|O_NOFOLLOW|O_CLOEXEC, 0600);
    if (fd < 0) return;
    struct stat info = {};
    if (fstat(fd, &info) || !S_ISREG(info.st_mode) || info.st_nlink != 1 || info.st_uid != getuid()) { close(fd); return; }
    if (info.st_size + (off_t)line.length > 65536 && ftruncate(fd, 0)) { close(fd); return; }
    const uint8_t *bytes = (const uint8_t *)line.bytes; size_t offset = 0;
    while (offset < line.length) { ssize_t count = write(fd, bytes + offset, line.length - offset); if (count < 0 && errno == EINTR) continue; if (count <= 0) break; offset += (size_t)count; }
    close(fd);
}
- (BOOL)haoge_wechat_post:(int)token name:(const char *)name status:(unsigned)status nonce:(uint32_t)nonce {
    if (token < 0) return NO;
    uint64_t packet = haoge_wechat_direct_packet((uint32_t)getpid(), nonce, status);
    uint32_t code = packet ? notify_set_state(token, packet) : NOTIFY_STATUS_INVALID_REQUEST;
    if (code == NOTIFY_STATUS_OK) code = notify_post(name);
    if (code != NOTIFY_STATUS_OK) [self haoge_wechat_log:[NSString stringWithFormat:@"notify phase=%u error=%u", status, code]];
    return code == NOTIFY_STATUS_OK;
}
- (void)haoge_wechat_hello {
    // Also periodic: a late SpringBoard observer must still see load diagnostics.
    [self haoge_wechat_post:_helloToken name:HAOGE_WECHAT_DIRECT_HELLO status:HaogeWeChatDirectWireStopped nonce:1];
    _lastHello = NSProcessInfo.processInfo.systemUptime;
}
- (void)haoge_wechat_stop:(NSString *)reason {
    if (!_reported) return;
    // Publish stop BEFORE revoking local authorization/clearing the nonce.
    [self haoge_wechat_post:_eventToken name:HAOGE_WECHAT_DIRECT_EVENT status:HaogeWeChatDirectWireStopped nonce:_nonce];
    [self haoge_wechat_log:[@"stop: " stringByAppendingString:reason]];
    _reported = NO; _nonce = 0;
}
- (void)haoge_wechat_enabledChanged {
    uint64_t value = 0;
    uint32_t code = _enabledToken >= 0 ? notify_get_state(_enabledToken, &value) : NOTIFY_STATUS_INVALID_TOKEN;
    BOOL enabled = code == NOTIFY_STATUS_OK && value == 1;
    if (code != NOTIFY_STATUS_OK) [self haoge_wechat_log:[NSString stringWithFormat:@"enabled get-state error=%u", code]];
    if (!enabled) [self haoge_wechat_stop:@"authorization-off"];
    if (_authorized != enabled) [self haoge_wechat_log:enabled ? @"authorization-on" : @"authorization-off"];
    _authorized = enabled;
    [self haoge_wechat_evaluate];
}
- (BOOL)haoge_wechat_qualifies {
    return _audioActive && !_interrupted && [_category isEqualToString:AVAudioSessionCategoryPlayAndRecord] &&
        ([_mode isEqualToString:AVAudioSessionModeVoiceChat] || [_mode isEqualToString:AVAudioSessionModeVideoChat]);
}
- (void)haoge_wechat_evaluate {
    if (![self haoge_wechat_qualifies]) {
        ++_generation; _settling = NO; _ready = NO;
        [self haoge_wechat_stop:@"audio-session-exit"]; return;
    }
    if (!_ready) {
        if (_settling) return;
        _settling = YES; NSUInteger generation = ++_generation;
        [self haoge_wechat_log:@"eligible; settling"];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, HAOGE_WECHAT_DIRECT_SETTLE_SECONDS * NSEC_PER_SEC), _queue, ^{
            HaogeWeChatDirectClient *client = weakSelf;
            if (!client || generation != client->_generation || ![client haoge_wechat_qualifies]) return;
            client->_settling = NO; client->_ready = YES;
            [client haoge_wechat_evaluate];
        });
        return;
    }
    if (!_authorized || _reported) return;
    _nonce = arc4random_uniform(0x3fffffffU) + 1;
    if ([self haoge_wechat_post:_eventToken name:HAOGE_WECHAT_DIRECT_EVENT status:HaogeWeChatDirectWireActive nonce:_nonce]) {
        _reported = YES; [self haoge_wechat_log:@"active published"];
    } else _nonce = 0;
}
- (void)haoge_wechat_snapshot:(AVAudioSession *)session activation:(NSInteger)activation {
    NSString *category = [session.category copy], *mode = [session.mode copy];
    dispatch_async(_queue, ^{
        BOOL changed = ![self->_category isEqualToString:category] || ![self->_mode isEqualToString:mode];
        if (changed) { ++self->_generation; self->_settling = NO; self->_ready = NO; [self haoge_wechat_stop:@"configuration-changed"]; }
        self->_category = category; self->_mode = mode;
        if (activation >= 0) {
            self->_audioActive = activation != 0;
            if (activation) self->_interrupted = NO;
            [self haoge_wechat_log:activation ? @"activation=true result=success" : @"activation=false result=success"];
        }
        [self haoge_wechat_evaluate];
    });
}
- (void)haoge_wechat_activation:(BOOL)active session:(AVAudioSession *)session { [self haoge_wechat_snapshot:session activation:active ? 1 : 0]; }
- (void)haoge_wechat_configuration:(AVAudioSession *)session { [self haoge_wechat_snapshot:session activation:-1]; }
- (instancetype)init {
    if ((self = [super init])) {
        _queue = dispatch_queue_create("com.haoge.springtwelve.wechat-direct.client", DISPATCH_QUEUE_SERIAL);
        _eventToken = _enabledToken = _helloToken = -1; _observers = [NSMutableArray array];
        __weak typeof(self) weakSelf = self;
        dispatch_async(_queue, ^{
            [self haoge_wechat_log:@"loaded; no preferences access; awaiting SpringBoard authorization"];
            uint32_t code = notify_register_check(HAOGE_WECHAT_DIRECT_EVENT, &self->_eventToken);
            if (code != NOTIFY_STATUS_OK) { self->_eventToken = -1; [self haoge_wechat_log:[NSString stringWithFormat:@"event register error=%u", code]]; }
            code = notify_register_check(HAOGE_WECHAT_DIRECT_HELLO, &self->_helloToken);
            if (code != NOTIFY_STATUS_OK) { self->_helloToken = -1; [self haoge_wechat_log:[NSString stringWithFormat:@"hello register error=%u", code]]; }
            code = notify_register_dispatch(HAOGE_WECHAT_DIRECT_ENABLED, &self->_enabledToken, self->_queue, ^(int token) { (void)token; [weakSelf haoge_wechat_enabledChanged]; });
            if (code != NOTIFY_STATUS_OK) { self->_enabledToken = -1; [self haoge_wechat_log:[NSString stringWithFormat:@"enabled register error=%u", code]]; }
            [self haoge_wechat_hello]; [self haoge_wechat_enabledChanged];
            self->_heartbeat = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, self->_queue);
            dispatch_source_set_timer(self->_heartbeat, dispatch_time(DISPATCH_TIME_NOW, HAOGE_WECHAT_DIRECT_HEARTBEAT_SECONDS * NSEC_PER_SEC), HAOGE_WECHAT_DIRECT_HEARTBEAT_SECONDS * NSEC_PER_SEC, NSEC_PER_SEC / 10);
            dispatch_source_set_event_handler(self->_heartbeat, ^{
                HaogeWeChatDirectClient *client = weakSelf; if (!client) return;
                // Voice I/O may select a chat mode implicitly; do not rely only on setters.
                [client haoge_wechat_configuration:AVAudioSession.sharedInstance];
                [client haoge_wechat_enabledChanged];
                if (client->_reported) [client haoge_wechat_post:client->_eventToken name:HAOGE_WECHAT_DIRECT_EVENT status:HaogeWeChatDirectWireActive nonce:client->_nonce];
                if (NSProcessInfo.processInfo.systemUptime - client->_lastHello >= 30) [client haoge_wechat_hello];
            });
            dispatch_resume(self->_heartbeat);
        });
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        id interruption = [center addObserverForName:AVAudioSessionInterruptionNotification object:nil queue:nil usingBlock:^(NSNotification *notification) {
            if ([notification.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] != AVAudioSessionInterruptionTypeBegan) return;
            HaogeWeChatDirectClient *client = weakSelf; if (!client) return;
            dispatch_async(client->_queue, ^{ client->_interrupted = YES; client->_audioActive = NO; [client haoge_wechat_evaluate]; [client haoge_wechat_log:@"interruption-began"]; });
        }];
        [_observers addObject:interruption];
        for (NSNotificationName name in @[AVAudioSessionMediaServicesWereLostNotification, AVAudioSessionMediaServicesWereResetNotification]) {
            id observer = [center addObserverForName:name object:nil queue:nil usingBlock:^(__unused NSNotification *note) {
                HaogeWeChatDirectClient *client = weakSelf; if (!client) return;
                dispatch_async(client->_queue, ^{ client->_audioActive = NO; [client haoge_wechat_evaluate]; [client haoge_wechat_log:@"media-services-reset-or-lost"]; });
            }]; [_observers addObject:observer];
        }
    } return self;
}
@end

%hook AVAudioSession
- (BOOL)setActive:(BOOL)active error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_activation:active session:(AVAudioSession *)self];
    return result;
}
- (BOOL)setActive:(BOOL)active withOptions:(AVAudioSessionSetActiveOptions)options error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_activation:active session:(AVAudioSession *)self];
    return result;
}
- (BOOL)setCategory:(AVAudioSessionCategory)category error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_configuration:(AVAudioSession *)self];
    return result;
}
- (BOOL)setCategory:(AVAudioSessionCategory)category withOptions:(AVAudioSessionCategoryOptions)options error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_configuration:(AVAudioSession *)self];
    return result;
}
- (BOOL)setCategory:(AVAudioSessionCategory)category mode:(AVAudioSessionMode)mode options:(AVAudioSessionCategoryOptions)options error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_configuration:(AVAudioSession *)self];
    return result;
}
- (BOOL)setCategory:(AVAudioSessionCategory)category mode:(AVAudioSessionMode)mode routeSharingPolicy:(AVAudioSessionRouteSharingPolicy)policy options:(AVAudioSessionCategoryOptions)options error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_configuration:(AVAudioSession *)self];
    return result;
}
- (BOOL)setMode:(AVAudioSessionMode)mode error:(NSError **)error {
    BOOL result = %orig;
    if (result) [[HaogeWeChatDirectClient haoge_wechat_shared] haoge_wechat_configuration:(AVAudioSession *)self];
    return result;
}
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.tencent.xin"]) return;
        if (!NSClassFromString(@"AVAudioSession")) return;
        %init;
        (void)[HaogeWeChatDirectClient haoge_wechat_shared];
    }
}
