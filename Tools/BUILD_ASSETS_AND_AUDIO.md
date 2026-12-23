# SweetRealms asset and audio build workflow

The iOS target includes `SweetRealms/Assets.xcassets` and `SweetRealms/Audio` as resources. The checked-in source generators keep those runtime files reproducible.

## Original audio

On macOS with Python 3 and the Xcode command-line tools installed:

```bash
python3 Tools/Audio/generate_original_audio.py
for source in SweetRealms/Audio/*.wav; do
  afconvert -f m4af -d aac -b 112000 "$source" "${source%.wav}.m4a"
done
```

This generates 26 original audio resources: three realm themes (2:48, 2:52 and 3:06), four ambience beds, and 19 gameplay/atlas cues. The iOS CI workflow runs the same generation and AAC packaging before XcodeGen discovers the resource group. For a local build, run this step before `xcodegen generate`; the app intentionally fails silently when an optional audio file is absent.

The Python composer is deterministic and uses no third-party samples. It is a reproducible original synthesis source, not a replacement for final human mix/master, physical-device listening and loop-boundary sign-off.

## Sprite catalog

`Tools/Assets/build_sprite_catalog.py` converts a 4×4 source sheet into separate named imagesets under Gems, Specials and Blockers. It removes a connected neutral checkerboard background, crops each cell, standardizes a 512×512 transparent canvas and writes Xcode `Contents.json`.

```bash
python3 -m pip install Pillow numpy scipy
python3 Tools/Assets/build_sprite_catalog.py --input /path/to/approved-4x4-sheet.png
```

The script requires a source sheet at least 1024×1024. It will rewrite the matching imageset catalog entries, so review the resulting PNG alpha edges and compare all 16 assets against the approved visual board before committing. Never treat the original sheet as the shipped sprite atlas.

## Environment artwork

The Realms imagesets contain separate far, midground, foreground, atmosphere and restoration overlay SVGs. They use scalable vector source and are rendered by the atlas at view scale. Source art uses a 1536×1024 design viewBox and 3840×2560 export canvas. Dedicated raster export, iPhone memory profiling and physical-device parallax review remain required release gates.

## Power-up audio cues

The deterministic audio composer also generates `wrapped_jewel` and `overdrive` event cues. CI validates their WAV source duration and encoded AAC/M4A metadata using the same audio-pack validator as the core game cues.

