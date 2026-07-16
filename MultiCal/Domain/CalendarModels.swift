import Foundation

struct RGBAColor: Codable, Hashable, Sendable {
  let red: Double
  let green: Double
  let blue: Double
  let alpha: Double

  init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
  }
}

enum AccentPalette {
  static let blue = RGBAColor(red: 0.20, green: 0.48, blue: 0.96)
  static let coral = RGBAColor(red: 0.95, green: 0.36, blue: 0.36)
  static let mint = RGBAColor(red: 0.12, green: 0.68, blue: 0.55)
  static let violet = RGBAColor(red: 0.49, green: 0.34, blue: 0.91)
  static let amber = RGBAColor(red: 0.92, green: 0.57, blue: 0.13)
  static let slate = RGBAColor(red: 0.42, green: 0.46, blue: 0.54)

  static let people = [coral, mint, violet, amber, blue]
}

struct CalendarPerson: Identifiable, Codable, Hashable, Sendable {
  let id: UUID
  var name: String
  var monogram: String
  var accent: RGBAColor
  var avatarData: Data?

  init(
    id: UUID = UUID(),
    name: String,
    monogram: String? = nil,
    accent: RGBAColor,
    avatarData: Data? = nil
  ) {
    self.id = id
    self.name = name
    self.monogram =
      monogram
      ?? name
      .split(separator: " ")
      .prefix(2)
      .compactMap { $0.first.map(String.init) }
      .joined()
      .uppercased()
    self.accent = accent
    self.avatarData = avatarData
  }
}

enum CalendarAssignmentRole: String, Codable, Hashable, Sendable {
  case unclassified
  case mine
  case person
  case ignored
}

struct CalendarAssignment: Codable, Hashable, Sendable {
  var role: CalendarAssignmentRole
  var personID: UUID?

  static let unclassified = CalendarAssignment(role: .unclassified, personID: nil)
  static let mine = CalendarAssignment(role: .mine, personID: nil)
  static let ignored = CalendarAssignment(role: .ignored, personID: nil)

  static func person(_ id: UUID) -> CalendarAssignment {
    CalendarAssignment(role: .person, personID: id)
  }
}

struct CalendarSource: Identifiable, Codable, Hashable, Sendable {
  let id: String
  let title: String
  let sourceTitle: String
  let accent: RGBAColor
}

enum CalendarViewMode: String, CaseIterable, Identifiable, Sendable {
  case day
  case week
  case month

  var id: String { rawValue }

  var title: String {
    switch self {
    case .day: "Dag"
    case .week: "Vecka"
    case .month: "Månad"
    }
  }

  var systemImage: String {
    switch self {
    case .day: "calendar.day.timeline.left"
    case .week: "calendar"
    case .month: "calendar.grid"
    }
  }
}

enum CalendarEventLayer: String, Codable, Hashable, Sendable {
  case primary
  case presence
  case unclassified
}

struct CalendarEventValue: Identifiable, Codable, Hashable, Sendable {
  let id: String
  var calendarID: String
  var title: String
  var startDate: Date
  var endDate: Date
  var isAllDay: Bool
  var location: String = ""
  var notes: String = ""
  var timeZoneIdentifier: String? = nil
  var reminderMinutesBefore: Int? = nil
  var participants: [EventParticipantValue] = []
  var accent: RGBAColor
  var layer: CalendarEventLayer
  var personID: UUID?
}

struct EventParticipantValue: Identifiable, Codable, Hashable, Sendable {
  let id: String
  let name: String
  let emailAddress: String?
  let status: String
  let isCurrentUser: Bool
}

enum NotificationAuthorizationState: Equatable, Sendable {
  case notDetermined
  case denied
  case authorized
}

enum EventNotificationResult: Equatable, Sendable {
  case notRequested
  case scheduled
  case denied
  case invalidDate
  case failed(String)

  var message: String? {
    switch self {
    case .notRequested, .scheduled:
      nil
    case .denied:
      "Eventet sparades, men notiser är avstängda för MultiCal i Systeminställningar."
    case .invalidDate:
      "Eventet sparades, men påminnelsetiden har redan passerat."
    case .failed(let message):
      "Eventet sparades, men notisen kunde inte schemaläggas: \(message)"
    }
  }
}

struct DemoEventSaveResult: Sendable {
  let eventID: String
  let notificationResult: EventNotificationResult
}

enum CalendarAccessState: Equatable, Sendable {
  case notDetermined
  case restricted
  case denied
  case writeOnly
  case fullAccess
  case failed(String)
}

struct WorkspacePreferences: Codable, Sendable {
  var people: [CalendarPerson]
  var assignments: [String: CalendarAssignment]

  static let empty = WorkspacePreferences(people: [], assignments: [:])
}
