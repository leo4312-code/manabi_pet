"""Create adjusted Japanese WAV candidates without rewriting any source file."""

import argparse
import io
import math
from pathlib import Path
from statistics import median
import struct
import sys
import wave

from compare import AUDIO, active_rms_dbfs, active_windows, read_pcm

from kana_manifest import read_kana

PILOT = Path(__file__).with_name("samples.json")
SLOW = AUDIO / "japanese_tts_08"
ADJUSTED = AUDIO / "japanese_tts_08_adjusted"


def adjust(samples, rate, *, target, peak_limit=-1, threshold=-45,
           leading_ms=25, trailing_ms=125, max_gain_db=12):
    active, _ = active_windows(samples, rate, threshold)
    rms = active_rms_dbfs(active)
    if rms is None:
        raise ValueError("No detectable voice; check the recording and threshold.")
    clipped = sum(value in (-32768, 32767) for value in samples)
    if clipped:
        raise ValueError(f"Input contains {clipped} clipped PCM samples; regenerate and verify it.")

    # Search again at a softer threshold and retain guard audio beyond it.
    # Quiet consonants, decay and the pauses between them stay in the core.
    quiet, _ = active_windows(samples, rate, threshold - 15)
    first = quiet[0][0]
    end = quiet[-1][0] + quiet[-1][1]
    left = max(0, first - round(rate * .020))
    right = min(len(samples), end + round(rate * .050))
    core = samples[left:right]

    peak = max(map(abs, samples))
    gain_db = min(target - rms, max_gain_db,
                  peak_limit - 20 * math.log10(peak / 32768))
    gain = 10 ** (gain_db / 20)

    # Fade only in verified quiet edge samples. Padding is digital silence.
    fade = max(1, round(rate * .003))
    front_fade = min(fade, first - left)
    back_fade = min(fade, right - end)
    processed = []
    for index, sample in enumerate(core):
        tail = len(core) - 1 - index
        weight = (index / front_fade if index < front_fade
                  else tail / back_fade if tail < back_fade else 1)
        processed.append(round(sample * gain * weight))

    front_pad = max(0, round(rate * leading_ms / 1000) - (active[0][0] - left))
    last = active[-1][0] + active[-1][1]
    back_pad = max(0, round(rate * trailing_ms / 1000) - (right - last))
    # A clip starting/ending abruptly above the quiet floor cannot be padded
    # safely without fading part of its voice. Keep that clip for manual review.
    quiet_amplitude = 32768 * 10 ** ((threshold - 15) / 20)
    if ((front_pad and not front_fade and abs(core[0]) > quiet_amplitude)
            or (back_pad and not back_fade and abs(core[-1]) > quiet_amplitude)):
        raise ValueError("Source has a voiced edge; inspect before adding silence.")
    return [0] * front_pad + processed + [0] * back_pad, gain_db


def wav_bytes(rate, samples):
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as output:
        output.setparams((1, 2, rate, 0, "NONE", ""))
        output.writeframes(struct.pack(f"<{len(samples)}h", *samples))
    return buffer.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--resume", action="store_true",
                        help="Reuse only outputs that match the current input and settings.")
    parser.add_argument("--manifest", type=Path, default=PILOT)
    parser.add_argument("--input", type=Path, default=SLOW)
    parser.add_argument("--output", type=Path, default=ADJUSTED)
    parser.add_argument("--english", type=Path, default=AUDIO / "english")
    parser.add_argument("--target-dbfs", type=float, help="Override the median English active RMS.")
    parser.add_argument("--offset-db", type=float, default=0, help="Shift the RMS target.")
    parser.add_argument("--max-gain-db", type=float, default=12)
    parser.add_argument("--peak-dbfs", type=float, default=-1)
    parser.add_argument("--threshold-dbfs", type=float, default=-45)
    parser.add_argument("--leading-ms", type=float, default=25)
    parser.add_argument("--trailing-ms", type=float, default=125)
    args = parser.parse_args()
    numeric = [args.offset_db, args.max_gain_db, args.peak_dbfs,
               args.threshold_dbfs, args.leading_ms, args.trailing_ms]
    if args.target_dbfs is not None:
        numeric.append(args.target_dbfs)
    if not all(map(math.isfinite, numeric)):
        parser.error("Settings must be finite.")
    if not (-120 <= args.threshold_dbfs < 0 and -120 <= args.peak_dbfs <= -.1
            and 0 <= args.max_gain_db <= 60
            and 0 <= args.leading_ms <= 5000 and 0 <= args.trailing_ms <= 5000):
        parser.error("Invalid threshold, peak, gain, or padding.")
    forbidden = {args.input.resolve(), args.english.resolve(),
                 (AUDIO / "japanese_tts").resolve(), (AUDIO / "hiragana").resolve(),
                 (AUDIO / "english").resolve()}
    if args.output.resolve() in forbidden:
        parser.error("Output must be separate from all source directories.")

    try:
        target = args.target_dbfs
        if target is None:
            reference = []
            for path in sorted(args.english.glob("*.wav")):
                rate, samples = read_pcm(path)
                windows, _ = active_windows(samples, rate, args.threshold_dbfs)
                rms = active_rms_dbfs(windows)
                if rms is not None:
                    reference.append(rms)
            if not reference:
                raise ValueError("No usable English reference WAVs.")
            target = median(reference)
        target += args.offset_db
        if not -120 <= target < 0:
            raise ValueError("RMS target with offset must be between -120 and 0 dBFS.")
        print(f"Active RMS target: {target:.2f} dBFS")

        clips = read_kana(args.manifest)
        args.output.mkdir(parents=True, exist_ok=True)
        written = reused = failed = 0
        for kana, name in clips:
            source = args.input / name
            path = args.output / name
            try:
                rate, samples = read_pcm(source)
                result, gain = adjust(
                    samples, rate, target=target, peak_limit=args.peak_dbfs,
                    threshold=args.threshold_dbfs, leading_ms=args.leading_ms,
                    trailing_ms=args.trailing_ms, max_gain_db=args.max_gain_db,
                )
                data = wav_bytes(rate, result)
                if args.resume and path.exists():
                    if path.read_bytes() != data:
                        raise FileExistsError(f"Output differs: {path}; use a new output directory.")
                    reused += 1
                    print(f"{name}: existing adjusted WAV matches")
                    continue
                with path.open("xb") as output:
                    output.write(data)
                written += 1
                print(f"{name}: applied {gain:+.2f} dB")
            except (OSError, EOFError, ValueError, wave.Error) as error:
                failed += 1
                print(f"{kana} ({source}): {error or type(error).__name__}", file=sys.stderr)
        print(f"{written} written, {reused} reused, {failed} failed")
        return 1 if failed else 0
    except (OSError, EOFError, ValueError, wave.Error) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
