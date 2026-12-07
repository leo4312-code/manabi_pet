"""Offline coverage and QA checks for the full kana pilot."""

import json
from pathlib import Path
import tempfile
import unittest

from adjust import adjust, wav_bytes
from compare import AUDIO
from kana_manifest import CATALOG, KANA, read_kana
from verify import verify


class FullCatalogTest(unittest.TestCase):
    def test_catalog_matches_the_existing_46_filenames(self):
        clips = read_kana(CATALOG, require_full=True)
        self.assertEqual("".join(kana for kana, _ in clips), KANA)
        self.assertEqual({name for _, name in clips},
                         {path.name for path in (AUDIO / "hiragana").glob("*.wav")})
        filenames = dict(clips)
        self.assertEqual([filenames[kana] for kana in "しちつふをん"],
                         ["shi.wav", "chi.wav", "tsu.wav", "fu.wav", "wo.wav", "n.wav"])

    def test_catalog_rejects_missing_or_unexpected_characters(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "catalog.json"
            path.write_text('[{"id": "a", "kind": "kana", "text": "あ"}]',
                            encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Missing"):
                read_kana(path, require_full=True)
            path.write_text(json.dumps([{"id": "ga", "kind": "kana", "text": "が"}]),
                            encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Invalid"):
                read_kana(path)

    def test_verification_reports_each_failure_and_does_not_change_inputs(self):
        clips = read_kana(CATALOG, require_full=True)
        rate = 24000
        samples = [0] * 2400 + [1400] * 4800 + [0] * 4800
        original = wav_bytes(rate, samples)
        adjusted, _ = adjust(samples, rate, target=-20)
        processed = wav_bytes(rate, adjusted)
        with tempfile.TemporaryDirectory() as directory:
            raw, output = [Path(directory) / child for child in ("raw", "adjusted")]
            raw.mkdir()
            output.mkdir()
            for _, filename in clips:
                (raw / filename).write_bytes(original)
                (output / filename).write_bytes(processed)
            rows, errors = verify(clips, raw, output, -45, -1)
            self.assertEqual(len(rows), 92)
            self.assertEqual(errors, [])
            self.assertEqual((raw / "a.wav").read_bytes(), original)
            (output / "shi.wav").unlink()
            (output / "chi.wav").write_bytes(b"bad header")
            (output / "tsu.wav").write_bytes(wav_bytes(rate, [0] * 50))
            (output / "fu.wav").write_bytes(wav_bytes(rate, [32767] * 50))
            (output / "wo.wav").write_bytes(wav_bytes(16000, adjusted))
            _, errors = verify(clips, raw, output, -45, -1)
            for filename, reason in [
                ("shi.wav", "missing WAV"), ("chi.wav", "unreadable WAV"),
                ("tsu.wav", "no detectable voice"), ("fu.wav", "clipped samples"),
                ("fu.wav", "exceeds"), ("wo.wav", "sample rate changed"),
            ]:
                self.assertTrue(any(filename in error and reason in error for error in errors),
                                errors)
