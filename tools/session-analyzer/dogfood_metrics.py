#!/usr/bin/env python3
"""Local everyday-capture triage. Reports contain counts/locators, never typed text.

Pass timestamps are engine-completion times, NOT key timestamps or publication
times. Space/delete cues are observations to review, never confirmed intents.
"""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path


def distribution(values):
    values = sorted(v for v in values if isinstance(v, (int, float))
                    and not isinstance(v, bool) and math.isfinite(v) and v >= 0)
    return {
        'samples': len(values),
        'ms': {name: round(values[max(0, math.ceil(q * len(values)) - 1)], 3)
               if values else None
               for name, q in [('p50', .5), ('p95', .95), ('p99', .99), ('max', 1)]},
        'at_or_above_ms': {str(t): sum(v >= t for v in values)
                           for t in (8, 16, 30, 50, 100)},
    }


def armed(row):
    return any(s.get('ac') for s in row.get('bar', []))


def summarize(directory):
    builds = defaultdict(lambda: {'rows': [], 'segments': 0, 'cues': []})
    malformed = 0
    for path in sorted(Path(directory).glob('dogfood-*-kb.jsonl')):
        groups = defaultdict(list)
        for line_number, line in enumerate(path.read_text().splitlines(), 1):
            try:
                row = json.loads(line)
                if (not isinstance(row, dict) or not isinstance(row.get('window'), str)
                        or not isinstance(row.get('t'), (int, float))):
                    raise ValueError('invalid pass')
            except (ValueError, TypeError):
                malformed += 1
                continue
            groups[(row.get('buildID', 'unknown'), row.get('sid'))].append((line_number, row))
        for (build, _sid), rows in groups.items():
            bucket = builds[build]
            bucket['segments'] += 1
            bucket['rows'].extend(row for _, row in rows)
            # A refresh isn't an edit. Retain its final decision before the
            # next changed window; never join separate segments or builds.
            edits = []
            for item in rows:
                if edits and edits[-1][1]['window'] == item[1]['window']:
                    edits[-1] = item
                else:
                    edits.append(item)
            for a, b, c in zip(edits, edits[1:], edits[2:]):
                before, spaced, reopened = a[1], b[1], c[1]
                window = before['window']
                # Exclude bounded-window truncation: we cannot prove the
                # deleted byte from a shifted context without edit events.
                if (window and not window[-1].isspace()
                        and spaced['window'] == window + ' '
                        and reopened['window'] == window
                        and 0 <= spaced['t'] - before['t']
                        and 0 < reopened['t'] - before['t'] <= 5
                        and not armed(before) and armed(reopened)):
                    bucket['cues'].append({
                        'file': path.name, 'lines': [a[0], b[0], c[0]],
                        't': before['t'],
                        'before_engine_ms': before.get('durationMs'),
                        'reopened_engine_ms': reopened.get('durationMs'),
                        'lane_changed': before.get('pIS') != reopened.get('pIS'),
                    })
    result = {'malformed_rows': malformed, 'builds': {}}
    for build, bucket in sorted(builds.items()):
        rows = bucket['rows']
        result['builds'][build] = {
            'passes': len(rows), 'segments': bucket['segments'],
            'first_t': min(r['t'] for r in rows), 'last_t': max(r['t'] for r in rows),
            'engine': distribution([r.get('durationMs') for r in rows]),
            'space_delete_rearm_cues': bucket['cues'],
            'armed_passes': sum(armed(r) for r in rows),
            'applied_autocorrects': sum(r.get('applied', {}).get('kind') == 'autocorrect'
                                       for r in rows),
            'limits': ['Engine time excludes queue wait, bridge, and UI publication.',
                       'Cues do not establish intended words, physical backspaces, or bugs.',
                       'Builds may be Debug; do not compare to Release host timings.'],
        }
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', nargs='?', default=str(Path(__file__).parent / 'sessions'))
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    report = json.dumps(summarize(args.directory), indent=2) + '\n'
    if args.output:
        args.output.write_text(report)
    else:
        print(report, end='')
