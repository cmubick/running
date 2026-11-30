//
//  AppModel.swift
//  TimeToBanana
//
//  The app's shared state: the user's settings, saved whenever they change, and
//  which tab is showing.
//

import Foundation
import Observation
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case wear, pace, journal

    var id: String { rawValue }
    var title: String { rawValue.uppercased() }
}

@Observable
final class AppModel {
    var settings: AppSettings {
        didSet {
            guard settings != oldValue else { return }
            settings.save(to: defaults)
            applySettings()
        }
    }

    /// The runner's avatar and buddy. Saved whenever it changes.
    var look: RunnerLook {
        didSet {
            guard look != oldValue, let data = try? JSONEncoder().encode(look) else { return }
            defaults.set(data, forKey: AppModel.lookKey)
        }
    }

    var tab: AppTab = .wear
    var showingMe = false

    @ObservationIgnored private let defaults: UserDefaults
    private static let lookKey = "runnerLook"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        settings = AppSettings.load(from: defaults)
        if let data = defaults.data(forKey: AppModel.lookKey),
           let saved = try? JSONDecoder().decode(RunnerLook.self, from: data) {
            look = saved
        } else {
            look = RunnerLook.presets[0]
        }
        applySettings()
    }

    private func applySettings() {
        Sounds.shared.isOn = settings.soundOn
        Haptics.isOn = settings.hapticsOn
    }

    /// A button's feedback: a tap, and its sound if sound is on.
    func feedback(_ sound: Sound = .tap) {
        Haptics.tap()
        Sounds.shared.play(sound)
    }
}
