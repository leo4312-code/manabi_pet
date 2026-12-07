"""Compare raw mono PCM16 Japanese and English WAVs locally."""

import argparse
import csv
import math
from pathlib import Path
import struct
import sys
import wave

ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / "assets/audio"
FIELDS = (
    "group", "file", "sample_rate_hz", "duration_ms", "peak_dbfs",
    "rms_dbfs", "active_rms_dbfs", "leading_silence_ms",
    "trailing_silence_ms", "internal_silence_ms", "clipped_samples",
)


def read_pcm(path):
    with wave.open(str(path), "rb") as audio:
        frames = audio.getnframes()
        rate = audio.getframerate()
        if audio.getnchannels() != 1 or audio.getsampwidth() != 2 or not frames:
            raise ValueError("Expected a nonempty mono PCM16 WAV.")
        raw = audio.readframes(frames)
    if len(raw) != 2 * frames:
        raise ValueError("Truncated WAV.")
    return rate, [value for (value,) in struct.iter_unpack("<h", raw)]


def active_windows(samples, rate, threshold):
    window = max(1, round(rate / 100))
    minimum = (32768 * 10 ** (threshold / 20)) ** 2
    active = []
    total_energy = 0
    for start in range(0, len(samples), window):
        chunk = samples[start:start + window]
        energy = sum(value * value for value in chunk)
        total_energy += energy
        if energy / len(chunk) >= minimum:
            active.append((start, len(chunk), energy))

    return active, total_energy


def active_rms_dbfs(windows):
    energy = sum(item[2] for item in windows)
    frames = sum(item[1] for item in windows)
    return 10 * math.log10(energy / frames / 32768**2) if energy else None


def measure(path, threshold):
    rate, samples = read_pcm(path)
    frames = len(samples)
    active, total_energy = active_windows(samples, rate, threshold)

    def millis(frame_count):
        return round(frame_count * 1000 / rate, 1)

    def dbfs(amplitude):
        return round(20 * math.log10(amplitude / 32768), 2) if amplitude else ""

    if active:
        first = active[0][0]
        end = active[-1][0] + active[-1][1]
        active_frames = sum(length for _, length, _ in active)
        active_rms = round(active_rms_dbfs(active), 2)
        leading, trailing = millis(first), millis(frames - end)
        internal = millis(end - first - active_frames)
    else:
        active_rms = leading = trailing = internal = ""

    return (
        rate, millis(frames), dbfs(max(map(abs, samples))),
        dbfs(math.sqrt(total_energy / frames)), active_rms,
        leading, trailing, internal,
        sum(value in (-32768, 32767) for value in samples),
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--candidate", type=Path, default=AUDIO / "japanese_tts")
    parser.add_argument("--slow", type=Path, help="Condition B: 0.8x originals.")
    parser.add_argument("--adjusted", type=Path, help="Condition C: adjusted 0.8x files.")
    parser.add_argument("--legacy", type=Path, default=AUDIO / "hiragana")
    parser.add_argument("--english", type=Path, default=AUDIO / "english")
    parser.add_argument("--output", type=Path, help="Write the comparison as a CSV file.")
    parser.add_argument("--threshold-dbfs", type=float, default=-45)
    args = parser.parse_args()
    if not math.isfinite(args.threshold_dbfs) or not -120 <= args.threshold_dbfs < 0:
        parser.error("--threshold-dbfs must be between -120 and 0 dBFS (excluding 0).")

    candidates = sorted(args.candidate.glob("*.wav"))
    expected = {f"{letter}.wav" for letter in "aiueo"}
    names = expected | {path.name for path in candidates}
    english = sorted(args.english.glob("*.wav"))
    failed = not english
    if not english:
        print(f"No English WAVs in {args.english}", file=sys.stderr)
    groups = [("A_ja_0.9_raw", [args.candidate / name for name in sorted(names)])]
    if args.slow is not None:
        groups.append(("B_ja_0.8_raw", [args.slow / name for name in sorted(names)]))
    if args.adjusted is not None:
        groups.append(("C_ja_0.8_adjusted", [args.adjusted / name for name in sorted(names)]))
    groups.extend((
        ("original_japanese", [args.legacy / name for name in sorted(names)]),
        ("english_tts", english),
    ))
    rows = []
    for group, paths in groups:
        for path in paths:
            try:
                metrics = measure(path, args.threshold_dbfs)
                rows.append((group, path.name, *metrics))
                if group == "C_ja_0.8_adjusted" and metrics[-1]:
                    print(f"{group}/{path.name}: clipped samples", file=sys.stderr)
                    failed = True
            except (OSError, EOFError, ValueError, wave.Error) as error:
                print(f"{group}/{path.name}: {error}", file=sys.stderr)
                failed = True
    if args.output:
        with args.output.open("w", newline="", encoding="utf-8-sig") as report:
            writer = csv.writer(report)
            writer.writerow(FIELDS)
            writer.writerows(rows)
    else:
        writer = csv.writer(sys.stdout)
        writer.writerow(FIELDS)
        writer.writerows(rows)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
