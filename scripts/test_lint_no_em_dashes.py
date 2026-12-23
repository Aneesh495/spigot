import importlib.util
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).with_name("lint_no_em_dashes.py")


class LintTests(unittest.TestCase):
    def test_invalid_utf8_fails_closed(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "scripts").mkdir()
            script = root / "scripts" / SCRIPT.name
            shutil.copyfile(SCRIPT, script)
            path = root / "sample.txt"
            path.write_bytes(b"bad\xff")
            p = subprocess.run([sys.executable, str(script)], capture_output=True, text=True)
            self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
            path.write_text("clean")
            p = subprocess.run([sys.executable, str(script)], capture_output=True, text=True)
            self.assertEqual(p.returncode, 0, p.stdout + p.stderr)

    def test_traversal_failure_is_not_a_pass(self):
        spec = importlib.util.spec_from_file_location("lint", SCRIPT)
        lint = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(lint)
        def fail_walk(root, onerror=None):
            if onerror:
                onerror(PermissionError("unreadable directory"))
            return iter(())
        with patch.object(lint.os, "walk", side_effect=fail_walk):
            with self.assertRaises(SystemExit) as error:
                lint.main()
        self.assertEqual(error.exception.code, 1)


if __name__ == "__main__":
    unittest.main()
