import AVFoundation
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
}

@MainActor
final class GameAudioManager {
    static let shared = GameAudioManager()

    private let defaults = UserDefaults.standard
    private var players: [AVAudioPlayer] = []
    private var musicPlayer: AVAudioPlayer?
    private var interruptionObserver: NSObjectProtocol?
    private var currentMusicTrack = "realm_theme"

    var effectsEnabled: Bool {
        get { defaults.object(forKey: "sr.audio.effects.enabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "sr.audio.effects.enabled"); if !newValue { players.forEach { $0.stop() }; players.removeAll() } }
    }

    var musicEnabled: Bool {
        get { defaults.object(forKey: "sr.audio.music.enabled") as? Bool ?? true }
        set {
            defaults.set(newValue, forKey: "sr.audio.music.enabled")
            if newValue { resumeMusicIfAvailable() } else { musicPlayer?.pause() }
        }
    }

    var effectsVolume: Float {
        get { defaults.object(forKey: "sr.audio.effects.volume") as? Float ?? 0.8 }
        set { let value = min(1, max(0, newValue)); defaults.set(value, forKey: "sr.audio.effects.volume"); players.forEach { $0.volume = value } }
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
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            Task { @MainActor in
                if type == .ended { self?.resumeMusicIfAvailable() }
                else { self?.musicPlayer?.pause() }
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
        guard musicEnabled, let url = audioURL(named: track) else {
            musicPlayer?.stop()
            musicPlayer = nil
            return
        }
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
    }

    func stopMusic() {
        musicPlayer?.stop()
        musicPlayer = nil
    }

    func pauseMusic() {
        musicPlayer?.pause()
    }

    func resumeCurrentMusic() {
        guard musicEnabled else { return }
        if let musicPlayer {
            musicPlayer.volume = musicVolume
            musicPlayer.play()
        } else {
            startMusic(named: currentMusicTrack)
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
