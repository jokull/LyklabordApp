import json
from pathlib import Path
import tempfile
import unittest

from dogfood_metrics import distribution, summarize


def row(window, t, ac=False, build='test'):
    return dict(window=window, t=t, bar=[dict(text='PRIVATE-SUGGESTION', ac=ac)],
                buildID=build, sid='session', durationMs=2)


class DogfoodMetricsTests(unittest.TestCase):
    def report(self, files):
        with tempfile.TemporaryDirectory() as directory:
            for name, rows in files.items():
                Path(directory, name).write_text('\n'.join(json.dumps(r) for r in rows) + '\n{')
            return summarize(directory)

    def test_detects_refresh_space_delete_and_does_not_export_text(self):
        report = self.report({'dogfood-a-kb.jsonl': [
            row('PRIVATE-TEXT', 1), row('PRIVATE-TEXT', 1.1),
            row('PRIVATE-TEXT ', 1.2), row('PRIVATE-TEXT', 1.5, True)]})
        cues = report['builds']['test']['space_delete_rearm_cues']
        self.assertEqual([c['lines'] for c in cues], [[2, 3, 4]])
        self.assertEqual(report['malformed_rows'], 1)
        self.assertNotIn('PRIVATE', json.dumps(report))

    def test_last_refresh_armed_is_not_late_arming(self):
        report = self.report({'dogfood-a-kb.jsonl': [row('x', 1), row('x', 1.1, True),
                              row('x ', 1.2), row('x', 1.5, True)]})
        self.assertEqual(report['builds']['test']['space_delete_rearm_cues'], [])

    def test_never_join_segments_builds_or_long_gaps(self):
        for files in [
            {'dogfood-a-kb.jsonl': [row('x', 1), row('x ', 2)],
             'dogfood-b-kb.jsonl': [row('x', 3, True)]},
            {'dogfood-a-kb.jsonl': [row('x', 1), row('x ', 2), row('x', 3, True, 'other')]},
            {'dogfood-a-kb.jsonl': [row('x', 1), row('x ', 2), row('x', 8, True)]},
        ]:
            with self.subTest(files=files):
                self.assertTrue(all(not b['space_delete_rearm_cues']
                                    for b in self.report(files)['builds'].values()))

    def test_distribution_uses_measured_samples_only_and_includes_zero(self):
        d = distribution([0, None, -1, float('nan'), float('inf'), True, 30])
        self.assertEqual(d['samples'], 2)
        self.assertEqual(d['ms']['p50'], 0)
        self.assertEqual(d['at_or_above_ms']['30'], 1)
        self.assertIsNone(distribution([])['ms']['p95'])


if __name__ == '__main__':
    unittest.main()
