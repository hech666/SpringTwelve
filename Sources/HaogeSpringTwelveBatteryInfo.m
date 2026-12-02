#import "HaogeSpringTwelveBatteryInfo.h"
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
    NSDictionary *battery=[raw isKindOfClass:NSDictionary.class] ? raw : @{};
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
    NSString *adapterType=HaogeSpringTwelveBatteryText(battery,@[@"adapterType"]);
    NSNumber *watts=HaogeSpringTwelveBatteryNormalizedNumber(adapter,@[@"Watts",@"watts"],HaogeSpringTwelveBatteryPositiveValue);
    NSNumber *percent=HaogeSpringTwelveBatteryNormalizedNumber(battery,@[@"CurrentCapacity"],HaogeSpringTwelveBatteryPercent);
    double power=HaogeSpringTwelveBatteryPowerW(voltage ? voltage.doubleValue : NAN,amperage ? amperage.doubleValue : NAN);
    s.values=@{@"currentMA":HaogeSpringTwelveBatteryOrNull(amperage),
        @"batteryPowerW":isfinite(power)?@(power):NSNull.null,
        @"batteryPercent":HaogeSpringTwelveBatteryOrNull(percent)};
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
    NSString *detail=HaogeSpringTwelveBatteryText(adapter,@[@"Description",@"Name"]);
    if (detail) type=type ? [type stringByAppendingFormat:@" %@",detail] : detail;
    row(@"电池充电类型",type ?: @"—");
    row(@"电池当前电压",HaogeSpringTwelveBatteryFormat(voltage,@"%.3f V"));
    row(@"电池当前温度",HaogeSpringTwelveBatteryFormat(temperature,@"%.1f ℃"));
    s.batteryRows=[rows copy];
    return s;
}
