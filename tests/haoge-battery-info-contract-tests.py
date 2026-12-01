#!/usr/bin/env python3
"""Static wiring checks only; not an Objective-C/Foundation runtime test."""
from pathlib import Path
import re
import struct
import sys

root = Path(__file__).resolve().parents[1]
source = (root / 'Sources/HaogeSpringTwelveBatteryInfo.m').read_text()
header = (root / 'Sources/HaogeSpringTwelveBatteryInfo.h').read_text()
expected = {
    'designCapacityMAh', 'fullChargeCapacityMAh', 'nominalChargeCapacityMAh',
    'currentCapacityMAh', 'currentMA', 'instantAmperage', 'voltageV',
    'temperatureC', 'cycleCount', 'healthPercent', 'batteryBrand',
    'adapterWatts', 'chargingType', 'batteryStateFull', 'batteryPowerW',
    'batteryPercent',
}
keys = re.findall(r'v\[@"([^"]+)"\]\s*=', source)
assert len(keys) == len(expected) and set(keys) == expected, keys
assert 'fabs(' not in source and 'fabs (' not in source
assert 'voltage ? voltage.doubleValue : NAN' in source
assert 'amperage ? amperage.doubleValue : NAN' in source
assert 'HaogeSpringTwelveBatteryPowerW(' in source
assert 'HaogeSpringTwelveBatteryPercent);' in source
assert 'HaogeSpringTwelveBatteryTemperatureC);' in source
assert source.count('HaogeSpringTwelveBatteryPositiveCapacityMAh);') == 3
assert source.count('HaogeSpringTwelveBatteryCapacityMAh);') == 1
assert 'v[@"currentMA"]=HaogeSpringTwelveBatteryOrNull(amperage);' in source
assert 'v[@"instantAmperage"]=HaogeSpringTwelveBatteryOrNull(amperage);' in source
assert 'row(@"适配器额定功率",' in source
assert 'row(@"电池充电功率",' not in source
assert 'CFBooleanGetTypeID()' in source
assert 'scanner.isAtEnd && isfinite(number)' in source
assert 'instantAmperage' in header and 'NSNull' in header
code = re.sub(r'/\*.*?\*/|//[^\n]*', '', source, flags=re.S)
assert not re.search(r'\b(system|popen|posix_spawn|execv|execve)\s*\(', code)
assert '@"未知"' not in source
assert 'row(@"当前充电状态",@"—");' in source
assert 'row(@"电池充电类型",type ?: @"—");' in source
assert 'if (detail) type=type ?' in source
local = source.split('/* Local fallback has the same narrow collection boundary', 1)[1]
assert 'IORegistryEntryCreateCFProperties' not in source
assert local.count('IORegistryEntryCreateCFProperty(') == 1
assert 'addEntriesFromDictionary:' not in local
assert '(void)healthPath;' in local
assert not re.search(r'dictionaryWithContentsOfFile|dataWithContentsOfFile|NSFileHandle|NSInputStream|\b(?:open|fopen|read|pread)\s*\(', re.sub(r'/\*.*?\*/|//[^\n]*', '', local, flags=re.S))
assert '/var/MobileSoftwareUpdate/' not in source
assert 'filtered[key]=value;' in local
assert '[value length]>256' in local
assert 'NSCharacterSet.controlCharacterSet' in local
root_numbers = re.search(r'numberKeys=@\[(.*?)\];', local, re.S).group(1)
root_texts = re.search(r'textKeys=@\[(.*?)\];', local, re.S).group(1)
assert set(re.findall(r'@"([^"]+)"', root_numbers)) == {
    'AppleRawDesignCapacity','DesignCapacity','AppleRawMaxCapacity','MaxCapacity',
    'NominalChargeCapacity','AppleRawCurrentCapacity','CurrentCapacity',
    'InstantAmperage','Amperage','Voltage','Temperature','CycleCount','batteryDataCycleCount'}
assert set(re.findall(r'@"([^"]+)"', root_texts)) == {'Manufacturer','batteryBrand','adapterType'}
assert not {'SerialNumber','BatterySerialNumber','UDID','UniqueDeviceID','DeviceName','AdapterID'} & set(re.findall(r'@"([^"]+)"', local))
assert 'HaogeSpringTwelveBatteryLocalProperty(service,@"BatteryData")' in local
assert 'HaogeSpringTwelveBatteryLocalProperty(service,@"AdapterDetails")' in local
print('PASS static local privacy: named-property reads, filtered nested scalars, no identifiers/file reads, dash-only missing rows')
print('PASS static Info contract: 16 stable keys, signed power, shared policies, no helper execution')
if len(sys.argv) == 2:
    data = Path(sys.argv[1]).read_bytes()
    magic, cpu, subtype, filetype = struct.unpack_from('<IIII', data)
    assert (magic,cpu,subtype,filetype) == (0xfeedfacf,0x100000c,0x80000002,1), (magic,cpu,subtype,filetype)
    print('PASS Mach-O: MH_OBJECT arm64e modern cpu=0x0100000c subtype=0x80000002')
