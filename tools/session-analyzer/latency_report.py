#!/usr/bin/env python3
"""Report opt-in request-to-publication timings without loading typing sessions."""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path

from dogfood_metrics import distribution

STAGES = ('taskWaitMs', 'preparationMs', 'queueWaitMs', 'engineMs',
          'otherServiceMs', 'deliveryMs', 'requestToDeliveryMs')


def summarize(path):
    groups = defaultdict(list)
    rejected = 0
    for line in Path(path).read_text().splitlines():
        try:
            row = json.loads(line)
            if (row.get('schema') != 'lyklabord.autocomplete-timing.v1'
                    or not isinstance(row.get('buildID'), str)
                    or type(row.get('published')) is not bool
                    or type(row.get('armed')) is not bool
                    or any(type(row.get(key)) not in (int, float)
                           or not math.isfinite(row[key]) or row[key] < 0 for key in STAGES)):
                raise ValueError('invalid sample')
        except (ValueError, TypeError, AttributeError):
            rejected += 1
            continue
        groups[row['buildID']].append(row)
    report = {'rejected_rows': rejected, 'builds': {}}
    for build, rows in sorted(groups.items()):
        published = [r for r in rows if r['published']]
        totals = distribution([r['requestToDeliveryMs'] for r in published])
        enough = len(published) >= 100
        report['builds'][build] = {
            'published': len(published), 'discarded': len(rows) - len(published),
            'armed': sum(r['armed'] for r in published),
            'published_stages': {s: distribution([r[s] for r in published]) for s in STAGES},
            'discarded_request_ms': distribution([r['requestToDeliveryMs'] for r in rows if not r['published']]),
            'sufficient_samples': enough,
            'target_met': enough and totals['ms']['p95'] <= 30 and totals['ms']['p99'] <= 50,
        }
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('journal', type=Path)
    parser.add_argument('--gate', action='store_true', help='require 100 published samples per build, p95 ≤30 ms and p99 ≤50 ms')
    args = parser.parse_args()
    report = summarize(args.journal)
    print(json.dumps(report, indent=2))
    if args.gate and (not report['builds'] or report['rejected_rows']
                     or not all(r['target_met'] for r in report['builds'].values())):
        raise SystemExit(1)
