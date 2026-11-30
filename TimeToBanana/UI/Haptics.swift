//
//  Haptics.swift
//  TimeToBanana
//
//  A light tap on buttons and dropdown changes. Off when the user turns haptics off.
//

import UIKit

enum Haptics {
    private static let selection = UISelectionFeedbackGenerator()
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let notification = UINotificationFeedbackGenerator()

    /// Set from the user's settings.
    static var isOn = true

    /// A button press.
    static func tap() {
        guard isOn else { return }
        light.impactOccurred(intensity: 0.7)
    }

    /// A dropdown, picker or toggle changing.
    static func tick() {
        guard isOn else { return }
        selection.selectionChanged()
    }

    /// Something saved, or a goal beaten.
    static func success() {
        guard isOn else { return }
        notification.notificationOccurred(.success)
    }

    /// Something deleted.
    static func warning() {
        guard isOn else { return }
        notification.notificationOccurred(.warning)
    }
}
