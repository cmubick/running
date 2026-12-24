//
//  SavedDetailsCheck.swift
//  TimeToBanana
//
//  Finds saved run details that need work: best efforts to work out again after
//  the analysis changes, and files to fetch from Health again. A details file
//  holds a whole route and heart rate, so reading hundreds of them takes many
//  seconds: it always happens off the main actor, and every file is read only
//  once per version of the format and analysis.
//

import Foundation

nonisolated enum SavedDetailsCheck {
    struct Findings: Equatable, Sendable {
        /// Best efforts that differ from the journal's, by Health ID.
        var efforts: [String: [RecordDistance: Double]] = [:]
        /// Health IDs whose details should be fetched again.
        var refetch: [String] = []
    }

    /// Changes when the saved format or the analysis does. Once every file has been
    /// checked at this version, only the quick check is needed.
    static let version = "\(RunDetails.currentFormat).\(RunAnalysis.version)"

    /// A route can reach Health after its workout; it's looked for this long.
    static let routeWait: TimeInterval = 30 * 86400

    /// The full check reads every file. The quick one reads only recent outdoor
    /// workouts, to see if one is still missing its route, and just looks for the
    /// other files.
    @concurrent
    static func run(_ entries: [JournalEntry], full: Bool, now: Date = Date(),
                    folder: URL = RunDetailsFile.folder) async -> Findings {
        let recent = now.addingTimeInterval(-routeWait)
        var findings = Findings()
        for entry in entries {
            guard let id = entry.healthID else { continue }
            guard full || (entry.date > recent && !entry.isIndoors) else {
                if !RunDetailsFile.exists(id, in: folder) { findings.refetch.append(id) }
                continue
            }
            // Frees each file's memory before reading the next.
            autoreleasepool {
                guard let saved = RunDetailsFile.load(id, in: folder),
                      (saved.formatVersion ?? 0) >= RunDetails.currentFormat else {
                    findings.refetch.append(id)
                    return
                }
                if saved.isMissingRoute && saved.start > recent { findings.refetch.append(id) }
                if full {
                    let efforts = RunAnalysis.bestEfforts(saved, activity: saved.kind)
                    if efforts != entry.bestEffortTimes { findings.efforts[id] = efforts }
                }
            }
        }
        return findings
    }
}
