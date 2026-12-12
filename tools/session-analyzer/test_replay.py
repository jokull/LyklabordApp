import json
from pathlib import Path
import tempfile
import unittest

import replay


class ReplayTests(unittest.TestCase):
    def test_build_filter_and_truncated_append(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'dogfood-example-kb.jsonl'
            path.write_text('\n'.join([
                json.dumps({'t': 2, 'sid': 's', 'buildID': 'a', 'surface': {'keys': []}}),
                json.dumps({'t': 3, 'sid': 's', 'buildID': 'a'}),
                json.dumps({'t': 1, 'sid': 'other', 'buildID': 'b'}),
                '{"t":',
            ]))
            rows = replay.load_records(directory, 'a')
            self.assertEqual([r['t'] for r in rows], [2, 3])
            # Geometry remains a delta on disk/in the payload, not duplicated per pass.
            self.assertNotIn('surface', rows[1])

    def test_typed_html_cannot_escape_embedded_payload(self):
        attack = '</script><img src=x onerror=alert(1)>'
        page = replay.render([{'window': attack, 't': 1}])
        self.assertNotIn(attack, page)
        self.assertIn(r'\u003c/script\u003e', page)
        self.assertEqual(page.count('</script>'), 1)


if __name__ == '__main__':
    unittest.main()
