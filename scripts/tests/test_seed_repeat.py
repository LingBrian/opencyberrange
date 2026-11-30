"""Exercise the seed twice in one process with disposable SQLite tables."""
import contextlib
import copy
import io
import os
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch


class SeedRepeat(unittest.TestCase):
    def test_repeat(self):
        seed = Path(__file__).resolve().parents[2] / 'platform/scripts/seed_curriculum.py'
        with patch.dict(os.environ, DATABASE_URL='sqlite:///:memory:'):
            mod = runpy.run_path(str(seed))
        engine = mod['engine']
        original = copy.deepcopy(mod['TRACKS'])
        with engine.begin() as db:
            db.exec_driver_sql('CREATE TABLE tracks (id INTEGER PRIMARY KEY, name TEXT, slug TEXT UNIQUE, description TEXT, icon TEXT, color TEXT, sort_order INT, is_active BOOLEAN)')
            db.exec_driver_sql('CREATE TABLE levels (id INTEGER PRIMARY KEY, track_id INT, level_number INT, name TEXT, description TEXT, sort_order INT, UNIQUE(track_id,level_number))')
        def rows():
            with engine.connect() as db:
                return [db.exec_driver_sql('SELECT * FROM ' + table + ' ORDER BY id').all() for table in ('tracks', 'levels')]
        with contextlib.redirect_stdout(io.StringIO()) as output:
            mod['seed_curriculum']()
            first = rows()
            mod['seed_curriculum']()
        self.assertTrue(all(first))
        self.assertEqual(first, rows())
        self.assertEqual(original, mod['TRACKS'])
        self.assertIn('学习方向：新增 0', output.getvalue())
        self.assertIn('级别：新增 0', output.getvalue())


if __name__ == '__main__':
    unittest.main()
