#!/usr/bin/env python3
"""Generate the original, deterministic SweetRealms audio pack using only Python stdlib.

These are original synthesized production-development cues, not third-party samples.
Run before XcodeGen so the WAV files are included in the app's Audio resource group.
"""
from __future__ import annotations
import math
import os
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "SweetRealms" / "Audio"
TAU = 2.0 * math.pi

def write_wav(name: str, samples: list[float]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max(1e-9, max(abs(x) for x in samples))
    scale = min(0.88 / peak, 1.0)
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        frames = bytearray()
        for value in samples:
            sample = int(max(-1.0, min(1.0, value * scale)) * 32767)
            frames.extend(struct.pack("<h", sample))
        wav.writeframes(frames)

def envelope(t: float, duration: float, attack: float = .025, release: float = .45) -> float:
    a = min(1.0, t / max(.001, attack))
    r = min(1.0, max(0.0, (duration - t) / max(.001, release)))
    return a * r

def synth_theme(name: str, root: float, color: float, lift: float, duration: float) -> None:
    count = int(RATE * duration)
    notes = [root, root * 1.25, root * 1.5, root * 1.875]
    bass = [root / 2, root * .625, root * .75, root * .9375]
    samples = [0.0] * count
    for i in range(count):
        t = i / RATE
        section = int(t // 24) % 7
        scale = (1.0, 1.122, 1.189, 1.335, 1.498, 1.587, 1.782)[section]
        chord = int(t // 6) % 4
        phase = t % 6
        fade = min(1.0, phase / .55, (6.0 - phase) / .7)
        value = 0.0
        # Warm sustained harmonic bed; the harmony changes every 24 seconds.
        for j, frequency in enumerate(notes):
            shifted = frequency * scale
            value += .052 * math.sin(TAU * shifted * t + j * .31)
            value += .014 * math.sin(TAU * shifted * 2.0 * t + j * .13)
        value += .095 * fade * math.sin(TAU * bass[chord] * scale * t)
        # A gently changing arpeggio adds movement across the full-length cue.
        beat = .5 if section % 2 == 0 else .375
        step = int(t / beat)
        local = t - step * beat
        sequence = (0, 1, 2, 3, 2, 1, 3, 2) if section % 3 else (0, 2, 1, 3, 2, 3, 1, 2)
        frequency = notes[sequence[step % len(sequence)]] * scale
        pluck = math.exp(-local * (5.0 + color * 2.0)) * (1.0 - math.exp(-local * 70.0))
        value += lift * .18 * pluck * (
            math.sin(TAU * frequency * local) + .25 * math.sin(TAU * frequency * 2.01 * local)
        )
        # A higher counter-melody enters every other section.
        if section in (1, 3, 5):
            counter = notes[(step + section) % 4] * scale * 2.0
            value += .018 * math.sin(TAU * counter * t) * (0.5 + 0.5 * math.sin(TAU * t / 3.5))
        value += .012 * math.sin(TAU * notes[2] * scale * 3.0 * t) * (.5 + .5 * math.sin(TAU * t / 8.0))
        # Fade the loop edges enough to avoid clicks on repeat.
        edge = min(1.0, t / .18, (duration - t) / .18)
        samples[i] = math.tanh(value * 1.45) * .72 * max(0.0, edge)
    write_wav(name, samples)

def synth_ambience(name: str, seed: int, tint: float) -> None:
    duration = 20.0
    count = int(RATE * duration)
    rng = random.Random(seed)
    noise = [rng.uniform(-1, 1) for _ in range(count)]
    smooth = 0.0
    samples = []
    for i, raw in enumerate(noise):
        t = i / RATE
        smooth = smooth * .985 + raw * .015
        drone = .025 * math.sin(TAU * (110 + tint * 55) * t)
        sparkle = .012 * math.sin(TAU * (880 + tint * 330) * t) * (.5 + .5 * math.sin(TAU * t / 5))
        water = .025 * smooth * (.6 + .4 * math.sin(TAU * t / 13))
        edge = min(1.0, t / .04, (duration - t) / .04)
        samples.append((drone + sparkle + water) * max(0.0, edge))
    write_wav(name, samples)

def synth_sfx(name: str, duration: float, tones: list[tuple[float, float, float]], noise: float = 0.0, decay: float = 5.0) -> None:
    count = int(RATE * duration)
    rng = random.Random(sum(ord(c) for c in name))
    previous = 0.0
    samples = []
    for i in range(count):
        t = i / RATE
        value = 0.0
        for frequency, amplitude, sweep in tones:
            value += amplitude * math.sin(TAU * (frequency * t + .5 * sweep * t * t)) * math.exp(-t * decay)
        raw = rng.uniform(-1, 1)
        high = raw - previous
        previous = raw
        value += noise * high * math.exp(-t * decay * 1.4)
        samples.append(math.tanh(value * 1.8) * .82)
    write_wav(name, samples)

def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Evolving 24-second harmony sections form three full-length realm scores.
    synth_theme("emerald_theme", 261.63, .20, .42, 168.0)
    synth_theme("crystal_theme", 293.66, .25, .50, 172.0)
    synth_theme("celestial_theme", 220.00, .30, .58, 186.0)
    synth_ambience("emerald_ambience", 11, .2)
    synth_ambience("crystal_ambience", 23, .7)
    synth_ambience("celestial_ambience", 37, 1.1)
    synth_ambience("atlas_ambience", 47, .5)
    cues = {
        "swap": (.34, [(880,.35,-900),(1320,.18,-1200)], .015, 12),
        "invalid_move": (.22, [(220,.30,-80),(165,.16,-50)], .03, 14),
        "match_3": (.62, [(659,.24,200),(880,.22,350),(1318,.12,500)], .005, 5),
        "match_4": (.78, [(659,.22,250),(880,.22,400),(1174,.18,600),(1568,.12,800)], .005, 4),
        "match_5": (1.0, [(784,.22,300),(988,.22,500),(1318,.20,700),(1760,.14,900)], .008, 3.6),
        "cascade": (.8, [(440,.20,900),(660,.20,1200),(990,.15,1600)], .015, 4),
        "blocker_hit": (.32, [(180,.25,-200),(520,.12,400)], .08, 10),
        "blocker_break": (.75, [(880,.20,600),(1320,.20,1000),(1760,.12,1300)], .05, 5),
        "hammer": (.5, [(180,.32,500),(740,.16,700)], .07, 9),
        "prism": (.95, [(440,.16,900),(660,.16,1100),(880,.16,1400),(1320,.12,1800)], .01, 3),
        "wrapped_jewel": (.88, [(392,.22,240),(587,.20,420),(784,.16,650),(1174,.12,850)], .035, 3.4),
        "surge": (1.40, [(262,.16,524),(330,.16,660),(392,.18,784),(524,.18,1048),(660,.16,1320),(1048,.12,2096)], .020, 2.2),
        "overdrive": (1.25, [(196,.18,320),(392,.18,520),(587,.20,760),(784,.18,980),(1174,.16,1280),(1568,.12,1600)], .025, 2.6),
        "shuffle": (.72, [(520,.16,-300),(780,.16,400),(1040,.12,800)], .01, 4),
        "victory": (1.5, [(523,.20,0),(659,.20,0),(784,.20,0),(1046,.20,0)], .005, 2.4),
        "defeat": (1.0, [(392,.20,-100),(330,.16,-100),(262,.12,-100)], .01, 3),
        "reward": (.85, [(880,.20,500),(1174,.18,700),(1568,.14,900)], .002, 4),
        "level_select": (.28, [(740,.20,250),(1108,.12,350)], .003, 8),
        "level_launch": (.55, [(440,.18,500),(660,.18,700),(880,.12,900)], .004, 5),
        "star_award": (.9, [(784,.18,300),(1174,.18,600),(1568,.16,900)], .002, 3),
        "restoration": (1.4, [(392,.16,250),(523,.18,350),(784,.18,500),(1046,.12,700)], .002, 2.5),
        "chapter_transition": (1.8, [(330,.14,100),(440,.16,250),(659,.18,450),(880,.18,650),(1320,.12,850)], .002, 2.2),
    }
    for name, (duration, tones, noise, decay) in cues.items():
        synth_sfx(name, duration, tones, noise, decay)
    print(f"Generated {len(cues) + 7} original SweetRealms audio files in {OUT}")

if __name__ == "__main__":
    main()
