"""Recompress only the final data.tar.xz member, preserving the entire signed payload."""
import lzma
from pathlib import Path
import shutil
import subprocess
import sys


def data_offset(deb):
    if not deb.startswith(b"!<arch>\n"):
        raise ValueError("Invalid deb header")
    pos = 8
    for name in (b"debian-binary", b"control.tar.xz", b"data.tar.xz"):
        h = deb[pos:pos + 60]
        if h[:16].rstrip(b" /") != name or h[-2:] != b"`\n":
            raise ValueError("Unexpected deb layout")
        size = int(h[48:58])
        if size <= 0 or size % 2:
            raise ValueError("Unexpected member size")
        start = pos + 60
        pos = start + size
    if pos != len(deb):
        raise ValueError("Trailing or missing package data")
    return start


def candidates(data):
    # Four-byte alignment helps arm64e code. Use plain LZMA2, compatible with older dpkg.
    for lc in (0, 1):
        for nice in (48, 96):
            yield lzma.compress(data, check=lzma.CHECK_CRC64, filters=[dict(
                id=lzma.FILTER_LZMA2, dict_size=1 << 22, lc=lc, lp=2, pb=2,
                nice_len=nice, depth=512, mf=lzma.MF_BT3)])
    seven = shutil.which("7zz") or shutil.which("7z")
    if seven:
        for nice in (128, 160, 192, 224, 256, 273):
            for mf in ("bt3", "bt4"):
                method = f"-m0=LZMA2:d=4m:fb={nice}:lc=1:lp=2:pb=2:mf={mf}:mc=512"
                result = subprocess.run([seven, "a", "-txz", "-mx=9", method, "-mmt=1",
                                         "-si", "-so", "-bd", "-bso0", "-mcrc=8", "data.xz"],
                                        input=data, stdout=subprocess.PIPE)
                if result.returncode:
                    return
                yield result.stdout


def optimize(path):
    original = path.read_bytes()
    start = data_offset(original)
    best = original[start:]
    data = lzma.decompress(best)
    for blob in candidates(data):
        if len(blob) < len(best) and blob[:8] == best[:8] and lzma.decompress(blob) == data:
            best = blob
    if len(best) == len(original) - start:
        return
    size = str(len(best)).encode().ljust(10)
    output = original[:start - 12] + size + original[start - 2:start] + best
    if data_offset(output) != start or lzma.decompress(output[start:]) != data:
        raise ValueError("Payload verification failed")
    stage = path.with_suffix(".deb.tmp")
    stage.write_bytes(output)
    stage.chmod(path.stat().st_mode & 0o777)
    stage.replace(path)
    print(f"Verified lossless XZ repack: {len(original)} -> {len(output)} bytes")


if __name__ == "__main__":
    optimize(Path(sys.argv[1]))
