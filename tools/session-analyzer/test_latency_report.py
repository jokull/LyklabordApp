import json
from pathlib import Path
import tempfile
import unittest

from latency_report import STAGES, summarize


class LatencyReportTests(unittest.TestCase):
    def report(self, rows):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'timing.jsonl'
            path.write_text('\n'.join(json.dumps(r) for r in rows))
            return summarize(path)

    def row(self, total=20, published=True, build='a'):
        return dict(schema='lyklabord.autocomplete-timing.v1', buildID=build,
                    published=published, armed=published,
                    **{s: total if s == 'requestToDeliveryMs' else 0 for s in STAGES})

    def test_discarded_fast_results_cannot_hide_slow_publication(self):
        report = self.report([self.row(60)] * 100 + [self.row(1, False)] * 1000)
        build = report['builds']['a']
        self.assertFalse(build['target_met'])
        self.assertEqual(build['published_stages']['requestToDeliveryMs']['ms']['p95'], 60)
        self.assertEqual(build['discarded'], 1000)

    def test_builds_are_separate_and_sparse_build_cannot_pass(self):
        report = self.report([self.row()] * 100 + [self.row(build='b')])
        self.assertTrue(report['builds']['a']['target_met'])
        self.assertFalse(report['builds']['b']['target_met'])

    def test_rejects_missing_invalid_and_nonfinite_timings(self):
        report = self.report([{}, [], self.row(float('nan')), self.row(-1), self.row()])
        self.assertEqual(report['rejected_rows'], 4)
        self.assertEqual(report['builds']['a']['published'], 1)


if __name__ == '__main__':
    unittest.main()
