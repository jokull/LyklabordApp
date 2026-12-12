#!/usr/bin/env python3
"""Fail if a production .app contains developer recording code or strings."""
import argparse
from pathlib import Path
import subprocess
import plistlib
import sys

TOKENS = (
    'SessionRecorder', 'RecordingStore', 'RecordingPadView',
    'recordingSurfaceProvider', 'noteRecordedBackspace',
    'is.solberg.lyklabord.dev.recording.',
    'is.solberg.lyklabord.dev.dogfood.',
    'lyklabord.session-manifest.v1', 'Record everyday typing',
    'dogfood-', 'key-latency.jsonl', 'URLForUbiquityContainerIdentifier',
    'AutocompleteTimingSample', 'autocomplete-latency.jsonl',
    'lyklabord.autocomplete-timing.v1',
)
MACHO = {b'\xcf\xfa\xed\xfe', b'\xfe\xed\xfa\xcf', b'\xca\xfe\xba\xbe', b'\xbe\xba\xfe\xca'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app', type=Path)
    args = parser.parse_args()
    if not args.app.is_dir() or args.app.suffix != '.app':
        parser.error('Expected a built .app directory')
    binaries = []
    failures = []
    info = args.app / 'Info.plist'
    if not info.is_file():
        parser.error('Built app has no Info.plist')
    with info.open('rb') as f:
        if 'NSUbiquitousContainers' in plistlib.load(f):
            failures.append('Info.plist: developer iCloud Drive document exposure')
    for path in args.app.rglob('*'):
        if not path.is_file():
            continue
        with path.open('rb') as f:
            if f.read(4) not in MACHO:
                continue
        binaries.append(path)
        strings = subprocess.check_output(['/usr/bin/strings', '-a', str(path)], text=True)
        symbols = subprocess.run(['/usr/bin/nm', str(path)], capture_output=True, text=True).stdout
        for token in TOKENS:
            if token in strings or token in symbols:
                failures.append(f'{path.relative_to(args.app)}: {token}')
    if not binaries:
        parser.error('No Mach-O binaries found')
    if failures:
        print('Recording boundary FAILED:\n' + '\n'.join(failures), file=sys.stderr)
        return 1
    print(f'Recording boundary passed: {len(binaries)} Mach-O binaries inspected')
    return 0


if __name__ == '__main__':
    sys.exit(main())
