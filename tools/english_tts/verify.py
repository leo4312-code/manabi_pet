"""Validate all 66 local English learning WAV files without network access."""

import argparse
from collections import Counter
from pathlib import Path
from string import ascii_uppercase
import sys
import wave

from generate import ASSET_DIR, read_manifest, validate_wav

CATALOG = Path(__file__).with_name("catalog.json")


def verify(manifest, output):
    items = read_manifest(manifest)
    letters = [item["text"] for item in items if item.get("level") == 1]
    if (Counter(item.get("level") for item in items) != {1: 26, 2: 20, 3: 20}
            or sorted(letters) != list(ascii_uppercase)
            or any((item["kind"] == "letter") != (item["level"] == 1)
                   for item in items)
            or len({item["text"] for item in items}) != 66):
        raise ValueError("Expected LV1 A–Z, LV2 20 words and LV3 20 words.")

    problems = []
    expected = {f"{item['id']}.wav" for item in items}
    for name in sorted(expected):
        path = output / name
        try:
            validate_wav(path.read_bytes())
        except FileNotFoundError:
            problems.append(f"MISSING {name}")
        except (OSError, EOFError, ValueError, wave.Error) as error:
            problems.append(f"INVALID {name}: {error}")

    for problem in problems:
        print(problem, file=sys.stderr)
    for name in sorted({p.name for p in output.glob("*.wav")} - expected):
        print(f"UNLISTED {name}", file=sys.stderr)
    print(f"{len(expected) - len(problems)}/{len(expected)} WAV files valid")
    return not problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=CATALOG)
    parser.add_argument("--output", type=Path, default=ASSET_DIR)
    args = parser.parse_args()
    try:
        return 0 if verify(args.manifest, args.output) else 1
    except (OSError, ValueError) as error:
        print(f"Verification failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
