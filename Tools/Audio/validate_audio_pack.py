#!/usr/bin/env python3
"""Validate the generated SweetRealms WAV and AAC resource pack."""
from __future__ import annotations
import argparse, array, json, math, subprocess, sys, wave
from pathlib import Path

RATE = 22050
EXPECTED_DURATIONS = {
    "emerald_theme":168.0, "crystal_theme":172.0, "celestial_theme":186.0,
    "emerald_ambience":20.0, "crystal_ambience":20.0, "celestial_ambience":20.0, "atlas_ambience":20.0,
    "swap":.34, "invalid_move":.22, "match_3":.62, "match_4":.78, "match_5":1.0,
    "cascade":.8, "blocker_hit":.32, "blocker_break":.75, "hammer":.5, "prism":.95,
    "wrapped_jewel":.88, "overdrive":1.25, "surge":1.40,
    "shuffle":.72, "victory":1.5, "defeat":1.0, "reward":.85, "level_select":.28,
    "level_launch":.55, "star_award":.9, "restoration":1.4, "chapter_transition":1.8,
}
LOOPING = {"emerald_theme","crystal_theme","celestial_theme","emerald_ambience","crystal_ambience","celestial_ambience","atlas_ambience"}


def _wav_stats(path: Path):
    errors=[]
    try:
        with wave.open(str(path),"rb") as wav:
            channels, width, rate, frames = wav.getnchannels(), wav.getsampwidth(), wav.getframerate(), wav.getnframes()
            duration=frames/rate if rate else 0.0
            if channels != 1: errors.append(f"expected mono audio, found {channels} channels")
            if width != 2: errors.append(f"expected 16-bit PCM, found {width*8}-bit samples")
            if rate != RATE: errors.append(f"expected {RATE} Hz sample rate, found {rate} Hz")
            if frames <= 0: errors.append("audio contains no frames")
            peak=square_sum=count=clipped=0
            first=[]
            last=array.array("h")
            while True:
                chunk=wav.readframes(65536)
                if not chunk: break
                samples=array.array("h"); samples.frombytes(chunk)
                if sys.byteorder != "little": samples.byteswap()
                if not first: first=list(samples[:max(1,int(rate*.01))])
                peak=max(peak,max((abs(v) for v in samples),default=0))
                square_sum+=sum(v*v for v in samples); count+=len(samples)
                clipped+=sum(1 for v in samples if abs(v)>=32760)
                last.extend(samples)
                keep=max(1,int(rate*.01))
                if len(last)>keep: del last[:-keep]
            rms=math.sqrt(square_sum/max(1,count))
            if peak<250: errors.append("audio peak is too low; resource may be silent")
            if rms<35: errors.append("audio RMS is too low; resource may be silent")
            if clipped: errors.append(f"found {clipped} clipped PCM samples")
            first_rms=math.sqrt(sum(v*v for v in first)/max(1,len(first)))
            last_rms=math.sqrt(sum(v*v for v in last)/max(1,len(last)))
            body_rms=math.sqrt(max(0,square_sum)/max(1,count-int(rate*.02)))
            return {"duration":duration,"first":first_rms/max(1,body_rms),"last":last_rms/max(1,body_rms)}, errors
    except (OSError,wave.Error) as exc:
        return {},[f"cannot read WAV ({exc})"]


def validate_wav_file(path: Path, expected_duration: float, should_loop: bool):
    stats, errors=_wav_stats(path)
    duration=float(stats.get("duration",0.0))
    if abs(duration-expected_duration)>.01: errors.append(f"expected {expected_duration:.2f}s duration, found {duration:.3f}s")
    if should_loop:
        if float(stats.get("first",1.0))>.24: errors.append("loop start does not fade cleanly")
        if float(stats.get("last",1.0))>.24: errors.append("loop end does not fade cleanly")
    return errors


def validate_m4a_file(path: Path, expected_duration: float):
    errors=[]
    try:
        result=subprocess.run(["ffprobe","-v","error","-show_streams","-show_format","-of","json",str(path)],check=True,capture_output=True,text=True)
        payload=json.loads(result.stdout)
    except (OSError,subprocess.CalledProcessError,json.JSONDecodeError) as exc:
        return [f"ffprobe could not inspect M4A ({exc})"]
    streams=[s for s in payload.get("streams",[]) if s.get("codec_type")=="audio"]
    if len(streams)!=1: return [f"expected one audio stream, found {len(streams)}"]
    stream=streams[0]
    if stream.get("codec_name")!="aac": errors.append(f"expected AAC codec, found {stream.get('codec_name')}")
    if int(stream.get("channels",0))!=1: errors.append(f"expected mono M4A, found {stream.get('channels')} channels")
    if int(stream.get("sample_rate",0))!=RATE: errors.append(f"expected {RATE} Hz M4A, found {stream.get('sample_rate')} Hz")
    raw=stream.get("duration") or payload.get("format",{}).get("duration")
    try:
        duration=float(raw)
        if abs(duration-expected_duration)>.18: errors.append(f"expected {expected_duration:.2f}s duration, found {duration:.3f}s")
    except (TypeError,ValueError): errors.append("M4A duration metadata is missing")
    bitrate=stream.get("bit_rate")
    if bitrate is not None and not 75000<=int(bitrate)<=155000:
        errors.append(f"expected AAC bitrate in the 75–155 kbps short-clip-safe range, found {int(bitrate)} bps")
    if path.stat().st_size<1024: errors.append("M4A resource is unexpectedly small")
    return errors


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage",choices=("wav","m4a"),required=True)
    parser.add_argument("--audio-dir",type=Path,default=Path(__file__).resolve().parents[2]/"SweetRealms"/"Audio")
    args=parser.parse_args()
    ext=".wav" if args.stage=="wav" else ".m4a"
    failures=[]
    print(f"## SweetRealms audio pack validation ({args.stage.upper()})")
    for stem,duration in EXPECTED_DURATIONS.items():
        path=args.audio_dir/f"{stem}{ext}"
        if not path.is_file(): failures.append(f"{stem}: missing {ext} resource"); continue
        errors=validate_wav_file(path,duration,stem in LOOPING) if args.stage=="wav" else validate_m4a_file(path,duration)
        if errors:
            failures.extend(f"{stem}: {error}" for error in errors)
            print(f"FAIL {stem}: "+"; ".join(errors))
        else: print(f"PASS {stem}: {duration:.2f}s")
    actual={p.stem for p in args.audio_dir.glob(f"*{ext}")}
    for name in sorted(actual-set(EXPECTED_DURATIONS)): failures.append(f"unexpected {ext} resource: {name}")
    if failures:
        print(f"\nBLOCKED — {len(failures)} audio finding(s)")
        for item in failures: print(f"- {item}")
        return 1
    print(f"\nPASS — all {len(EXPECTED_DURATIONS)} {ext} resources validated")
    return 0

if __name__=="__main__":
    raise SystemExit(main())
