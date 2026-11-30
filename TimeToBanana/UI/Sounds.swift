//
//  Sounds.swift
//  TimeToBanana
//
//  8-bit sound effects, generated in code so the app ships no audio files:
//  square waves, a triangle and noise, like an NES sound chip. The synth is
//  Skate's. Sound is off until the user turns it on (ME > SOUND); it follows
//  the silent switch and never stops the user's own music.
//

import AVFoundation

nonisolated enum Sound: CaseIterable, Sendable {
    /// Any button.
    case tap
    /// Changing tabs.
    case tab
    /// A dropdown or picker clicking to a new choice.
    case click
    /// A switch flipped on or off.
    case toggle
    /// Typing a digit in the pace calculator.
    case digit
    /// Swapping a clothing item warmer or cooler.
    case swap
    /// Saving a journal entry.
    case save
    /// Deleting something.
    case delete
    /// Picking a running buddy.
    case bark
    /// A race added to the journal.
    case raceAdded
    /// A race countdown ticking down.
    case countdown
    /// Race day!
    case raceDay
    /// A goal time beaten: the trophy jingle.
    case goalBeaten
    /// Something that doesn't make sense, like a 4-minute 5K.
    case hmm
    /// Passing a mile or km flag in a replay: a coin-grab ding.
    case mileFlag
}

/// Builds each sound's samples, from -1 to 1.
nonisolated enum SoundSynth {
    static let sampleRate = 22_050.0

    /// A square wave that glides from one pitch to another and fades out.
    static func square(from start: Double, to end: Double, seconds: Double, level: Double, duty: Double = 0.5) -> [Double] {
        let count = Int(seconds * sampleRate)
        var phase = 0.0
        return (0..<count).map { index in
            let progress = Double(index) / Double(max(count, 1))
            phase += (start + (end - start) * progress) / sampleRate
            let wave: Double = phase.truncatingRemainder(dividingBy: 1) < duty ? 1 : -1
            return wave * level * (1 - progress)
        }
    }

    /// A triangle wave, the NES's bass voice.
    static func triangle(_ frequency: Double, seconds: Double, level: Double) -> [Double] {
        let count = Int(seconds * sampleRate)
        return (0..<count).map { index in
            let t = Double(index) / sampleRate
            let phase = (t * frequency).truncatingRemainder(dividingBy: 1)
            let wave = phase < 0.5 ? 4 * phase - 1 : 3 - 4 * phase
            return wave * level * (1 - Double(index) / Double(max(count, 1)))
        }
    }

    /// Noise, held for `hold` samples at a time: long holds sound low and crunchy.
    static func noise(seconds: Double, hold: Int, level: Double, decay: Double, seed: UInt64) -> [Double] {
        var generator = SeededGenerator(seed: seed)
        let count = Int(seconds * sampleRate)
        var value = 0.0
        return (0..<count).map { index in
            if index % max(1, hold) == 0 { value = Bool.random(using: &generator) ? 1 : -1 }
            let t = Double(index) / sampleRate
            return value * level * exp(-t / decay)
        }
    }

    static func mix(_ a: [Double], _ b: [Double]) -> [Double] {
        let count = max(a.count, b.count)
        return (0..<count).map { (index: Int) -> Double in
            (index < a.count ? a[index] : 0) + (index < b.count ? b[index] : 0)
        }
    }

    static func silence(_ seconds: Double) -> [Double] {
        [Double](repeating: 0, count: Int(seconds * sampleRate))
    }

    static func samples(for sound: Sound) -> [Double] {
        func note(_ frequency: Double, _ seconds: Double, level: Double = 0.15, duty: Double = 0.25) -> [Double] {
            square(from: frequency, to: frequency, seconds: seconds, level: level, duty: duty)
        }
        switch sound {
        case .tap:
            return note(1320, 0.03, level: 0.12, duty: 0.125)
        case .tab:
            return note(880, 0.03, level: 0.12) + note(1175, 0.04, level: 0.12)
        case .click:
            return mix(note(1760, 0.015, level: 0.1, duty: 0.125),
                       noise(seconds: 0.02, hold: 1, level: 0.1, decay: 0.005, seed: 1))
        case .toggle:
            return note(660, 0.03, level: 0.13, duty: 0.5) + note(990, 0.05, level: 0.13, duty: 0.5)
        case .digit:
            return note(1568, 0.025, level: 0.1, duty: 0.125)
        case .swap:
            return square(from: 440, to: 880, seconds: 0.08, level: 0.14, duty: 0.25)
        case .save:
            return note(784, 0.06) + note(1047, 0.06) + note(1568, 0.12, duty: 0.5)
        case .delete:
            return mix(square(from: 600, to: 120, seconds: 0.18, level: 0.15, duty: 0.5),
                       noise(seconds: 0.12, hold: 6, level: 0.2, decay: 0.04, seed: 2))
        case .bark:
            // Two quick yaps: a noisy burst on a falling square.
            let yap = mix(square(from: 700, to: 380, seconds: 0.07, level: 0.18, duty: 0.25),
                          noise(seconds: 0.06, hold: 3, level: 0.2, decay: 0.02, seed: 3))
            return yap + silence(0.06) + yap
        case .raceAdded:
            let notes: [Double] = [523, 659, 784]
            return notes.flatMap { note($0, 0.07) } + note(1047, 0.18, duty: 0.5)
        case .countdown:
            return note(988, 0.05, level: 0.13, duty: 0.5)
        case .raceDay:
            let notes: [Double] = [523, 523, 523, 659, 784]
            let fanfare = notes.flatMap { note($0, 0.08, duty: 0.5) + silence(0.02) } + note(1047, 0.35, duty: 0.5)
            return mix(fanfare, silence(0.5) + triangle(262, seconds: 0.35, level: 0.3))
        case .goalBeaten:
            let notes: [Double] = [784, 988, 1175, 1568]
            let jingle = notes.flatMap { note($0, 0.08, duty: 0.5) } + note(2093, 0.3, duty: 0.5)
            return mix(jingle, silence(0.32) + triangle(196, seconds: 0.3, level: 0.3))
        case .hmm:
            return square(from: 330, to: 290, seconds: 0.09, level: 0.13, duty: 0.5)
                + square(from: 290, to: 250, seconds: 0.12, level: 0.13, duty: 0.5)
        case .mileFlag:
            return note(1319, 0.05, level: 0.16, duty: 0.5) + note(1976, 0.22, level: 0.16, duty: 0.5)
        }
    }
}

/// Plays the sound effects. Every sound is a buffer in memory played through an
/// audio engine, with a few voices taking turns so sounds can overlap.
final class Sounds {
    static let shared = Sounds()
    private static let voiceCount = 4

    /// Set from the user's settings. Off by default.
    var isOn = false

    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: SoundSynth.sampleRate, channels: 1)!
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var voices: [AVAudioPlayerNode] = []
    private var nextVoice = 0
    private var isSetUp = false
    /// The replay's song, on its own voice.
    private let songVoice = AVAudioPlayerNode()
    private let songFormat = AVAudioFormat(standardFormatWithSampleRate: Chiptune.sampleRate, channels: 1)!
    private var song: AVAudioPCMBuffer?

    /// Makes every sound and sets up the audio session. Done on the first sound anyway.
    func prepare() {
        guard !isSetUp else { return }
        isSetUp = true
        // Ambient: the silent switch mutes the app, and the user's own music keeps playing.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for sound in Sound.allCases {
            let samples = SoundSynth.samples(for: sound)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
                  let channel = buffer.floatChannelData?[0] else { continue }
            buffer.frameLength = AVAudioFrameCount(samples.count)
            for (index, sample) in samples.enumerated() { channel[index] = Float(max(-1, min(1, sample))) }
            buffers[sound] = buffer
        }
        voices = (0..<Self.voiceCount).map { _ in
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: engine.mainMixerNode, format: format)
            voice.volume = 0.6
            return voice
        }
        engine.attach(songVoice)
        engine.connect(songVoice, to: engine.mainMixerNode, format: songFormat)
        songVoice.volume = 0.55
    }

    /// Starts the engine if it isn't running (it stops for calls and the background).
    private func ready() -> Bool {
        prepare()
        if !engine.isRunning {
            do { try engine.start() } catch { return false }
        }
        return true
    }

    // MARK: Replay songs

    /// Loads a song to play with `playSong(from:)`.
    func loadSong(_ samples: [Float]) {
        prepare()
        stopSong()
        guard let buffer = AVAudioPCMBuffer(pcmFormat: songFormat, frameCapacity: AVAudioFrameCount(max(1, samples.count))),
              let channel = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            channel.update(from: source.baseAddress!, count: samples.count)
        }
        song = buffer
    }

    /// Plays the loaded song from a fraction of the way through (0 to 1).
    func playSong(from fraction: Double) {
        guard isOn, let song, ready() else { return }
        songVoice.stop()
        let start = AVAudioFrameCount(Double(song.frameLength) * max(0, min(1, fraction)))
        let remaining = song.frameLength - min(start, song.frameLength)
        guard remaining > 0,
              let part = AVAudioPCMBuffer(pcmFormat: songFormat, frameCapacity: remaining),
              let from = song.floatChannelData?[0], let to = part.floatChannelData?[0] else { return }
        part.frameLength = remaining
        to.update(from: from + Int(start), count: Int(remaining))
        songVoice.scheduleBuffer(part, at: nil)
        songVoice.play()
    }

    func stopSong() {
        songVoice.stop()
    }

    /// Done with the song: stop it and free its memory.
    func unloadSong() {
        stopSong()
        song = nil
    }

    func play(_ sound: Sound) {
        guard isOn, ready(), let buffer = buffers[sound] else { return }
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.stop()
        voice.scheduleBuffer(buffer, at: nil)
        voice.play()
    }
}
