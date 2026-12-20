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
            if musicEnabled { resumeMusicIfAvailable() } else { musicPlayer?.pause() }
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
                }
            }
        }
    }

    var ambienceVolume: Float {
        get { defaults.object(forKey: "sr.audio.ambience.volume") as? Float ?? 0.28 }
        set { let value = min(1, max(0, newValue)); defaults.set(value, forKey: "sr.audio.ambience.volume"); ambiencePlayer?.volume = value }
    }

    var musicVolume: Float {
        get { defaults.object(forKey: "sr.audio.music.volume") as? Float ?? 0.45 }
        set {
            let value = min(1, max(0, newValue))
            defaults.set(value, forKey: "sr.audio.music.volume")
            musicPlayer?.volume = value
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
        currentMusicTrack = track
        if musicEnabled, let url = audioURL(named: track) {
            do {
                musicPlayer?.stop()
                let player = try AVAudioPlayer(contentsOf: url)
                player.numberOfLoops = -1
                player.volume = musicVolume
                player.prepareToPlay()
                player.play()
                musicPlayer = player
            } catch {
                musicPlayer = nil
            }
        } else {
            musicPlayer?.stop()
            musicPlayer = nil
        }

        // Ambience is an independent layer and should remain available when
        // the player mutes the melodic score.
        startAmbience(named: ambienceForMusicTrack(track))
    }

    func startAmbience(named track: String) {
        currentAmbienceTrack = track
        guard ambienceEnabled, let url = audioURL(named: track) else {
            ambiencePlayer?.stop()
            ambiencePlayer = nil
            return
        }
        do {
            ambiencePlayer?.stop()
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = ambienceVolume
            player.prepareToPlay()
            player.play()
            ambiencePlayer = player
        } catch {
            ambiencePlayer = nil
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
    }

    func pauseMusic() {
        musicPlayer?.pause()
        ambiencePlayer?.pause()
    }

    func resumeCurrentMusic() {
        if musicEnabled {
            if let musicPlayer {
                musicPlayer.volume = musicVolume
                musicPlayer.play()
            } else {
                startMusic(named: currentMusicTrack)
            }
        } else {
            musicPlayer?.pause()
        }

        if ambienceEnabled {
            if let ambiencePlayer {
                ambiencePlayer.volume = ambienceVolume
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
            if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio") {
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
