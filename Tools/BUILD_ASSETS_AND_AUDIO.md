# SweetRealms asset and audio build workflow

The iOS target includes `SweetRealms/Assets.xcassets` and `SweetRealms/Audio` as resources. The checked-in source generators keep those runtime files reproducible.

## Original audio

The finished sounds are checked in, so a plain Xcode build has sound. To compose them again:

```bash
python3 -m pip install numpy scipy      # and ffmpeg
python3 Tools/Audio/compose_audio.py            # everything, about two minutes
python3 Tools/Audio/compose_audio.py tap bomb   # only these
python3 Tools/Audio/validate_audio_pack.py
```

See [Docs/SOUND.md](../Docs/SOUND.md) for how the sound is built and mixed.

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

