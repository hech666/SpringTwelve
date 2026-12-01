#import "HaogeSpringTwelveBatterySnapshot.h"
#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <sys/stat.h>
#include <unistd.h>

/* Every registry read uses a fixed property name. Never dump a registry entry,
 * identify the device, decode opaque CFData, or infer a manufacturer. */
static NSArray<NSString *> *HGBatteryNumbers(void) {
    return @[@"AppleRawDesignCapacity", @"DesignCapacity", @"AppleRawMaxCapacity",
             @"MaxCapacity", @"NominalChargeCapacity", @"AppleRawCurrentCapacity",
             @"CurrentCapacity", @"InstantAmperage", @"Amperage", @"Voltage",
             @"Temperature", @"CycleCount", @"batteryDataCycleCount",
             @"maximumCapacityPercent", @"MaxCapacityPercent"];
}
static NSArray<NSString *> *HGBatteryFlags(void) {
    return @[@"IsCharging", @"ExternalConnected", @"FullyCharged", @"BatteryInstalled", @"full"];
}
static NSArray<NSString *> *HGBatteryStrings(void) {
    return @[@"Manufacturer", @"batteryBrand", @"adapterType"];
}
static BOOL HGNumber(id value) {
    return [value isKindOfClass:NSNumber.class] &&
        CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID() &&
        isfinite([value doubleValue]);
}
static BOOL HGText(id value) {
    if (![value isKindOfClass:NSString.class] || ![value length] || [value length] > 256) return NO;
    return [value rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location == NSNotFound;
}
static NSDictionary *HGFilter(NSDictionary *source, NSArray *numbers, NSArray *strings, NSArray *flags) {
    if (![source isKindOfClass:NSDictionary.class]) return @{};
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    for (NSString *key in numbers) if (HGNumber(source[key])) result[key] = source[key];
    for (NSString *key in strings) if (HGText(source[key])) result[key] = source[key];
    for (NSString *key in flags) {
        id value = source[key];
        if ([value isKindOfClass:NSNumber.class] &&
            (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID() ||
             (HGNumber(value) && ([value doubleValue] == 0 || [value doubleValue] == 1))))
            result[key] = value;
    }
    return result;
}
static NSDictionary *HGBatteryData(id source) {
    return HGFilter(source, @[@"amperage", @"voltage", @"temperature", @"CycleCount", @"cyclecount",
        @"maximumCapacityPercent", @"MaxCapacityPercent", @"DesignCapacity", @"NominalChargeCapacity"],
        @[@"manufacturer"], @[]);
}
static NSDictionary *HGAdapter(id source) {
    return HGFilter(source, @[@"Watts", @"watts", @"Voltage", @"Current", @"Amperage",
        @"AdapterVoltage", @"AdapterCurrent"],
        @[@"Description", @"Name", @"Manufacturer", @"Model", @"Type"], @[]);
}
static NSDictionary *HGHealth(id source) {
    NSDictionary *filtered = HGFilter(source,
        @[@"maximumCapacityPercent", @"cycleCount", @"MaximumCapacityPercent", @"CycleCount"], @[], @[]);
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    id percent = filtered[@"maximumCapacityPercent"] ?: filtered[@"MaximumCapacityPercent"];
    id cycles = filtered[@"cycleCount"] ?: filtered[@"CycleCount"];
    if (percent) result[@"maximumCapacityPercent"] = percent;
    if (cycles) result[@"cycleCount"] = cycles;
    return result;
}
static id HGProperty(io_service_t service, NSString *key) {
    CFTypeRef value = IORegistryEntryCreateCFProperty(service, (__bridge CFStringRef)key, kCFAllocatorDefault, 0);
    return value ? CFBridgingRelease(value) : nil;
}
static void HGCollectService(NSMutableDictionary *output, const char *name) {
    io_service_t service = IOServiceGetMatchingService(MACH_PORT_NULL, IOServiceMatching(name));
    if (!service) return;
    @try {
        NSMutableDictionary *properties = [NSMutableDictionary dictionary];
        for (NSArray *keys in @[HGBatteryNumbers(), HGBatteryStrings(), HGBatteryFlags()]) {
            for (NSString *key in keys) {
                id value = HGProperty(service, key);
                if (value) properties[key] = value;
            }
        }
        [output addEntriesFromDictionary:HGFilter(properties, HGBatteryNumbers(), HGBatteryStrings(), HGBatteryFlags())];
        NSDictionary *battery = HGBatteryData(HGProperty(service, @"BatteryData"));
        if (battery.count) {
            NSMutableDictionary *merged = [output[@"BatteryData"] mutableCopy] ?: [NSMutableDictionary dictionary];
            [merged addEntriesFromDictionary:battery]; output[@"BatteryData"] = merged;
        }
        NSDictionary *adapter = HGAdapter(HGProperty(service, @"AdapterDetails"));
        if (adapter.count) {
            NSMutableDictionary *merged = [output[@"adapterDetails"] mutableCopy] ?: [NSMutableDictionary dictionary];
            [merged addEntriesFromDictionary:adapter]; output[@"adapterDetails"] = merged;
        }
    } @finally { IOObjectRelease(service); }
}
static NSDictionary *HGReadHealth(void) {
    /* Fixed system source, not a caller-supplied path or preference domain.
     * O_NOFOLLOW/nonblocking + regular-file/size check avoid symlinks and FIFOs. */
    const char *path = "/var/MobileSoftwareUpdate/Hardware/Battery/Library/Preferences/com.apple.batteryhealthdata.plist";
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) return nil;
    @try {
        struct stat info;
        if (fstat(fd, &info) || !S_ISREG(info.st_mode) || info.st_size <= 0 || info.st_size > 131072) return nil;
        NSMutableData *data = [NSMutableData data];
        unsigned char buffer[4096];
        for (;;) {
            ssize_t count = read(fd, buffer, sizeof(buffer));
            if (count < 0 && errno == EINTR) continue;
            if (count < 0 || data.length + (NSUInteger)MAX(count, 0) > 131072) return nil;
            if (!count) break;
            [data appendBytes:buffer length:(NSUInteger)count];
        }
        id plist = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:NULL];
        NSDictionary *health = HGHealth(plist);
        return health.count ? health : nil;
    } @finally { close(fd); }
}
int haoge_springtwelve_battery_writeSnapshot(void) {
    @autoreleasepool {
        @try {
            NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
            HGCollectService(snapshot, "IOPMPowerSource");
            HGCollectService(snapshot, "AppleSmartBattery");
            NSDictionary *health = HGReadHealth();
            if (health.count) snapshot[@"settingsHealth"] = health;
            if (!snapshot.count || ![NSJSONSerialization isValidJSONObject:snapshot]) return HaogeSpringTwelvePowerHelperBatteryError;
            NSData *json = [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:NULL];
            if (!json.length || json.length > 131072) return HaogeSpringTwelvePowerHelperBatteryError;
            const unsigned char *bytes = json.bytes;
            size_t remaining = json.length;
            while (remaining) {
                ssize_t written = write(STDOUT_FILENO, bytes, remaining);
                if (written < 0 && errno == EINTR) continue;
                if (written <= 0) return HaogeSpringTwelvePowerHelperBatteryError;
                bytes += written; remaining -= (size_t)written;
            }
            return 0;
        } @catch (__unused NSException *exception) {
            return HaogeSpringTwelvePowerHelperBatteryError;
        }
    }
}
