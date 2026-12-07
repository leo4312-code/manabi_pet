"""Local filename and coverage checks shared by the kana adjustment tools."""

import json
from pathlib import Path
import re

CATALOG = Path(__file__).with_name("catalog.json")
KANA = "あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわをん"


def read_kana(path, *, require_full=False):
    entries = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(entries, list) or not entries:
        raise ValueError("Expected a nonempty kana manifest list.")
    names, letters = set(), set()
    clips = []
    for entry in entries:
        if not isinstance(entry, dict):
            raise ValueError("Expected an object in the kana manifest.")
        clip_id, kana = entry.get("id"), entry.get("text")
        if (entry.get("kind") != "kana" or not isinstance(clip_id, str)
                or not re.fullmatch(r"[a-z][a-z0-9_]*", clip_id)
                or not isinstance(kana, str) or len(kana) != 1 or kana not in KANA
                or clip_id in names or kana in letters):
            raise ValueError(f"Invalid or duplicate kana entry: {clip_id!r}, {kana!r}")
        names.add(clip_id)
        letters.add(kana)
        clips.append((kana, f"{clip_id}.wav"))
    if require_full and letters != set(KANA):
        missing = "".join(kana for kana in KANA if kana not in letters)
        raise ValueError(f"Expected all 46 basic kana. Missing: {missing}")
    return clips
