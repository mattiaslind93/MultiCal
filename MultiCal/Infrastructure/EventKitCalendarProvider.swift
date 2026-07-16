import CoreGraphics
import EventKit
import Foundation

protocol CalendarDataProviding: Sendable {
  func authorizationState() async -> CalendarAccessState
  func requestFullAccess() async throws -> Bool
  func calendars() async -> [CalendarSource]
  func events(
    in interval: DateInterval,
    assignments: [String: CalendarAssignment]
  ) async -> [CalendarEventValue]
}

actor EventKitCalendarProvider: CalendarDataProviding {
  private let eventStore = EKEventStore()

  func authorizationState() -> CalendarAccessState {
    switch EKEventStore.authorizationStatus(for: .event) {
    case .notDetermined:
      return .notDetermined
    case .restricted:
      return .restricted
    case .denied:
      return .denied
    case .writeOnly:
      return .writeOnly
    case .fullAccess, .authorized:
      return .fullAccess
    @unknown default:
      return .restricted
    }
  }

  func requestFullAccess() async throws -> Bool {
    try await eventStore.requestFullAccessToEvents()
  }

  func calendars() -> [CalendarSource] {
    eventStore.calendars(for: .event)
      .map { calendar in
        CalendarSource(
          id: calendar.calendarIdentifier,
          title: calendar.title,
          sourceTitle: calendar.source.title,
          accent: RGBAColor(calendar.cgColor)
        )
      }
      .sorted { lhs, rhs in
        lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
      }
  }

  func events(
    in interval: DateInterval,
    assignments: [String: CalendarAssignment]
  ) -> [CalendarEventValue] {
    let calendars = eventStore.calendars(for: .event)
    let predicate = eventStore.predicateForEvents(
      withStart: interval.start,
      end: interval.end,
      calendars: calendars
    )

    return eventStore.events(matching: predicate)
      .compactMap { event -> CalendarEventValue? in
        let calendarID = event.calendar.calendarIdentifier
        let assignment = assignments[calendarID] ?? .unclassified

        guard assignment.role != .ignored else { return nil }

        let layer: CalendarEventLayer
        let personID: UUID?

        switch assignment.role {
        case .mine:
          layer = .primary
          personID = nil
        case .person where assignment.personID != nil:
          layer = .presence
          personID = assignment.personID
        case .person, .unclassified:
          layer = .unclassified
          personID = nil
        case .ignored:
          return nil
        }

        let fallbackID = [
          calendarID,
          String(event.startDate.timeIntervalSinceReferenceDate),
          event.title ?? "Untitled",
        ].joined(separator: "|")
        let attendees: [EKParticipant] = event.attendees ?? []
        let participantValues: [EventParticipantValue] = attendees.map { participant in
          let address = participant.url.absoluteString.replacingOccurrences(
            of: "mailto:",
            with: "",
            options: [.caseInsensitive, .anchored]
          )
          return EventParticipantValue(
            id: participant.url.absoluteString,
            name: participant.name ?? (address.isEmpty ? "Deltagare" : address),
            emailAddress: participant.url.scheme == "mailto" ? address : nil,
            status: participant.participantStatus.displayName,
            isCurrentUser: participant.isCurrentUser
          )
        }

        return CalendarEventValue(
          id: event.eventIdentifier ?? fallbackID,
          calendarID: calendarID,
          title: event.title?.isEmpty == false ? event.title : "Utan titel",
          startDate: event.startDate,
          endDate: event.endDate,
          isAllDay: event.isAllDay,
          location: event.structuredLocation?.title ?? event.location ?? "",
          notes: event.notes ?? "",
          timeZoneIdentifier: event.timeZone?.identifier,
          reminderMinutesBefore: event.alarms?
            .map(\.relativeOffset)
            .map { max(0, Int(-$0 / 60)) }
            .first,
          participants: participantValues,
          accent: RGBAColor(event.calendar.cgColor),
          layer: layer,
          personID: personID
        )
      }
      .sorted { lhs, rhs in
        if lhs.startDate == rhs.startDate {
          return lhs.endDate < rhs.endDate
        }
        return lhs.startDate < rhs.startDate
      }
  }
}

extension EKParticipantStatus {
  fileprivate var displayName: String {
    switch self {
    case .pending: "Inväntar svar"
    case .accepted: "Accepterat"
    case .declined: "Avböjt"
    case .tentative: "Kanske"
    case .delegated: "Delegerat"
    case .completed: "Klart"
    case .inProcess: "Pågår"
    case .unknown: "Okänd status"
    @unknown default: "Okänd status"
    }
  }
}

extension RGBAColor {
  fileprivate init(_ cgColor: CGColor) {
    let components = cgColor.components ?? [0.4, 0.4, 0.45, 1]

    if components.count == 2 {
      self.init(
        red: Double(components[0]),
        green: Double(components[0]),
        blue: Double(components[0]),
        alpha: Double(components[1])
      )
    } else {
      self.init(
        red: Double(components[safe: 0] ?? 0.4),
        green: Double(components[safe: 1] ?? 0.4),
        blue: Double(components[safe: 2] ?? 0.45),
        alpha: Double(components[safe: 3] ?? 1)
      )
    }
  }
}

extension Collection {
  fileprivate subscript(safe index: Index) -> Element? {
    indices.contains(index) ? self[index] : nil
  }
}
