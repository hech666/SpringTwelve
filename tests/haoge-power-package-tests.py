#!/usr/bin/env python3
"""Host-only synthetic Mach-O fixtures; no iOS executable is run."""
import itertools
from pathlib import Path
import runpy
import struct
import unittest

VERIFY = runpy.run_path(str(Path(__file__).resolve().parents[1] / 'scripts/verify-power-package.py'))
read = VERIFY['macho_loaded_dylibs']
verify = VERIFY['verify_power_frameworks']
BASE = '/System/Library/Frameworks/'
FOUNDATION = BASE + 'Foundation.framework/Foundation'
IOKIT = BASE + 'IOKit.framework/Versions/A/IOKit'


def command(name, cmd=0xc):
    name = name.encode() + b'\0'
    size = (24 + len(name) + 7) & ~7
    return struct.pack('<IIIIII', cmd, size, 24, 0, 0, 0) + name + b'\0' * (size - 24 - len(name))


def image(commands, tail=b''):
    return struct.pack('<IIIIIIII', 0xfeedfacf, 0x100000c, 0x80000002,
                       2, len(commands), sum(map(len, commands)), 0, 0) + b''.join(commands) + tail


class FrameworkTests(unittest.TestCase):
    def test_all_supported_install_names(self):
        for f_version, i_version in itertools.product(('', 'Versions/A/'), repeat=2):
            with self.subTest(foundation=f_version, iokit=i_version):
                names = [BASE + 'Foundation.framework/' + f_version + 'Foundation',
                         BASE + 'IOKit.framework/' + i_version + 'IOKit']
                self.assertEqual(verify(image(list(map(command, names)))), sorted(names))

    def test_missing_or_wrong_frameworks(self):
        wrong = [None, '/tmp/IOKit.framework/Versions/A/IOKit',
                 '@rpath/IOKit.framework/IOKit', BASE + 'IOKit.framework/IOKit.extra',
                 BASE + 'IOKit.framework/Versions/B/IOKit']
        for name in wrong:
            with self.subTest(name=name):
                entries = [command(FOUNDATION)] + ([command(name)] if name else [])
                with self.assertRaises(AssertionError):
                    verify(image(entries))
        with self.assertRaises(AssertionError):
            verify(image([command(IOKIT)]))

    def test_plain_strings_do_not_satisfy_dependency(self):
        with self.assertRaises(AssertionError):
            verify(image([command(FOUNDATION)], IOKIT.encode() + b'\0'))

    def test_weak_id_or_rpath_is_not_required_dependency(self):
        for cmd in (0x80000018, 0xd, 0x8000001c):
            with self.subTest(cmd=cmd), self.assertRaises(AssertionError):
                verify(image([command(FOUNDATION), command(IOKIT, cmd)]))

    def test_missing_foundation_not_hidden_by_strings(self):
        with self.assertRaises(AssertionError):
            verify(image([command(IOKIT)], FOUNDATION.encode() + b'\0'))

    def test_malformed_headers_and_commands(self):
        valid = image([command(FOUNDATION), command(IOKIT)])
        cases = [b'', b'bad!' + valid[4:], valid[:31], valid[:-1]]
        for offset, value in ((16, 0xffffffff), (20, 0xffffffff), (20, 0),
                              (36, 0), (36, 7), (36, 0xfffffff8),
                              (40, 0), (40, 0xffffffff)):
            broken = bytearray(valid)
            struct.pack_into('<I', broken, offset, value)
            cases.append(bytes(broken))
        unterminated = bytearray(command(IOKIT))
        unterminated[24:] = b'X' * (len(unterminated) - 24)
        cases.append(image([bytes(unterminated)]))
        cases.append(image([struct.pack('<IIII', 0xc, 16, 8, 0)]))
        for index, broken in enumerate(cases):
            with self.subTest(case=index), self.assertRaises(AssertionError):
                read(broken)


if __name__ == '__main__':
    unittest.main(verbosity=2)
