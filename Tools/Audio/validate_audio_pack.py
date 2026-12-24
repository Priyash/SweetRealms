#!/usr/bin/env python3
"""Checks that every sound the game asks for is in the app, in the format its player needs.

The list of effects is read from SoundDesign.swift, so a new sound cannot be forgotten.
"""
from __future__ import annotations

import argparse
import array
import json
import math
import re
import subprocess
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RATE = 44100
LOOPS = {"home_theme": 90, "emerald_theme": 90, "crystal_theme": 90, "celestial_theme": 90,
         "emerald_ambience": 30, "crystal_ambience": 30, "celestial_ambience": 30, "atlas_ambience": 30}
# Touch and match sounds must be heard with the finger, not after it.
INSTANT = {"tap", "pick", "swap", "match_3", "match_4", "match_5", "blocker_hit", "ice_break", "invalid_move"}


def effect_names(source: Path) -> set[str]:
    body = source.read_text().split("enum GameAudioEvent", 1)[1].split("\n}", 1)[0]
    names: set[str] = set()
    for line in body.splitlines():
        if line.strip().startswith("case "):
            for item in line.strip()[5:].split(","):
                found = re.match(r'\s*(\w+)(?:\s*=\s*"([^"]+)")?', item)
                names.add(found.group(2) or found.group(1))
    return names


def check_effect(path: Path) -> list[str]:
    try:
        with wave.open(str(path), "rb") as clip:
            shape = (clip.getnchannels(), clip.getsampwidth(), clip.getframerate())
            samples = array.array("h", clip.readframes(clip.getnframes()))
    except (OSError, wave.Error, EOFError) as problem:
        return [f"cannot be read ({problem})"]
    if shape != (1, 2, RATE):
        return [f"must be mono, 16-bit, {RATE} Hz, found {shape}"]
    errors = []
    seconds = len(samples) / RATE
    peak = max((abs(v) for v in samples), default=0)
    if not 0.1 <= seconds <= 6:
        errors.append(f"lasts {seconds:.2f} s")
    if peak < 4000:
        errors.append("is almost silent")
    if sum(1 for v in samples if abs(v) >= 32760):
        errors.append("clips")
    if peak and path.stem in INSTANT:
        start = next(i for i, v in enumerate(samples) if abs(v) > peak * 0.1) / RATE
        if start > 0.03:
            errors.append(f"starts {start * 1000:.0f} ms late")
    if max((abs(v) for v in samples[-44:]), default=0) > 700:
        errors.append("ends with a click")
    return errors


def check_loop(path: Path, shortest: float) -> list[str]:
    try:
        done = subprocess.run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", str(path)], check=True, capture_output=True, text=True)
        found = json.loads(done.stdout)
    except (OSError, subprocess.CalledProcessError, json.JSONDecodeError) as problem:
        return [f"cannot be read ({problem})"]
    streams = [s for s in found.get("streams", []) if s.get("codec_type") == "audio"]
    if len(streams) != 1:
        return [f"has {len(streams)} audio streams"]
    sound, errors = streams[0], []
    if (sound.get("codec_name"), int(sound.get("channels", 0)), int(sound.get("sample_rate", 0))) != ("aac", 2, RATE):
        errors.append("must be stereo AAC at 44.1 kHz")
    seconds = float(sound.get("duration") or found.get("format", {}).get("duration") or 0)
    if not math.isfinite(seconds) or seconds < shortest:
        errors.append(f"is only {seconds:.1f} s long")
    return errors


def check_pack(folder: Path, effects: set[str]) -> list[str]:
    problems = []
    for name in sorted(effects):
        path = folder / f"{name}.wav"
        problems += [f"{name}: {e}" for e in (check_effect(path) if path.is_file() else ["missing"])]
    for name, shortest in LOOPS.items():
        path = folder / f"{name}.m4a"
        problems += [f"{name}: {e}" for e in (check_loop(path, shortest) if path.is_file() else ["missing"])]
    known = {f"{n}.wav" for n in effects} | {f"{n}.m4a" for n in LOOPS}
    problems += [f"{p.name}: nothing in the game plays it" for p in sorted(folder.glob("*")) if p.name not in known]
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--audio-dir", type=Path, default=ROOT / "SweetRealms" / "Audio")
    folder = parser.parse_args().audio_dir
    effects = effect_names(ROOT / "SweetRealms" / "SoundDesign.swift")
    problems = check_pack(folder, effects)
    for problem in problems:
        print("FAIL", problem)
    print(f"{'BLOCKED' if problems else 'PASS'}: {len(effects)} effects and {len(LOOPS)} loops checked")
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
