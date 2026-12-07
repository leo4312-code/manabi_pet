"""Verify the 46 raw and adjusted kana WAVs without network access."""

import argparse
import csv
import math
from pathlib import Path
import sys
import wave

from compare import AUDIO, FIELDS, measure
from kana_manifest import CATALOG, read_kana

RAW = AUDIO / "japanese_tts_08_full"
ADJUSTED = AUDIO / "japanese_tts_08_full_adjusted"


def verify(clips, raw, adjusted, threshold, peak_limit):
    rows, errors = [], []
    for kana, filename in clips:
        rates = {}
        groups = [("raw", raw)]
        if adjusted is not None:
            groups.append(("adjusted", adjusted))
        for group, directory in groups:
            prefix = f"{group}/{filename} ({kana})"
            try:
                result = measure(directory / filename, threshold)
            except FileNotFoundError:
                errors.append(f"{prefix}: missing WAV")
                continue
            except (OSError, EOFError, ValueError, wave.Error) as error:
                errors.append(f"{prefix}: unreadable WAV ({error or type(error).__name__})")
                continue
            rate, _, peak, _, active_rms, *_, clipped = result
            rates[group] = rate
            rows.append((kana, group, filename, *result))
            if active_rms == "":
                errors.append(f"{prefix}: no detectable voice")
            if clipped:
                errors.append(f"{prefix}: {clipped} clipped samples")
            if group == "adjusted" and peak != "" and peak > peak_limit + 0.005:
                errors.append(f"{prefix}: peak {peak:.2f} dBFS exceeds {peak_limit:.2f}")
        if len(rates) == 2 and rates["raw"] != rates["adjusted"]:
            errors.append(f"{filename} ({kana}): sample rate changed")
    return rows, errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=CATALOG)
    parser.add_argument("--raw", type=Path, default=RAW)
    parser.add_argument("--adjusted", type=Path, default=ADJUSTED)
    parser.add_argument("--raw-only", action="store_true",
                        help="Verify source WAVs before adjustment.")
    parser.add_argument("--clip", action="append", metavar="ID",
                        help="Verify only the selected manifest ID; repeat for more clips.")
    parser.add_argument("--output", type=Path, help="Write the metrics to a CSV.")
    parser.add_argument("--threshold-dbfs", type=float, default=-45)
    parser.add_argument("--peak-dbfs", type=float, default=-1)
    args = parser.parse_args()
    if not (math.isfinite(args.threshold_dbfs) and -120 <= args.threshold_dbfs < 0
            and math.isfinite(args.peak_dbfs) and -120 <= args.peak_dbfs <= -.1):
        parser.error("Invalid threshold or peak limit.")
    if not args.raw_only and args.raw.resolve() == args.adjusted.resolve():
        parser.error("Specify separate raw and adjusted directories.")
    try:
        clips = read_kana(args.manifest, require_full=True)
        if args.clip:
            selected = {f"{clip}.wav" for clip in args.clip}
            if selected - {name for _, name in clips}:
                parser.error("Unknown clip ID in --clip.")
            clips = [(kana, name) for kana, name in clips if name in selected]
        rows, errors = verify(clips, args.raw, None if args.raw_only else args.adjusted,
                              args.threshold_dbfs, args.peak_dbfs)
        if args.output:
            with args.output.open("w", encoding="utf-8-sig", newline="") as output:
                writer = csv.writer(output)
                writer.writerow(("kana", *FIELDS))
                writer.writerows(rows)
    except (OSError, ValueError) as error:
        print(f"Verification failed: {error}", file=sys.stderr)
        return 1
    for error in errors:
        print(error, file=sys.stderr)
    if errors:
        print(f"{len(rows)}/{(1 if args.raw_only else 2) * len(clips)} WAV files measured; "
              f"{len(errors)} validation errors", file=sys.stderr)
        return 1
    print(f"{len(clips)}/{len(clips)} kana verified ({len(rows)} WAV files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
