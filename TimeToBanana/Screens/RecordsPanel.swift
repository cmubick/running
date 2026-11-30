//
//  RecordsPanel.swift
//  TimeToBanana
//
//  The runner's personal records at the top of the journal: the best mile, 5K,
//  10K, half and marathon. Tap one to open the run or race that set it. A record
//  set in the last week says NEW! Press and hold one to say it wasn't real (a
//  GPS jump): the run stays, but stops counting for that distance.
//

import SwiftUI

struct RecordsPanel: View {
    @Binding var sheet: JournalSheet?
    @Environment(JournalModel.self) private var journal
    @Environment(AppModel.self) private var app

    var body: some View {
        PixelPanel(fill: PixelColor(0x2C2448)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    PixelImage(canvas: MiscArt.medalCanvas(), scale: 2)
                    PixelText("PERSONAL RECORDS", scale: 2, color: Palette.banana)
                }
                ForEach(journal.records, id: \.distance) { record in
                    Button {
                        Haptics.tap()
                        if let id = journal.entry(record.entryID)?.healthID, RunDetailsFile.exists(id) {
                            sheet = .run(record.entryID)
                        } else {
                            sheet = .edit(record.entryID)
                        }
                    } label: {
                        HStack {
                            PixelText(record.distance.name, scale: 2, color: Palette.lightGrey)
                            if Date().timeIntervalSince(record.date) < 7 * 86400 {
                                PixelText("NEW!", scale: 1, color: Palette.banana)
                            }
                            Spacer()
                            PixelText(PaceMath.time(record.seconds) + " · " + Format.dayMonth(record.date), scale: 2)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            Haptics.tap()
                            journal.ignoreRecord(record.distance, in: record.entryID)
                        } label: {
                            Label("Not a Real Record", systemImage: "xmark.circle")
                        }
                    }
                    .accessibilityAction(named: "Not a real record") {
                        journal.ignoreRecord(record.distance, in: record.entryID)
                    }
                    .accessibilityLabel("\(record.distance.name.capitalized) record, \(PaceMath.time(record.seconds)), \(Format.dayMonth(record.date).capitalized)")
                }
            }
        }
    }
}
