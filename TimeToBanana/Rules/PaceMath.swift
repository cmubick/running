//
//  PaceMath.swift
//  TimeToBanana
//
//  The pace calculator's math (requirements 4): one time or speed in, every
//  pace, speed and race time out, and race predictions with Riegel's formula
//  T2 = T1 x (D2 / D1)^k. Plain code with no UI, ported to Kotlin later.
//

import Foundation

nonisolated enum PaceInput: String, CaseIterable, Codable, Sendable {
    case pacePerMile, pacePerKm, mph, kmh, run400, mile, fiveK, tenK, half, marathon
    // Ultras.
    case fiftyK, fiftyMiles, hundredK, hundredMiles, twoHundredMiles

    var name: String {
        switch self {
        case .pacePerMile: "PACE PER MILE"
        case .pacePerKm: "PACE PER KM"
        case .mph: "SPEED, MPH"
        case .kmh: "SPEED, KM/H"
        case .run400: "400 M TIME"
        case .mile: "1 MILE TIME"
        case .fiveK: "5K TIME"
        case .tenK: "10K TIME"
        case .half: "HALF MARATHON TIME"
        case .marathon: "MARATHON TIME"
        case .fiftyK: "50K TIME"
        case .fiftyMiles: "50 MILE TIME"
        case .hundredK: "100K TIME"
        case .hundredMiles: "100 MILE TIME"
        case .twoHundredMiles: "200 MILE TIME"
        }
    }

    /// The short name for lists: "5K", "HALF".
    var short: String {
        switch self {
        case .pacePerMile: "PER MILE"
        case .pacePerKm: "PER KM"
        case .mph: "MPH"
        case .kmh: "KM/H"
        case .run400: "400 M"
        case .mile: "MILE"
        case .fiveK: "5K"
        case .tenK: "10K"
        case .half: "HALF"
        case .marathon: "MARATHON"
        case .fiftyK: "50K"
        case .fiftyMiles: "50 MI"
        case .hundredK: "100K"
        case .hundredMiles: "100 MI"
        case .twoHundredMiles: "200 MI"
        }
    }

    /// Typed as a decimal number rather than a time.
    var isSpeed: Bool { self == .mph || self == .kmh }
    var isPace: Bool { self == .pacePerMile || self == .pacePerKm }
    var isRace: Bool { raceMeters != nil }

    /// The distance of a race time, in meters.
    var raceMeters: Double? {
        switch self {
        case .run400: 400
        case .mile: Units.metersPerMile
        case .fiveK: 5000
        case .tenK: 10000
        case .half: 21097.5
        case .marathon: 42195
        case .fiftyK: 50000
        case .fiftyMiles: Units.metersPerMile * 50
        case .hundredK: 100000
        case .hundredMiles: Units.metersPerMile * 100
        case .twoHundredMiles: Units.metersPerMile * 200
        default: nil
        }
    }

    /// Longer than a marathon.
    var isUltra: Bool { (raceMeters ?? 0) > 42195 }

    /// Half marathon times and longer always show hours.
    var alwaysHours: Bool { self == .half || self == .marathon || isUltra }

    /// The most digits a time can have: h:mm:ss with two-digit hours, or three
    /// for 200 miles, which can take over 100 hours.
    var maxDigits: Int { self == .twoHundredMiles ? 7 : 6 }

    /// Every race distance, shortest first.
    static var races: [PaceInput] { allCases.filter(\.isRace) }

    static func regionDefault(_ unit: DistanceUnit) -> PaceInput {
        unit == .miles ? .pacePerMile : .pacePerKm
    }
}

/// One row of the results: a kind and its value as seconds (times and paces) or a speed.
nonisolated struct PaceRow: Equatable, Sendable {
    var kind: PaceInput
    /// Seconds for times and paces; mph or km/h for speeds.
    var value: Double
    /// For estimates: the pace that finish time means, seconds per mile or km.
    var pace: Double?
}

nonisolated enum PaceResult: Equatable, Sendable {
    case empty
    /// Something that can't be right, like a 4-minute 5K.
    case hmm
    case ok(speed: Double)
}

nonisolated enum PaceMath {
    /// Speeds outside this (meters per second) are nonsense: slower than a stroll
    /// (about 54 minutes a mile), or faster than the 400 m world record.
    static let slowest = 0.5
    static let fastest = 9.6

    // MARK: Reading input

    /// Seconds from typed digits: the last two are seconds, the two before minutes,
    /// the rest hours. "2215" is 22:15; "12215" is 1:22:15. Nil if seconds are 60 or more.
    static func seconds(fromDigits digits: String) -> Double? {
        let digits = digits.filter(\.isNumber)
        guard !digits.isEmpty, let all = Int(digits) else { return nil }
        let seconds = all % 100
        let minutes = (all / 100) % 100
        let hours = all / 10000
        guard seconds < 60 else { return nil }
        if hours > 0 && minutes >= 60 { return nil }
        return Double(hours * 3600 + minutes * 60 + seconds)
    }

    /// Typed digits shown with their colons: "2215" as "22:15", "12215" as "1:22:15".
    static func display(digits: String, alwaysHours: Bool) -> String {
        let digits = String(digits.filter(\.isNumber).prefix(7))
        if digits.isEmpty { return alwaysHours ? "0:00:00" : "0:00" }
        let padded = String(repeating: "0", count: max(0, (alwaysHours ? 5 : 3) - digits.count)) + digits
        var characters = Array(padded)
        var out = ""
        // Colons from the right for seconds and minutes; whatever is left is hours ("100:30:00").
        var groups: [String] = []
        while characters.count > 2, groups.count < 2 {
            groups.insert(String(characters.suffix(2)), at: 0)
            characters.removeLast(2)
        }
        out = String(characters)
        for group in groups { out += ":" + group }
        // Drop a needless leading zero on the first group ("05:00" reads as "5:00").
        if out.count > 1, out.first == "0", out.dropFirst().first != ":" { out.removeFirst() }
        return out
    }

    /// The speed (meters per second) an input means.
    static func speed(input: PaceInput, text: String) -> PaceResult {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return .empty }
        let speed: Double
        if input.isSpeed {
            guard let number = Double(trimmed.replacingOccurrences(of: ",", with: ".")), number > 0 else {
                let digits = trimmed.filter(\.isNumber)
                return !digits.isEmpty && digits.allSatisfy({ $0 == "0" }) ? .empty : .hmm
            }
            speed = input == .mph ? number * Units.metersPerMile / 3600 : number / 3.6
        } else {
            guard let seconds = seconds(fromDigits: trimmed) else { return .hmm }
            guard seconds > 0 else { return .empty }
            switch input {
            case .pacePerMile: speed = Units.metersPerMile / seconds
            case .pacePerKm: speed = 1000 / seconds
            default: speed = (input.raceMeters ?? 1) / seconds
            }
        }
        guard speed >= slowest, speed <= fastest else { return .hmm }
        return .ok(speed: speed)
    }

    // MARK: Results

    /// The input's own pace in every unit: paces, speeds and finish times.
    static func conversions(speed: Double) -> [PaceRow] {
        PaceInput.allCases.map { PaceRow(kind: $0, value: value(of: $0, speed: speed)) }
    }

    static func value(of kind: PaceInput, speed: Double) -> Double {
        switch kind {
        case .pacePerMile: Units.metersPerMile / speed
        case .pacePerKm: 1000 / speed
        case .mph: speed * 3600 / Units.metersPerMile
        case .kmh: speed * 3.6
        default: (kind.raceMeters ?? 0) / speed
        }
    }

    /// Riegel's prediction: the time for `to` meters from a time over `from` meters.
    static func riegel(time: Double, from: Double, to: Double, k: Double) -> Double {
        time * pow(to / from, k)
    }

    /// The fatigue factor: the runner's own, or one for their experience.
    static func fatigue(settings: AppSettings) -> Double {
        if let custom = settings.customFatigue { return custom }
        switch settings.experience {
        case .new: return 1.08
        case .regular: return 1.06
        case .seasoned: return 1.05
        }
    }

    /// The race an input predicts from: the race itself for a race time, or a 5K
    /// run at that pace for a pace or speed (a pace you could hold for a 5K).
    static func anchor(for input: PaceInput) -> PaceInput {
        input.isRace ? input : .fiveK
    }

    /// Predicted finish times at the other race distances, each with its pace per
    /// `unit`. Longer races are slower: Riegel's formula from the anchor race. A k
    /// of 1.00 holds the same pace everywhere.
    static func estimates(input: PaceInput, speed: Double, k: Double, unit: DistanceUnit) -> [PaceRow] {
        let from = anchor(for: input)
        guard let fromMeters = from.raceMeters else { return [] }
        return PaceInput.races.filter { $0 != from }.compactMap { race in
            guard let meters = race.raceMeters else { return nil }
            let time = riegel(time: fromMeters / speed, from: fromMeters, to: meters, k: k)
            return PaceRow(kind: race, value: time, pace: time / (meters / unit.meters))
        }
    }

    // MARK: Showing results

    /// "22:00", "1:41:12", or "0:58.3" for a 400 m under a minute... kept whole: "58".
    static func time(_ seconds: Double, alwaysHours: Bool = false) -> String {
        let total = Int(seconds.rounded())
        let hours = total / 3600, minutes = (total % 3600) / 60, secs = total % 60
        if hours > 0 || alwaysHours { return String(format: "%d:%02d:%02d", hours, minutes, secs) }
        return String(format: "%d:%02d", minutes, secs)
    }

    /// A row's value as text: "8:03/MI", "7.5 MPH", "45:52".
    static func text(_ row: PaceRow) -> String {
        switch row.kind {
        case .pacePerMile: time(row.value) + "/MI"
        case .pacePerKm: time(row.value) + "/KM"
        case .mph: String(format: "%.1f MPH", row.value)
        case .kmh: String(format: "%.1f KM/H", row.value)
        default: time(row.value, alwaysHours: row.kind.alwaysHours)
        }
    }
}
