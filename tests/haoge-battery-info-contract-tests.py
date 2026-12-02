#!/usr/bin/env python3
"""Static wiring checks only; not an Objective-C/Foundation runtime test."""
from pathlib import Path
import re
import struct
import sys

root = Path(__file__).resolve().parents[1]
source = (root / 'Sources/HaogeSpringTwelveBatteryInfo.m').read_text()
header = (root / 'Sources/HaogeSpringTwelveBatteryInfo.h').read_text()
values=source.split('s.values=@{',1)[1].split('};',1)[0]
assert set(re.findall(r'@"([^"]+)":',values))=={'currentMA','batteryPowerW','batteryPercent'}
assert source.count('    row(@"')==12
assert 'fabs(' not in source and 'fabs (' not in source
assert 'voltage ? voltage.doubleValue : NAN' in source
assert 'amperage ? amperage.doubleValue : NAN' in source
assert 'HaogeSpringTwelveBatteryPowerW(' in source
assert 'HaogeSpringTwelveBatteryPercent);' in source
assert 'HaogeSpringTwelveBatteryTemperatureC);' in source
assert source.count('HaogeSpringTwelveBatteryPositiveCapacityMAh);') == 3
assert source.count('HaogeSpringTwelveBatteryCapacityMAh);') == 1
assert '@"currentMA":HaogeSpringTwelveBatteryOrNull(amperage)' in source
assert 'row(@"适配器额定功率",' in source
assert 'row(@"电池充电功率",' not in source
assert 'CFBooleanGetTypeID()' in source
assert 'scanner.isAtEnd && isfinite(number)' in source
code = re.sub(r'/\*.*?\*/|//[^\n]*', '', source, flags=re.S)
assert not re.search(r'\b(system|popen|posix_spawn|execv|execve)\s*\(', code)
assert '@"未知"' not in source
assert 'row(@"当前充电状态",@"—");' in source
assert 'row(@"电池充电类型",type ?: @"—");' in source
assert 'if (detail) type=type ?' in source
feature=(root/'Sources/HaogeSpringTwelveBatteryFeature.m').read_text()
assert 'haoge_springtwelve_battery_privilegedSnapshot()' in feature
assert 'HaogeSpringTwelveBatteryInfoSnapshotFromDictionary(raw)' in feature
for text in (source,header,feature):
    assert 'InfoCollectLocal' not in text
for forbidden in ('IORegistry','IOService','IOKit','SnapshotFromJSON','limitations','batteryStateFull','s.raw'):
    assert forbidden not in source+header
assert 'CoreMedia IOKit' not in (root/'Makefile').read_text()
assert 'row(@"当前充电状态",@"—");' in source
print('PASS helper-only parser: 12 rows, 3 consumed values, no local collector or duplicate JSON entry')
if len(sys.argv) == 2:
    data = Path(sys.argv[1]).read_bytes()
    magic, cpu, subtype, filetype = struct.unpack_from('<IIII', data)
    assert (magic,cpu,subtype,filetype) == (0xfeedfacf,0x100000c,0x80000002,1), (magic,cpu,subtype,filetype)
    print('PASS Mach-O: MH_OBJECT arm64e modern cpu=0x0100000c subtype=0x80000002')
