#!/usr/bin/env python3
"""Paired local touch/no-touch probes for observed rearming cues.

This is a minimized probe, not an exact session replay: prior lane state,
personal learning, long presses, and field history are not reconstructed.
Full traces contain private context and stay beside the ignored recordings.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess

from dogfood_metrics import summarize


def probe(directory, binary):
    directory = Path(directory)
    results = []
    for build, group in summarize(directory)['builds'].items():
        for cue in group['space_delete_rearm_cues']:
            rows = []
            for line in (directory / cue['file']).read_text().splitlines():
                try:
                    rows.append(json.loads(line))
                except ValueError:
                    rows.append(None)
            stop = cue['lines'][0]
            before = rows[stop - 1]
            word = before['window'].split()[-1]
            if not word.isalpha():
                continue  # Avoid interpreting punctuation as REPL commands.
            context = before['window'][:-len(word)]
            taps = {}
            for j, char in enumerate(word, 1):
                for row in rows[:stop]:
                    if row and row.get('window') == context + word[:j]:
                        for tap in row.get('taps', []):
                            if tap['c'].lower() == char.lower():
                                taps[j - 1] = tap
            item = {'build': build, 'source': cue, 'sampled_characters': len(taps),
                    'token_characters': len(word), 'comparisons': {}}
            for mode in ('recorded-taps', 'without-taps'):
                commands = [':reset', ':host ' + json.dumps(context, ensure_ascii=False)]
                for j, char in enumerate(word):
                    tap = taps.get(j) if mode == 'recorded-taps' else None
                    commands.append(f":tap {char} {tap['dx']} {tap['dy']}" if tap else char)
                commands += [':why', ':quit']
                run = subprocess.run([str(binary), '--limit', '4', '--deterministic'],
                                     input='\n'.join(commands) + '\n', text=True,
                                     capture_output=True, check=True, timeout=30)
                trace = run.stdout.rsplit('> decide ', 1)[-1]
                name = f'rearm-probe-{len(results) + 1}-{mode}.txt'
                (directory / name).write_text(run.stdout)
                item['comparisons'][mode] = {
                    'armed': 'autocorrect FIRES' in trace,
                    'failed_gates': re.findall(r'^  FAIL  (\S+)', trace, re.M),
                    'trace_file': name,
                }
            results.append(item)
    return results


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', nargs='?', type=Path, default=Path(__file__).parent / 'sessions')
    parser.add_argument('--binary', type=Path, default=Path(__file__).resolve().parents[2] / 'Packages/TypeEngine/.build/release/type-repl')
    args = parser.parse_args()
    results = probe(args.directory, args.binary)
    output = args.directory / 'rearm-probes.json'
    output.write_text(json.dumps(results, indent=2) + '\n')
    flips = sum(not r['comparisons']['recorded-taps']['armed']
                and r['comparisons']['without-taps']['armed'] for r in results)
    print(f'{len(results)} paired probes; {flips} arm only without taps. Review {output}')
