//
//  ReplaySongs.swift
//  TimeToBanana
//
//  The replay soundtrack, written for `Chiptune` the way Skate's level music
//  is: upbeat pop punk played on an NES. Palm-muted verses, big open choruses,
//  a bright lead. All original.
//
//  The music follows the speed (requirements 11.6): faster stretches are
//  more intense, slower ones calmer. The whole workout is known before it
//  plays, so the soundtrack is still written ahead of time: each bar takes an
//  intensity, 0 to 3, from the speed at that point of the replay (the climb,
//  for hikes), and the song is rearranged bar by bar. The drums thin to full,
//  the bass goes from long notes to chugging, and the lead comes in at the top
//  (from 1 for walks and hikes, which are calm all through). It changes only
//  at bar lines, so it stays musical.
//
//  The songs, two or more a kind, so replays in a row don't repeat:
//  - runs: the six pop punk songs
//  - walks and hikes: calm songs in major keys, around 110 bpm, soft drums,
//    no palm-muted chugging
//  - rides: the widest range, easy cruising to flat out
//  - races: triumphant, with a fanfare and a key change into the last chorus
//  Each replay takes the next song for its kind, and every time round the list
//  the key moves too, so even the same song comes back different.
//
//  Pitched parts: one token per eighth note, 8 a bar. Drums: one per sixteenth,
//  16 a bar. Every song is intro, verse, chorus; a replay plays the intro, then
//  verse and chorus round and round until its 30 seconds are up.
//

import Foundation

nonisolated enum ReplaySongs {
    enum Kind: Sendable { case run, walk, ride, race }

    static func kind(_ activity: Activity, isRace: Bool) -> Kind {
        if isRace { return .race }
        switch activity {
        case .run: return .run
        case .walk, .hike: return .walk
        case .bike: return .ride
        }
    }

    static func songs(for kind: Kind) -> [Chiptune.Song] {
        switch kind {
        case .run: [freshLegs, easyMiles, longHaul, strides, negativeSplit, secondWind]
        case .walk: [sundayStroll, goldenHour]
        case .ride: [tailwind, breakaway]
        case .race: [raceDay, prChase]
        }
    }

    static var all: [Chiptune.Song] {
        [freshLegs, strides, easyMiles, negativeSplit, longHaul, secondWind, raceDay, prChase,
         sundayStroll, goldenHour, tailwind, breakaway]
    }

    /// Keys a song can come round in, in semitones from where it's written.
    static let keyShifts = [0, 2, -2, 3]

    /// The song for the `replayNumber`th replay: the next one for this kind,
    /// a new key each time round. Not yet arranged for the speed.
    static func song(_ kind: Kind, replayNumber: Int) -> Chiptune.Song {
        let choices = songs(for: kind)
        let n = max(0, replayNumber)
        var song = choices[n % choices.count]
        let shift = keyShifts[(n / choices.count) % keyShifts.count]
        for index in song.sections.indices { song.sections[index].transpose += shift }
        return song
    }

    /// Seconds in one bar of the song.
    static func barSeconds(_ song: Chiptune.Song) -> Double { 4 * 60 / song.bpm }

    /// Bars needed to fill `seconds`, with one to spare.
    static func bars(_ song: Chiptune.Song, seconds: Double) -> Int {
        Int((seconds / barSeconds(song)).rounded(.up)) + 1
    }

    /// The level from which the lead plays: the top half for runs, rides and
    /// races; nearly always for walks, whose melody is the calm part.
    static func leadFrom(_ kind: Kind) -> Int { kind == .walk ? 1 : 2 }

    /// The song rearranged bar by bar for `levels` (0 calm to 3 full, one per
    /// bar from the start, intro included): the intro as written, then verse and
    /// chorus round and round. At 3 a bar plays as written; below it, the drums
    /// thin, the chords ring longer, the bass holds its notes, and the lead drops
    /// out under `leadFrom`. Second time round, the chorus lifts a key for races.
    static func arranged(_ song: Chiptune.Song, levels: [Int], kind: Kind) -> Chiptune.Song {
        guard song.sections.count == 3 else { return song }
        let intro = song.sections[0], verse = song.sections[1], chorus = song.sections[2]
        let introBars = intro.rhythm.count
        let loopBars = verse.rhythm.count + chorus.rhythm.count
        guard loopBars > 0 else { return song }
        var sections = [intro]
        for index in introBars..<max(introBars, levels.count) {
            let level = max(0, min(3, levels[index]))
            let position = (index - introBars) % loopBars
            let pass = (index - introBars) / loopBars
            let inChorus = position >= verse.rhythm.count
            let source = inChorus ? chorus : verse
            let bar = inChorus ? position - verse.rhythm.count : position
            sections.append(Self.bar(bar, of: source, level: level, kind: kind,
                                     lift: inChorus && pass > 0 && kind == .race ? 1 : 0))
        }
        return Chiptune.Song(name: song.name, bpm: song.bpm, sections: sections)
    }

    /// One bar of a section at an intensity.
    private static func bar(_ bar: Int, of section: Chiptune.Section, level: Int, kind: Kind, lift: Int) -> Chiptune.Section {
        func at(_ part: [String]) -> String { bar < part.count ? part[bar] : ". . . . . . . ." }
        let rhythm = at(section.rhythm), bass = at(section.bass), lead = at(section.lead)
        let drums = bar < section.drums.count ? section.drums[bar] : ". . . . . . . . . . . . . . . ."
        let chord = firstNote(rhythm) ?? "."
        let root = firstNote(bass) ?? chord.replacingOccurrences(of: "*", with: "")
        var out = Chiptune.Section(transpose: section.transpose + lift)
        out.lead = [level >= leadFrom(kind) ? lead : ". . . . . . . ."]
        switch level {
        case 3:
            out.rhythm = [rhythm]
            out.bass = [bass]
            out.drums = [drums]
            out.palmMuted = section.palmMuted
        case 2:
            out.rhythm = [strum(chord)]
            out.bass = ["\(root) - \(root) - \(root) - \(root) -"]
            // The fills at the end of a phrase stay.
            out.drums = [bar % 8 == 7 ? drums : (kind == .walk ? softBeat : straightBeat)]
        case 1:
            out.rhythm = ["\(chord) - - - \(chord) - - -"]
            out.bass = ["\(root) - - - \(root) - - -"]
            out.drums = [kind == .walk ? backbeat : softBeat]
        default:
            out.rhythm = ["\(chord) - - - - - - -"]
            out.bass = ["\(root) - - - - - - -"]
            out.drums = [kind == .walk ? heartbeat : backbeat]
        }
        return out
    }

    private static let straightBeat = "k h s h k h s h k h s h k h s h"
    private static let softBeat = "k . h . s . h . k . h . s . h ."
    private static let backbeat = "k . . . s . . . k . . . s . . ."
    private static let heartbeat = "k . . . . . . . k . . . . . . ."

    /// The first note or chord in a bar, like "D3*".
    private static func firstNote(_ bar: String) -> String? {
        bar.split(separator: " ").map(String.init).first { $0 != "-" && $0 != "." }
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

    // MARK: Walks and hikes: calm, major, soft drums, no chugging

    /// A gentle, swaying strum.
    private static func sway(_ chord: String) -> String {
        "\(chord) - - \(chord) - - \(chord) -"
    }

    /// A walking bass: the root, held and stepped.
    private static func stroll(_ chords: [String]) -> [String] {
        chords.map { chord in
            let root = chord.replacingOccurrences(of: "*", with: "")
            return "\(root) - - \(root) - - \(root) -"
        }
    }

    private static let walkBeat = "k . h . s . h . k . h . s . h ."
    private static let walkLift = "k . h . s . h . k k h . s . h ."
    private static let walkFill = "k . h . s . h . k . h . s s s ."

    private static func calmIntro(_ chord: String) -> Chiptune.Section {
        Chiptune.Section(
            rhythm: [". . . . . . . .", "\(chord) - - - - - - -"],
            bass: [". . . . . . . .", "\(chord.replacingOccurrences(of: "*", with: "")) - - - - - - -"],
            drums: ["h . . . h . . . h . . . h . . .", "k . . . s . . . k . . . s . h ."])
    }

    // MARK: Sunday Stroll: walks, unhurried, in C

    static let sundayStroll: Chiptune.Song = {
        let verseChords = ["C3*", "G2*", "A2*", "F2*", "C3*", "G2*", "F2*", "G2*"]
        let verse = Chiptune.Section(
            lead: [
                "E5 - G5 - E5 - D5 C5",
                "D5 - - - B4 - G4 -",
                "C5 - E5 - A5 - G5 E5",
                "F5 - - - E5 - D5 -",
                "E5 - G5 - E5 - D5 C5",
                "D5 - - - B4 - D5 -",
                "C5 - A4 - F4 - A4 -",
                "G4 - - - - - . .",
            ],
            rhythm: verseChords.map(sway), bass: stroll(verseChords),
            drums: Array(repeating: walkBeat, count: 7) + [walkFill])
        let chorusChords = ["F2*", "C3*", "G2*", "A2*", "F2*", "C3*", "G2*", "C3*"]
        let chorus = Chiptune.Section(
            lead: [
                "A5 - - - G5 - F5 -",
                "E5 - - - C5 - - -",
                "D5 - E5 - F5 - G5 -",
                "E5 - - - C5 - A4 -",
                "A5 - - - G5 - F5 -",
                "E5 - - - G5 - C6 -",
                "B5 - - - D5 - - -",
                "C6 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: stroll(chorusChords),
            drums: Array(repeating: walkLift, count: 7) + [walkFill])
        return Chiptune.Song(name: "Sunday Stroll", bpm: 108, sections: [calmIntro("C3*"), verse, chorus])
    }()

    // MARK: Golden Hour: walks, warm, in G

    static let goldenHour: Chiptune.Song = {
        let verseChords = ["G2*", "D3*", "E3*", "C3*", "G2*", "D3*", "C3*", "D3*"]
        let verse = Chiptune.Section(
            lead: [
                "B4 - D5 - G5 - F#5 -",
                "A5 - - - F#5 - D5 -",
                "G5 - E5 - B4 - E5 -",
                "E5 - - - D5 - C5 -",
                "B4 - D5 - G5 - F#5 -",
                "A5 - - - F#5 - A5 -",
                "G5 - E5 - C5 - E5 -",
                "D5 - - - - - . .",
            ],
            rhythm: verseChords.map(sway), bass: stroll(verseChords),
            drums: Array(repeating: walkBeat, count: 7) + [walkFill])
        let chorusChords = ["C3*", "G2*", "D3*", "E3*", "C3*", "G2*", "D3*", "G2*"]
        let chorus = Chiptune.Section(
            lead: [
                "E5 - - - G5 - C6 -",
                "B5 - - - G5 - D5 -",
                "F#5 - G5 - A5 - D6 -",
                "B5 - - - G5 - E5 -",
                "E5 - - - G5 - C6 -",
                "B5 - - - D6 - B5 -",
                "A5 - G5 - F#5 - A5 -",
                "G5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: stroll(chorusChords),
            drums: Array(repeating: walkLift, count: 7) + [walkFill])
        return Chiptune.Song(name: "Golden Hour", bpm: 116, sections: [calmIntro("G2*"), verse, chorus])
    }()

    // MARK: Tailwind: rides, cruising to flying, in B flat

    static let tailwind: Chiptune.Song = {
        let verseChords = ["A#2*", "F2*", "G2*", "D#3*", "A#2*", "F2*", "D#3*", "F2*"]
        let verse = Chiptune.Section(
            lead: [
                "D5 - F5 - A#5 - A5 F5",
                "C5 - - - A4 - F4 -",
                "G4 - A#4 - D5 - G5 -",
                "G5 - F5 - D#5 - . .",
                "D5 - F5 - A#5 - A5 F5",
                "C5 - - - A4 - C5 -",
                "D#5 - D5 - C5 - A#4 -",
                "C5 - - - - - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: drive, count: 7) + [fill], palmMuted: true)
        let chorusChords = ["D#3*", "A#2*", "F2*", "G2*", "D#3*", "A#2*", "F2*", "A#2*"]
        let chorus = Chiptune.Section(
            lead: [
                "G5 - - - A#5 - D#6 -",
                "D6 - - - A#5 - F5 -",
                "A5 - - - C6 - F6 -",
                "D6 - - - A#5 - G5 -",
                "G5 - - - A#5 - D#6 -",
                "D6 - - - F6 - D6 -",
                "C6 - A#5 - A5 - C6 -",
                "A#5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Tailwind", bpm: 186, sections: [intro("A#2*"), verse, chorus])
    }()

    // MARK: Breakaway: rides, flat out, in F sharp

    static let breakaway: Chiptune.Song = {
        let verseChords = ["F#2*", "C#3*", "D#3*", "B2*", "F#2*", "C#3*", "B2*", "C#3*"]
        let verse = Chiptune.Section(
            lead: [
                ". . F#4 A#4 C#5 - A#4 F#4",
                "G#4 - - - C#5 - F5 -",
                ". . D#5 F#5 A#5 - G#5 F#5",
                "F#5 - D#5 - B4 - . .",
                ". . F#4 A#4 C#5 - A#4 F#4",
                "G#4 - - - C#5 - F5 -",
                "D#5 - F#5 - B5 - A#5 -",
                "G#5 - - - F5 - . .",
            ],
            rhythm: verseChords.map(chug), bass: roots(verseChords),
            drums: Array(repeating: "k h s h k k s h k h s h k k s s", count: 7) + [fill], palmMuted: true)
        let chorusChords = ["B2*", "F#2*", "C#3*", "D#3*", "B2*", "F#2*", "C#3*", "F#2*"]
        let chorus = Chiptune.Section(
            lead: [
                "D#6 - - - C#6 - B5 -",
                "A#5 - - - F#5 - C#5 -",
                "F5 - G#5 - C#6 - F6 -",
                "F6 - D#6 - A#5 - - -",
                "D#6 - - - C#6 - B5 -",
                "A#5 - - - C#6 - F#6 -",
                "F6 - D#6 - C#6 - G#5 -",
                "F#5 - - - - - . .",
            ],
            rhythm: chorusChords.map(strum), bass: roots(chorusChords),
            drums: [chorusIn] + Array(repeating: drive, count: 6) + [chorusOut])
        return Chiptune.Song(name: "Breakaway", bpm: 196, sections: [intro("F#2*"), verse, chorus])
    }()
}
