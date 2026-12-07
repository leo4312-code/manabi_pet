"""Offline tests for the Japanese PCM adjustment."""

from pathlib import Path
import tempfile
import unittest

from adjust import adjust, wav_bytes
from compare import measure, read_pcm


class QualityTest(unittest.TestCase):
    RATE = 1000  # One sample equals one millisecond in these fixtures.

    def test_padding_and_internal_pause(self):
        samples = [0] * 200 + [1000] * 30 + [0] * 20 + [1000] * 30 + [0] * 300
        adjusted, gain = adjust(samples, self.RATE, target=-30.3089987)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "sample.wav"
            path.write_bytes(wav_bytes(self.RATE, adjusted))
            rate, reread = read_pcm(path)
            self.assertEqual(rate, self.RATE)
            self.assertEqual(reread, adjusted)
            self.assertEqual(measure(path, -45)[5:8], (20.0, 120.0, 10.0))
        self.assertAlmostEqual(gain, 0, places=5)
        self.assertEqual(adjusted, [0] * 25 + [1000] * 30 + [0] * 20
                         + [1000] * 30 + [0] * 125)

    def test_quiet_tail_is_retained(self):
        samples = [0] * 100 + [1000] * 30 + [50] * 100 + [0] * 250
        adjusted, _ = adjust(samples, self.RATE, target=-30.3089987)
        nonzero = [value for value in adjusted if value != 0]
        self.assertEqual(nonzero[-100:], [50] * 100)
        self.assertEqual(adjusted[0], 0)
        self.assertEqual(adjusted[-1], 0)

    def test_peak_limits_uniform_gain_without_clipping(self):
        samples = [0] * 30 + [1000] * 20 + [30000] + [0] * 90
        adjusted, gain = adjust(samples, self.RATE, target=-3, peak_limit=-1)
        self.assertLess(gain, 0)
        self.assertLessEqual(max(map(abs, adjusted)), 29205)
        self.assertEqual(adjusted.count(round(1000 * 10 ** (gain / 20))), 20)

    def test_rejects_missing_voice_and_clipped_input(self):
        with self.assertRaisesRegex(ValueError, "No detectable voice"):
            adjust([0] * 100, self.RATE, target=-24)
        with self.assertRaisesRegex(ValueError, "clipped"):
            adjust([32767] * 100, self.RATE, target=-24)

    def test_abrupt_edges_are_not_padded_over_speech(self):
        with self.assertRaisesRegex(ValueError, "voiced edge"):
            adjust([1000] * 100 + [0] * 100, self.RATE, target=-25)

    def test_configurable_gain_and_zero_padding(self):
        samples = [0] * 100 + [1000] * 20 + [0] * 100
        adjusted, gain = adjust(samples, self.RATE, target=-16,
                                leading_ms=0, trailing_ms=0, max_gain_db=3)
        self.assertEqual(gain, 3)
        self.assertEqual(max(adjusted), round(1000 * 10 ** (3 / 20)))


if __name__ == "__main__":
    unittest.main()
