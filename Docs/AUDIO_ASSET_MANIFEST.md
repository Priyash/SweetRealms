# Sweet Realms audio asset manifest

The runtime audio router is implemented in `SweetRealms/GameAudioManager.swift`.
Audio is intentionally silent when an asset is absent; no unlicensed or generated
placeholder audio is presented as production content.

## Required original or properly licensed assets

| File stem | Use | Direction |
|---|---|---|
| `swap` | Successful gem swap | Short polished crystal glide |
| `invalid_move` | Rejected swap | Soft, non-punitive wooden/glass tap |
| `match_3`, `match_4`, `match_5` | Match feedback | Increasingly rich crystal chimes |
| `cascade` | Chain reaction | Rising shimmer, intensity by chain |
| `blocker_hit`, `blocker_break` | Crystal locks | Crack and crystalline release |
| `hammer`, `prism`, `shuffle` | Booster feedback | Distinct, readable activation cues |
| `victory`, `defeat`, `reward` | Level outcomes and rewards | Warm celebratory / gentle recovery cues |
| `emerald_theme`, `crystal_theme`, `celestial_theme` | Realm score | Three distinct full-length original looping themes |

Provide one `.m4a`, `.caf`, `.wav`, or `.mp3` file per stem in the app's
`Audio` resource directory. Prefer short, normalized SFX; avoid clipping and
fatiguing high frequencies. Music should loop cleanly and be mixed below gameplay
feedback. Maintain a rights ledger with creator, source, license, territory,
term, attribution and proof of purchase/permission before shipping any asset.

## Runtime behavior

- Separate persisted music/effects enablement and volume preferences.
- Uses the ambient audio-session category, mixes with other audio and respects
  the device silent switch.
- Pauses for interruptions and resumes music when the interruption ends.
- Missing assets fail closed without crashing.
- GameCore remains deterministic and owns gameplay outcomes; this layer only
  presents audio feedback.

## Not yet release complete

The original synthesized audio pack is now generated deterministically and packaged by CI. Final mix/mastering, physical-device listening, accessibility review and human approval remain outstanding.


## Production audio milestone — explicit release gate

The runtime router and event hooks are an implementation foundation only. The following production content is still required before this milestone can be marked complete.

### Required original audio pack
- Core gameplay: swap, invalid move, match 3/4/5, cascade tiers, blocker hit/break, booster activation, victory, defeat and reward.
- Realm music: distinct original looping themes for Emerald Enchantment, Crystal Aurora and Celestial Kingdom.
- Realm ambience: forest/water/firefly layers, crystal shimmer/aurora layers, and celestial wind/temple layers.
- Atlas feedback: node selection, level launch, star award, restoration reveal and chapter transition.

### Production and integration requirements
- Deliver clean loop points, normalized SFX, balanced frequency content and final mix/master.
- Use compressed runtime formats with documented sample rate, bit rate, duration and loudness targets.
- Synchronize effects to authoritative gameplay events, not guessed timers.
- Keep music/effects preferences independent; respect interruption, silent mode, mute and accessibility behavior.
- Bundle real files in the iOS target and verify missing-file behavior remains safe.
- Record creator, source, license, territory, term, attribution and proof of permission for every shipped track.

### Acceptance gate
The milestone is not audio-complete until original or properly licensed audio files are bundled, all event cues are heard in the correct gameplay states, realm themes loop cleanly, settings persist, and listening checks pass on physical iPhones.

## Build-generated original audio source pack

The repository now includes `Tools/Audio/generate_original_audio.py`, a deterministic, standard-library-only composer that creates the app's WAV resources before XcodeGen enumerates the Audio resource folder. It generates:

- Three full-length multi-section realm themes: Emerald (168s), Crystal (172s) and Celestial (186s). Each uses evolving 24-second harmonic sections.
- Four looping ambience beds: Emerald, Crystal, Celestial and atlas.
- Event cues: swap, invalid move, match 3/4/5, cascade, blocker hit/break, hammer, prism, shuffle, victory, defeat, reward, level select/launch, star award, restoration and chapter transition.

The runtime now has independent music, effects and ambience enablement/volume controls. Realm ambience follows the active realm theme; atlas launch and restoration/finale cues are dispatched from their gameplay events.

**Validation still required:** run the generator on the CI runner, inspect generated WAV metadata and loop boundaries, listen on supported physical iPhones, adjust mix/loudness and confirm interruption, silent-mode and accessibility behavior. The generator is original synthesized source audio, not a substitute for final human mix review.


## Full-length generated realm score and runtime packaging

The checked-in source composer now produces three evolving multi-section themes at the intended reference-board lengths:

- Emerald Enchantment: 2:48 (168 seconds)
- Crystal Aurora: 2:52 (172 seconds)
- Celestial Kingdom: 3:06 (186 seconds)

It also creates four separate ambience loops and 19 gameplay/atlas cues, for 26 generated audio resources total. The CI workflow generates WAV masters, converts them to mono AAC/M4A at 128 kbps and 22.05 kHz with `ffmpeg`, removes the intermediate WAVs and verifies that all 26 runtime files are present before XcodeGen includes the Audio resource group.

The app has separate music, SFX and realm ambience toggles/volumes. The realm ambience follows the active realm theme; map selection, level launch, match tiers, blocker changes, victory, star award, restoration and chapter transitions are connected to gameplay events.

**Automated pack gate:** `Tools/Audio/validate_audio_pack.py` validates all 26 stems before and after encoding, including duration, mono PCM format, 22.05 kHz sample rate, clipping, loop-edge fades, AAC codec, channel count and encoded duration.

**Final audio gate remains open:** review the produced tracks by listening, not only by checking file existence. Perform iPhone speaker/headphone listening, loop-boundary checks, volume balance, interruptions, mute behavior and a frequency fatigue review before calling the audio milestone finished.

## Power-ups & Magical VFX 2.0

- `wrapped_jewel.m4a`: warm descending-to-rising crystal burst with a gold chime tail.
- `overdrive.m4a`: layered rising harmonic surge reserved for actual chained special activations and deep cascades.

Both cues are generated deterministically, follow the independent effects-volume setting and are included in the validated AAC/M4A pack. Final physical-device listening, loudness balance and loop/event review remain required.

