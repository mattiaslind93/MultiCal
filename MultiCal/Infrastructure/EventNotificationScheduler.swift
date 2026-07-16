import Foundation
import UserNotifications

protocol EventNotificationScheduling: Sendable {
  func authorizationState() async -> NotificationAuthorizationState
  func schedule(
    eventID: String,
    title: String,
    startDate: Date,
    minutesBefore: Int
  ) async -> EventNotificationResult
  func cancel(eventID: String) async
  func wasDelivered(eventID: String) async -> Bool
}

actor EventNotificationScheduler: EventNotificationScheduling {
  private let center = UNUserNotificationCenter.current()
  private let foregroundDelegate = ForegroundNotificationDelegate()

  init() {
    center.delegate = foregroundDelegate
  }

  func authorizationState() async -> NotificationAuthorizationState {
    switch await center.notificationSettings().authorizationStatus {
    case .notDetermined:
      .notDetermined
    case .authorized, .provisional, .ephemeral:
      .authorized
    case .denied:
      .denied
    @unknown default:
      .denied
    }
  }

  func schedule(
    eventID: String,
    title: String,
    startDate: Date,
    minutesBefore: Int
  ) async -> EventNotificationResult {
    let fireDate = startDate.addingTimeInterval(TimeInterval(-minutesBefore * 60))
    guard fireDate > Date() else { return .invalidDate }

    do {
      let settings = await center.notificationSettings()
      let isAuthorized: Bool

      switch settings.authorizationStatus {
      case .authorized, .provisional, .ephemeral:
        isAuthorized = true
      case .notDetermined:
        isAuthorized = try await center.requestAuthorization(options: [.alert, .sound])
      case .denied:
        isAuthorized = false
      @unknown default:
        isAuthorized = false
      }

      guard isAuthorized else { return .denied }

      let content = UNMutableNotificationContent()
      content.title = title
      content.body = reminderBody(minutesBefore: minutesBefore)
      content.sound = .default
      content.userInfo = ["eventID": eventID]

      let dateComponents = Calendar.autoupdatingCurrent.dateComponents(
        [.calendar, .timeZone, .year, .month, .day, .hour, .minute, .second],
        from: fireDate
      )
      let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
      let request = UNNotificationRequest(
        identifier: notificationID(for: eventID),
        content: content,
        trigger: trigger
      )

      center.removePendingNotificationRequests(withIdentifiers: [notificationID(for: eventID)])
      try await center.add(request)
      return .scheduled
    } catch {
      return .failed(error.localizedDescription)
    }
  }

  func cancel(eventID: String) {
    let identifier = notificationID(for: eventID)
    center.removePendingNotificationRequests(withIdentifiers: [identifier])
    center.removeDeliveredNotifications(withIdentifiers: [identifier])
  }

  func wasDelivered(eventID: String) async -> Bool {
    let identifier = notificationID(for: eventID)
    return await center.deliveredNotifications().contains { $0.request.identifier == identifier }
  }

  private func notificationID(for eventID: String) -> String {
    "multical.event.\(eventID)"
  }

  private func reminderBody(minutesBefore: Int) -> String {
    switch minutesBefore {
    case 0: "Börjar nu"
    case 60: "Börjar om 1 timme"
    case 1_440: "Börjar om 1 dag"
    default: "Börjar om \(minutesBefore) minuter"
    }
  }
}

private final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate,
  @unchecked Sendable
{
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    [.banner, .sound]
  }
}
