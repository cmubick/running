//
//  ReminderService.swift
//  TimeToBanana
//
//  Sets the alert before the best time to run. It's a local notification: the
//  phone shows it by itself, with no server. Asks to send notifications only
//  when the runner first taps REMIND ME. One reminder at a time; setting
//  another replaces it.
//

import Foundation
import Observation
import UserNotifications

@Observable
final class ReminderService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderService()

    private(set) var reminder: RunReminder?
    /// The runner said no to notifications, here or in Settings.
    private(set) var denied = false

    private static let id = "bestTimeToRun"
    @ObservationIgnored private let center = UNUserNotificationCenter.current()

    private override init() {
        reminder = RunReminder.load()
        super.init()
    }

    /// Call at launch, so an alert also shows while the app is open.
    func start() {
        center.delegate = self
    }

    /// The reminder still to come, if there is one.
    func pending(now: Date = Date()) -> RunReminder? {
        reminder.flatMap { $0.isPending(now: now) ? $0 : nil }
    }

    /// Sets the reminder, replacing any other. False if it couldn't be set.
    func set(_ new: RunReminder) async -> Bool {
        let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        denied = !allowed
        // Checked after the permission question, which can sit there a while.
        let wait = new.fires.timeIntervalSinceNow
        guard allowed, wait > 0 else { return false }
        let content = UNMutableNotificationContent()
        content.title = RunReminder.title
        content.body = new.message
        content.sound = .default
        // The same ID, so it takes the old one's place.
        let request = UNNotificationRequest(identifier: Self.id, content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false))
        do {
            try await center.add(request)
        } catch {
            return false
        }
        reminder = new
        RunReminder.save(new)
        return true
    }

    func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.id])
        reminder = nil
        RunReminder.save(nil)
    }

    /// Notifications may have been turned on or off in Settings while the app was away.
    func checkPermission() async {
        let status = await center.notificationSettings().authorizationStatus
        denied = status == .denied
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}
