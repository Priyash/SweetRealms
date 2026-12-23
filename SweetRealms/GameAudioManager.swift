import AVFoundation
import Combine
import Foundation
import UIKit

enum GameAudioEvent: String {
    case swap = "swap"
    case invalidMove = "invalid_move"
    case matchThree = "match_3"
    case matchFour = "match_4"
    case matchFive = "match_5"
    case cascade = "cascade"
    case blockerHit = "blocker_hit"
    case blockerBreak = "blocker_break"
    case hammer = "hammer"
    case prism = "prism"
    case wrappedJewel = "wrapped_jewel"
    case overdrive = "overdrive"
    case surge = "surge"
    case shuffle = "shuffle"
    case victory = "victory"
    case defeat = "defeat"
    case reward = "reward"
    case levelSelect = "level_select"
    case levelLaunch = "level_launch"
    case starAward = "star_award"
    case restoration = "restoration"
    case chapterTransition = "chapter_transition"
}

@MainActor
final class GameAudioManager: ObservableObject {
    static let shared = GameAudioManager()

    private let defaults = UserDefaults.standard
    private var players: [AVAudioPlayer] = []
    private var musicPlayer: AVAudioPlayer?
    private var ambiencePlayer: AVAudioPlayer?
    private var interruptionObserver: NSObjectProtocol?
    private var currentMusicTrack = "realm_theme"
    private var currentAmbienceTrack = "atlas_ambience"
    private var retiringMusicPlayers: [AVAudioPlayer] = []
    private var retiringAmbiencePlayers: [AVAudioPlayer] = []
    private var musicFadeTask: Task<Void, Never>?
    private var ambienceFadeTask: Task<Void, Never>?
    private let trackTransitionDuration: TimeInterval = 0.75

    @Published var effectsEnabled: Bool {
        didSet {
            defaults.set(effectsEnabled, forKey: "sr.audio.effects.enabled")
            if !effectsEnabled {
                players.forEach { $0.stop() }
                players.removeAll()
            }
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            defaults.set(musicEnabled, forKey: "sr.audio.music.enabled")
            if musicEnabled {
                resumeMusicIfAvailable()
            } else {
                musicPlayer?.pause()
                stopRetiringMusicPlayers()
            }
        }
    }

    var effectsVolume: Float {
        get { defaults.object(forKey: "sr.audio.effects.volume") as? Float ?? 0.8 }
        set { let value = min(1, max(0, newValue)); defaults.set(value, forKey: "sr.audio.effects.volume"); players.forEach { $0.volume = value } }
    }

    @Published var ambienceEnabled: Bool {
        didSet {
            defaults.set(ambienceEnabled, forKey: "sr.audio.ambience.enabled")
            // Audio asset lookup and player preparation are optional work.
            // Keep the SwiftUI switch state update responsive.
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.ambienceEnabled {
                    self.startAmbience(named: self.currentAmbienceTrack)
                } else {
                    self.ambiencePlayer?.pause()
                    self.stopRetiringAmbiencePlayers()
                }
            }
        }
    }

    var ambienceVolume: Float {
        get { defaults.object(forKey: "sr.audio.ambience.volume") as? Float ?? 0.28 }
        set {
            let value = min(1, max(0, newValue))
            defaults.set(value, forKey: "sr.audio.ambience.volume")
            ambiencePlayer?.setVolume(value, fadeDuration: 0.12)
        }
    }

    var musicVolume: Float {
        get { defaults.object(forKey: "sr.audio.music.volume") as? Float ?? 0.45 }
        set {
            let value = min(1, max(0, newValue))
            defaults.set(value, forKey: "sr.audio.music.volume")
            musicPlayer?.setVolume(value, fadeDuration: 0.12)
        }
    }

    private init() {
        effectsEnabled = defaults.object(forKey: "sr.audio.effects.enabled") as? Bool ?? true
        musicEnabled = defaults.object(forKey: "sr.audio.music.enabled") as? Bool ?? true
        ambienceEnabled = defaults.object(forKey: "sr.audio.ambience.enabled") as? Bool ?? true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            let rawOptions = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions)
            Task { @MainActor in
                switch type {
                case .began:
                    self?.musicPlayer?.pause()
                    self?.ambiencePlayer?.pause()
                case .ended:
                    // The system may end an interruption without granting the
                    // session permission to resume. Respect that decision.
                    if options.contains(.shouldResume) {
                        self?.resumeMusicIfAvailable()
                    }
                @unknown default:
                    break
                }
            }
        }
    }

    deinit {
        if let interruptionObserver { NotificationCenter.default.removeObserver(interruptionObserver) }
    }

    func play(_ event: GameAudioEvent) {
        guard effectsEnabled else { return }
        playFile(event.rawValue, volume: effectsVolume)
    }

    func playMatch(gemCount: Int, cascade _: Int) {
        play(gemCount >= 5 ? .matchFive : (gemCount == 4 ? .matchFour : .matchThree))
    }

    func trackForCurrentLevel(_ level: Int) -> String {
        switch level {
        case 1...10: return "emerald_theme"
        case 11...20: return "crystal_theme"
        default: return "celestial_theme"
        }
    }

    func startMusic(named track: String) {
        let trackChanged = currentMusicTrack != track

        guard musicEnabled else {
            currentMusicTrack = track
            musicPlayer?.stop()
            musicPlayer = nil
            stopRetiringMusicPlayers()
            startAmbience(named: ambienceForMusicTrack(track))
            return
        }

        guard let url = audioURL(named: track) else {
            currentMusicTrack = track
            musicPlayer?.stop()
            musicPlayer = nil
            stopRetiringMusicPlayers()
            startAmbience(named: ambienceForMusicTrack(track))
            return
        }

        // Level changes inside one realm must not restart the same score.
        if !trackChanged, let musicPlayer {
            if !musicPlayer.isPlaying { musicPlayer.play() }
            musicPlayer.setVolume(musicVolume, fadeDuration: 0.15)
            startAmbience(named: ambienceForMusicTrack(track))
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: url)
            nextPlayer.numberOfLoops = -1
            nextPlayer.volume = 0
            nextPlayer.prepareToPlay()
            nextPlayer.play()

            if let outgoingPlayer = musicPlayer, outgoingPlayer.isPlaying {
                outgoingPlayer.setVolume(0, fadeDuration: trackTransitionDuration)
                retiringMusicPlayers.append(outgoingPlayer)
            } else {
                musicPlayer?.stop()
            }

            currentMusicTrack = track
            musicPlayer = nextPlayer
            nextPlayer.setVolume(musicVolume, fadeDuration: trackTransitionDuration)
            scheduleMusicRetirement()
        } catch {
            // A failed optional transition leaves the currently playing score
            // intact; an audio error must never interrupt the game.
        }

        // Ambience remains an independent layer when music is muted.
        startAmbience(named: ambienceForMusicTrack(track))
    }

    func startAmbience(named track: String) {
        let trackChanged = currentAmbienceTrack != track

        guard ambienceEnabled else {
            currentAmbienceTrack = track
            ambiencePlayer?.stop()
            ambiencePlayer = nil
            stopRetiringAmbiencePlayers()
            return
        }

        guard let url = audioURL(named: track) else {
            currentAmbienceTrack = track
            ambiencePlayer?.stop()
            ambiencePlayer = nil
            stopRetiringAmbiencePlayers()
            return
        }

        if !trackChanged, let ambiencePlayer {
            if !ambiencePlayer.isPlaying { ambiencePlayer.play() }
            ambiencePlayer.setVolume(ambienceVolume, fadeDuration: 0.15)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: url)
            nextPlayer.numberOfLoops = -1
            nextPlayer.volume = 0
            nextPlayer.prepareToPlay()
            nextPlayer.play()

            if let outgoingPlayer = ambiencePlayer, outgoingPlayer.isPlaying {
                outgoingPlayer.setVolume(0, fadeDuration: trackTransitionDuration)
                retiringAmbiencePlayers.append(outgoingPlayer)
            } else {
                ambiencePlayer?.stop()
            }

            currentAmbienceTrack = track
            ambiencePlayer = nextPlayer
            nextPlayer.setVolume(ambienceVolume, fadeDuration: trackTransitionDuration)
            scheduleAmbienceRetirement()
        } catch {
            // Keep the previous bed active if the next optional ambience fails.
        }
    }

    private func ambienceForMusicTrack(_ track: String) -> String {
        switch track {
        case "emerald_theme": return "emerald_ambience"
        case "crystal_theme": return "crystal_ambience"
        case "celestial_theme": return "celestial_ambience"
        default: return "atlas_ambience"
        }
    }

    func stopMusic() {
        musicPlayer?.stop()
        musicPlayer = nil
        ambiencePlayer?.stop()
        ambiencePlayer = nil
        stopRetiringMusicPlayers()
        stopRetiringAmbiencePlayers()
    }

    func pauseMusic() {
        musicPlayer?.pause()
        ambiencePlayer?.pause()
        retiringMusicPlayers.forEach { $0.pause() }
        retiringAmbiencePlayers.forEach { $0.pause() }
    }

    private func scheduleMusicRetirement() {
        guard !retiringMusicPlayers.isEmpty else { return }
        musicFadeTask?.cancel()
        musicFadeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard let self, !Task.isCancelled else { return }
            self.retiringMusicPlayers.forEach { $0.stop() }
            self.retiringMusicPlayers.removeAll()
            self.musicFadeTask = nil
        }
    }

    private func scheduleAmbienceRetirement() {
        guard !retiringAmbiencePlayers.isEmpty else { return }
        ambienceFadeTask?.cancel()
        ambienceFadeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard let self, !Task.isCancelled else { return }
            self.retiringAmbiencePlayers.forEach { $0.stop() }
            self.retiringAmbiencePlayers.removeAll()
            self.ambienceFadeTask = nil
        }
    }

    private func stopRetiringMusicPlayers() {
        musicFadeTask?.cancel()
        musicFadeTask = nil
        retiringMusicPlayers.forEach { $0.stop() }
        retiringMusicPlayers.removeAll()
    }

    private func stopRetiringAmbiencePlayers() {
        ambienceFadeTask?.cancel()
        ambienceFadeTask = nil
        retiringAmbiencePlayers.forEach { $0.stop() }
        retiringAmbiencePlayers.removeAll()
    }

    func resumeCurrentMusic() {
        if musicEnabled {
            if let musicPlayer {
                musicPlayer.setVolume(musicVolume, fadeDuration: 0.18)
                musicPlayer.play()
            } else {
                startMusic(named: currentMusicTrack)
            }
        } else {
            musicPlayer?.pause()
        }

        if ambienceEnabled {
            if let ambiencePlayer {
                ambiencePlayer.setVolume(ambienceVolume, fadeDuration: 0.18)
                ambiencePlayer.play()
            } else {
                startAmbience(named: currentAmbienceTrack)
            }
        } else {
            ambiencePlayer?.pause()
        }
    }

    private func resumeMusicIfAvailable() {
        resumeCurrentMusic()
    }

    private func playFile(_ name: String, volume: Float) {
        guard let url = audioURL(named: name) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = volume
            player.prepareToPlay()
            player.play()
            players.removeAll { !$0.isPlaying }
            if players.count >= 16 { players.removeFirst().stop() }
            players.append(player)
        } catch {
            // Optional audio must never interrupt gameplay when an asset cannot play.
        }
    }

    private func audioURL(named name: String) -> URL? {
        for ext in ["m4a", "caf", "wav", "mp3"] {
            // XcodeGen copies the Audio group flat into the bundle; a folder
            // reference would keep the subdirectory. Support both layouts.
            if let url = Bundle.main.url(forResource: name, withExtension: ext)
                ?? Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio") {
                return url
            }
        }
        return nil
    }
}


/// Haptics are independently configurable and never required to understand a move.
enum GameHaptics {
    private static let key = "sr.haptics.enabled"
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard enabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
}
