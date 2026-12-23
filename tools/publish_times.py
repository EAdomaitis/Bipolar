#!/usr/bin/env python3
"""Puts a creator's best runs into the game, so everyone can race and watch them.

    python3 tools/publish_times.py                      SpankyMcCracken, from this computer's saved times
    python3 tools/publish_times.py minkyboodle FOLDER   MinkyBoodle, from a copied best_runs folder

Only faster runs replace published ones. The game ignores runs from an older version of a level.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAVED = Path.home() / "Library/Application Support/Godot/app_userdata/Bipolar/best_runs"
CREATORS = ["spankymccracken", "minkyboodle"]


def publish(who: str, source: Path, records: Path = ROOT / "data/records") -> int:
    count = 0
    for file in sorted(source.glob("*.json")):
        run = json.loads(file.read_text())
        target = records / who / file.name
        if target.exists():
            old = json.loads(target.read_text())
            if old["stamp"] == run["stamp"] and old["ticks"] <= run["ticks"]:
                continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(file.read_text())
        print(f"{file.stem}: {run['ticks'] / 60:.2f}")
        count += 1
    return count


if __name__ == "__main__":
    who = sys.argv[1] if len(sys.argv) > 1 else CREATORS[0]
    if who not in CREATORS:
        sys.exit("Choose one of: " + ", ".join(CREATORS))
    source = Path(sys.argv[2]) if len(sys.argv) > 2 else SAVED
    print(f"{publish(who, source)} new times for {who}")
