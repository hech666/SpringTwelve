#import "HaogeSpringTwelveBatterySystemInfo.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#include <mach/mach.h>
#include <mach/host_info.h>
#include <mach/mach_host.h>
#include <mach/vm_statistics.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#include <sys/socket.h>
#include <net/if.h>
#include <ifaddrs.h>
#include <arpa/inet.h>
#include <stdint.h>
#include <string.h>
#include <time.h>

static NSString * const HaogeSpringTwelveBatterySystemInfoUnavailable = @"—";
static const double HaogeSpringTwelveBatterySystemInfoGiB = 1073741824.0;
/* Original __objc constant dictionaries: model 0x7a5e0 (38), chip
 * 0x7a608 (42), nominal GHz 0x7a630 (11), RAM 0x7a658 (38).
 * The 4 iPhone17,* entries deliberately have NO model/RAM overrides. */
typedef struct {
    const char *machine;
    const char *model;
    const char *chip;
    unsigned ramGB;
} HaogeSpringTwelveBatterySystemInfoDevice;
static const HaogeSpringTwelveBatterySystemInfoDevice HaogeSpringTwelveBatterySystemInfoDevices[] = {
    {"iPhone8,1", "iPhone 6s", "A9", 2},
    {"iPhone8,2", "iPhone 6s Plus", "A9", 2},
    {"iPhone8,4", "iPhone SE", "A9", 2},
    {"iPhone9,1", "iPhone 7", "A10 Fusion", 2},
    {"iPhone9,2", "iPhone 7 Plus", "A10 Fusion", 3},
    {"iPhone9,3", "iPhone 7", "A10 Fusion", 2},
    {"iPhone9,4", "iPhone 7 Plus", "A10 Fusion", 3},
    {"iPhone10,1", "iPhone 8", "A11 Bionic", 2},
    {"iPhone10,2", "iPhone 8 Plus", "A11 Bionic", 3},
    {"iPhone10,3", "iPhone X", "A11 Bionic", 3},
    {"iPhone10,4", "iPhone 8", "A11 Bionic", 2},
    {"iPhone10,5", "iPhone 8 Plus", "A11 Bionic", 3},
    {"iPhone10,6", "iPhone X", "A11 Bionic", 3},
    {"iPhone11,2", "iPhone XS", "A12 Bionic", 4},
    {"iPhone11,4", "iPhone XS Max", "A12 Bionic", 4},
    {"iPhone11,6", "iPhone XS Max", "A12 Bionic", 4},
    {"iPhone11,8", "iPhone XR", "A12 Bionic", 3},
    {"iPhone12,1", "iPhone 11", "A13 Bionic", 4},
    {"iPhone12,3", "iPhone 11 Pro", "A13 Bionic", 4},
    {"iPhone12,5", "iPhone 11 Pro Max", "A13 Bionic", 4},
    {"iPhone12,8", "iPhone SE (2nd)", "A13 Bionic", 3},
    {"iPhone13,1", "iPhone 12 mini", "A14 Bionic", 4},
    {"iPhone13,2", "iPhone 12", "A14 Bionic", 4},
    {"iPhone13,3", "iPhone 12 Pro", "A14 Bionic", 6},
    {"iPhone13,4", "iPhone 12 Pro Max", "A14 Bionic", 6},
    {"iPhone14,2", "iPhone 13 Pro", "A15 Bionic", 6},
    {"iPhone14,3", "iPhone 13 Pro Max", "A15 Bionic", 6},
    {"iPhone14,4", "iPhone 13 mini", "A15 Bionic", 4},
    {"iPhone14,5", "iPhone 13", "A15 Bionic", 4},
    {"iPhone14,6", "iPhone SE (3rd)", "A15 Bionic", 4},
    {"iPhone14,7", "iPhone 14", "A15 Bionic", 6},
    {"iPhone14,8", "iPhone 14 Plus", "A15 Bionic", 6},
    {"iPhone15,2", "iPhone 14 Pro", "A16 Bionic", 6},
    {"iPhone15,3", "iPhone 14 Pro Max", "A16 Bionic", 6},
    {"iPhone15,4", "iPhone 15", "A16 Bionic", 6},
    {"iPhone15,5", "iPhone 15 Plus", "A16 Bionic", 6},
    {"iPhone16,1", "iPhone 15 Pro", "A17 Pro", 8},
    {"iPhone16,2", "iPhone 15 Pro Max", "A17 Pro", 8},
    {"iPhone17,1", NULL, "A18 Pro", 0},
    {"iPhone17,2", NULL, "A18 Pro", 0},
    {"iPhone17,3", NULL, "A18", 0},
    {"iPhone17,4", NULL, "A18", 0}
};

/* 0x13fb0: sysctlbyname("hw.machine"), original 128-byte buffer. */
static NSString *HaogeSpringTwelveBatterySystemInfoMachine(void) {
    char name[128] = {0};
    size_t size = sizeof(name);
    if (sysctlbyname("hw.machine", name, &size, NULL, 0) != 0 || !name[0]) return nil;
    name[sizeof(name)-1] = '\0';
    return [NSString stringWithUTF8String:name];
}
static const HaogeSpringTwelveBatterySystemInfoDevice *HaogeSpringTwelveBatterySystemInfoLookup(NSString *machine) {
    const char *s = machine.UTF8String;
    if (!s) return NULL;
    for (size_t i = 0; i < sizeof(HaogeSpringTwelveBatterySystemInfoDevices)/sizeof(HaogeSpringTwelveBatterySystemInfoDevices[0]); ++i)
        if (strcmp(s, HaogeSpringTwelveBatterySystemInfoDevices[i].machine) == 0) return &HaogeSpringTwelveBatterySystemInfoDevices[i];
    return NULL;
}
static NSString *HaogeSpringTwelveBatterySystemInfoFrequency(NSString *chip) {
    /* Pure static display strings, NOT sysctl hw.cpufrequency / DVFS samples. */
    static NSDictionary<NSString *, NSString *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ table = @{
        @"A9": @"1.85GHz", @"A10 Fusion": @"2.34GHz", @"A11 Bionic": @"2.39GHz",
        @"A12 Bionic": @"2.49GHz", @"A13 Bionic": @"2.66GHz", @"A14 Bionic": @"3.0GHz",
        @"A15 Bionic": @"3.23GHz", @"A16 Bionic": @"3.46GHz", @"A17 Pro": @"3.78GHz",
        @"A18": @"4.04GHz", @"A18 Pro": @"4.05GHz"
    }; });
    return table[chip] ?: HaogeSpringTwelveBatterySystemInfoUnavailable;
}

/* 0x16b94..0x16c60: whole-host delta ticks, NOT process/thread CPU. */
static NSString *HaogeSpringTwelveBatterySystemInfoCPULoad(void) {
    static host_cpu_load_info_data_t previous;
    static BOOL sampled;
    host_cpu_load_info_data_t now = {0};
    mach_msg_type_number_t count = HOST_CPU_LOAD_INFO_COUNT;
    mach_port_t host = mach_host_self();
    kern_return_t status = host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&now, &count);
    mach_port_deallocate(mach_task_self(), host);
    if (status != KERN_SUCCESS) return HaogeSpringTwelveBatterySystemInfoUnavailable;
    uint64_t busy = 0, total = 0;
    if (sampled) {
        for (unsigned i = 0; i < CPU_STATE_MAX; ++i) {
            uint32_t delta = (uint32_t)(now.cpu_ticks[i] - previous.cpu_ticks[i]);
            total += delta;
            if (i != CPU_STATE_IDLE) busy += delta;
        }
    }
    previous = now;
    sampled = YES;
    return total ? [NSString stringWithFormat:@"%.0f%%", 100.0 * (double)busy / (double)total]
                 : HaogeSpringTwelveBatterySystemInfoUnavailable;
}

static NSString *HaogeSpringTwelveBatterySystemInfoFreeMemory(void) {
    /* 0x1707c..0x17104: (free_count + inactive_count) * page_size / 2^30.
     * Deliberately NOT availableMemory / purgeable / compressed / app footprint. */
    mach_port_t host = mach_host_self();
    vm_size_t page = 0;
    (void)host_page_size(host, &page);
    if (!page) page = 16384;
    vm_statistics64_data_t vm = {0};
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    kern_return_t status = host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&vm, &count);
    mach_port_deallocate(mach_task_self(), host);
    if (status != KERN_SUCCESS) return HaogeSpringTwelveBatterySystemInfoUnavailable;
    uint64_t bytes = ((uint64_t)vm.free_count + vm.inactive_count) * page;
    return [NSString stringWithFormat:@"%.1f GB", (double)bytes / HaogeSpringTwelveBatterySystemInfoGiB];
}
static NSString *HaogeSpringTwelveBatterySystemInfoStorage(BOOL freeSpace) {
    /* Original calls attributesOfFileSystemForPath:NSHomeDirectory() twice. */
    NSDictionary *attributes = [[NSFileManager defaultManager]
        attributesOfFileSystemForPath:NSHomeDirectory() error:NULL];
    uint64_t bytes = [attributes[freeSpace ? NSFileSystemFreeSize : NSFileSystemSize] unsignedLongLongValue];
    double gb = (double)bytes / HaogeSpringTwelveBatterySystemInfoGiB;
    if (!(gb > 0)) return HaogeSpringTwelveBatterySystemInfoUnavailable;
    if (freeSpace) return [NSString stringWithFormat:@"%.1f GB", gb];
    /* Original 0x61850: ceil to next stock capacity, NOT decimal bytes/1e9. */
    static const double capacities[] = {16, 32, 64, 128, 256, 512, 1024};
    for (size_t i = 0; i < sizeof(capacities)/sizeof(capacities[0]); ++i) {
        if (gb <= capacities[i]) { gb = capacities[i]; break; }
    }
    return [NSString stringWithFormat:@"%.0f GB", gb];
}
static NSString *HaogeSpringTwelveBatterySystemInfoNetwork(void) {
    /* Original 0x1a4b0: an en0 IPv4 address != 0.0.0.0 only proves that
     * Wi-Fi has an address. No public test here establishes cellular service
     * or Internet reachability, so absence/failure is reported as unknown. */
    struct ifaddrs *head = NULL;
    if (getifaddrs(&head) != 0) return HaogeSpringTwelveBatterySystemInfoUnavailable;
    BOOL found = NO;
    for (struct ifaddrs *p = head; p; p = p->ifa_next) {
        if (!p->ifa_addr || !p->ifa_name || strcmp(p->ifa_name, "en0") != 0 || p->ifa_addr->sa_family != AF_INET) continue;
        char address[INET_ADDRSTRLEN] = {0};
        const struct sockaddr_in *sin = (const struct sockaddr_in *)p->ifa_addr;
        if (inet_ntop(AF_INET, &sin->sin_addr, address, sizeof(address)) && strcmp(address, "0.0.0.0") != 0) {
            found = YES; break;
        }
    }
    if (head) freeifaddrs(head);
    return found ? @"WiFi 在线" : HaogeSpringTwelveBatterySystemInfoUnavailable;
}
static NSString *HaogeSpringTwelveBatterySystemInfoRate(double value) {
    /* 0x1a6b0; binary thresholds, original text has no space or "MB". */
    if (value < 0) value = 0;
    if (value >= 1048576) return [NSString stringWithFormat:@"%.1fM/s", value / 1048576.0];
    if (value >= 1024) return [NSString stringWithFormat:@"%.0fK/s", value / 1024.0];
    return [NSString stringWithFormat:@"%.0fB/s", value];
}
static NSString *HaogeSpringTwelveBatterySystemInfoNetworkSpeed(void) {
    static uint64_t previousIn, previousOut;
    static NSTimeInterval previousTime;
    static BOOL hasPreviousSample;
    uint64_t bytesIn = 0, bytesOut = 0;
    struct ifaddrs *head = NULL;
    if (getifaddrs(&head) != 0) return HaogeSpringTwelveBatterySystemInfoUnavailable;
    for (struct ifaddrs *p = head; p; p = p->ifa_next) {
        if (!p->ifa_addr || p->ifa_addr->sa_family != AF_LINK || !p->ifa_name || !p->ifa_data) continue;
        if (strncmp(p->ifa_name, "en", 2) != 0 && strncmp(p->ifa_name, "pdp_ip", 6) != 0) continue;
        const struct if_data *data = (const struct if_data *)p->ifa_data;
        /* 0x17360 reads 32-bit ifi_ibytes/ifi_obytes at offsets 0x28/0x2c. */
        bytesIn += data->ifi_ibytes;
        bytesOut += data->ifi_obytes;
    }
    if (head) freeifaddrs(head);
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (!hasPreviousSample) {
        previousIn = bytesIn; previousOut = bytesOut; previousTime = now; hasPreviousSample = YES;
        return HaogeSpringTwelveBatterySystemInfoUnavailable;
    }
    NSTimeInterval delta = now - previousTime;
    if (!(delta > 0.1)) return HaogeSpringTwelveBatterySystemInfoUnavailable; /* original 0x61718 */
    /* Interface reset/removal can lower the aggregate; establish a new baseline
     * rather than unsigned-underflowing into a fictitious enormous rate. */
    if (bytesIn < previousIn || bytesOut < previousOut) {
        previousIn = bytesIn; previousOut = bytesOut; previousTime = now;
        return HaogeSpringTwelveBatterySystemInfoUnavailable;
    }
    double up = (double)(bytesOut - previousOut) / delta;
    double down = (double)(bytesIn - previousIn) / delta;
    previousIn = bytesIn; previousOut = bytesOut; previousTime = now;
    return [NSString stringWithFormat:@"↑%@ ↓%@", HaogeSpringTwelveBatterySystemInfoRate(up), HaogeSpringTwelveBatterySystemInfoRate(down)];
}
static NSString *HaogeSpringTwelveBatterySystemInfoUptime(void) {
    /* 0x174d0..0x175f4: CTL_KERN=1, KERN_BOOTTIME=21; wall clock delta. */
    int mib[] = {CTL_KERN, KERN_BOOTTIME};
    struct timeval boot = {0};
    size_t size = sizeof(boot);
    if (sysctl(mib, 2, &boot, &size, NULL, 0) != 0) return HaogeSpringTwelveBatterySystemInfoUnavailable;
    time_t seconds = time(NULL) - boot.tv_sec;
    if (seconds < 0) seconds = 0;
    long days = (long)(seconds / 86400);
    long hours = (long)((seconds % 86400) / 3600);
    long minutes = (long)((seconds % 3600) / 60);
    NSMutableString *text = [NSMutableString string];
    if (days) [text appendFormat:@"%ld 天 ", days];
    /* Original emits 0 hours after any nonzero days. */
    if (days || hours) [text appendFormat:@"%ld 小时 ", hours];
    [text appendFormat:@"%ld 分", minutes];
    return text;
}

/* Original -[MUToolFPSAccum haoge_springtwelve_battery_onTick:] 0x4024. Main-run-loop callback count
 * per >=1 second, not hardware refresh capability or compositor/device FPS. */
@interface HaogeSpringTwelveBatterySystemInfoFPSAccumulator : NSObject
@property(nonatomic) uint32_t ticks;
@property(nonatomic) CFTimeInterval previous;
@property(nonatomic) double fps;
- (void)haoge_springtwelve_battery_onTick:(CADisplayLink *)link;
@end
@implementation HaogeSpringTwelveBatterySystemInfoFPSAccumulator
- (void)haoge_springtwelve_battery_onTick:(CADisplayLink *)link {
    ++_ticks;
    CFTimeInterval now = link.timestamp;
    if (_previous == 0) { _previous = now; return; }
    CFTimeInterval elapsed = now - _previous;
    if (elapsed < 1.0) return;
    _fps = _ticks / elapsed;
    _ticks = 0;
    _previous = now;
}
@end
static CADisplayLink *HaogeSpringTwelveBatterySystemInfoDisplayLink;
static HaogeSpringTwelveBatterySystemInfoFPSAccumulator *HaogeSpringTwelveBatterySystemInfoFPSCounter;

static void HaogeSpringTwelveBatterySystemInfoOnMain(dispatch_block_t work) {
    if ([NSThread isMainThread]) work();
    else dispatch_sync(dispatch_get_main_queue(), work);
}
void HaogeSpringTwelveBatterySystemInfoStartFPS(void) {
    HaogeSpringTwelveBatterySystemInfoOnMain(^{
        if (HaogeSpringTwelveBatterySystemInfoDisplayLink) return;
        HaogeSpringTwelveBatterySystemInfoFPSCounter = [HaogeSpringTwelveBatterySystemInfoFPSAccumulator new];
        HaogeSpringTwelveBatterySystemInfoDisplayLink = [CADisplayLink displayLinkWithTarget:HaogeSpringTwelveBatterySystemInfoFPSCounter selector:@selector(haoge_springtwelve_battery_onTick:)];
        /* 0x1405c: original has no preferredFPS/frameRateRange override. */
        [HaogeSpringTwelveBatterySystemInfoDisplayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    });
}
void HaogeSpringTwelveBatterySystemInfoStopFPS(void) {
    /* New lifecycle cleanup API; original stop/reset policy not established. */
    HaogeSpringTwelveBatterySystemInfoOnMain(^{
        [HaogeSpringTwelveBatterySystemInfoDisplayLink invalidate];
        HaogeSpringTwelveBatterySystemInfoDisplayLink = nil;
        HaogeSpringTwelveBatterySystemInfoFPSCounter = nil;
    });
}
NSArray<NSArray<NSString *> *> *HaogeSpringTwelveBatterySystemInfoRows(void) {
    __block NSArray<NSArray<NSString *> *> *rows;
    HaogeSpringTwelveBatterySystemInfoOnMain(^{
        NSString *machine = HaogeSpringTwelveBatterySystemInfoMachine();
        const HaogeSpringTwelveBatterySystemInfoDevice *device = HaogeSpringTwelveBatterySystemInfoLookup(machine);
        NSString *model = device && device->model ? [NSString stringWithUTF8String:device->model] : (machine ?: @"iPhone");
        NSString *chip = device ? [NSString stringWithUTF8String:device->chip] : @"Apple 芯片";
        NSString *version = UIDevice.currentDevice.systemVersion;
        NSString *ram = device && device->ramGB ? [NSString stringWithFormat:@"%ld GB", (long)device->ramGB]
            : [NSString stringWithFormat:@"%.1f GB", (double)NSProcessInfo.processInfo.physicalMemory / HaogeSpringTwelveBatterySystemInfoGiB];
        double fps = HaogeSpringTwelveBatterySystemInfoFPSCounter.fps;
        rows = @[
            @[@"手机型号", model],
            @[@"系统版本", version.length ? version : HaogeSpringTwelveBatterySystemInfoUnavailable],
            @[@"CPU型号", chip],
            @[@"CPU负载", HaogeSpringTwelveBatterySystemInfoCPULoad()],
            @[@"CPU频率", HaogeSpringTwelveBatterySystemInfoFrequency(chip)],
            @[@"设备FPS", fps > 0 ? [NSString stringWithFormat:@"%.0f", fps] : HaogeSpringTwelveBatterySystemInfoUnavailable],
            @[@"运行内存", ram],
            @[@"存储空间", HaogeSpringTwelveBatterySystemInfoStorage(NO)],
            @[@"剩余内存", HaogeSpringTwelveBatterySystemInfoFreeMemory()],
            @[@"剩余存储", HaogeSpringTwelveBatterySystemInfoStorage(YES)],
            @[@"网络信息", HaogeSpringTwelveBatterySystemInfoNetwork()],
            @[@"实时网速", HaogeSpringTwelveBatterySystemInfoNetworkSpeed()],
            @[@"开机时间", HaogeSpringTwelveBatterySystemInfoUptime()]
        ];
    });
    return rows;
}
