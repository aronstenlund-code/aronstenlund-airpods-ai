import Foundation
import UserNotifications

/// A174 (D280, D281): the reminder for "Om en timme". One reminder at a time: a new one takes the old one's place.
/// Behind a protocol so the tests can put a pretend one in its place.
protocol SayReminding: Sendable {
    /// Asks iOS for notifications the first time. False when they are not allowed, or the reminder could not be set.
    func schedule(at date: Date, title: String, body: String) async -> Bool
    func cancel()
}

/// The real one: a local notification. A tap on it opens the app, which plays the band (`LumenNotifications`).
struct NotificationSayReminder: SayReminding {
    func schedule(at date: Date, title: String, body: String) async -> Bool {
        guard await LumenNotifications.allowed(ask: true) else { return false }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [LumenNotifications.sayLaterID])
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, date.timeIntervalSinceNow), repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: LumenNotifications.sayLaterID, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    func cancel() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [LumenNotifications.sayLaterID])
        center.removeDeliveredNotifications(withIdentifiers: [LumenNotifications.sayLaterID])
    }
}

extension LumenNotifications {
    static let sayLaterID = "earmind.say.later"

    /// A174: the reminder's time has come with the app open (false), or its notification was tapped (true). Set by
    /// the app (`AppContainer`): plays the band.
    @MainActor static var playSayLater: (@MainActor (Bool) -> Void)?
    /// A tap that came before the app had set `playSayLater` (the app was started by the tap).
    @MainActor static var sayLaterTapped = false

    @MainActor static func sayLaterCame(tapped: Bool) {
        if let playSayLater {
            playSayLater(tapped)
        } else if tapped {
            sayLaterTapped = true
        }
    }
}
