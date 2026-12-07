"""Exercise an isolated clipped clip and safe batch resume without Google."""

from contextlib import redirect_stderr, redirect_stdout
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import adjust
from kana_manifest import CATALOG, read_kana
import verify


class RecoveryTest(unittest.TestCase):
    def test_batch_writes_other_45_and_resumes_after_repair(self):
        clips = read_kana(CATALOG, require_full=True)
        good = adjust.wav_bytes(24000, [0] * 2400 + [2500] * 4800 + [0] * 3200)
        bad = adjust.wav_bytes(24000, [0] * 2400 + [2500] * 4800
                               + [32767] * 3 + [0] * 3200)
        with tempfile.TemporaryDirectory() as folder:
            raw, output = [Path(folder) / name for name in ("raw", "adjusted")]
            raw.mkdir()
            for _, filename in clips:
                (raw / filename).write_bytes(bad if filename == "ta.wav" else good)
            args = ["adjust", "--manifest", str(CATALOG), "--input", str(raw),
                    "--output", str(output), "--target-dbfs", "-20"]
            with patch.object(sys, "argv", args), redirect_stdout(io.StringIO()),                     redirect_stderr(io.StringIO()) as stderr:
                self.assertEqual(adjust.main(), 1)
            self.assertIn("た (", stderr.getvalue())
            self.assertIn("ta.wav", stderr.getvalue())
            self.assertIn("3 clipped PCM samples", stderr.getvalue())
            self.assertEqual(len(list(output.glob("*.wav"))), 45)
            self.assertEqual((raw / "ta.wav").read_bytes(), bad)
            approved = Path(folder) / "approved"
            approved.mkdir()
            for _, filename in clips:
                (approved / filename).write_bytes(good)
            args[args.index(str(raw))] = str(approved)
            with patch.object(sys, "argv", [*args, "--resume"]),                     redirect_stdout(io.StringIO()) as stdout:
                self.assertEqual(adjust.main(), 0)
            self.assertIn("1 written, 45 reused, 0 failed", stdout.getvalue())
            self.assertEqual(verify.verify(clips, approved, output, -45, -1)[1], [])
            self.assertEqual((raw / "ta.wav").read_bytes(), bad)
