#!/usr/bin/env python3
"""Composes and renders the whole Sweet Realms sound pack: music, ambience and effects.

Everything is synthesised here from written notes. No recording, sample or third-party sound is used.
The result is the same on every run.

    pip install numpy scipy        # and ffmpeg on the path
    python3 Tools/Audio/compose_audio.py [name ...]

Music and ambience are stereo AAC. Effects are mono 16-bit WAV, so they start on the exact frame
they are asked for: compressed clips begin with a few hundredths of a second of encoder silence.
"""
from __future__ import annotations

import subprocess
import sys
import tempfile
import wave
import zlib
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "SweetRealms" / "Audio"
TAU = 2 * np.pi


def seed(name: str) -> np.random.Generator:
    return np.random.default_rng(zlib.crc32(name.encode()))


def clock(seconds: float) -> np.ndarray:
    return np.arange(max(1, int(RATE * seconds))) / RATE


def hz(note: float) -> float:
    return 440.0 * 2 ** ((note - 69) / 12)


def band(x: np.ndarray, low: float | None, high: float | None, order: int = 2) -> np.ndarray:
    if low and high:
        sos = butter(order, [low, high], "band", fs=RATE, output="sos")
    elif low:
        sos = butter(order, low, "high", fs=RATE, output="sos")
    else:
        sos = butter(order, high, "low", fs=RATE, output="sos")
    return sosfilt(sos, x, axis=0)


# ---------------------------------------------------------------- instruments

def harp(note: float, length: float, rng, bright: float = 0.5) -> np.ndarray:
    """A plucked string: a short noise burst going round a tuned delay line."""
    f, t = hz(note), clock(length)
    period = RATE / f
    whole = int(period - 0.5)
    part = period - 0.5 - whole
    burst = rng.uniform(-1, 1, whole)
    burst = np.convolve(burst, np.ones(3) / 3 if bright < 0.6 else [0.25, 0.5, 0.25], "same")
    pick = max(1, whole // 7)
    burst = burst - np.roll(burst, pick) * 0.7
    x = np.zeros(len(t))
    n = min(whole, len(x))
    x[:n] = burst[:n]
    keep = 0.5 ** (1 / (f * (1.9 - 0.012 * (note - 48)))) if note < 96 else 0.985
    a = np.zeros(whole + 3)
    a[0] = 1
    mix = np.convolve([0.5, 0.5], [1 - part, part]) * keep
    a[whole:whole + 3] -= mix
    y = lfilter([1.0], a, x)
    y = band(y, max(40, f * 0.55), None, 1)
    y *= np.minimum(1, (length - t) / 0.06)
    return y / (np.max(np.abs(y)) + 1e-9)


def bell(note: float, length: float, shine: float = 1.0) -> np.ndarray:
    """Celesta: a felt hammer on a small metal bar."""
    f, t = hz(note), clock(length)
    y = np.sin(TAU * f * t) * np.exp(-t * 3.0)
    y += 0.36 * shine * np.sin(TAU * f * 3.984 * t) * np.exp(-t * 9)
    y += 0.12 * shine * np.sin(TAU * f * 9.1 * t) * np.exp(-t * 22) * (f * 9.1 < 18000)
    y += 0.22 * np.sin(TAU * f * 2.001 * t) * np.exp(-t * 5)
    return y * np.minimum(1, t / 0.0015) * np.minimum(1, (length - t) / 0.03)


def strings(note: float, length: float, rng, warmth: float = 1.0) -> np.ndarray:
    """A small section: seven players who never quite agree."""
    f, t = hz(note), clock(length + 0.9)
    left, right = np.zeros(len(t)), np.zeros(len(t))
    for player in range(7):
        cents = rng.normal(0, 5)
        sway = 0.0022 * np.sin(TAU * rng.uniform(4.6, 5.8) * t + rng.uniform(0, 6)) * np.minimum(1, t / 0.8)
        phase = TAU * np.cumsum(f * 2 ** (cents / 1200) * (1 + sway)) / RATE + rng.uniform(0, 6)
        voice = np.zeros(len(t))
        for k in range(1, 13):
            if f * k > 9000:
                break
            voice += np.sin(k * phase) / k * np.exp(-((f * k) / (2300 * warmth)) ** 1.2)
        place = player / 6
        left += voice * np.cos(place * np.pi / 2)
        right += voice * np.sin(place * np.pi / 2)
    swell = np.minimum(1, t / 0.42) ** 1.4 * np.clip((length + 0.9 - t) / 0.9, 0, 1) ** 1.5
    return np.stack([left, right], 1) * swell[:, None] / 5


def flute(note: float, length: float, rng) -> np.ndarray:
    f, t = hz(note), clock(length + 0.12)
    vibrato = 0.0045 * np.sin(TAU * 5.1 * t) * np.clip((t - 0.22) / 0.4, 0, 1)
    scoop = -0.012 * np.exp(-t * 32)
    phase = TAU * np.cumsum(f * (1 + vibrato + scoop)) / RATE
    y = np.sin(phase) + 0.30 * np.sin(2 * phase + 0.4) + 0.10 * np.sin(3 * phase) + 0.03 * np.sin(4 * phase)
    breath = band(rng.normal(0, 1, len(t)), f * 0.8, min(16000, f * 3.2), 1)
    y += breath * (0.055 + 0.20 * np.exp(-t * 26))
    shape = np.minimum(1, t / 0.045) * np.clip((length + 0.12 - t) / 0.12, 0, 1)
    return y * shape * (0.86 + 0.14 * np.sin(np.pi * np.clip(t / length, 0, 1)))


def bass(note: float, length: float) -> np.ndarray:
    f, t = hz(note), clock(length)
    y = np.sin(TAU * f * t) + 0.60 * np.sin(TAU * 2 * f * t) * np.exp(-t * 1.5) + 0.34 * np.sin(TAU * 3 * f * t) * np.exp(-t * 3)
    return y * np.minimum(1, t / 0.006) * np.exp(-t * 1.7) * np.clip((length - t) / 0.05, 0, 1)


def shaker(rng, length: float = 0.09) -> np.ndarray:
    t = clock(length)
    return band(rng.normal(0, 1, len(t)), 5200, 13000) * np.minimum(1, t / 0.012) * np.exp(-t * 46)


def drum(note: float, length: float, rng, skin: float = 0.12) -> np.ndarray:
    t = clock(length)
    f = hz(note)
    y = np.sin(TAU * (f * t + f * 0.9 * (1 - np.exp(-t * 38)) / 38)) * np.exp(-t * 7.5)
    return y + skin * band(rng.normal(0, 1, len(t)), 300, 3200) * np.exp(-t * 60)


# ---------------------------------------------------------------- the desk

class Desk:
    """A stereo mix with one shared hall. With `loops`, whatever rings past the end is carried to the start."""

    def __init__(self, seconds: float, loops: bool, name: str, hall: float = 2.4, damp: float = 5200):
        self.length, self.loops, self.rng = int(RATE * seconds), loops, seed(name)
        self.dry = np.zeros((self.length + RATE * 6, 2))
        self.send = np.zeros_like(self.dry)
        t = clock(hall * 1.4)
        ir = self.rng.normal(0, 1, (len(t), 2)) * np.exp(-t * 6.9 / hall)[:, None]
        ir = 0.45 * band(ir, 180, damp) + 0.55 * band(ir, 180, damp * 0.42)
        ir[: int(0.013 * RATE)] *= 0.12
        self.ir = ir / np.sqrt((ir ** 2).sum(0))

    def add(self, sound: np.ndarray, at: float, gain: float = 1, pan: float = 0, wet: float = 0.25) -> None:
        if sound.ndim == 1:
            angle = (pan + 1) * np.pi / 4
            sound = sound[:, None] * np.array([np.cos(angle), np.sin(angle)]) * 1.2
        first = max(0, int(at * RATE))
        last = min(len(self.dry), first + len(sound))
        if last > first:
            part = sound[: last - first] * gain
            self.dry[first:last] += part
            self.send[first:last] += part * wet

    def master(self, loudness: float, ceiling: float = 0.84) -> np.ndarray:
        hall = np.stack([fftconvolve(self.send[:, c], self.ir[:, c])[: len(self.dry)] for c in (0, 1)], 1)
        mix = band(self.dry + hall * 0.9, 32, None)
        if self.loops:
            tail = mix[self.length:]
            mix = mix[: self.length].copy()
            mix[: len(tail)] += tail
            edge = np.minimum(1, np.minimum(np.arange(self.length), np.arange(self.length)[::-1]) / (0.010 * RATE))
            mix *= edge[:, None]
        else:
            mix = mix[: self.length] * np.clip((self.length - np.arange(self.length)) / (0.05 * RATE), 0, 1)[:, None]
        mix *= loudness / (np.sqrt((mix ** 2).mean()) + 1e-9)
        knee = ceiling * 0.72
        over = np.abs(mix) > knee
        mix[over] = np.sign(mix[over]) * (knee + (ceiling - knee) * np.tanh((np.abs(mix[over]) - knee) / (ceiling - knee)))
        return mix


# ---------------------------------------------------------------- music

MAJOR, MINOR, LYDIAN = (0, 2, 4, 5, 7, 9, 11), (0, 2, 3, 5, 7, 8, 10), (0, 2, 4, 6, 7, 9, 11)


def degree(root: int, scale, step: int) -> int:
    return root + 12 * (step // 7) + scale[step % 7]


# A phrase is written as (scale step, length in beats); None rests. Every section is eight bars.
SCORES = {
    # Home: a slow welcome waltz with the tune the whole game grows from.
    "home_theme": dict(root=60, scale=MAJOR, bpm=92, beats=3, swing=0, wet=0.34, lead="bell", chords=dict(
        A=[0, 5, 3, 4, 0, 2, 3, 4], B=[3, 4, 2, 5, 3, 1, 4, 4], C=[5, 3, 0, 4, 5, 3, 1, 4]), tunes=dict(
        A=[(4, 2), (2, 1), (5, 2), (4, 1), (7, 2), (5, 1), (4, 3), (4, 2), (2, 1), (4, 1), (5, 1), (6, 1), (5, 2), (3, 1), (4, 3)],
        B=[(5, 1), (6, 1), (7, 1), (8, 2), (6, 1), (4, 2), (6, 1), (7, 3), (5, 2), (7, 1), (8, 1), (7, 1), (5, 1), (6, 2), (4, 1), (6, 3)],
        C=[(7, 3), (5, 2), (4, 1), (2, 2), (4, 1), (4, 3), (9, 2), (7, 1), (5, 2), (7, 1), (3, 2), (5, 1), (4, 3)]),
        form="AABACBA", busy=0.55),
    # Emerald Enchantment: a bright woodland walk for harp and flute.
    "emerald_theme": dict(root=60, scale=MAJOR, bpm=104, beats=4, swing=0.10, wet=0.26, lead="flute", chords=dict(
        A=[0, 0, 3, 4, 0, 5, 1, 4], B=[5, 2, 3, 0, 1, 5, 3, 4], C=[3, 4, 0, 5, 3, 1, 4, 4]), tunes=dict(
        A=[(4, 1), (4, .5), (5, .5), (4, 1), (2, 1), (4, 3), (None, 1), (5, 1), (5, .5), (7, .5), (5, 1), (3, 1), (4, 3), (None, 1),
           (7, 1), (6, .5), (7, .5), (4, 2), (5, 1), (4, 1), (2, 2), (3, 1), (5, 1), (4, 1), (3, 1), (1, 3), (None, 1)],
        B=[(9, 1.5), (8, .5), (7, 2), (6, 1.5), (7, .5), (4, 2), (5, 1), (7, 1), (9, 1), (7, 1), (4, 3), (None, 1),
           (8, 1.5), (7, .5), (5, 2), (7, 1.5), (5, .5), (2, 2), (3, 1), (5, 1), (7, 1), (5, 1), (6, 3), (None, 1)],
        C=[(7, 2), (5, 1), (7, 1), (8, 3), (6, 1), (4, 1), (2, 1), (4, 1), (7, 1), (9, 3), (None, 1),
           (7, 2), (5, 1), (3, 1), (5, 2), (3, 2), (4, 4), (1, 2), (4, 2)]),
        form="ABACAB", busy=0.8),
    # Crystal Aurora: glassy and cool, a celesta over long strings.
    "crystal_theme": dict(root=62, scale=LYDIAN, bpm=84, beats=4, swing=0, wet=0.42, lead="bell", chords=dict(
        A=[0, 1, 0, 4, 5, 1, 0, 4], B=[2, 5, 1, 4, 2, 5, 1, 1], C=[0, 4, 5, 1, 0, 4, 1, 4]), tunes=dict(
        A=[(4, 1), (7, 1), (9, 2), (8, 1), (5, 1), (3, 2), (4, 1), (7, 1), (11, 2), (8, 3), (None, 1),
           (9, 1), (7, 1), (5, 2), (8, 1), (5, 1), (3, 2), (4, 1), (2, 1), (4, 1), (7, 1), (6, 3), (None, 1)],
        B=[(6, 2), (4, 1), (6, 1), (9, 3), (7, 1), (8, 1), (10, 1), (8, 1), (5, 1), (6, 3), (None, 1),
           (11, 2), (9, 1), (6, 1), (9, 2), (7, 2), (8, 1), (7, 1), (5, 1), (3, 1), (5, 4)],
        C=[(9, 1), (7, 1), (4, 1), (7, 1), (8, 2), (6, 2), (7, 1), (5, 1), (2, 1), (5, 1), (3, 3), (None, 1),
           (9, 1), (11, 1), (9, 1), (7, 1), (8, 3), (6, 1), (5, 2), (3, 2), (4, 4)]),
        form="ABACB", busy=0.6),
    # Celestial Kingdom: a broad minor theme that turns to the major for its middle.
    "celestial_theme": dict(root=57, scale=MINOR, bpm=96, beats=4, swing=0, wet=0.34, lead="both", chords=dict(
        A=[0, 5, 2, 6, 0, 3, 5, 6], B=[2, 6, 3, 5, 2, 6, 5, 6], C=[5, 6, 0, 2, 5, 3, 6, 6]), tunes=dict(
        A=[(7, 1.5), (8, .5), (9, 2), (7, 1), (5, 1), (9, 2), (8, 1.5), (7, .5), (6, 2), (8, 3), (None, 1),
           (7, 1.5), (8, .5), (9, 2), (10, 1), (9, 1), (7, 2), (9, 1), (8, 1), (7, 1), (5, 1), (6, 3), (None, 1)],
        B=[(9, 2), (11, 2), (10, 1), (8, 1), (6, 2), (7, 1.5), (8, .5), (10, 2), (9, 3), (None, 1),
           (11, 2), (13, 2), (12, 1), (10, 1), (8, 2), (9, 1), (7, 1), (5, 1), (7, 1), (8, 4)],
        C=[(12, 2), (9, 2), (10, 2), (8, 2), (9, 1), (8, 1), (7, 1), (4, 1), (6, 3), (None, 1),
           (7, 2), (9, 2), (7, 1), (5, 1), (3, 2), (8, 2), (10, 2), (8, 4)]),
        form="ABACBA", busy=0.8),
}


def seconds_of(name: str) -> float:
    s = SCORES[name]
    return len(s["form"]) * 8 * s["beats"] * 60 / s["bpm"]


def compose(name: str) -> np.ndarray:
    s = SCORES[name]
    beat, beats, root, scale = 60 / s["bpm"], s["beats"], s["root"], s["scale"]
    desk = Desk(seconds_of(name), True, name, hall=2.9 if s["wet"] > 0.3 else 2.1)
    rng = desk.rng
    hum = lambda amount=0.006: rng.normal(0, amount)
    for part, letter in enumerate(s["form"]):
        start = part * 8 * beats * beat
        full = letter in "BC"
        last = part == len(s["form"]) - 1
        for bar, chord in enumerate(s["chords"][letter]):
            at = start + bar * beats * beat
            tones = [degree(root, scale, chord + k) for k in (0, 2, 4)]
            # Long strings, voiced close to middle C so that the chords glide instead of jumping.
            voiced = [54 + (tone - 54) % 12 for tone in tones]
            for k, tone in enumerate(voiced):
                desk.add(strings(tone, beats * beat, rng, 1.15 if full else 0.8), at + hum(), 0.085 if full else 0.062, wet=s["wet"])
            low = 36 + (tones[0] - 36) % 12
            desk.add(bass(low, beats * beat * 0.95), at + hum(0.003), 0.18, 0, 0.06)
            if beats == 4 and part:
                desk.add(bass(low + (7 if low < 43 else -5), beat * 1.6), at + 2.5 * beat + hum(0.003), 0.11, 0, 0.06)
            # A rolling harp figure across the chord.
            climb = [tones[0] - 12, tones[2] - 12, tones[0], tones[1], tones[2], tones[1] + 12, tones[0] + 12, tones[2]]
            step = 0.5 if s["busy"] > 0.5 else 1
            for k in range(int(beats / step)):
                if rng.random() > s["busy"] + 0.28 and k % 2:
                    continue
                lag = s["swing"] * beat * 0.5 if k % 2 else 0
                note = climb[(k + (bar % 2) * 2) % len(climb)]
                desk.add(harp(note, 1.7, rng), at + k * step * beat + lag + hum(), 0.115 * (1.15 if k % 4 == 0 else 0.85), -0.35 + 0.1 * (k % 4), s["wet"])
            # Light hands on drums and shakers, only once the tune has been heard.
            if part and s["busy"] > 0.7:
                for k in range(beats * 2):
                    desk.add(shaker(rng), at + k * beat / 2 + hum(0.004), 0.030 * (1.5 if k % 4 == 2 else 0.8), 0.45, 0.10)
                for k, gain in ((0, 1), (2, 0.65), (2.5, 0.45)) if full else ((0, 0.8), (2, 0.5)):
                    desk.add(drum(43 if k == 0 else 48, 0.5, rng), at + k * beat + hum(0.004), 0.16 * gain, 0.05, 0.14)
        # The tune.
        t = start
        for index, (note, length) in enumerate(s["tunes"][letter]):
            span = length * beat
            if note is not None:
                pitch = degree(root, scale, note) + (12 if name != "celestial_theme" else 0)
                voice = s["lead"] if s["lead"] != "both" else ("flute" if letter == "A" else "bell")
                if part and part % 3 == 2 and s["lead"] == "flute":
                    voice = "bell"
                if voice == "flute":
                    desk.add(flute(pitch, span * 0.94, rng), t + hum(), 0.17, 0.12, s["wet"])
                else:
                    desk.add(bell(pitch, 2.6), t + hum(), 0.20, 0.18, s["wet"])
                    desk.add(bell(pitch + 12, 1.6, 0.6), t + hum(), 0.035, -0.25, s["wet"] * 1.3)
                if full and s["lead"] == "both":
                    desk.add(strings(pitch, span * 0.9, rng, 1.5), t, 0.055, wet=s["wet"])
                if last and index % 2 == 0:
                    desk.add(bell(pitch + 7 if (pitch + 7 - root) % 12 in scale else pitch + 5, 1.8, 0.5), t + beat / 2, 0.028, 0.6, 0.6)
            t += span
        # A little run into the next section.
        run = [degree(root, scale, k) + 12 for k in (0, 2, 4, 7, 9, 11)]
        for k, note in enumerate(run):
            desk.add(harp(note, 1.4, rng, 0.8), start + (8 * beats - 1.0) * beat + k * beat / 6, 0.050, -0.5 + k * 0.2, 0.5)
    return desk.master(0.105)


# ---------------------------------------------------------------- ambience

def bird(rng) -> np.ndarray:
    y = np.zeros(int(RATE * 1.4))
    base, at = rng.uniform(2300, 4300), 0.0
    for _ in range(rng.integers(2, 6)):
        span = rng.uniform(0.05, 0.14)
        t = clock(span)
        sweep = base * (1 + rng.uniform(-0.22, 0.28) * np.sin(np.pi * t / span * rng.choice([0.5, 1, 2])))
        note = np.sin(TAU * np.cumsum(sweep) / RATE) * np.sin(np.pi * t / span) ** 1.4
        first = int(at * RATE)
        y[first:first + len(note)] += note[: len(y) - first]
        at += span + rng.uniform(0.03, 0.10)
    return y


def drop(rng) -> np.ndarray:
    t, f = clock(0.16), rng.uniform(700, 1700)
    return np.sin(TAU * np.cumsum(f * (1 + 0.9 * t / 0.16)) / RATE) * np.exp(-t * 34) * np.minimum(1, t / 0.002)


def breeze(rng, n: int, low: float, high: float, pace: float) -> np.ndarray:
    """Wind whose strength follows slow waves that fit the loop a whole number of times."""
    t = np.arange(n) / n
    air = np.stack([band(rng.normal(0, 1, n), low, high, 1) for _ in range(2)], 1)
    waves = sum(np.sin(TAU * (k * t + rng.random())) / k ** 0.6 for k in (1, 2, 3, round(pace)))
    return air * (0.55 + 0.45 * waves / 3)[:, None]


AMBIENCE = {"emerald_ambience": 40.0, "crystal_ambience": 40.0, "celestial_ambience": 40.0, "atlas_ambience": 40.0}


def ambience(name: str) -> np.ndarray:
    seconds = AMBIENCE[name]
    desk = Desk(seconds, True, name, hall=3.4, damp=4200)
    rng, n = desk.rng, int(RATE * seconds)

    def bed(sound: np.ndarray, gain: float) -> None:  # joins the two ends of an endless sound
        blend = int(RATE * 1.5)
        ramp = np.linspace(0, 1, blend)[:, None]
        sound = sound.copy()
        body = sound[: n]
        body[:blend] = body[:blend] * np.sqrt(ramp) + sound[n:n + blend] * np.sqrt(1 - ramp)
        desk.dry[: n] += body * gain

    size = n + int(RATE * 1.5)
    if name == "emerald_ambience":
        bed(breeze(rng, size, 220, 900, 7), 0.55)
        brook = breeze(rng, size, 900, 4200, 9) * 0.16
        bed(brook, 0.8)
        for _ in range(170):
            desk.add(drop(rng), rng.uniform(0, seconds), rng.uniform(0.01, 0.035), rng.uniform(-0.9, 0.1), 0.3)
        for _ in range(17):
            desk.add(bird(rng), rng.uniform(0, seconds), rng.uniform(0.015, 0.06), rng.uniform(-0.9, 0.9), 0.9)
    elif name == "crystal_ambience":
        bed(breeze(rng, size, 300, 1400, 5), 0.42)
        for _ in range(26):
            note = rng.choice([74, 78, 81, 85, 86, 90, 93]) + rng.choice([0, 12])
            desk.add(bell(note, 2.4, 0.5), rng.uniform(0, seconds), rng.uniform(0.010, 0.030), rng.uniform(-0.9, 0.9), 1.2)
        for _ in range(22):
            desk.add(drop(rng), rng.uniform(0, seconds), rng.uniform(0.02, 0.06), rng.uniform(-0.8, 0.8), 1.1)
    elif name == "celestial_ambience":
        bed(breeze(rng, size, 140, 620, 6), 0.70)
        for note in (45, 52, 57):
            desk.dry[: n] += np.stack([np.sin(TAU * round(hz(note) * seconds) / seconds * np.arange(n) / RATE + p) for p in (0, 0.9)], 1) \
                * (0.02 * (1 + 0.6 * np.sin(TAU * np.arange(n) / n * (note % 5 + 1))))[:, None]
        for _ in range(11):
            desk.add(bell(rng.choice([57, 64, 69, 72, 76]), 4.0, 0.8), rng.uniform(0, seconds), rng.uniform(0.02, 0.05), rng.uniform(-0.8, 0.8), 1.4)
    else:
        bed(breeze(rng, size, 200, 800, 6), 0.55)
        for _ in range(7):
            desk.add(bird(rng), rng.uniform(0, seconds), rng.uniform(0.010, 0.032), rng.uniform(-0.9, 0.9), 1.2)
        for _ in range(9):
            desk.add(bell(rng.choice([72, 76, 79, 84, 88]), 2.4, 0.5), rng.uniform(0, seconds), rng.uniform(0.008, 0.02), rng.uniform(-0.9, 0.9), 1.3)
    return desk.master(0.045, 0.5)


# ---------------------------------------------------------------- effects

class Clip:
    """A short mono sound with a small room of its own."""

    def __init__(self, name: str, seconds: float):
        self.rng, self.n, self.y = seed(name), int(RATE * seconds), np.zeros(int(RATE * seconds))

    def add(self, sound: np.ndarray, at: float = 0, gain: float = 1) -> "Clip":
        first = int(at * RATE)
        last = min(self.n, first + len(sound))
        if last > first:
            self.y[first:last] += sound[: last - first] * gain
        return self

    def glass(self, at: float, gain: float, count: int = 9, low: float = 2400, high: float = 7800, spread: float = 0.16) -> "Clip":
        for _ in range(count):
            f, t = self.rng.uniform(low, high), clock(0.22)
            shard = (np.sin(TAU * f * t) + 0.5 * np.sin(TAU * f * 1.51 * t)) * np.exp(-t * self.rng.uniform(22, 60))
            self.add(shard, at + self.rng.exponential(spread / 3), gain * self.rng.uniform(0.3, 1) / 3)
        return self.add(band(self.rng.normal(0, 1, int(RATE * 0.07)), 3000, 14000) * np.exp(-clock(0.07) * 70), at, gain * 0.5)

    def whoosh(self, at: float, length: float, start: float, end: float, gain: float) -> "Clip":
        t = clock(length)
        noise = self.rng.normal(0, 1, len(t))
        centre = start * (end / start) ** (t / length)
        out, low, mid = np.zeros(len(t)), 0.0, 0.0
        g = 2 * np.sin(np.pi * np.minimum(centre, RATE / 7) / RATE)
        for i in range(len(t)):  # a band-pass whose centre moves
            low += g[i] * mid
            mid += g[i] * (noise[i] - low - 0.55 * mid)
            out[i] = mid
        return self.add(out * np.sin(np.pi * t / length) ** 0.8, at, gain * 0.5)

    def boom(self, at: float, note: float, gain: float, length: float = 0.7) -> "Clip":
        t = clock(length)
        f = hz(note)
        body = np.sin(TAU * (f * t + 2.6 * f * (1 - np.exp(-t * 22)) / 22)) * np.exp(-t * 6.5)
        grit = band(self.rng.normal(0, 1, len(t)), 60, 900) * np.exp(-t * 14)
        return self.add(np.tanh((body + 0.55 * grit) * 1.6), at, gain)

    def chime(self, notes, at: float = 0, gap: float = 0.045, gain: float = 0.5, length: float = 0.9, shine: float = 1) -> "Clip":
        for k, note in enumerate(notes):
            self.add(bell(note, length, shine), at + k * gap, gain)
        return self

    def done(self, peak: float, room: float = 0.18, hall: float = 0.55) -> np.ndarray:
        t = clock(hall)
        ir = band(self.rng.normal(0, 1, len(t)) * np.exp(-t * 6.9 / hall), 300, 7000)
        ir /= np.sqrt((ir ** 2).sum())
        y = self.y + room * fftconvolve(self.y, ir)[: self.n]
        y = band(y, 38, None)
        y *= np.minimum(1, (self.n - np.arange(self.n)) / (0.035 * RATE))
        return np.tanh(y / (np.max(np.abs(y)) + 1e-9) * 1.15) / np.tanh(1.15) * peak


def knock(rng, f: float, length: float = 0.12, decay: float = 48) -> np.ndarray:
    t = clock(length)
    y = np.sin(TAU * f * t) + 0.5 * np.sin(TAU * f * 2.76 * t) * np.exp(-t * 40) + 0.25 * np.sin(TAU * f * 5.4 * t) * np.exp(-t * 70)
    return y * np.exp(-t * decay) * np.minimum(1, t / 0.0008) + 0.2 * band(rng.normal(0, 1, len(t)), 800, 6000) * np.exp(-t * 160)


def effects() -> dict[str, np.ndarray]:
    made = {}

    def clip(name, seconds):
        return Clip(name, seconds)

    # Touch
    c = clip("tap", 0.16); made["tap"] = c.add(knock(c.rng, 620)).add(knock(c.rng, 1240, decay=70), 0, 0.35).done(0.42, 0.08)
    c = clip("pick", 0.26); made["pick"] = c.add(knock(c.rng, 980, decay=60), 0, 0.4).add(bell(84, 0.24, 0.7), 0.004, 0.6).done(0.40, 0.12)
    c = clip("swap", 0.34); made["swap"] = c.whoosh(0, 0.20, 700, 2600, 0.7).add(knock(c.rng, 760), 0.10, 0.5).add(bell(79, 0.24, 0.5), 0.10, 0.22).done(0.50, 0.12)
    c = clip("invalid_move", 0.30); made["invalid_move"] = c.add(knock(c.rng, 262, 0.16, 30)).add(knock(c.rng, 196, 0.18, 26), 0.09, 0.9).done(0.46, 0.08)
    c = clip("land", 0.20); made["land"] = c.add(knock(c.rng, 420, 0.1, 60), 0, 0.8).add(knock(c.rng, 540, 0.1, 70), 0.028, 0.5).add(knock(c.rng, 350, 0.1, 60), 0.055, 0.4).done(0.26, 0.10)

    # Matches: one chord that grows. The game raises the pitch with each step of a cascade.
    for name, seconds, notes, peak in (("match_3", 0.75, (72, 76, 79), 0.60), ("match_4", 0.95, (72, 76, 79, 84), 0.66), ("match_5", 1.25, (72, 76, 79, 84, 88), 0.72)):
        c = clip(name, seconds)
        c.glass(0, 0.40, 7 + len(notes)).add(knock(c.rng, 520), 0, 0.35).chime(notes, 0.0, 0.038, 0.44, seconds - 0.1)
        made[name] = c.done(peak, 0.24)
    c = clip("cascade", 0.8); made["cascade"] = c.whoosh(0, 0.42, 500, 3800, 0.5).chime((76, 79, 84), 0.06, 0.055, 0.34, 0.6).done(0.50, 0.24)
    c = clip("power_born", 0.85); made["power_born"] = c.whoosh(0, 0.34, 900, 5200, 0.5).chime((79, 84, 86, 91), 0.10, 0.04, 0.36, 0.6, 1.3).done(0.58, 0.28)

    # Powers
    c = clip("rocket", 0.85); made["rocket"] = c.whoosh(0, 0.62, 420, 5200, 1.1).boom(0, 45, 0.45, 0.3).glass(0.12, 0.35, 12, spread=0.5).done(0.68, 0.16)
    c = clip("bomb", 1.05); made["bomb"] = c.boom(0.03, 36, 1.0, 0.9).whoosh(0, 0.10, 3000, 500, 0.4).glass(0.07, 0.40, 14, spread=0.4).done(0.80, 0.22, 0.8)
    c = clip("wrapped_jewel", 1.25); made["wrapped_jewel"] = c.boom(0.04, 38, 0.8, 0.8).glass(0.05, 0.45, 18, spread=0.5).chime((72, 79, 84, 88), 0.10, 0.06, 0.34, 0.9).done(0.78, 0.28, 0.9)
    c = clip("star_burst", 1.0); made["star_burst"] = c.whoosh(0, 0.34, 700, 6000, 0.7).chime((84, 88, 91, 96), 0.04, 0.03, 0.40, 0.8, 1.4).boom(0.05, 43, 0.35, 0.4).done(0.70, 0.30)
    c = clip("prism", 1.35)
    for k, note in enumerate((72, 74, 76, 79, 81, 84, 86, 88, 91)):
        c.add(bell(note, 0.8, 1.2), k * 0.052, 0.32 + k * 0.02)
    made["prism"] = c.whoosh(0, 0.8, 600, 6500, 0.4).done(0.70, 0.34, 0.9)
    c = clip("butterfly", 1.0); t = clock(0.62)
    flutter = band(c.rng.normal(0, 1, len(t)), 1200, 6000) * (0.5 + 0.5 * np.sin(TAU * 24 * t)) ** 2 * np.sin(np.pi * t / 0.62)
    made["butterfly"] = c.add(flutter, 0, 0.35).chime((84, 88, 86, 91), 0.10, 0.10, 0.34, 0.5).done(0.52, 0.32)
    c = clip("swirl", 1.45); t = clock(1.0); wob = np.sin(TAU * np.cumsum(180 + 900 * (t / 1.0) ** 2 + 60 * np.sin(TAU * 9 * t)) / RATE)
    made["swirl"] = c.add(wob * np.sin(np.pi * t) * 0.35).whoosh(0, 1.0, 300, 4200, 0.8).boom(0.98, 40, 0.7, 0.45).glass(0.98, 0.4, 14).done(0.74, 0.28, 0.9)
    c = clip("surge", 1.9); made["surge"] = c.whoosh(0, 1.1, 260, 7000, 0.7).chime((60, 67, 72, 76, 79, 84, 88, 91, 96), 0.05, 0.085, 0.34, 1.0, 1.2).boom(0.92, 36, 0.8, 0.8).glass(0.95, 0.4, 16, spread=0.5).done(0.80, 0.32, 1.1)
    c = clip("overdrive", 2.1); made["overdrive"] = c.boom(0, 33, 0.9, 1.0).whoosh(0, 1.2, 200, 5200, 0.7).chime((69, 72, 76, 81, 84, 88, 93), 0.16, 0.10, 0.36, 1.1, 1.2).boom(1.02, 36, 0.8, 0.9).glass(1.05, 0.4, 18, spread=0.6).done(0.82, 0.32, 1.2)
    c = clip("hammer", 0.65); made["hammer"] = c.whoosh(0, 0.12, 1800, 600, 0.35).boom(0.10, 45, 0.9, 0.45).add(knock(c.rng, 330, 0.2, 22), 0.10, 0.6).glass(0.11, 0.30, 8).done(0.76, 0.14)
    c = clip("shuffle", 1.0)
    for k in range(13):
        c.add(knock(c.rng, c.rng.uniform(420, 980), decay=60), 0.04 + k * 0.045, 0.30)
    made["shuffle"] = c.whoosh(0, 0.75, 500, 2600, 0.6).chime((79, 84), 0.66, 0.05, 0.30, 0.3).done(0.58, 0.18)

    # Obstacles
    c = clip("blocker_hit", 0.36); made["blocker_hit"] = c.add(knock(c.rng, 300, 0.14, 36)).glass(0.005, 0.22, 5, 1500, 4200, 0.08).done(0.52, 0.10)
    c = clip("blocker_break", 0.75); made["blocker_break"] = c.boom(0, 48, 0.55, 0.3).glass(0, 0.55, 16, 1200, 6000, 0.32).done(0.66, 0.18)
    c = clip("ice_break", 0.80); made["ice_break"] = c.glass(0, 0.75, 24, 2600, 9000, 0.34).add(knock(c.rng, 880, decay=40), 0, 0.4).done(0.62, 0.26)
    c = clip("wood_break", 0.62)
    for k in range(7):
        c.add(knock(c.rng, c.rng.uniform(170, 460), 0.13, 34), abs(c.rng.normal(0, 0.05)) + k * 0.012, 0.55)
    made["wood_break"] = c.boom(0, 43, 0.5, 0.25).done(0.68, 0.10)
    c = clip("honey_break", 0.55); t = clock(0.30); f = 520 * np.exp(-t * 5) + 130 + 90 * np.sin(TAU * 13 * t)
    made["honey_break"] = c.add(np.sin(TAU * np.cumsum(f) / RATE) * np.sin(np.pi * t / 0.30), 0, 0.8).add(np.sin(TAU * np.cumsum(f * 1.6) / RATE) * np.sin(np.pi * t / 0.30), 0.12, 0.45).done(0.54, 0.10)
    c = clip("lock_open", 0.62); made["lock_open"] = c.add(knock(c.rng, 1500, 0.1, 50), 0, 0.5).add(knock(c.rng, 2100, 0.14, 34), 0.06, 0.6).chime((84, 91), 0.10, 0.05, 0.30, 0.45).done(0.54, 0.20)

    # Moments
    c = clip("low_moves", 0.80); made["low_moves"] = c.add(bell(76, 0.5, 0.4), 0, 0.5).add(bell(71, 0.6, 0.4), 0.20, 0.5).add(drum(43, 0.4, c.rng), 0, 0.5).add(drum(43, 0.4, c.rng), 0.20, 0.5).done(0.50, 0.24)
    c = clip("coin", 0.55); made["coin"] = c.add(bell(95, 0.4, 1.4), 0, 0.5).add(bell(100, 0.5, 1.4), 0.055, 0.6).add(knock(c.rng, 3100, decay=90), 0, 0.3).done(0.46, 0.14)
    c = clip("reward", 1.15); made["reward"] = c.chime((79, 84, 88, 91), 0, 0.075, 0.42, 0.9, 1.1).glass(0.24, 0.18, 10, 4000, 9000, 0.4).done(0.62, 0.30, 0.8)
    c = clip("level_select", 0.42); made["level_select"] = c.add(knock(c.rng, 700), 0, 0.5).chime((79, 86), 0.01, 0.06, 0.38, 0.35).done(0.48, 0.18)
    c = clip("level_launch", 1.0); made["level_launch"] = c.whoosh(0, 0.55, 400, 4200, 0.6).chime((72, 79, 84, 88), 0.10, 0.07, 0.38, 0.75).done(0.62, 0.28)
    c = clip("star_award", 1.15); made["star_award"] = c.boom(0, 48, 0.35, 0.3).chime((84, 88, 91, 96), 0, 0.045, 0.42, 1.0, 1.3).glass(0.02, 0.22, 10, 4500, 9500, 0.4).done(0.68, 0.32, 0.9)
    return made


FANFARES = {"victory": 4.6, "defeat": 3.0, "restoration": 3.2, "chapter_transition": 3.4}


def fanfare(name: str) -> np.ndarray:
    desk = Desk(FANFARES[name], False, name, hall=1.9)
    rng = desk.rng
    if name == "victory":
        for at, notes, span in ((0, (60, 64, 67), 0.42), (0.45, (65, 69, 72), 0.42), (0.9, (67, 71, 74), 0.42), (1.35, (60, 67, 72, 76), 2.2)):
            for note in notes:
                desk.add(strings(note, span, rng, 1.6), at, 0.20, wet=0.4)
            desk.add(bass(notes[0] - 24, span + 0.3), at, 0.42, 0, 0.1)
            desk.add(drum(41, 0.6, rng), at, 0.45, 0, 0.25)
        for at, note in ((0, 76), (0.225, 79), (0.45, 81), (0.675, 84), (0.9, 83), (1.125, 86), (1.35, 88)):
            desk.add(bell(note, 1.8, 1.2), at, 0.30, 0.1, 0.45)
            desk.add(flute(note, 0.22 if at < 1.3 else 1.5, rng), at, 0.16, -0.15, 0.4)
        for k, note in enumerate((72, 76, 79, 84, 88, 91, 96)):
            desk.add(harp(note, 1.8, rng, 0.8), 1.40 + k * 0.05, 0.22, -0.6 + k * 0.2, 0.5)
    elif name == "defeat":  # gentle: a hand on the shoulder, not a punishment
        for at, note, span in ((0, 76, 0.5), (0.5, 72, 0.5), (1.0, 69, 0.5), (1.5, 67, 1.0)):
            desk.add(flute(note, span, rng), at, 0.24, 0, 0.45)
        for note in (53, 57, 60):
            desk.add(strings(note, 1.0, rng), 0, 0.14, wet=0.4)
        for note in (48, 55, 64):
            desk.add(strings(note, 1.0, rng), 1.2, 0.16, wet=0.4)
        desk.add(bell(84, 1.4, 0.5), 1.9, 0.12, 0.3, 0.6)
    elif name == "restoration":  # something broken grows whole again
        for k, note in enumerate((60, 64, 67, 71, 72, 76, 79, 83, 84, 88)):
            desk.add(harp(note, 2.0, rng, 0.8), k * 0.11, 0.24, -0.7 + k * 0.15, 0.5)
        for note in (60, 64, 67, 71):
            desk.add(strings(note, 1.9, rng, 1.4), 0.35, 0.15, wet=0.45)
        desk.add(bell(96, 1.8, 1.2), 1.15, 0.20, 0.2, 0.7)
    else:  # chapter_transition: a gate opening on a wide view
        for note in (50, 57, 62, 66):
            desk.add(strings(note, 1.3, rng, 1.2), 0, 0.17, wet=0.45)
        for note in (55, 59, 62, 69, 74):
            desk.add(strings(note, 1.4, rng, 1.6), 1.25, 0.17, wet=0.45)
        desk.add(drum(36, 1.0, rng), 0, 0.5, 0, 0.4)
        desk.add(drum(38, 1.0, rng), 1.25, 0.6, 0, 0.4)
        for k, note in enumerate((74, 78, 81, 86, 90)):
            desk.add(bell(note, 1.6), 1.25 + k * 0.08, 0.18, -0.4 + k * 0.2, 0.6)
    return desk.master(0.15, 0.86)


# ---------------------------------------------------------------- files

def write_wav(path: Path, samples: np.ndarray) -> None:
    data = (np.clip(samples, -0.99, 0.99) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1 if data.ndim == 1 else data.shape[1])
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(data.tobytes())


def write_aac(name: str, samples: np.ndarray, kbps: int) -> None:
    with tempfile.TemporaryDirectory() as folder:
        raw = Path(folder) / "mix.wav"
        write_wav(raw, samples)
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(raw), "-vn", "-c:a", "aac", "-b:a", f"{kbps}k",
                        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-movflags", "+faststart", str(OUT / f"{name}.m4a")], check=True)


def main(only: list[str]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = lambda name: not only or name in only
    for name in SCORES:
        if wanted(name):
            write_aac(name, compose(name), 144)
            print(f"{name}: {seconds_of(name):.1f} s", flush=True)
    for name in AMBIENCE:
        if wanted(name):
            write_aac(name, ambience(name), 96)
            print(name, flush=True)
    for name in FANFARES:
        if wanted(name):
            write_wav(OUT / f"{name}.wav", fanfare(name).mean(1) * 1.15)
    if not only or not set(only) <= set(SCORES) | set(AMBIENCE) | set(FANFARES):
        for name, samples in effects().items():
            if wanted(name):
                write_wav(OUT / f"{name}.wav", samples)


if __name__ == "__main__":
    main(sys.argv[1:])
