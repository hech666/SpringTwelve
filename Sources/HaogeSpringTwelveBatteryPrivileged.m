/* This synchronous provider is for the battery worker only. The main thread
 * fails closed immediately; it must never wait for an elevated helper. */
#ifndef HAOGE_BATTERY_TRANSPORT_TEST
#import <Foundation/Foundation.h>
#import "HaogeSpringTwelvePaths.h"
#endif
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <spawn.h>
#include <stdlib.h>
#include <stdint.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define HG_BATTERY_OUTPUT_LIMIT ((size_t)131072)
#define HG_BATTERY_DEADLINE_NS 1800000000LL

static long long HGBatteryMonotonicNS(void) {
    struct timespec now;
    if (clock_gettime(CLOCK_MONOTONIC, &now)) return -1;
    return (long long)now.tv_sec * 1000000000LL + now.tv_nsec;
}
static int HGBatterySecureFD(int *fd) {
    if (*fd < 3) {
        int replacement = fcntl(*fd, F_DUPFD_CLOEXEC, 3);
        if (replacement < 0) return -1;
        close(*fd); *fd = replacement;
    }
    int flags = fcntl(*fd, F_GETFD);
    return flags < 0 ? -1 : fcntl(*fd, F_SETFD, flags | FD_CLOEXEC);
}
static int HGBatteryValidHelper(const char *path, struct stat *info) {
    return path && path[0] == '/' && !lstat(path, info) &&
        S_ISREG(info->st_mode) && info->st_uid == 0 &&
        (info->st_mode & (S_IXUSR | S_IXGRP | S_IXOTH)) &&
        (info->st_mode & S_ISUID) && !(info->st_mode & (S_IWGRP | S_IWOTH)) &&
        !access(path, X_OK);
}
static void HGBatteryReapOwnedChild(pid_t child) {
    int status = 0;
    pid_t result;
    do { result = waitpid(child, &status, WNOHANG); } while (result == -1 && errno == EINTR);
    /* Never signal an already reaped/unknown PID. A still-owned unreaped child
     * cannot have its PID reused. No process-group kill or external PID exists. */
    if (result != 0) return;
    (void)kill(child, SIGKILL);
    do { result = waitpid(child, &status, 0); } while (result == -1 && errno == EINTR);
}
static unsigned char *HGBatteryReadChild(const char *path, size_t *outputLength) {
    int descriptors[2] = {-1, -1}, status = 0, error = 0;
    int actionsReady = 0, attributesReady = 0, childDone = 0, eof = 0, success = 0;
    pid_t child = -1;
    size_t length = 0;
    unsigned char *bytes = NULL;
    posix_spawn_file_actions_t actions;
    posix_spawnattr_t attributes;
    struct stat initial, final;
    sigset_t mask;
    long long start = HGBatteryMonotonicNS();
    long long deadline = start + HG_BATTERY_DEADLINE_NS;
    *outputLength = 0;
    if (start < 0 || !HGBatteryValidHelper(path, &initial)) goto cleanup;
    bytes = malloc(HG_BATTERY_OUTPUT_LIMIT + 1);
    if (!bytes || pipe(descriptors)) goto cleanup;
    if (HGBatterySecureFD(&descriptors[0]) || HGBatterySecureFD(&descriptors[1])) goto cleanup;
    int flags = fcntl(descriptors[0], F_GETFL);
    if (flags < 0 || fcntl(descriptors[0], F_SETFL, flags | O_NONBLOCK)) goto cleanup;
    error = posix_spawn_file_actions_init(&actions);
    if (error) goto cleanup;
    actionsReady = 1;
    error = posix_spawnattr_init(&attributes);
    if (error) goto cleanup;
    attributesReady = 1;
    sigemptyset(&mask);
    error = posix_spawnattr_setsigmask(&attributes, &mask);
    if (!error) error = posix_spawnattr_setflags(&attributes, POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK);
    if (!error) error = posix_spawn_file_actions_addopen(&actions, STDIN_FILENO, "/dev/null", O_RDONLY, 0);
    if (!error) error = posix_spawn_file_actions_addopen(&actions, STDERR_FILENO, "/dev/null", O_WRONLY, 0);
    if (!error) error = posix_spawn_file_actions_adddup2(&actions, descriptors[1], STDOUT_FILENO);
    if (!error) error = posix_spawn_file_actions_addclose(&actions, descriptors[0]);
    if (!error) error = posix_spawn_file_actions_addclose(&actions, descriptors[1]);
    if (error) goto cleanup;
    /* Repeat the fixed-path metadata check immediately before exec. No PATH
     * lookup, caller action, shell, MUtool executable, or inherited env exists. */
    if (!HGBatteryValidHelper(path, &final) || final.st_dev != initial.st_dev ||
        final.st_ino != initial.st_ino || HGBatteryMonotonicNS() >= deadline) goto cleanup;
    char *const argv[] = {(char *)path, (char *)"battery-info", NULL};
    char *const environment[] = {(char *)"PATH=/usr/bin:/bin:/usr/sbin:/sbin", (char *)"LANG=C", NULL};
    error = posix_spawn(&child, path, &actions, &attributes, argv, environment);
    if (error) { child = -1; goto cleanup; }
    close(descriptors[1]); descriptors[1] = -1;
    for (;;) {
        long long now = HGBatteryMonotonicNS();
        if (now < 0 || now >= deadline) goto cleanup;
        if (!eof) {
            ssize_t count = read(descriptors[0], bytes + length, HG_BATTERY_OUTPUT_LIMIT + 1 - length);
            if (count > 0) {
                length += (size_t)count;
                if (length > HG_BATTERY_OUTPUT_LIMIT) goto cleanup;
                continue;
            }
            if (!count) eof = 1;
            else if (errno == EINTR) continue;
            else if (errno != EAGAIN && errno != EWOULDBLOCK) goto cleanup;
        }
        if (!childDone) {
            pid_t result = waitpid(child, &status, WNOHANG);
            if (result == child) childDone = 1;
            else if (result == -1 && errno == EINTR) continue;
            else if (result == -1) { child = -1; goto cleanup; }
        }
        if (childDone && eof) {
            success = length > 0 && WIFEXITED(status) && WEXITSTATUS(status) == 0;
            break;
        }
        now = HGBatteryMonotonicNS();
        if (now < 0 || now >= deadline) goto cleanup;
        int milliseconds = (int)((deadline - now + 999999LL) / 1000000LL);
        if (milliseconds > 20) milliseconds = 20;
        struct pollfd readFD = {descriptors[0], POLLIN | POLLHUP, 0};
        int result = poll(eof ? NULL : &readFD, eof ? 0 : 1, milliseconds);
        if (result < 0 && errno != EINTR) goto cleanup;
        if (result > 0 && (readFD.revents & (POLLERR | POLLNVAL))) goto cleanup;
    }
cleanup:
    if (attributesReady) posix_spawnattr_destroy(&attributes);
    if (actionsReady) posix_spawn_file_actions_destroy(&actions);
    if (descriptors[0] >= 0) close(descriptors[0]);
    if (descriptors[1] >= 0) close(descriptors[1]);
    if (child > 1 && !childDone) HGBatteryReapOwnedChild(child);
    if (!success) { free(bytes); return NULL; }
    *outputLength = length;
    return bytes;
}

/* Framing is checked independently of Foundation's parser: exactly one root
 * object, no concatenated documents/trailing bytes. Syntax/UTF-8 is then parsed. */
static int HGBatterySingleDictionary(const unsigned char *s, size_t n) {
    size_t i = 0, depth = 0; unsigned char stack[256];
    int quoted = 0, escaped = 0, done = 0;
    for (; i < n; i++) {
        unsigned char c = s[i];
        if (done || depth == 0) {
            if (c == ' ' || c == '\t' || c == '\r' || c == '\n') continue;
            if (done || c != '{') return 0;
        }
        if (quoted) {
            if (escaped) escaped = 0;
            else if (c == '\\') escaped = 1;
            else if (c == '"') quoted = 0;
            continue;
        }
        if (c == '"') quoted = 1;
        else if (c == '{' || c == '[') {
            if (depth == sizeof(stack)) return 0;
            stack[depth++] = c;
        } else if (c == '}' || c == ']') {
            if (!depth || stack[depth - 1] != (c == '}' ? '{' : '[')) return 0;
            if (--depth == 0) done = 1;
        }
    }
    return done && !quoted;
}
#ifndef HAOGE_BATTERY_TRANSPORT_TEST
NSDictionary *haoge_springtwelve_battery_privilegedSnapshot(void) {
    if (NSThread.isMainThread) return nil;
    @autoreleasepool {
        unsigned char *bytes = NULL;
        @try {
            NSString *path = haoge_springtwelve_resourcePath(@"/usr/local/libexec/HaogeSpringTwelvePowerHelper");
            size_t length = 0;
            bytes = HGBatteryReadChild(path.fileSystemRepresentation, &length);
            if (!bytes || !HGBatterySingleDictionary(bytes, length)) return nil;
            NSData *data = [NSData dataWithBytes:bytes length:length];
            NSError *error = nil;
            id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
            // Foundation rejects trailing non-whitespace/concatenated JSON.
            if (error || ![object isKindOfClass:NSDictionary.class] || object[@"error"] != nil) return nil;
            return [object copy];
        } @catch (__unused NSException *exception) {
            return nil;
        } @finally { free(bytes); }
    }
}
#endif
