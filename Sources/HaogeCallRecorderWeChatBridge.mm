#import "HaogeCallRecorderWeChatBridge.h"
#import "HaogeWeChatDirectProtocol.h"
#import <notify.h>
#include <sys/types.h>
#include <sys/sysctl.h>
#include <sys/proc.h>
#include <string.h>

// libproc's exported ABI is stable; some public iPhone SDKs omit libproc.h.
extern "C" int proc_pidpath(int pid, void *buffer, uint32_t buffersize);

struct HaogeWeChatDirectIdentity { pid_t pid; int64_t seconds; int32_t micros; };
static BOOL HaogeWeChatDirectReadProcess(pid_t pid, struct kinfo_proc *info) {
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, pid};
    size_t size = sizeof(*info);
    memset(info, 0, size);
    return pid > 0 && sysctl(mib, 4, info, &size, NULL, 0) == 0 && size == sizeof(*info) &&
        info->kp_proc.p_pid == pid && info->kp_proc.p_stat != SZOMB &&
        info->kp_eproc.e_ucred.cr_uid == 501 && info->kp_eproc.e_pcred.p_ruid == 501 &&
        info->kp_proc.p_starttime.tv_sec > 0;
}
static BOOL HaogeWeChatDirectValidate(pid_t pid, HaogeWeChatDirectIdentity *identity) {
    struct kinfo_proc before, after;
    if (!HaogeWeChatDirectReadProcess(pid, &before)) return NO;
    char path[4096] = {};
    int count = proc_pidpath(pid, path, (uint32_t)sizeof(path));
    if (count <= 0 || count >= (int)sizeof(path) || strnlen(path, sizeof(path)) == sizeof(path)) return NO;
    NSString *executable = [[NSString alloc] initWithUTF8String:path];
    NSString *bundle = executable.stringByDeletingLastPathComponent;
    if (![bundle.pathExtension isEqualToString:@"app"]) return NO;
    NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[bundle stringByAppendingPathComponent:@"Info.plist"]];
    if (![info[@"CFBundleIdentifier"] isEqual:@"com.tencent.xin"]) return NO;
    // Recheck after filesystem work: never attach a recycled PID to the old image.
    if (!HaogeWeChatDirectReadProcess(pid, &after) ||
        before.kp_proc.p_starttime.tv_sec != after.kp_proc.p_starttime.tv_sec ||
        before.kp_proc.p_starttime.tv_usec != after.kp_proc.p_starttime.tv_usec) return NO;
    if (identity) *identity = {pid, (int64_t)after.kp_proc.p_starttime.tv_sec, (int32_t)after.kp_proc.p_starttime.tv_usec};
    return YES;
}
static BOOL HaogeWeChatDirectSameIdentity(HaogeWeChatDirectIdentity a, HaogeWeChatDirectIdentity b) {
    return a.pid == b.pid && a.seconds == b.seconds && a.micros == b.micros;
}

@implementation HaogeCallRecorderWeChatBridge {
    dispatch_queue_t _queue;
    HaogeCallRecorderWeChatBridgeHandler _handler;
    HaogeCallRecorderWeChatBridgeLog _log;
    dispatch_source_t _timer;
    int _eventToken, _helloToken, _enabledToken;
    BOOL _enabled, _active;
    uint64_t _session;
    NSTimeInterval _lastSeen;
    HaogeWeChatDirectIdentity _identity;
    NSMutableOrderedSet<NSNumber *> *_retired;
}
- (instancetype)initWithQueue:(dispatch_queue_t)queue handler:(HaogeCallRecorderWeChatBridgeHandler)handler log:(HaogeCallRecorderWeChatBridgeLog)log {
    dispatch_assert_queue(queue);
    if ((self = [super init])) {
        _queue = queue; _handler = [handler copy]; _log = [log copy];
        _eventToken = _helloToken = _enabledToken = -1;
        _retired = [NSMutableOrderedSet orderedSet];
        __weak typeof(self) weakSelf = self;
        uint32_t code = notify_register_dispatch(HAOGE_WECHAT_DIRECT_EVENT, &_eventToken, queue, ^(int token) {
            [weakSelf haoge_callrecorder_receive:token hello:NO];
        });
        if (code != NOTIFY_STATUS_OK) { _eventToken = -1; _log([NSString stringWithFormat:@"WeChat bridge event register error=%u", code]); }
        code = notify_register_dispatch(HAOGE_WECHAT_DIRECT_HELLO, &_helloToken, queue, ^(int token) {
            [weakSelf haoge_callrecorder_receive:token hello:YES];
        });
        if (code != NOTIFY_STATUS_OK) { _helloToken = -1; _log([NSString stringWithFormat:@"WeChat bridge hello register error=%u", code]); }
        code = notify_register_check(HAOGE_WECHAT_DIRECT_ENABLED, &_enabledToken);
        if (code != NOTIFY_STATUS_OK) { _enabledToken = -1; _log([NSString stringWithFormat:@"WeChat bridge enabled register error=%u", code]); }
        // Never inherit an enabled bit left by a previous SpringBoard instance.
        [self setEnabled:NO];
        _timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
        dispatch_source_set_timer(_timer, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), NSEC_PER_SEC, NSEC_PER_SEC / 10);
        dispatch_source_set_event_handler(_timer, ^{ [weakSelf haoge_callrecorder_expire]; });
        dispatch_resume(_timer);
        _log(@"WeChat bridge loaded; event hints require live process validation");
    }
    return self;
}
- (void)setEnabled:(BOOL)enabled {
    dispatch_assert_queue(_queue);
    // A broken receiver channel can never grant permission to the client.
    _enabled = enabled && _eventToken >= 0 && _enabledToken >= 0;
    if (!_enabled) [self haoge_callrecorder_stop:@"disabled"];
    if (_enabledToken >= 0) {
        uint32_t code = notify_set_state(_enabledToken, _enabled ? 1 : 0);
        if (code == NOTIFY_STATUS_OK) code = notify_post(HAOGE_WECHAT_DIRECT_ENABLED);
        if (code != NOTIFY_STATUS_OK) {
            _enabled = NO; [self haoge_callrecorder_stop:@"authorization-notify-error"];
            _log([NSString stringWithFormat:@"WeChat bridge enabled notify error=%u", code]);
        }
    }
}
- (void)haoge_callrecorder_stop:(NSString *)reason {
    if (!_active) return;
    uint64_t session = _session;
    [_retired addObject:@(session)];
    while (_retired.count > 64) [_retired removeObjectAtIndex:0];
    _active = NO; _session = 0; _lastSeen = 0;
    _log([@"WeChat bridge stopped: " stringByAppendingString:reason]);
    _handler(NO, session);
}
- (void)haoge_callrecorder_receive:(int)token hello:(BOOL)hello {
    dispatch_assert_queue(_queue);
    uint64_t packet = 0, session = 0; uint32_t pid = 0; unsigned status = 0;
    uint32_t code = notify_get_state(token, &packet);
    if (code != NOTIFY_STATUS_OK) { _log([NSString stringWithFormat:@"WeChat bridge get-state error=%u", code]); return; }
    if (!haoge_wechat_direct_unpack(packet, &pid, &session, &status)) { _log(@"WeChat bridge rejected malformed event"); return; }
    HaogeWeChatDirectIdentity identity = {};
    if (!HaogeWeChatDirectValidate((pid_t)pid, &identity)) { _log(@"WeChat bridge rejected unverified process"); return; }
    if (hello) { _log(_enabled ? @"WeChat client hello; enabled" : @"WeChat client hello; disabled"); return; }
    if (status == HaogeWeChatDirectWireStopped) {
        if (_active && session == _session && HaogeWeChatDirectSameIdentity(identity, _identity))
            [self haoge_callrecorder_stop:@"client-stop"];
        return;
    }
    if (!_enabled) { _log(@"WeChat bridge rejected active while disabled"); return; }
    if (_active) {
        if (session == _session && HaogeWeChatDirectSameIdentity(identity, _identity)) _lastSeen = NSProcessInfo.processInfo.systemUptime;
        else _log(@"WeChat bridge rejected competing session");
        return; // Heartbeats never reissue the start callback.
    }
    if (!HaogeWeChatDirectSameIdentity(identity, _identity)) [_retired removeAllObjects];
    if ([_retired containsObject:@(session)]) { _log(@"WeChat bridge rejected retired session"); return; }
    _identity = identity; _session = session; _active = YES;
    _lastSeen = NSProcessInfo.processInfo.systemUptime;
    _log(@"WeChat bridge accepted active session");
    _handler(YES, session);
}
- (void)haoge_callrecorder_expire {
    if (!_active || NSProcessInfo.processInfo.systemUptime - _lastSeen < HAOGE_WECHAT_DIRECT_LEASE_SECONDS) return;
    HaogeWeChatDirectIdentity identity = {};
    if (!HaogeWeChatDirectValidate(_identity.pid, &identity) || !HaogeWeChatDirectSameIdentity(identity, _identity))
        [self haoge_callrecorder_stop:@"process-exited-or-replaced"];
    else [self haoge_callrecorder_stop:@"heartbeat-expired"];
}
- (void)dealloc {
    if (_timer) dispatch_source_cancel(_timer);
    if (_eventToken >= 0) notify_cancel(_eventToken);
    if (_helloToken >= 0) notify_cancel(_helloToken);
    if (_enabledToken >= 0) { notify_set_state(_enabledToken, 0); notify_post(HAOGE_WECHAT_DIRECT_ENABLED); notify_cancel(_enabledToken); }
}
@end
