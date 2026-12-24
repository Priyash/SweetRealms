import AVFoundation
import Foundation
import QuartzCore

/// What every effect clip is stored as.
private let clipFormat = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)

/// Plays the effects. Every clip is already in memory and every voice already wired, so a sound
/// starts with the frame that asked for it and nothing is loaded in the middle of a turn.
///
///     voice (player → pitch) × 16 ─┐
///                                  ├─ effects bus → output
///     voice (player → pitch) × 16 ─┘
@MainActor
final class SoundEngine {
    private struct Voice { let player = AVAudioPlayerNode(); let pitch = AVAudioUnitVarispeed() }

    private let engine = AVAudioEngine()
    private let bus = AVAudioMixerNode()
    private var voices: [Voice] = []
    private var book: VoiceBook
    private var clips: [GameAudioEvent: AVAudioPCMBuffer] = [:]
    private var configurationObserver: NSObjectProtocol?
    private var isWired = false
    private var isHeld = false

    var volume: Float = 1 { didSet { bus.outputVolume = volume } }

    init(voices count: Int = 16) {
        book = VoiceBook(voices: count)
        voices = (0..<count).map { _ in Voice() }
        // Headphones, a speaker or a call can change the output; the graph then has to be started again.
        configurationObserver = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.restart() }
        }
    }

    deinit { if let configurationObserver { NotificationCenter.default.removeObserver(configurationObserver) } }

    /// Reads the clips away from the main thread.
    func load(from locate: @escaping @Sendable (String) -> URL?) {
        Task.detached(priority: .utility) { [weak self] in
            var found: [GameAudioEvent: AVAudioPCMBuffer] = [:]
            for event in GameAudioEvent.allCases {
                guard let url = locate(event.rawValue), let buffer = Self.read(url) else { continue }
                found[event] = buffer
            }
            let ready = found
            await MainActor.run { [weak self] in self?.clips = ready }
        }
    }

    /// A clip in any other format would stop the app when it is scheduled, so it is left out instead.
    nonisolated private static func read(_ url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url), let format = clipFormat, file.processingFormat == format,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil, buffer.frameLength > 0 else { return nil }
        return buffer
    }

    /// - Parameters:
    ///   - semitones: added to the clip's own pitch.
    ///   - pan: −1 for the left edge of the board, 1 for the right.
    @discardableResult
    func play(_ event: GameAudioEvent, semitones: Float = 0, pan: Float = 0) -> Bool {
        guard !isHeld, let clip = clips[event], start() else { return false }
        let cue = SoundDesign.cue(for: event), rate = powf(2, (semitones + Float.random(in: -1...1) * cue.drift * 0.5) / 12)
        let length = Double(clip.frameLength) / clip.format.sampleRate / Double(rate)
        guard let index = book.claim(event, cue: cue, at: CACurrentMediaTime(), lasting: length) else { return false }
        let voice = voices[index]
        voice.pitch.rate = rate
        voice.player.volume = cue.gain
        voice.player.pan = min(1, max(-1, pan)) * 0.6
        voice.player.scheduleBuffer(clip, at: nil, options: .interrupts, completionHandler: nil)
        if !voice.player.isPlaying { voice.player.play() }
        return true
    }

    func hold() {
        isHeld = true
        engine.pause()
    }

    func resume() { isHeld = false }

    func silence() {
        voices.forEach { $0.player.stop() }
        book.reset()
    }

    private func start() -> Bool {
        if engine.isRunning { return true }
        wire()
        do { try engine.start() } catch { return false }
        return true
    }

    private func restart() {
        voices.forEach { $0.player.stop() }
        book.reset()
        guard !isHeld, !clips.isEmpty else { return }
        _ = start()
    }

    private func wire() {
        guard !isWired, let format = clipFormat else { return }
        isWired = true
        engine.attach(bus)
        engine.connect(bus, to: engine.mainMixerNode, format: nil)
        bus.outputVolume = volume
        for voice in voices {
            engine.attach(voice.player)
            engine.attach(voice.pitch)
            engine.connect(voice.player, to: voice.pitch, format: format)
            engine.connect(voice.pitch, to: bus, format: format)
        }
    }
}
