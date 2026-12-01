#import "HaogeSpringTwelveBatteryInfo.h"
#import <IOKit/IOKitLib.h>
#import "HaogeSpringTwelveBatteryPolicy.h"

static NSNumber *HaogeSpringTwelveBatteryNumber(id value) {
    if ([value isKindOfClass:NSNumber.class]) {
        if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return nil;
        return isfinite([value doubleValue]) ? value : nil;
    }
    if ([value isKindOfClass:NSString.class]) {
        NSString *text=[value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSScanner *scanner=[NSScanner scannerWithString:text];
        scanner.locale=[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        double number=NAN;
        if ([scanner scanDouble:&number] && scanner.isAtEnd && isfinite(number)) return @(number);
    }
    return nil;
}
static NSNumber *HaogeSpringTwelveBatteryNormalizedNumber(NSDictionary *dictionary, NSArray<NSString *> *keys, double (*normalize)(double)) {
    for (NSString *key in keys) {
        NSNumber *number=HaogeSpringTwelveBatteryNumber(dictionary[key]);
        if (!number) continue;
        double value=normalize(number.doubleValue);
        if (isfinite(value)) return @(value);
    }
    return nil;
}
static NSString *HaogeSpringTwelveBatteryText(NSDictionary *dictionary, NSArray<NSString *> *keys) {
    for (NSString *key in keys) {
        id value=dictionary[key];
        if ([value isKindOfClass:NSString.class] && [value length]) return value;
    }
    return nil;
}
static NSString *HaogeSpringTwelveBatteryFormat(NSNumber *number, NSString *format) {
    return number ? [NSString stringWithFormat:format,number.doubleValue] : @"—";
}
static id HaogeSpringTwelveBatteryOrNull(id value) { return value ?: NSNull.null; }

@implementation HaogeSpringTwelveBatteryInfoSnapshot
@end

HaogeSpringTwelveBatteryInfoSnapshot *HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(NSDictionary *raw) {
    HaogeSpringTwelveBatteryInfoSnapshot *s=[HaogeSpringTwelveBatteryInfoSnapshot new];
    s.raw=[raw isKindOfClass:NSDictionary.class] ? [raw copy] : @{};
    NSDictionary *battery=s.raw; // Original helper emits the dictionary directly.
    NSDictionary *bd=[battery[@"BatteryData"] isKindOfClass:NSDictionary.class] ? battery[@"BatteryData"] : @{};
    NSDictionary *health=[battery[@"settingsHealth"] isKindOfClass:NSDictionary.class] ? battery[@"settingsHealth"] : @{};
    NSDictionary *adapter=[battery[@"adapterDetails"] isKindOfClass:NSDictionary.class] ? battery[@"adapterDetails"] : @{};

    NSNumber *design=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"AppleRawDesignCapacity",@"DesignCapacity"],HaogeSpringTwelveBatteryPositiveCapacityMAh);
    NSNumber *full=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"AppleRawMaxCapacity",@"MaxCapacity",@"NominalChargeCapacity"],HaogeSpringTwelveBatteryPositiveCapacityMAh);
    NSNumber *nominal=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"NominalChargeCapacity"],HaogeSpringTwelveBatteryPositiveCapacityMAh);
    NSNumber *current=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"AppleRawCurrentCapacity"],HaogeSpringTwelveBatteryCapacityMAh);
    NSNumber *amperage=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"InstantAmperage",@"Amperage"],HaogeSpringTwelveBatteryFiniteValue);
    if (!amperage) amperage=HaogeSpringTwelveBatteryNormalizedNumber(bd,@[@"amperage"],HaogeSpringTwelveBatteryFiniteValue);
    NSNumber *voltage=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"Voltage"],HaogeSpringTwelveBatteryVoltageV);
    if (!voltage) voltage=HaogeSpringTwelveBatteryNormalizedNumber(bd,@[@"voltage"],HaogeSpringTwelveBatteryVoltageV);
    NSNumber *temperature=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"Temperature"],HaogeSpringTwelveBatteryTemperatureC);
    if (!temperature) temperature=HaogeSpringTwelveBatteryNormalizedNumber(bd,@[@"temperature"],HaogeSpringTwelveBatteryTemperatureC);
    NSNumber *cycles=HaogeSpringTwelveBatteryNormalizedNumber(bd,@[@"CycleCount",@"cyclecount"],HaogeSpringTwelveBatteryCycleCount);
    if (!cycles) cycles=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"batteryDataCycleCount",@"CycleCount"],HaogeSpringTwelveBatteryCycleCount);
    if (!cycles) cycles=HaogeSpringTwelveBatteryNormalizedNumber(health,@[@"cycleCount"],HaogeSpringTwelveBatteryCycleCount);
    NSNumber *healthPct=HaogeSpringTwelveBatteryNormalizedNumber(health,@[@"maximumCapacityPercent"],HaogeSpringTwelveBatteryPositiveValue);
    if (!healthPct) healthPct=HaogeSpringTwelveBatteryNormalizedNumber(bd,@[@"maximumCapacityPercent",@"MaxCapacityPercent"],HaogeSpringTwelveBatteryPositiveValue);
    /* Normalize each capacity before the ratio: mixed raw scales must not leak. */
    if (!healthPct && full && design) {
        double percent=HaogeSpringTwelveBatteryPositiveValue(full.doubleValue/design.doubleValue*100.0);
        if (isfinite(percent)) healthPct=@(percent);
    }
    NSString *brand=HaogeSpringTwelveBatteryText(battery,@[@"batteryBrand",@"Manufacturer"]);
    if (!brand) brand=HaogeSpringTwelveBatteryText(bd,@[@"manufacturer"]);
    if (!brand) brand=HaogeSpringTwelveBatteryText(battery,@[@"DeviceName"]);
    NSString *adapterType=HaogeSpringTwelveBatteryText(battery,@[@"adapterType"]);
    NSNumber *watts=HaogeSpringTwelveBatteryNormalizedNumber(adapter,@[@"Watts",@"watts"],HaogeSpringTwelveBatteryPositiveValue);
    NSNumber *percent=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"CurrentCapacity"],HaogeSpringTwelveBatteryPercent);
    id state=battery[@"full"];
    if (![state isKindOfClass:NSNumber.class] || !isfinite([state doubleValue]) ||
        ([state doubleValue] != 0.0 && [state doubleValue] != 1.0)) state=nil;

    NSMutableDictionary *v=[NSMutableDictionary dictionary];
    v[@"designCapacityMAh"]=HaogeSpringTwelveBatteryOrNull(design);
    v[@"fullChargeCapacityMAh"]=HaogeSpringTwelveBatteryOrNull(full);
    v[@"nominalChargeCapacityMAh"]=HaogeSpringTwelveBatteryOrNull(nominal);
    v[@"currentCapacityMAh"]=HaogeSpringTwelveBatteryOrNull(current);
    v[@"currentMA"]=HaogeSpringTwelveBatteryOrNull(amperage);
    /* Compatibility alias of the selected signed mA sample, including fallback. */
    v[@"instantAmperage"]=HaogeSpringTwelveBatteryOrNull(amperage);
    v[@"voltageV"]=HaogeSpringTwelveBatteryOrNull(voltage);
    v[@"temperatureC"]=HaogeSpringTwelveBatteryOrNull(temperature);
    v[@"cycleCount"]=HaogeSpringTwelveBatteryOrNull(cycles);
    v[@"healthPercent"]=HaogeSpringTwelveBatteryOrNull(healthPct);
    v[@"batteryBrand"]=HaogeSpringTwelveBatteryOrNull(brand);
    v[@"adapterWatts"]=HaogeSpringTwelveBatteryOrNull(watts);
    v[@"chargingType"]=HaogeSpringTwelveBatteryOrNull(adapterType);
    v[@"batteryStateFull"]=HaogeSpringTwelveBatteryOrNull(state);
    double power=HaogeSpringTwelveBatteryPowerW(voltage ? voltage.doubleValue : NAN,amperage ? amperage.doubleValue : NAN);
    /* Battery-side signed estimate only: never USB input or adapter output. */
    v[@"batteryPowerW"]=isfinite(power) ? @(power) : NSNull.null;
    v[@"batteryPercent"]=HaogeSpringTwelveBatteryOrNull(percent);
    s.values=[v copy];
    /* 0x167a8 builds battery (left) and system (right) row arrays.
     * This pure parser supplies the left array only. Missing conditional rows are
     * rendered as an explicit dash instead of silently inventing measurements.
     */
    NSMutableArray<NSArray<NSString *> *> *rows=[NSMutableArray array];
    void (^row)(NSString *,NSString *)=^(NSString *haoge_springtwelve_battery_label,NSString *value){
        [rows addObject:@[haoge_springtwelve_battery_label,value ?: @"—"]];
    };
    row(@"电池设计容量",HaogeSpringTwelveBatteryFormat(design,@"%.0f mAh"));
    row(@"电池剩余容量",HaogeSpringTwelveBatteryFormat(nominal,@"%.0f mAh"));
    row(@"电池实时容量",HaogeSpringTwelveBatteryFormat(current,@"%.0f mAh"));
    row(@"电池当前电流",HaogeSpringTwelveBatteryFormat(amperage,@"%.0f mA"));
    row(@"当前实时电量",HaogeSpringTwelveBatteryFormat(percent,@"%.0f%%"));
    // UIDevice batteryState is an independent main-thread sample, not inferred.
    row(@"当前充电状态",@"—");
    row(@"电池循环次数",HaogeSpringTwelveBatteryFormat(cycles,@"%.0f 次"));
    row(@"电池健康程度",HaogeSpringTwelveBatteryFormat(healthPct,@"%.1f%%"));
    row(@"适配器额定功率",HaogeSpringTwelveBatteryFormat(watts,@"%.0f W"));
    NSString *type=adapterType;
    NSString *detail=HaogeSpringTwelveBatteryText(adapter,@[@"Description",@"AdapterID",@"Name"]);
    if (detail) type=type ? [type stringByAppendingFormat:@" %@",detail] : detail;
    row(@"电池充电类型",type ?: @"—");
    row(@"电池当前电压",HaogeSpringTwelveBatteryFormat(voltage,@"%.3f V"));
    row(@"电池当前温度",HaogeSpringTwelveBatteryFormat(temperature,@"%.1f ℃"));
    row(@"电池品牌型号",brand ?: @"—");
    s.batteryRows=[rows copy];
    s.limitations=@[@"Pure dictionary parser: UIDevice charging state and percentage fallback are not sampled here.",@"Returns 13 fixed rows; missing/invalid values are NSNull and dashes, not zero defaults.",@"batteryPowerW is signed battery-side voltageV * currentMA / 1000, not measured USB input; charging state must be independently confirmed before a positive estimate can indicate fast charge.",@"instantAmperage aliases the selected signed mA source (InstantAmperage, Amperage, BatteryData.amperage); fallback need not be instantaneous.",@"adapterWatts is an adapter nameplate rating, not live delivered power.",@"Temperature sources use the evidenced hundredths-Celsius scale only; no undocumented unit or sentinel inference.",@"Adapter-description styling/separator is not claimed byte-for-byte identical.",@"Right-column metrics belong to the separate system-agent implementation."];
    return s;
}

HaogeSpringTwelveBatteryInfoSnapshot * _Nullable HaogeSpringTwelveBatteryInfoSnapshotFromJSON(NSData *data, NSError **error) {
    NSError *parseError=nil;
    id obj=[data isKindOfClass:NSData.class] ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&parseError] : nil;
    if (![obj isKindOfClass:NSDictionary.class] || obj[@"error"]) {
        if (error) *error=parseError ?: [NSError errorWithDomain:@"HaogeSpringTwelveBatteryInfo" code:1 userInfo:@{NSLocalizedDescriptionKey:@"Expected a successful battery JSON dictionary"}];
        return nil;
    }
    return HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(obj);
}

/* Local fallback has the same narrow collection boundary as the read-only
 * provider: named properties only, bounded scalars, no device identifiers.
 * The pure parser above can still consume previously captured dictionaries. */
static id HaogeSpringTwelveBatteryLocalProperty(io_service_t service, NSString *key) {
    CFTypeRef value=IORegistryEntryCreateCFProperty(service,(__bridge CFStringRef)key,kCFAllocatorDefault,0);
    return value ? CFBridgingRelease(value) : nil;
}
static NSString *HaogeSpringTwelveBatteryLocalText(id value) {
    if (![value isKindOfClass:NSString.class] || ![value length] || [value length]>256) return nil;
    if ([value rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location!=NSNotFound) return nil;
    return value;
}
static NSDictionary *HaogeSpringTwelveBatteryLocalDictionary(id source, NSArray<NSString *> *numbers, NSArray<NSString *> *texts) {
    if (![source isKindOfClass:NSDictionary.class]) return @{};
    NSMutableDictionary *filtered=[NSMutableDictionary dictionary];
    for (NSString *key in numbers) {
        NSNumber *value=HaogeSpringTwelveBatteryNumber(source[key]);
        if (value) filtered[key]=value;
    }
    for (NSString *key in texts) {
        NSString *value=HaogeSpringTwelveBatteryLocalText(source[key]);
        if (value) filtered[key]=value;
    }
    return filtered;
}
HaogeSpringTwelveBatteryInfoSnapshot *HaogeSpringTwelveBatteryInfoCollectLocal(NSString *healthPath) {
    (void)healthPath; // ABI compatibility only; local collection never reads files.
    NSMutableDictionary *raw=[NSMutableDictionary dictionary];
    NSArray<NSString *> *numberKeys=@[@"AppleRawDesignCapacity",@"DesignCapacity",@"AppleRawMaxCapacity",
        @"MaxCapacity",@"NominalChargeCapacity",@"AppleRawCurrentCapacity",@"CurrentCapacity",
        @"InstantAmperage",@"Amperage",@"Voltage",@"Temperature",@"CycleCount",@"batteryDataCycleCount"];
    NSArray<NSString *> *textKeys=@[@"Manufacturer",@"batteryBrand",@"adapterType"];
    for (NSString *serviceName in @[@"IOPMPowerSource",@"AppleSmartBattery"]) {
        io_service_t service=IOServiceGetMatchingService(MACH_PORT_NULL,IOServiceMatching(serviceName.UTF8String));
        if (!service) continue;
        @try {
            for (NSString *key in numberKeys) {
                NSNumber *value=HaogeSpringTwelveBatteryNumber(HaogeSpringTwelveBatteryLocalProperty(service,key));
                if (value) raw[key]=value;
            }
            for (NSString *key in textKeys) {
                NSString *value=HaogeSpringTwelveBatteryLocalText(HaogeSpringTwelveBatteryLocalProperty(service,key));
                if (value) raw[key]=value;
            }
            id full=HaogeSpringTwelveBatteryLocalProperty(service,@"full");
            if ([full isKindOfClass:NSNumber.class] && isfinite([full doubleValue]) &&
                ([full doubleValue]==0.0 || [full doubleValue]==1.0)) raw[@"full"]=full;
            NSDictionary *batteryData=HaogeSpringTwelveBatteryLocalDictionary(
                HaogeSpringTwelveBatteryLocalProperty(service,@"BatteryData"),
                @[@"amperage",@"voltage",@"temperature",@"CycleCount",@"cyclecount",@"maximumCapacityPercent",@"MaxCapacityPercent"],@[@"manufacturer"]);
            if (batteryData.count) {
                NSMutableDictionary *merged=[raw[@"BatteryData"] mutableCopy] ?: [NSMutableDictionary dictionary];
                for (NSString *key in batteryData) merged[key]=batteryData[key];
                raw[@"BatteryData"]=merged;
            }
            NSDictionary *adapter=HaogeSpringTwelveBatteryLocalDictionary(
                HaogeSpringTwelveBatteryLocalProperty(service,@"AdapterDetails"),@[@"Watts",@"watts"],@[@"Description",@"Name"]);
            if (adapter.count) {
                NSMutableDictionary *merged=[raw[@"adapterDetails"] mutableCopy] ?: [NSMutableDictionary dictionary];
                for (NSString *key in adapter) merged[key]=adapter[key];
                raw[@"adapterDetails"]=merged;
            }
        } @finally { IOObjectRelease(service); }
    }
    HaogeSpringTwelveBatteryInfoSnapshot *snapshot=HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(raw);
    snapshot.limitations=[snapshot.limitations arrayByAddingObjectsFromArray:@[
        @"Local fallback reads fixed registry property names only; nested dictionaries retain whitelisted scalar fields, never serial numbers, UDIDs or opaque data.",
        @"healthPath is ignored for compatibility; local fallback reads no health file. Only the separate permission helper may read its fixed health path.",
        @"Local registry access is permission dependent and partial; no original Mach-O is executed and no unavailable metric is invented."]];
    return snapshot;
}
