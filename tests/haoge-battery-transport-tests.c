#define _GNU_SOURCE 1
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

/* Exercise the production C transport on Linux. Darwin's CLOEXEC_DEFAULT has
 * no Linux equivalent: verify it was requested, strip only that bit when
 * forwarding to libc; production Apple SDK compilation keeps the real bit. */
#define POSIX_SPAWN_CLOEXEC_DEFAULT 0x4000
static int fault, pipeFD[2], spawnCalls, killCalls, confirmedAlive;
static pid_t lastChild;
static int mock_pipe(int fds[2]) {
    if (fault == 1) { errno = EMFILE; return -1; }
    int result = pipe(fds);
    if (!result) { pipeFD[0] = fds[0]; pipeFD[1] = fds[1]; }
    return result;
}
static int mock_flags(posix_spawnattr_t *attr, short flags) {
    assert(flags == (POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK));
    if (fault == 2) return EINVAL;
    return posix_spawnattr_setflags(attr, flags & ~POSIX_SPAWN_CLOEXEC_DEFAULT);
}
static int mock_spawn(pid_t *pid, const char *path, const posix_spawn_file_actions_t *a,
                      const posix_spawnattr_t *attr, char *const args[], char *const env[]) {
    assert(!strcmp(path, args[0]) && !strcmp(args[1], "battery-info") && !args[2]);
    assert(!strcmp(env[0], "PATH=/usr/bin:/bin:/usr/sbin:/sbin") && !strcmp(env[1], "LANG=C") && !env[2]);
    assert(fcntl(pipeFD[0], F_GETFD) & FD_CLOEXEC);
    assert(fcntl(pipeFD[1], F_GETFD) & FD_CLOEXEC);
    assert(fcntl(pipeFD[0], F_GETFL) & O_NONBLOCK);
    spawnCalls++;
    if (fault == 3) return ENOEXEC;
    int result = posix_spawn(pid, path, a, attr, args, env);
    if (result) fprintf(stderr, "spawn error=%d path=%s\n", result, path);
    if (!result) lastChild = *pid;
    return result;
}
static pid_t mock_waitpid(pid_t pid, int *status, int flags) {
    pid_t result = waitpid(pid, status, flags);
    confirmedAlive = result == 0 && flags == WNOHANG && pid == lastChild;
    if (result == pid) fprintf(stderr, "child status=%d exit=%d signal=%d\n", *status, WIFEXITED(*status) ? WEXITSTATUS(*status) : -1, WIFSIGNALED(*status) ? WTERMSIG(*status) : 0);
    return result;
}
static int mock_kill(pid_t pid, int sig) {
    assert(confirmedAlive && pid == lastChild && sig == SIGKILL);
    killCalls++;
    return kill(pid, sig);
}
#define HAOGE_BATTERY_TRANSPORT_TEST 1
#define pipe mock_pipe
#define posix_spawnattr_setflags mock_flags
#define posix_spawn mock_spawn
#define waitpid mock_waitpid
#define kill mock_kill
#include "../Sources/HaogeSpringTwelveBatteryPrivileged.m"
#undef pipe
#undef posix_spawnattr_setflags
#undef posix_spawn
#undef waitpid
#undef kill

static void output(const char *s, size_t n) {
    while (n) {
        ssize_t count = write(STDOUT_FILENO, s, n);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) _exit(12);
        s += count; n -= (size_t)count;
    }
}
static int childMain(const char *path) {
    const char *name = strrchr(path, '/'); name = name ? name + 1 : path;
    char byte;
    if (read(STDIN_FILENO, &byte, 1) != 0) return 101;
    struct stat out;
    if (fstat(STDOUT_FILENO, &out) || !S_ISFIFO(out.st_mode)) return 102;
    /* Minis' Linux executor can append runtime variables after exec. The
     * spawn mock above verifies the actual production envp is exactly two;
     * the child verifies both fixed values and absence of our parent sentinel. */
    extern char **environ;
    if (!environ[0]) return 103;
    if (!getenv("PATH") || strcmp(getenv("PATH"), "/usr/bin:/bin:/usr/sbin:/sbin")) return 104;
    if (!getenv("LANG") || strcmp(getenv("LANG"), "C") || getenv("HG_BATTERY_INHERIT_TEST")) return 105;
    if (!strcmp(name, "timeout")) for (;;) pause();
    if (!strcmp(name, "closed-stdout")) { close(STDOUT_FILENO); for (;;) pause(); }
    if (!strcmp(name, "signal")) { raise(SIGTERM); return 13; }
    if (!strcmp(name, "empty")) return 0;
    if (!strcmp(name, "nonzero")) { output("{}", 2); return 78; }
    if (!strcmp(name, "exact") || !strcmp(name, "overflow")) {
        size_t n = HG_BATTERY_OUTPUT_LIMIT + (!strcmp(name, "overflow") ? 1 : 0);
        char *buffer = malloc(n); assert(buffer);
        memset(buffer, ' ', n); buffer[0] = '{'; buffer[n-1] = '}';
        output(buffer, n); free(buffer); return 0;
    }
    if (!strcmp(name, "stderr")) assert(write(STDERR_FILENO, "not-json-secret", 15) == 15);
    output("{\"CurrentCapacity\":57}", 22);
    return 0;
}
static int fdCount(void) {
    int count = 0;
    for (int fd = 0; fd < 256; fd++) if (fcntl(fd, F_GETFD) >= 0) count++;
    return count;
}
static void copyFixture(const char *self, const char *path) {
    int in = open(self, O_RDONLY), out = open(path, O_CREAT | O_EXCL | O_WRONLY, 0700);
    assert(in >= 0 && out >= 0);
    char buffer[8192]; ssize_t n;
    while ((n = read(in, buffer, sizeof(buffer))) > 0) {
        ssize_t offset = 0;
        while (offset < n) { ssize_t w = write(out, buffer + offset, (size_t)(n-offset)); assert(w > 0); offset += w; }
    }
    assert(n == 0); close(in); close(out); assert(!chmod(path, 04755));
}
static void checkFrame(const char *s, int expected) {
    assert(HGBatterySingleDictionary((const unsigned char *)s, strlen(s)) == expected);
}
int main(int argc, char **argv) {
    if (argc == 2 && !strcmp(argv[1], "battery-info")) return childMain(argv[0]);
    assert(argc == 1 && getuid() == 0); /* root-owned fixture in private temp dir; no system installation */
    char directory[] = "/tmp/haoge-battery-transport.XXXXXX";
    assert(mkdtemp(directory));
    assert(!setenv("HG_BATTERY_INHERIT_TEST", "must-not-reach-child", 1));
    checkFrame("{}", 1); checkFrame(" \n {\"x\":[{},\"}\\\"{\"]}\r\n", 1);
    checkFrame("{}{}", 0); checkFrame("{} garbage", 0); checkFrame("[]", 0);
    checkFrame("{\"x\": [}", 0); checkFrame("{\"x\":\"unterminated}", 0); checkFrame("", 0);
    const char *cases[] = {"valid", "stderr", "exact", "overflow", "nonzero", "empty", "signal", "timeout", "closed-stdout"};
    for (size_t i = 0; i < sizeof(cases)/sizeof(cases[0]); i++) {
        char path[512]; assert(snprintf(path, sizeof(path), "%s/%s", directory, cases[i]) > 0);
        copyFixture(argv[0], path);
        fault = 0; spawnCalls = killCalls = 0; lastChild = -1;
        int before = fdCount(); size_t length = 99;
        long long start = HGBatteryMonotonicNS();
        unsigned char *bytes = HGBatteryReadChild(path, &length);
        double elapsed = (HGBatteryMonotonicNS() - start) / 1e9;
        int valid = i < 3;
        if ((bytes != NULL) != valid || spawnCalls != 1)
            fprintf(stderr, "FAIL case=%s length=%zu spawn=%d kill=%d elapsed=%.3f errno=%d child=%d\n", cases[i], length, spawnCalls, killCalls, elapsed, errno, (int)lastChild);
        assert((bytes != NULL) == valid && spawnCalls == 1);
        if (valid) {
            assert(length == (i == 2 ? HG_BATTERY_OUTPUT_LIMIT : 22));
            assert(HGBatterySingleDictionary(bytes, length));
        } else assert(length == 0);
        if (i >= 7) assert(killCalls == 1 && elapsed >= 1.7 && elapsed < 2.5);
        free(bytes); assert(fdCount() == before);
        int status; assert(waitpid(-1, &status, WNOHANG) == -1 && errno == ECHILD);
        printf("PASS transport %-13s bytes=%zu kill=%d elapsed=%.3fs no-fd-leak/no-zombie\n", cases[i], length, killCalls, elapsed);
        if (i == 0) {
            for (int f = 1; f <= 3; f++) {
                fault = f; before = fdCount(); length = 3;
                assert(!HGBatteryReadChild(path, &length) && length == 0 && fdCount() == before);
            }
            fault = 0;
            const mode_t invalid[] = {0755, 04777, 04775, 04644};
            for (size_t m = 0; m < sizeof(invalid)/sizeof(invalid[0]); m++) {
                assert(!chmod(path, invalid[m])); spawnCalls = 0;
                assert(!HGBatteryReadChild(path, &length) && !spawnCalls);
            }
            assert(!chown(path, 501, 501) && !chmod(path, 04755)); spawnCalls = 0;
            assert(!HGBatteryReadChild(path, &length) && !spawnCalls);
            char linkPath[512]; assert(snprintf(linkPath, sizeof(linkPath), "%s/link", directory) > 0);
            assert(!symlink(path, linkPath)); assert(!HGBatteryReadChild(linkPath, &length)); assert(!unlink(linkPath));
            puts("PASS security: reject unset-setuid/group/world-write/nonexec/non-root/symlink; pipe/attr/spawn faults cleaned");
        }
        assert(!unlink(path));
    }
    assert(!rmdir(directory));
    puts("PASS JSON single-dictionary framing; sanitized env; dedicated stdout; stdin/stderr devnull; pipe CLOEXEC/nonblocking; deadline and owned-child reap");
    return 0;
}
