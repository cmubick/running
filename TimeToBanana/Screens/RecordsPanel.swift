//
//  RecordsPanel.swift
//  TimeToBanana
//
//  The runner's personal records at the top of the journal: the best mile, 5K,
//  10K, half and marathon. Tap one to open the run or race that set it. A record
//  set in the last week says NEW! Press and hold one to say it wasn't real (a
//  GPS jump): the run stays, but stops counting for that distance.
//
//  With walks, hikes or rides in the journal, a button at the top switches
//  between activities (requirements 11.3). Records never mix activities.
//

import SwiftUI

struct RecordsPanel: View {
    @Binding var sheet: JournalSheet?
    @Binding var activity: Activity
    /// The activities that have records, for the switch.
    var choices: [Activity] = [.run]
    @Environment(JournalModel.self) private var journal
    @Environment(AppModel.self) private var app

    var body: some View {
        let shown = choices.contains(activity) ? activity : (choices.first ?? .run)
        PixelPanel(fill: PixelColor(0x2C2448)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    PixelImage(canvas: MiscArt.medalCanvas(), scale: 2)
                    PixelText("PERSONAL RECORDS", scale: 2, color: Palette.banana)
                    Spacer()
                    if choices.count > 1 {
                        switchButton(shown)
                    }
                }
                ForEach(journal.records(shown), id: \.distance) { record in
                    row(name: record.distance.name, value: PaceMath.time(record.seconds), date: record.date,
                        entryID: record.entryID) {
                        journal.ignoreRecord(record.distance, in: record.entryID)
                    }
                    .accessibilityLabel("\(record.distance.name.capitalized) record, \(PaceMath.time(record.seconds)), \(Format.dayMonth(record.date).capitalized)")
                }
                ForEach(journal.journal.farthestRecords(shown), id: \.kind) { record in
                    let value = record.kind == .longest
                        ? JournalFormat.distance(record.meters, app.settings.distanceUnit)
                        : ActivityFormat.elevation(record.meters, app.settings.distanceUnit)
                    row(name: record.kind.name, value: value, date: record.date, entryID: record.entryID) {
                        journal.ignoreRecord(record.kind, in: record.entryID)
                    }
                    .accessibilityLabel("\(record.kind.name.capitalized), \(value), \(Format.dayMonth(record.date).capitalized)")
                }
            }
        }
    }

    /// Steps through the activities that have records: RUN, WALK, HIKE, BIKE.
    private func switchButton(_ shown: Activity) -> some View {
        Button {
            app.feedback()
            let index = choices.firstIndex(of: shown) ?? 0
            activity = choices[(index + 1) % choices.count]
        } label: {
            HStack(spacing: 4) {
                PixelImage(canvas: ActivityArt.canvas(shown), scale: 1)
                PixelText(shown.name + " ▸", scale: 1)
            }
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        .accessibilityLabel("\(shown.noun) records. Show another activity")
    }

    private func row(name: String, value: String, date: Date, entryID: UUID,
                     ignore: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            if let id = journal.entry(entryID)?.healthID, RunDetailsFile.exists(id) {
                sheet = .run(entryID)
            } else {
                sheet = .edit(entryID)
            }
        } label: {
            HStack {
                PixelText(name, scale: 2, color: Palette.lightGrey)
                if Date().timeIntervalSince(date) < 7 * 86400 {
                    PixelText("NEW!", scale: 1, color: Palette.banana)
                }
                Spacer()
                PixelText(value + " · " + Format.dayMonth(date), scale: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                Haptics.tap()
                ignore()
            } label: {
                Label("Not a Real Record", systemImage: "xmark.circle")
            }
        }
        .accessibilityAction(named: "Not a real record", ignore)
    }
}
