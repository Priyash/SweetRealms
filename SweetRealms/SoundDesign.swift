import Foundation

/// Every moment in the game that has a sound of its own. The raw value is the name of its file.
enum GameAudioEvent: String, CaseIterable {
    // Touch
    case tap, pick, swap, land
    case invalidMove = "invalid_move"
    // Matches
    case matchThree = "match_3", matchFour = "match_4", matchFive = "match_5"
    case cascade
    case powerBorn = "power_born"
    // Powers and boosters
    case rocket, bomb, prism, butterfly, swirl, surge, overdrive, hammer, shuffle
    case starBurst = "star_burst"
    case wrappedJewel = "wrapped_jewel"
    // Obstacles
    case blockerHit = "blocker_hit", blockerBreak = "blocker_break"
    case iceBreak = "ice_break", woodBreak = "wood_break", honeyBreak = "honey_break", lockOpen = "lock_open"
    // Moments
    case lowMoves = "low_moves"
    case coin, reward, victory, defeat, restoration
    case levelSelect = "level_select", levelLaunch = "level_launch", starAward = "star_award"
    case chapterTransition = "chapter_transition"
}

/// How one sound behaves in the mix.
struct SoundCue: Equatable {
    /// Loudness against the other effects.
    var gain: Float = 1
    /// The same sound is not started again sooner than this, so forty jewels never make forty clicks.
    var rest: TimeInterval = 0.05
    /// Copies of it that may ring together.
    var voices = 2
    /// When every voice is busy, a more important sound takes over a less important one.
    var rank = 1
    /// How far the music steps back, from 0 (not at all) to 1 (silent), and for how long.
    var duck: Float = 0
    var duckTime: TimeInterval = 0
    /// Random detuning in semitones. It keeps a sound heard hundreds of times from wearing out.
    var drift: Float = 0
    /// True for the match chimes, which step up a scale as a cascade grows.
    var climbs = false
}

/// The rules of the mix, free of any audio framework so that they can be tested.
enum SoundDesign {
    static let homeTrack = "home_theme"

    static func cue(for event: GameAudioEvent) -> SoundCue {
        switch event {
        case .tap: return SoundCue(gain: 0.55, rest: 0.04, drift: 0.3)
        case .pick: return SoundCue(gain: 0.60, rest: 0.04, drift: 0.3)
        case .swap: return SoundCue(gain: 0.70, drift: 0.4)
        case .land: return SoundCue(gain: 0.55, rest: 0.10, rank: 0, drift: 1.2)
        case .invalidMove: return SoundCue(gain: 0.75, rest: 0.12)
        case .matchThree, .matchFour, .matchFive: return SoundCue(gain: 0.90, voices: 3, rank: 2, climbs: true)
        case .cascade: return SoundCue(gain: 0.60, rest: 0.10, climbs: true)
        case .powerBorn: return SoundCue(gain: 0.85, rest: 0.08, rank: 2, drift: 0.2)
        case .rocket: return SoundCue(gain: 0.90, rest: 0.07, voices: 3, rank: 2, drift: 0.8)
        case .bomb: return SoundCue(gain: 1, rest: 0.08, voices: 3, rank: 3, duck: 0.30, duckTime: 0.5, drift: 0.8)
        case .starBurst: return SoundCue(gain: 0.90, rest: 0.08, rank: 2, drift: 0.3)
        case .butterfly: return SoundCue(gain: 0.80, rest: 0.12, rank: 2, drift: 0.4)
        case .prism, .swirl: return SoundCue(gain: 0.95, rest: 0.15, rank: 3, duck: 0.35, duckTime: 0.9)
        case .wrappedJewel: return SoundCue(gain: 1, rest: 0.12, rank: 3, duck: 0.35, duckTime: 0.8)
        case .surge, .overdrive: return SoundCue(gain: 1, rest: 0.5, voices: 1, rank: 4, duck: 0.60, duckTime: 1.6)
        case .hammer: return SoundCue(gain: 1, rest: 0.10, rank: 3, duck: 0.20, duckTime: 0.4)
        case .shuffle: return SoundCue(gain: 0.85, rest: 0.4, voices: 1, rank: 2)
        case .blockerHit: return SoundCue(gain: 0.70, rest: 0.05, voices: 3, drift: 1.0)
        case .blockerBreak, .iceBreak, .woodBreak, .honeyBreak: return SoundCue(gain: 0.85, rest: 0.05, voices: 3, rank: 2, drift: 1.0)
        case .lockOpen: return SoundCue(gain: 0.80, rest: 0.06, voices: 2, rank: 2, drift: 0.5)
        case .lowMoves: return SoundCue(gain: 0.75, rest: 1, voices: 1, rank: 2)
        case .coin: return SoundCue(gain: 0.55, rest: 0.045, voices: 4, drift: 0.5)
        case .reward: return SoundCue(gain: 0.85, rest: 0.12, rank: 2)
        case .victory: return SoundCue(gain: 1, rest: 1, voices: 1, rank: 5, duck: 0.85, duckTime: 4.0)
        case .defeat: return SoundCue(gain: 0.90, rest: 1, voices: 1, rank: 5, duck: 0.75, duckTime: 2.6)
        case .restoration, .chapterTransition: return SoundCue(gain: 0.90, rest: 0.8, voices: 1, rank: 4, duck: 0.60, duckTime: 2.6)
        case .levelSelect: return SoundCue(gain: 0.75, rest: 0.08)
        case .levelLaunch: return SoundCue(gain: 0.90, rest: 0.2, voices: 1, rank: 3)
        case .starAward: return SoundCue(gain: 0.90, rest: 0.08, voices: 3, rank: 3)
        }
    }

    /// Cascades walk up a five-note scale. Those notes agree with every chord the themes use.
    static func climb(_ step: Int) -> Float {
        let scale: [Float] = [0, 2, 4, 7, 9, 12]
        return scale[min(max(0, step - 1), scale.count - 1)]
    }

    /// Moves the chimes, written in C, into the key of the music being played.
    static func key(ofTrack track: String) -> Float { track == "crystal_theme" ? 2 : 0 }

    static func track(forLevel level: Int) -> String {
        // The reef sings with the crystals, Emberpeak with the stars.
        switch (max(0, level - 1) % 50) / 10 {
        case 0: return "emerald_theme"
        case 1, 3: return "crystal_theme"
        default: return "celestial_theme"
        }
    }

    static func ambience(forTrack track: String) -> String {
        switch track {
        case "emerald_theme", "crystal_theme", "celestial_theme": return track.replacingOccurrences(of: "_theme", with: "_ambience")
        default: return "atlas_ambience"
        }
    }

    /// The music leans forward a little when the last moves are being counted.
    static func tempo(movesLeft: Int, isPlaying: Bool) -> Float { isPlaying && movesLeft <= 5 ? 1.06 : 1 }

    /// Each power speaks with its own voice; when several fire together the strongest one leads.
    static func event(forPowers powers: Set<String>) -> [GameAudioEvent] {
        let order: [(String, GameAudioEvent)] = [("heartlight", .wrappedJewel), ("prism", .prism), ("swirl", .swirl), ("bomb", .bomb),
                                                 ("star", .starBurst), ("row", .rocket), ("column", .rocket), ("butterfly", .butterfly)]
        var found: [GameAudioEvent] = []
        for (power, event) in order where powers.contains(power) && !found.contains(event) { found.append(event) }
        return found.isEmpty ? [.cascade] : Array(found.prefix(2))
    }

    static func event(forBroken obstacle: String) -> GameAudioEvent {
        switch obstacle {
        case "ice", "crystal": return .iceBreak
        case "crate", "thorn", "vine", "moss", "gift": return .woodBreak
        case "honey": return .honeyBreak
        default: return .blockerBreak
        }
    }
}

/// Decides which of a fixed number of voices plays the next sound, or that it should stay unheard.
struct VoiceBook {
    private struct Slot { var event: GameAudioEvent?; var ends: TimeInterval = 0; var rank = 0; var began: TimeInterval = 0 }
    private var slots: [Slot]
    private var lastStart: [GameAudioEvent: TimeInterval] = [:]

    init(voices: Int) { slots = Array(repeating: Slot(), count: voices) }

    mutating func claim(_ event: GameAudioEvent, cue: SoundCue, at time: TimeInterval, lasting length: TimeInterval) -> Int? {
        if let last = lastStart[event], time >= last, time - last < cue.rest { return nil }
        let playing = slots.indices.filter { slots[$0].ends > time }
        let copies = playing.filter { slots[$0].event == event }
        let choice: Int?
        if copies.count >= cue.voices {
            choice = copies.min { slots[$0].began < slots[$1].began }
        } else if let free = slots.indices.first(where: { slots[$0].ends <= time }) {
            choice = free
        } else {
            let weakest = playing.min { (slots[$0].rank, slots[$0].began) < (slots[$1].rank, slots[$1].began) }
            choice = weakest.flatMap { slots[$0].rank <= cue.rank ? $0 : nil }
        }
        guard let choice else { return nil }
        slots[choice] = Slot(event: event, ends: time + length, rank: cue.rank, began: time)
        lastStart[event] = time
        return choice
    }

    mutating func reset() {
        slots = Array(repeating: Slot(), count: slots.count)
        lastStart = [:]
    }
}
