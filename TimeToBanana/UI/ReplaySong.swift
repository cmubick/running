//
//  ReplaySong.swift
//  TimeToBanana
//
//  A chiptune for each replay, written on the spot: upbeat pop punk on an NES
//  sound chip. Pulse-wave power chords chug in eighths, a triangle bass drives
//  under them, a pulse lead plays a hook built from the chords, and noise plays
//  a fast punk beat (kick, snare on 2 and 4, hats). Same instruments as the
//  sound effects, nothing recorded.
//
//  Every replay gets a new song: the seed mixes the run with how many replays
//  have played, so key, progression, hook and tempo change each time. Shorter
//  runs are faster and punchier; long runs are a little slower and lift a key
//  for the last chorus (a second wind). Races count in "3, 2, 1, GO" and get a
//  harmony over the lead and a big ending.
//

import Foundation

nonisolated struct ReplaySong: Sendable {
    /// Meters of the run.
    var meters: Double
    var isRace: Bool
    var seed: UInt64
    /// How long the song lasts: the replay's length.
    var seconds: Double

    static let sampleRate = SoundSynth.sampleRate

    /// Beats per minute by how far the run went: short and fast, long and steady.
    var tempo: Double {
        let km = meters / 1000
        let base: Double = km < 6 ? 192 : km < 12 ? 182 : km < 25 ? 172 : 162
        return base + (isRace ? 6 : 0)
    }

    /// Long runs lift a key for the last chorus.
    var hasKeyChange: Bool { meters >= 15_000 }

    /// Pop punk loves these, in scale degrees of a major key.
    static let progressions: [[Int]] = [
        [0, 4, 5, 3],   // I V vi IV
        [5, 3, 0, 4],   // vi IV I V
        [0, 3, 5, 4],   // I IV vi V
        [0, 4, 3, 4],   // I V IV V
        [0, 5, 3, 4],   // I vi IV V
        [3, 0, 4, 5],   // IV I V vi
    ]
    static let majorScale = [0, 2, 4, 5, 7, 9, 11]
    /// Roots of the keys it can be in, as MIDI notes in the bass range (E, G, A, C, D, F).
    static let keys = [40, 43, 45, 48, 50, 41]

    /// A run-and-rotation seed: the same run gives a different song each replay.
    static func seed(runID: String, replayNumber: Int) -> UInt64 {
        var hash: UInt64 = 1_469_598_103_934_665_603
        for byte in runID.utf8 { hash = (hash ^ UInt64(byte)) &* 1_099_511_628_211 }
        return hash &+ UInt64(replayNumber) &* 0x9E37_79B9_7F4A_7C15
    }

    // MARK: Writing it

    /// The song's samples, from -1 to 1.
    func render() -> [Float] {
        var random = SeededGenerator(seed: seed)
        var out = [Float](repeating: 0, count: Int(seconds * Self.sampleRate))
        let beat = 60 / tempo
        let eighth = beat / 2
        let bar = beat * 4
        let progression = Self.progressions[Int.random(in: 0..<Self.progressions.count, using: &random)]
        let key = Self.keys[Int.random(in: 0..<Self.keys.count, using: &random)]
        let leadDuty = [0.25, 0.125, 0.25][Int.random(in: 0..<3, using: &random)]
        // The hook: one bar of rhythm for verses, a longer-note one for choruses.
        let verseRhythm = Self.rhythm(chorus: false, using: &random)
        let chorusRhythm = Self.rhythm(chorus: true, using: &random)
        let totalBars = Int(seconds / bar)
        // Sections of 4 bars: intro, verse, chorus, verse, chorus... the last bar a big chord.
        var time = 0.0
        if isRace {
            // "3, 2, 1, GO!" before the band comes in.
            for count in 0..<3 {
                addSquare(&out, at: time + Double(count) * beat, length: beat * 0.4, midi: 81, duty: 0.5, level: 0.13)
            }
            addSquare(&out, at: time + 3 * beat, length: beat * 0.9, midi: 93, duty: 0.5, level: 0.13)
            time += bar
        }
        var barIndex = isRace ? 1 : 0
        var walk = 2
        while barIndex < totalBars {
            let section = (barIndex - (isRace ? 1 : 0)) / 4
            let lastBar = barIndex == totalBars - 1
            let isIntro = section == 0
            let isChorus = section > 0 && section % 2 == 0
            let lift = hasKeyChange && barIndex >= totalBars - 5 ? 2 : 0
            let degree = progression[barIndex % 4]
            let root = key + Self.majorScale[degree] + lift
            if lastBar {
                // The ending: one ringing chord and a crash.
                addSquare(&out, at: time, length: bar * 0.95, midi: root + 12, duty: 0.5, level: 0.07)
                addSquare(&out, at: time, length: bar * 0.95, midi: root + 19, duty: 0.5, level: 0.06)
                addSquare(&out, at: time, length: bar * 0.95, midi: root + 36, duty: leadDuty, level: 0.09)
                if isRace { addSquare(&out, at: time, length: bar * 0.95, midi: root + 40, duty: 0.25, level: 0.06) }
                addTriangle(&out, at: time, length: bar * 0.95, midi: root, level: 0.3)
                addKick(&out, at: time)
                addNoise(&out, at: time, length: 1.2, hold: 1, level: 0.12, decay: 0.4, random: &random)
                break
            }
            // Power chords (root and fifth), palm-muted chugs in eighths; open on choruses.
            for step in 0..<8 {
                let at = time + Double(step) * eighth
                let length = isChorus ? eighth * 0.9 : eighth * 0.55
                addSquare(&out, at: at, length: length, midi: root + 12, duty: 0.5, level: 0.05)
                addSquare(&out, at: at, length: length, midi: root + 19, duty: 0.5, level: 0.04)
                // Bass: root eighths, jumping the octave on the off-beats in choruses.
                let bassNote = isChorus && step % 2 == 1 ? root + 12 : root
                addTriangle(&out, at: at, length: eighth * 0.85, midi: bassNote, level: 0.3)
            }
            // Drums: kick on 1 and the "and" of 2 and 3, snare on 2 and 4, hats in eighths.
            for step in 0..<8 {
                let at = time + Double(step) * eighth
                if [0, 3, 4].contains(step) { addKick(&out, at: at) }
                if step == 2 || step == 6 { addNoise(&out, at: at, length: 0.12, hold: 2, level: 0.16, decay: 0.05, random: &random) }
                addNoise(&out, at: at, length: 0.03, hold: 1, level: isChorus ? 0.05 : 0.035, decay: 0.012, random: &random)
            }
            if isChorus && barIndex % 4 == 0 {
                addNoise(&out, at: time, length: 0.8, hold: 1, level: 0.09, decay: 0.3, random: &random)
            }
            // A fill into each new section.
            if barIndex % 4 == 3 {
                for step in 4..<8 {
                    addNoise(&out, at: time + Double(step) * eighth + eighth / 2, length: 0.06, hold: 3, level: 0.1,
                             decay: 0.03, random: &random)
                }
            }
            // The lead, after the intro: chord tones on the hook's rhythm, an octave up in choruses.
            if !isIntro {
                let rhythm = isChorus ? chorusRhythm : verseRhythm
                let chordTones = [degree, degree + 2, degree + 4]
                for (step, length) in rhythm {
                    // Walk mostly by step around the chord, landing on chord tones on the beat.
                    if step % 2 == 0 {
                        walk = chordTones[Int.random(in: 0..<3, using: &random)]
                    } else {
                        walk += Bool.random(using: &random) ? 1 : -1
                    }
                    let midi = key + Self.scaleNote(walk) + 24 + (isChorus ? 12 : 0) + lift
                    let at = time + Double(step) * eighth
                    addSquare(&out, at: at, length: Double(length) * eighth * 0.9, midi: midi,
                              duty: isChorus ? 0.5 : leadDuty, level: 0.09)
                    // Races sing in harmony: a third above.
                    if isRace && isChorus {
                        let harmony = key + Self.scaleNote(walk + 2) + 36 + lift
                        addSquare(&out, at: at, length: Double(length) * eighth * 0.9, midi: harmony, duty: 0.125, level: 0.045)
                    }
                }
            }
            time += bar
            barIndex += 1
        }
        // Keep it from clipping.
        let peak = out.reduce(0) { max($0, abs($1)) }
        if peak > 0.95 { for i in out.indices { out[i] *= 0.95 / peak } }
        return out
    }

    /// Semitones above the key for a scale degree, any octave.
    static func scaleNote(_ degree: Int) -> Int {
        let octave = Int((Double(degree) / 7).rounded(.down))
        let index = ((degree % 7) + 7) % 7
        return octave * 12 + majorScale[index]
    }

    /// A bar's rhythm: (eighth-note step, length in eighths). Verses are busy,
    /// choruses sing longer notes.
    static func rhythm(chorus: Bool, using random: inout SeededGenerator) -> [(Int, Int)] {
        let verses: [[(Int, Int)]] = [
            [(0, 1), (1, 1), (2, 2), (4, 1), (5, 1), (6, 2)],
            [(0, 2), (2, 1), (3, 1), (4, 2), (6, 1), (7, 1)],
            [(0, 1), (1, 2), (3, 1), (4, 1), (5, 3)],
            [(0, 3), (3, 1), (4, 1), (5, 1), (6, 2)],
        ]
        let choruses: [[(Int, Int)]] = [
            [(0, 3), (3, 3), (6, 2)],
            [(0, 2), (2, 2), (4, 4)],
            [(0, 4), (4, 2), (6, 2)],
            [(0, 1), (1, 3), (4, 4)],
        ]
        let set = chorus ? choruses : verses
        return set[Int.random(in: 0..<set.count, using: &random)]
    }

    // MARK: Instruments, added into the buffer in place

    static func frequency(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }

    private func addSquare(_ out: inout [Float], at start: Double, length: Double, midi: Int, duty: Double, level: Double) {
        let from = Int(start * Self.sampleRate), count = Int(length * Self.sampleRate)
        let step = Self.frequency(midi) / Self.sampleRate
        var phase = 0.0
        for i in 0..<count where from + i < out.count {
            let progress = Double(i) / Double(count)
            // A little decay, and a quick fade at the end so notes don't click.
            let release = min(1, Double(count - i) / 60)
            let wave: Double = phase < duty ? 1 : -1
            out[from + i] += Float(wave * level * (1 - 0.35 * progress) * release)
            phase += step
            if phase >= 1 { phase -= 1 }
        }
    }

    private func addTriangle(_ out: inout [Float], at start: Double, length: Double, midi: Int, level: Double) {
        let from = Int(start * Self.sampleRate), count = Int(length * Self.sampleRate)
        let step = Self.frequency(midi) / Self.sampleRate
        var phase = 0.0
        for i in 0..<count where from + i < out.count {
            let release = min(1, Double(count - i) / 60)
            let wave = phase < 0.5 ? 4 * phase - 1 : 3 - 4 * phase
            out[from + i] += Float(wave * level * release)
            phase += step
            if phase >= 1 { phase -= 1 }
        }
    }

    /// A kick: a triangle diving from 150 Hz.
    private func addKick(_ out: inout [Float], at start: Double) {
        let from = Int(start * Self.sampleRate), count = Int(0.09 * Self.sampleRate)
        var phase = 0.0
        for i in 0..<count where from + i < out.count {
            let progress = Double(i) / Double(count)
            phase += (150 - 105 * progress) / Self.sampleRate
            let p = phase.truncatingRemainder(dividingBy: 1)
            let wave = p < 0.5 ? 4 * p - 1 : 3 - 4 * p
            out[from + i] += Float(wave * 0.4 * (1 - progress))
        }
    }

    private func addNoise(_ out: inout [Float], at start: Double, length: Double, hold: Int, level: Double, decay: Double,
                          random: inout SeededGenerator) {
        let from = Int(start * Self.sampleRate), count = Int(length * Self.sampleRate)
        var value = 0.0
        for i in 0..<count where from + i < out.count {
            if i % max(1, hold) == 0 { value = Bool.random(using: &random) ? 1 : -1 }
            out[from + i] += Float(value * level * exp(-Double(i) / Self.sampleRate / decay))
        }
    }
}
