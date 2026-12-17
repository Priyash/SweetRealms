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
| `realm_theme` | Default looping music | Original fantasy orchestral/ambient theme |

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

The source architecture and event routing are in place, but the audio files,
final mix/mastering, per-realm themes, accessibility review and device listening
tests remain outstanding.
