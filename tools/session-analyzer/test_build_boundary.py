"""Exercise the actual prebuild guard text without invoking a full Xcode build."""
import os
from pathlib import Path
import subprocess
import unittest


class BuildGuardTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        source = (Path(__file__).resolve().parents[2] / 'project.yml').read_text()
        # Both app and extension stamp scripts carry the same guard.
        cls.guards = []
        for part in source.split('          set -eu\n')[1:]:
            if 'OUT="$SRCROOT/' not in part:
                continue
            guard = part.split('          OUT=', 1)[0]
            cls.guards.append('set -eu\n' + '\n'.join(line[10:] for line in guard.splitlines()))
        assert len(cls.guards) == 2

    def run_guard(self, configuration, flags='', action='build'):
        for guard in self.guards:
            env = dict(os.environ, CONFIGURATION=configuration, ACTION=action,
                       SWIFT_ACTIVE_COMPILATION_CONDITIONS=flags, OTHER_SWIFT_FLAGS='')
            result = subprocess.run(['/bin/sh', '-c', guard], env=env, capture_output=True)
            yield result.returncode

    def test_release_and_debug_reject_recording_flags(self):
        for configuration in ('Release', 'Debug'):
            self.assertEqual(list(self.run_guard(configuration, 'DEBUG DEVELOPER_RECORDING')), [1, 1])

    def test_developer_archive_is_rejected(self):
        self.assertEqual(list(self.run_guard('Developer', 'DEBUG DEVELOPER_RECORDING', 'install')), [1, 1])

    def test_expected_builds_are_allowed(self):
        for configuration, flags in [('Release', ''), ('Debug', 'DEBUG'),
                                      ('Developer', 'DEBUG DEVELOPER_RECORDING')]:
            self.assertEqual(list(self.run_guard(configuration, flags)), [0, 0])


if __name__ == '__main__':
    unittest.main()
