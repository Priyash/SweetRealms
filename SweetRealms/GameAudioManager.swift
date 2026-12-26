import AVFoundation
import Combine
import Foundation
import UIKit

/// A long looping sound that is streamed from its file. Changing the track fades one into the next.
@MainActor
private final class SoundDeck {
    private var current: AVAudioPlayer?
    private var leaving: [AVAudioPlayer] = []
    private(set) var track: String
    /// The level set by the player, before anything makes the music step back.
    var volume: Float { didSet { settle(over: 0.12) } }
    /// 1 at full level. Big effects lower it for a moment.
    private var room: Float = 1
    private var tempo: Float = 1
    private static let fade: TimeInterval = 1.1

    init(track: String, volume: Float) {
        self.track = track
        self.volume = volume
    }

    func play(_ next: String, at url: URL?) {
        if next == track, let current {
            if !current.isPlaying { current.play() }
            settle(over: 0.2)
            return
        }
        track = next
        retire()
        guard let url, let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.numberOfLoops = -1
        player.enableRate = true
        player.rate = tempo
        player.volume = 0
        player.prepareToPlay()
        player.play()
        current = player
        settle(over: Self.fade)
    }

    /// Remembers the choice without making a sound, for when the player has switched this off.
    func choose(_ next: String) {
        if next != track { stop() }
        track = next
    }

    func pause() {
        current?.pause()
        leaving.forEach { $0.stop() }
        leaving.removeAll()
    }

    func stop() {
        pause()
        current?.stop()
        current = nil
    }

    func setRoom(_ value: Float, over time: TimeInterval) {
        room = value
        settle(over: time)
    }

    func setTempo(_ value: Float) {
        guard value != tempo else { return }
        tempo = value
        current?.rate = value
    }

    private func settle(over time: TimeInterval) { current?.setVolume(volume * room, fadeDuration: time) }

    private func retire() {
        guard let old = current else { return }
        current = nil
        guard old.isPlaying else { old.stop(); return }
        old.setVolume(0, fadeDuration: Self.fade)
        leaving.append(old)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.fade + 0.1))
            old.stop()
            self?.leaving.removeAll { $0 === old }
        }
    }
}

/// The game's sound desk: music, realm ambience and effects, each with its own switch and level.
///
/// `SoundDesign` holds the rules of the mix, `SoundEngine` plays the effects, and this type joins
/// them to the settings, to the phone's silent switch and to whatever else is playing on the phone.
@MainActor
final class GameAudioManager: ObservableObject {
    static let shared = GameAudioManager()

    private let defaults = UserDefaults.standard
    private let effects = SoundEngine()
    private let music: SoundDeck
    private let ambience: SoundDeck
    private var observers: [NSObjectProtocol] = []
    private var duckTask: Task<Void, Never>?
    private var isAway = false

    @Published var effectsEnabled: Bool {
        didSet {
            defaults.set(effectsEnabled, forKey: "sr.audio.effects.enabled")
            if !effectsEnabled { effects.silence() }
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            defaults.set(musicEnabled, forKey: "sr.audio.music.enabled")
            refreshMusic()
        }
    }

    @Published var ambienceEnabled: Bool {
        didSet {
            defaults.set(ambienceEnabled, forKey: "sr.audio.ambience.enabled")
            refreshAmbience()
        }
    }

    var effectsVolume: Float {
        get { defaults.object(forKey: "sr.audio.effects.volume") as? Float ?? 0.8 }
        set { let value = min(1, max(0, newValue)); defaults.set(value, forKey: "sr.audio.effects.volume"); effects.volume = value }
    }

    var musicVolume: Float {
        get { defaults.object(forKey: "sr.audio.music.volume") as? Float ?? 0.45 }
        set { let value = min(1, max(0, newValue)); defaults.set(value, forKey: "sr.audio.music.volume"); music.volume = value }
    }

    var ambienceVolume: Float {
        get { defaults.object(forKey: "sr.audio.ambience.volume") as? Float ?? 0.28 }
        set { let value = min(1, max(0, newValue)); defaults.set(value, forKey: "sr.audio.ambience.volume"); ambience.volume = value }
    }

    private init() {
        effectsEnabled = defaults.object(forKey: "sr.audio.effects.enabled") as? Bool ?? true
        musicEnabled = defaults.object(forKey: "sr.audio.music.enabled") as? Bool ?? true
        ambienceEnabled = defaults.object(forKey: "sr.audio.ambience.enabled") as? Bool ?? true
        music = SoundDeck(track: SoundDesign.homeTrack, volume: defaults.object(forKey: "sr.audio.music.volume") as? Float ?? 0.45)
        ambience = SoundDeck(track: "atlas_ambience", volume: defaults.object(forKey: "sr.audio.ambience.volume") as? Float ?? 0.28)
        // Ambient: the silent switch is respected and the player's own music or podcast goes on.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        effects.volume = effectsVolume
        effects.load { Self.file(named: $0) }
        watchTheSession()
    }

    deinit { observers.forEach { NotificationCenter.default.removeObserver($0) } }

    // MARK: Effects

    /// - Parameter pan: where on the board it happens, from −1 at the left edge to 1 at the right.
    func play(_ event: GameAudioEvent, pan: Float = 0) { play(event, step: 1, pan: pan) }

    /// The chimes of one wave. Later waves of a cascade ring higher.
    func playMatch(gemCount: Int, cascade: Int, pan: Float = 0) {
        play(gemCount >= 5 ? .matchFive : (gemCount == 4 ? .matchFour : .matchThree), step: cascade, pan: pan)
    }

    /// A rare reward. Each tier adds one more, higher chime to the fanfare.
    func playReward(_ event: GameAudioEvent, tier: Int) {
        play(event)
        for step in 1..<max(1, min(3, tier)) { play(.cascade, step: 2 + step * 2, pan: 0) }
    }

    func playCascade(_ step: Int) { play(.cascade, step: step, pan: 0) }

    /// The powers that fire in one wave, named by `GemPower.rawValue`.
    func playPowers(_ powers: Set<String>) { SoundDesign.event(forPowers: powers).forEach { play($0) } }

    private func play(_ event: GameAudioEvent, step: Int, pan: Float) {
        guard effectsEnabled, !isAway else { return }
        let cue = SoundDesign.cue(for: event)
        let pitch = cue.climbs ? SoundDesign.climb(step) + SoundDesign.key(ofTrack: music.track) : 0
        guard effects.play(event, semitones: pitch, pan: pan), cue.duck > 0 else { return }
        duck(by: cue.duck, for: cue.duckTime)
    }

    private func duck(by amount: Float, for time: TimeInterval) {
        duckTask?.cancel()
        music.setRoom(1 - amount, over: 0.08)
        duckTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(time))
            guard !Task.isCancelled else { return }
            self?.music.setRoom(1, over: 0.7)
        }
    }

    // MARK: Music and ambience

    func trackForCurrentLevel(_ level: Int) -> String { SoundDesign.track(forLevel: level) }

    func startMusic(named track: String) {
        if track != music.track { music.setTempo(1) }
        let air = SoundDesign.ambience(forTrack: track)
        if canPlayMusic { music.play(track, at: Self.file(named: track)) } else { music.choose(track) }
        if ambienceEnabled, !isAway { ambience.play(air, at: Self.file(named: air)) } else { ambience.choose(air) }
    }

    /// Lets the music lean forward while the last moves are counted.
    func follow(movesLeft: Int, isPlaying: Bool) { music.setTempo(SoundDesign.tempo(movesLeft: movesLeft, isPlaying: isPlaying)) }

    func pauseMusic() {
        isAway = true
        duckTask?.cancel()
        music.setRoom(1, over: 0)
        music.pause()
        ambience.pause()
        effects.hold()
    }

    func resumeCurrentMusic() {
        isAway = false
        effects.resume()
        refreshMusic()
        refreshAmbience()
    }

    private func refreshMusic() {
        if canPlayMusic { music.play(music.track, at: Self.file(named: music.track)) } else { music.pause() }
    }

    private func refreshAmbience() {
        if ambienceEnabled, !isAway { ambience.play(ambience.track, at: Self.file(named: ambience.track)) } else { ambience.pause() }
    }

    /// Two songs at once help nobody: when the player's own music is on, the score waits.
    private var canPlayMusic: Bool { musicEnabled && !isAway && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint }

    // MARK: The phone

    private func watchTheSession() {
        let center = NotificationCenter.default, session = AVAudioSession.sharedInstance()
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt, let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            // The system may end an interruption without allowing sound again. That is respected.
            let options = AVAudioSession.InterruptionOptions(rawValue: note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            Task { @MainActor in
                if type == .began { self?.pauseMusic() } else if options.contains(.shouldResume) { self?.resumeCurrentMusic() }
            }
        })
        observers.append(center.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification, object: session, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refreshMusic() }
        })
    }

    nonisolated private static func file(named name: String) -> URL? {
        for kind in ["m4a", "wav"] {
            // XcodeGen copies the Audio group flat into the app; a folder reference would keep the folder.
            if let url = Bundle.main.url(forResource: name, withExtension: kind) ?? Bundle.main.url(forResource: name, withExtension: kind, subdirectory: "Audio") { return url }
        }
        return nil
    }
}

/// Haptics are independently configurable and never required to understand a move.
@MainActor
enum GameHaptics {
    /// Kept ready, so the tap is felt with the picture and not after it.
    private static var generators: [Int: UIImpactFeedbackGenerator] = [:]
    private static let key = "sr.haptics.enabled"
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard enabled else { return }
        let generator = generators[style.rawValue] ?? UIImpactFeedbackGenerator(style: style)
        generators[style.rawValue] = generator
        generator.impactOccurred()
        generator.prepare()
    }
}
