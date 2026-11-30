//
//  ReplaySongs.swift
//  TimeToBanana
//
//  The replay soundtrack, written for `Chiptune` the way Skate's level music
//  is: upbeat pop punk played on an NES. Palm-muted verses, big open choruses,
//  a bright lead. All original.
//
//  Two songs for each kind of run, so replays in a row don't repeat:
//  - short runs (under 6 km): the fastest, bounciest songs
//  - medium runs: steady and catchy
//  - long runs (15 km and up): slower anthems, and the last chorus lifts a key
//    (a second wind)
//  - races: triumphant, with a key change into the last chorus
//  Each replay takes the next song for its kind, and every time round the list
//  the key moves too, so even the same song comes back different.
//
//  Pitched parts: one token per eighth note, 8 a bar. Drums: one per sixteenth,
//  16 a bar. A replay plays intro, verse, chorus, chorus, cut to its 30 seconds.
//

import Foundation

nonisolated enum ReplaySongs {
    enum Kind: Sendable { case short, medium, long, race }

    static func kind(meters: Double, isRace: Bool) -> Kind {
        if isRace { return .race }
        return meters < 6000 ? .short : meters < 15_000 ? .medium : .long
    }

    static func songs(for kind: Kind) -> [Chiptune.Song] {
        switch kind {
        case .short: [freshLegs, strides]
        case .medium: [easyMiles, negativeSplit]
        case .long: [longHaul, secondWind]
        case .race: [raceDay, prChase]
        }
    }

    static var all: [Chiptune.Song] { [freshLegs, strides, easyMiles, negativeSplit, longHaul, secondWind, raceDay, prChase] }

    /// Keys a song can come round in, in semitones from where it's written.
    static let keyShifts = [0, 2, -2, 3]

    /// The song for the `replayNumber`th replay: the next one for this kind of
    /// run, a new key each time round.
    static func song(meters: Double, isRace: Bool, replayNumber: Int) -> Chiptune.Song {
        let kind = kind(meters: meters, isRace: isRace)
        let choices = songs(for: kind)
        let n = max(0, replayNumber)
        var song = choices[n % choices.count]
        let shift = keyShifts[(n / choices.count) % keyShifts.count]
        // Intro, verse, chorus, and the chorus again: lifted a key for long runs and races.
        guard song.sections.count == 3 else { return song }
        var last = song.sections[2]
        last.transpose = kind == .long ? 2 : kind == .race ? 1 : 0
        song.sections.append(last)
        for index in song.sections.indices { song.sections[index].transpose += shift }
        return song
    }

    /// The replay's music: the song cut to `seconds`, fading out at the end.
    static func render(_ song: Chiptune.Song, seconds: Double) -> [Float] {
        var samples = Chiptune.render(song)
        let count = Int(seconds * Chiptune.sampleRate)
        if samples.count > count { samples.removeLast(samples.count - count) }
        let fade = Int(1.5 * Chiptune.sampleRate)
        let from = max(0, samples.count - fade)
        for index in from..<samples.count {
            samples[index] *= Float(samples.count - index) / Float(fade)
        }
        return samples
    }

    /// Eight eighth notes of the same chord or note.
    private static func chug(_ chord: String) -> String {
        Array(repeating: chord, count: 8).joined(separator: " ")
    }

    /// A ringing chorus strum.
    private static func strum(_ chord: String) -> String {
        "\(chord) - \(chord) - \(chord) \(chord) \(chord) -"
    }

    private static func roots(_ chords: [String]) -> [String] {
        chords.map { chug($0.replacingOccurrences(of: "*", with: "")) }
    }

    private static let punk = "k h s h k h s h k h s h k k s h"
    private static let drive = "k h s h k h s h k k s h k h s o"
    private static let fill = "k h s h k h s h s s s s s s s s"
    private static let chorusIn = "c h s h k h s h k h s h k h s h"
    private static let chorusOut = "k h s h k h s h s . s . s s s s"

    private static func intro(_ chord: String) -> Chiptune.Section {
        Chiptune.Section(
            rhythm: [". . . . . . . .", "\(chord) - - - - - - -"],
            bass: [". . . . . . . .", chug(chord.replacingOccurrences(of: "*", with: ""))],
            drums: ["s . s . s . s . s s s s s s s s", "c . . . . . . . s . s . s s s s"])
    }

    // MARK: Fresh Legs: short runs, bouncy, in D

    static let freshLegs: Chiptune.Song = {
        let verseChords = ["D3*", "A2*", "B2*", "G2*", "D3*", "A2*", "B2*", "G2*"]
        let verse = Chiptune.Section(
            lead: [
                "F#5 - A5 - F#5 - E5 D5",
                "E5 - - - C#5 - A4 -",
                "D5 - F#5 - B5 - A5 F#5",
                "G5 - F#5 - E5 - . .",
                "F#5 - A5 - F#5 - E5 D5",
                "E5 - - - C#5 - E5 -",
                "F#5 - E5 - D5 - B4 -",
                "D5 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: punk, count: 7) + [fill], palmMuted: true)
        let chorusChords = ["G2*", "D3*", "A2*", "B2*", "G2*", "D3*", "A2*", "D3*"]
        let chorus = Chiptune.Section(
            lead: [
                "B5 - - - A5 - G5 -",
                "A5 - - - F#5 - D5 -",
                "E5 - F#5 - G5 - A5 -",
                "F#5 - - - D5 - - -",
                "B5 - - - A5 - G5 -",
                "A5 - - - F#5 - A5 -",
                "G5 - F#5 - E5 - C#5 -",
                "D5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Fresh Legs", bpm: 196, sections: [intro("D3*"), verse, chorus])
    }()

    // MARK: Strides: short runs, quick and sunny, in A

    static let strides: Chiptune.Song = {
        let verseChords = ["A2*", "E3*", "F#3*", "D3*", "A2*", "E3*", "F#3*", "D3*"]
        let verse = Chiptune.Section(
            lead: [
                "C#5 - E5 - C#5 - B4 A4",
                "B4 - - - G#4 - E4 -",
                "A4 - C#5 - F#5 - E5 C#5",
                "D5 - C#5 - B4 - . .",
                "C#5 - E5 - C#5 - B4 A4",
                "B4 - - - G#4 - B4 -",
                "C#5 - B4 - A4 - F#4 -",
                "A4 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: "k h s h k k s h k h s h k k s h", count: 7) + [fill], palmMuted: true)
        let chorusChords = ["D3*", "A2*", "E3*", "F#3*", "D3*", "A2*", "E3*", "A2*"]
        let chorus = Chiptune.Section(
            lead: [
                "F#5 - - - E5 - D5 -",
                "E5 - - - C#5 - A4 -",
                "B4 - C#5 - D5 - E5 -",
                "C#5 - - - A4 - - -",
                "F#5 - - - E5 - D5 -",
                "E5 - - - C#5 - E5 -",
                "D5 - C#5 - B4 - G#4 -",
                "A4 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Strides", bpm: 188, sections: [intro("A2*"), verse, chorus])
    }()

    // MARK: Easy Miles: medium runs, catchy, in G

    static let easyMiles: Chiptune.Song = {
        let verseChords = ["G2*", "D3*", "E3*", "C3*", "G2*", "D3*", "E3*", "C3*"]
        let verse = Chiptune.Section(
            lead: [
                "D5 D5 - B4 D5 - E5 -",
                "D5 - - - A4 - - -",
                "B4 B4 - G4 B4 - E5 -",
                "C5 - B4 - A4 - . .",
                "D5 D5 - B4 D5 - E5 -",
                "F#5 - E5 - D5 - A4 -",
                "B4 - A4 - G4 - E4 -",
                "G4 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: punk, count: 7) + [fill], palmMuted: true)
        let chorusChords = ["C3*", "G2*", "D3*", "E3*", "C3*", "G2*", "D3*", "G2*"]
        let chorus = Chiptune.Section(
            lead: [
                "E5 - - - D5 - C5 -",
                "D5 - - - B4 - G4 -",
                "A4 - B4 - C5 - D5 -",
                "B4 - - - G4 - - -",
                "E5 - - - D5 - C5 -",
                "D5 - - - B4 - D5 -",
                "F#5 - - - A5 - - -",
                "G5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Easy Miles", bpm: 174, sections: [intro("G2*"), verse, chorus])
    }()

    // MARK: Negative Split: medium runs, pushing on, in E

    static let negativeSplit: Chiptune.Song = {
        let verseChords = ["C#3*", "A2*", "E3*", "B2*", "C#3*", "A2*", "E3*", "B2*"]
        let verse = Chiptune.Section(
            lead: [
                ". . G#4 B4 C#5 - B4 G#4",
                "A4 - - - C#5 - B4 -",
                ". . G#4 B4 E5 - D#5 B4",
                "D#5 - - - F#5 - D#5 -",
                ". . G#4 B4 C#5 - B4 G#4",
                "A4 - - - C#5 - E5 -",
                "G#5 - F#5 - E5 - B4 -",
                "D#5 - - - F#5 - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: "k h s h k h s h k h s k k h s h", count: 7) + [fill], palmMuted: true)
        let chorusChords = ["E3*", "B2*", "C#3*", "A2*", "E3*", "B2*", "A2*", "B2*"]
        let chorus = Chiptune.Section(
            lead: [
                "G#5 - - - B5 - G#5 -",
                "F#5 - - - D#5 - B4 -",
                "C#5 - E5 - G#5 - E5 -",
                "E5 - - - C#5 - - -",
                "G#5 - - - B5 - G#5 -",
                "F#5 - - - D#5 - F#5 -",
                "E5 - C#5 - A4 - C#5 -",
                "D#5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Negative Split", bpm: 182, sections: [intro("E3*"), verse, chorus])
    }()

    // MARK: Long Haul: long runs, an anthem, in C

    static let longHaul: Chiptune.Song = {
        let verseChords = ["C3*", "G2*", "A2*", "F2*", "C3*", "G2*", "A2*", "F2*"]
        let verse = Chiptune.Section(
            lead: [
                "E5 - - - G5 - E5 -",
                "D5 - - - B4 - G4 -",
                "C5 - - - E5 - A5 -",
                "A5 - G5 - F5 - . .",
                "E5 - - - G5 - E5 -",
                "D5 - - - B4 - D5 -",
                "E5 - D5 - C5 - A4 -",
                "C5 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: "k h s h k h s h k h s h k h s h", count: 7) + [fill], palmMuted: true)
        let chorusChords = ["F2*", "C3*", "G2*", "A2*", "F2*", "C3*", "G2*", "C3*"]
        let chorus = Chiptune.Section(
            lead: [
                "A5 - - - C6 - A5 -",
                "G5 - - - E5 - C5 -",
                "D5 - - - G5 - B5 -",
                "C6 - - - A5 - - -",
                "A5 - - - C6 - A5 -",
                "G5 - - - E5 - G5 -",
                "B5 - A5 - G5 - D5 -",
                "C6 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Long Haul", bpm: 160, sections: [intro("C3*"), verse, chorus])
    }()

    // MARK: Second Wind: long runs, rising, in F

    static let secondWind: Chiptune.Song = {
        let verseChords = ["F2*", "C3*", "D3*", "A#2*", "F2*", "C3*", "D3*", "A#2*"]
        let verse = Chiptune.Section(
            lead: [
                "A4 - C5 - F5 - E5 -",
                "E5 - D5 - C5 - G4 -",
                "A4 - D5 - F5 - A5 -",
                "G5 - F5 - D5 - . .",
                "A4 - C5 - F5 - E5 -",
                "E5 - D5 - C5 - E5 -",
                "F5 - E5 - D5 - A4 -",
                "D5 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: punk, count: 7) + [fill], palmMuted: true)
        let chorusChords = ["A#2*", "F2*", "C3*", "D3*", "A#2*", "F2*", "C3*", "F2*"]
        let chorus = Chiptune.Section(
            lead: [
                "D6 - - - C6 - A#5 -",
                "C6 - - - A5 - F5 -",
                "G5 - A5 - A#5 - C6 -",
                "A5 - - - F5 - - -",
                "D6 - - - C6 - A#5 -",
                "C6 - - - A5 - C6 -",
                "E6 - D6 - C6 - G5 -",
                "F5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Second Wind", bpm: 168, sections: [intro("F2*"), verse, chorus])
    }()

    // MARK: Race Day: races, a victory lap, in E

    static let raceDay: Chiptune.Song = {
        // A fanfare over the count-in.
        let fanfare = Chiptune.Section(
            lead: ["B4 . B4 . B4 . E5 -", "G#5 - - - B5 - - -"],
            rhythm: [". . . . . . . .", "E3* - - - B2* - - -"],
            bass: [". . . . . . . .", chug("E3")],
            drums: ["s . . . s . . . s . . . s s s s", "c . . . . . . . s . s . s s s s"])
        let verseChords = ["E3*", "B2*", "C#3*", "A2*", "E3*", "B2*", "C#3*", "A2*"]
        let verse = Chiptune.Section(
            lead: [
                "E5 - E5 - B4 - E5 F#5",
                "G#5 - F#5 - D#5 - B4 -",
                "C#5 - E5 - G#5 - F#5 E5",
                "C#5 - - - A4 - . .",
                "E5 - E5 - B4 - E5 F#5",
                "G#5 - F#5 - D#5 - F#5 -",
                "G#5 - E5 - C#5 - E5 -",
                "C#5 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: drive, count: 7) + [fill], palmMuted: true)
        let chorusChords = ["A2*", "B2*", "E3*", "C#3*", "A2*", "B2*", "E3*", "E3*"]
        let chorus = Chiptune.Section(
            lead: [
                "C#6 - - - B5 - A5 -",
                "B5 - - - F#5 - D#5 -",
                "E5 - G#5 - B5 - E6 -",
                "E6 - - - C#6 - - -",
                "C#6 - - - B5 - A5 -",
                "B5 - - - F#5 - D#6 -",
                "E6 - - - B5 - G#5 -",
                "E6 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Race Day", bpm: 200, sections: [fanfare, verse, chorus])
    }()

    // MARK: PR Chase: races, all out, in A

    static let prChase: Chiptune.Song = {
        let fanfare = Chiptune.Section(
            lead: ["E5 . E5 . E5 . A5 -", "C#6 - - - E6 - - -"],
            rhythm: [". . . . . . . .", "A2* - - - E3* - - -"],
            bass: [". . . . . . . .", chug("A2")],
            drums: ["s . . . s . . . s . . . s s s s", "c . . . . . . . s . s . s s s s"])
        let verseChords = ["F#3*", "D3*", "A2*", "E3*", "F#3*", "D3*", "A2*", "E3*"]
        let verse = Chiptune.Section(
            lead: [
                ". . C#5 E5 F#5 - E5 C#5",
                "D5 - - - F#5 - A5 -",
                "E5 - C#5 - A4 - C#5 E5",
                "E5 - - - G#4 - B4 -",
                ". . C#5 E5 F#5 - E5 C#5",
                "D5 - - - F#5 - A5 -",
                "C#6 - B5 - A5 - E5 -",
                "G#5 - - - B5 - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: "k h s h k k s h k h s h k k s s", count: 7) + [fill], palmMuted: true)
        let chorusChords = ["D3*", "E3*", "C#3*", "F#3*", "D3*", "E3*", "A2*", "A2*"]
        let chorus = Chiptune.Section(
            lead: [
                "F#5 - A5 - D6 - - -",
                "B5 - - - G#5 - E5 -",
                "E5 - G#5 - C#6 - - -",
                "C#6 - B5 - A5 - F#5 -",
                "F#5 - A5 - D6 - - -",
                "B5 - - - G#5 - B5 -",
                "C#6 - - - E6 - - -",
                "A5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "PR Chase", bpm: 192, sections: [fanfare, verse, chorus])
    }()
}
