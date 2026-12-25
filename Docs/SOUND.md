# Sound

Everything is composed and synthesised by `Tools/Audio/compose_audio.py`. No recording, sample or third-party sound is used, so there is nothing to license.

## How it is built

| Part | File | Job |
|---|---|---|
| Rules of the mix | `SweetRealms/SoundDesign.swift` | Which sound belongs to which moment, how loud, how often, what makes room for what. No audio framework, so it is unit tested. |
| Effects | `SweetRealms/SoundEngine.swift` | 16 voices wired once (player → pitch → effects bus). Clips are read into memory at launch. |
| Sound desk | `SweetRealms/GameAudioManager.swift` | Joins the rules and the engine to the settings, the silent switch, calls, and other apps' music. |
| Files | `SweetRealms/Audio` | 37 effects (mono WAV, start at once) and 8 loops (stereo AAC, streamed). |

## What the player hears

- **Music:** Home has its own theme. Emerald, Crystal and Celestial each have a theme of about two minutes. Tracks fade into each other.
- **Ambience:** a bed for each realm and one for Home, separate from the music.
- **Matches:** chimes that step up a five-note scale with each step of a cascade, in the key of the realm's music.
- **Powers:** rocket, bomb, star, prism, Heartlight, butterfly, Swirl Orb, Surge and Overdrive each have a sound. When several fire together the two strongest are heard.
- **Obstacles:** ice, wood, honey, stone and locks break differently.
- **Place:** board sounds come from the side of the board where they happen.
- **Room:** the music steps back for a bomb, a Surge, a win.
- **Last five moves:** a soft warning, and the music leans forward by 6 %.

## Settings

| Setting | Effect |
|---|---|
| Music, Sound Effects, Realm Ambience | Switch each bus on or off; kept between launches |
| Levels (Accessibility page) | A slider for each bus |
| Vibration | Every haptic in the game |
| Power Saving | Lower frame rates, fewer particles |

The phone's silent switch silences the game. If the player already has music on, the game's music waits and the effects go on.

## Adding a sound

Add a case to `GameAudioEvent`, a line to `SoundDesign.cue`, and a clip of the same name in `effects()`. `validate_audio_pack.py` fails until the file exists, and also when a file is no longer used.

## Not checked

The mix was balanced by measurement (loudness, tuning, frequency balance, start time, loop edges). Nobody has listened to it on an iPhone yet.
