#!/usr/bin/env python3
"""macOS CI: decode a real same-source LAME fixture with Apple's audio converter."""
from pathlib import Path
import math, struct, subprocess, sys
root=Path(sys.argv[1]);mp3=root/'normal.mp3';out=root/'normal-decoded.wav'
assert mp3.is_file() and mp3.stat().st_size>0, 'missing real encoded normal fixture'
subprocess.run(['/usr/bin/afconvert','-f','WAVE','-d','LEF32',str(mp3),str(out)],check=True,capture_output=True)
b=out.read_bytes();assert b[:4]==b'RIFF' and b[8:12]==b'WAVE', 'not WAVE'
assert len(b)>=int.from_bytes(b[4:8],'little')+8
p=12;fmt=None;pcm=None
while p+8<=len(b):
 tag=b[p:p+4];n=int.from_bytes(b[p+4:p+8],'little');payload=b[p+8:p+8+n]
 assert len(payload)==n,'truncated chunk'
 if tag==b'fmt ':fmt=payload
 if tag==b'data':assert pcm is None;pcm=payload
 p+=8+n+(n&1)
assert fmt is not None and len(fmt)>=16 and pcm is not None
code,ch,rate,byte_rate,align,bits=struct.unpack_from('<HHIIHH',fmt)
if code==0xfffe:
 assert len(fmt)>=40 and fmt[24:40]==bytes.fromhex('0300000000001000800000aa00389b71')
else:assert code==3,code
assert (ch,rate,align,bits,byte_rate)==(2,44100,8,32,352800),(ch,rate,align,bits,byte_rate)
assert len(pcm)%8==0
frames=len(pcm)//8;expected=20480
assert frames>0 and abs(frames-expected)<=4608,(frames,expected)
assert all(math.isfinite(v[0]) for v in struct.iter_unpack('<f',pcm)), 'nonfinite decoded PCM'
print(f'PASS real LAME MP3 complete native decode: frames={frames} expected={expected}, 44100Hz stereo Float32 finite; not a device capture test')
