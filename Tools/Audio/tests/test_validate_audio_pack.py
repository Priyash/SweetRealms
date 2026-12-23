from __future__ import annotations
import math, sys, tempfile, unittest, wave
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import validate_audio_pack as validator

def write_fixture(path, sample_rate=22050, channels=1, duration=1.0, clipped=False, fade=True):
    count=int(sample_rate*duration); peak=32767 if clipped else 18000
    with wave.open(str(path),"wb") as wav:
        wav.setnchannels(channels); wav.setsampwidth(2); wav.setframerate(sample_rate)
        frames=bytearray()
        for i in range(count):
            t=i/sample_rate
            env=min(1.0,t/.1,(duration-t)/.1) if fade else 1.0
            value=int(peak*env*math.sin(2*math.pi*440*t))
            frames.extend(max(-32768,min(32767,value)).to_bytes(2,"little",signed=True))
        wav.writeframes(frames)

class AudioPackValidationTests(unittest.TestCase):
    def setUp(self): self.temp=tempfile.TemporaryDirectory(); self.root=Path(self.temp.name)
    def tearDown(self): self.temp.cleanup()
    def test_clean_loop_passes(self):
        p=self.root/"theme.wav"; write_fixture(p)
        self.assertEqual(validator.validate_wav_file(p,1.0,True),[])
    def test_wrong_rate_fails(self):
        p=self.root/"bad.wav"; write_fixture(p,sample_rate=44100)
        self.assertTrue(any("sample rate" in e for e in validator.validate_wav_file(p,1.0,False)))
    def test_stereo_fails(self):
        p=self.root/"stereo.wav"; write_fixture(p,channels=2)
        self.assertTrue(any("mono" in e for e in validator.validate_wav_file(p,1.0,False)))
    def test_clipping_fails(self):
        p=self.root/"clip.wav"; write_fixture(p,clipped=True)
        self.assertTrue(any("clipped" in e for e in validator.validate_wav_file(p,1.0,False)))
    def test_bad_loop_edges_fail(self):
        p=self.root/"click.wav"; write_fixture(p,fade=False)
        self.assertTrue(any("fade cleanly" in e for e in validator.validate_wav_file(p,1.0,True)))
    def test_bad_duration_fails(self):
        p=self.root/"short.wav"; write_fixture(p,duration=.75)
        self.assertTrue(any("duration" in e for e in validator.validate_wav_file(p,1.0,False)))

if __name__=="__main__": unittest.main()
