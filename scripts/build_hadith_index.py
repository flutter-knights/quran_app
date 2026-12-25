import json
import lzma
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/json/ahadith"
OUTPUT = SOURCE / "index.json"
BOOKS = [
    "sahih-bukhari",
    "sahih-muslim",
    "al-tirmidhi",
    "abu-dawood",
    "ibn-e-majah",
    "sunan-nasai",
    "mishkat",
]
GRADES = ["sahih", "hasan", "daeef"]


def numbers_of(key):
    return [int(part) for part in key.split(",")]


def packed(key):
    text = key.replace(" , ", "~").replace(", ", "+")
    if not re.fullmatch(r"\d+([+~]\d+)+", text):
        raise ValueError(key)
    return text


def ranges(keys):
    parts = []
    start = end = None

    def close():
        if start is not None:
            parts.append(str(start) if start == end else f"{start}-{end}")

    for key in keys:
        numbers = numbers_of(key)
        if len(numbers) > 1:
            close()
            start = end = None
            parts.append(packed(key))
        elif end is not None and numbers[0] == end + 1:
            end = numbers[0]
        else:
            close()
            start = end = numbers[0]
    close()
    return ",".join(parts)


def runs(entries):
    out = []
    for key, value in entries.items():
        kitab = int(value["c"])
        if not out or out[-1][0] != kitab:
            out.append((kitab, []))
        out[-1][1].append(key)
    return ";".join(f"{kitab}:{ranges(keys)}" for kitab, keys in out)


def build(slug):
    entries = json.loads(lzma.open(SOURCE / f"{slug}.json.xz").read())
    kutub = {}
    graded = {}
    for key, value in entries.items():
        grade = value["s"] if value["s"] in GRADES else "unknown"
        kutub.setdefault(int(value["c"]), Counter())[grade] += 1
        if grade != "sahih":
            graded.setdefault(grade, []).append(key)
    return {
        "count": len(entries),
        "kutub": {str(k): dict(sorted(kutub[k].items())) for k in sorted(kutub)},
        "order": runs(entries),
        "graded": {grade: ranges(keys) for grade, keys in sorted(graded.items())},
    }


index = {slug: build(slug) for slug in BOOKS}
OUTPUT.write_text(json.dumps(index, separators=(",", ":")) + "\n", encoding="utf-8")
for slug, book in index.items():
    print(slug, book["count"], len(book["kutub"]), "kutub")
print(OUTPUT.relative_to(ROOT), OUTPUT.stat().st_size, "bytes")
