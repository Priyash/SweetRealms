from __future__ import annotations

import math
import struct
import sys
import tempfile
import unittest
import wave
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import validate_audio_pack as pack


def clip(path: Path, rate=44100, seconds=0.4, peak=18000, lead=0.0, fade=True):
    count = int(rate * seconds)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(rate)
        frames = bytearray()
        for i in range(count):
            t = i / rate
            level = 0 if t < lead else min(1, (seconds - t) / 0.1) if fade else 1
            frames += struct.pack("<h", int(peak * level * math.sin(2 * math.pi * 440.7 * t)))
        out.writeframes(frames)


class AudioPackTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(); self.root = Path(self.temp.name)

    def tearDown(self): self.temp.cleanup()

    def check(self, name="reward", **options):
        path = self.root / f"{name}.wav"; clip(path, **options); return " ".join(pack.check_effect(path))

    def test_good_clip_passes(self): self.assertEqual(self.check(), "")
    def test_wrong_rate_fails(self): self.assertIn("44100", self.check(rate=22050))
    def test_silence_fails(self): self.assertIn("silent", self.check(peak=300))
    def test_clipping_fails(self): self.assertIn("clips", self.check(peak=32767))
    def test_click_at_the_end_fails(self): self.assertIn("click", self.check(fade=False))
    def test_late_touch_sound_fails(self): self.assertIn("late", self.check("tap", lead=0.05))
    def test_late_start_is_fine_for_other_sounds(self): self.assertEqual(self.check("reward", lead=0.05), "")

    def test_names_come_from_the_game(self):
        names = pack.effect_names(pack.ROOT / "SweetRealms" / "SoundDesign.swift")
        self.assertTrue({"tap", "match_3", "match_4", "star_burst", "chapter_transition", "lock_open"} <= names)

    def test_missing_and_stray_files_are_reported(self):
        (self.root / "old_sound.wav").write_bytes(b"")
        found = pack.check_pack(self.root, {"tap"})
        self.assertIn("tap: missing", found)
        self.assertIn("old_sound.wav: nothing in the game plays it", found)

    def test_the_shipped_pack_is_complete(self):
        names = pack.effect_names(pack.ROOT / "SweetRealms" / "SoundDesign.swift")
        self.assertEqual(pack.check_pack(pack.ROOT / "SweetRealms" / "Audio", names), [])


if __name__ == "__main__":
    unittest.main()
