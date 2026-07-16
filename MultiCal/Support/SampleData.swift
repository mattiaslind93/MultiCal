import Foundation

enum SampleData {
  static let elinID = UUID(uuidString: "06EB73A3-958B-4D88-8BCA-8D2E6389DC8D")!
  static let noahID = UUID(uuidString: "8A2E40E9-90CB-4EF8-B991-89B814A2232B")!

  static let people = [
    CalendarPerson(id: elinID, name: "Elin", accent: AccentPalette.coral),
    CalendarPerson(id: noahID, name: "Noah", accent: AccentPalette.mint),
  ]

  static let calendars = [
    CalendarSource(
      id: "sample.private",
      title: "Privat",
      sourceTitle: "iCloud",
      accent: AccentPalette.blue
    ),
    CalendarSource(
      id: "sample.work",
      title: "Jobb",
      sourceTitle: "iCloud",
      accent: AccentPalette.violet
    ),
    CalendarSource(
      id: "sample.elin",
      title: "Elins kalender",
      sourceTitle: "Delad",
      accent: AccentPalette.coral
    ),
    CalendarSource(
      id: "sample.noah",
      title: "Noahs kalender",
      sourceTitle: "Delad",
      accent: AccentPalette.mint
    ),
  ]

  static let assignments: [String: CalendarAssignment] = [
    "sample.private": .mine,
    "sample.work": .mine,
    "sample.elin": .person(elinID),
    "sample.noah": .person(noahID),
  ]

  static func events(for weekStart: Date, calendar: Calendar) -> [CalendarEventValue] {
    let weekID = String(Int(weekStart.timeIntervalSinceReferenceDate))
    func date(day: Int, hour: Int, minute: Int = 0) -> Date {
      let dayDate = calendar.date(byAdding: .day, value: day, to: weekStart) ?? weekStart
      return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: dayDate) ?? dayDate
    }

    func event(
      _ id: String,
      calendarID: String,
      title: String,
      day: Int,
      startHour: Int,
      startMinute: Int = 0,
      endHour: Int,
      endMinute: Int = 0,
      accent: RGBAColor,
      layer: CalendarEventLayer,
      personID: UUID? = nil
    ) -> CalendarEventValue {
      CalendarEventValue(
        id: "\(weekID)-\(id)",
        calendarID: calendarID,
        title: title,
        startDate: date(day: day, hour: startHour, minute: startMinute),
        endDate: date(day: day, hour: endHour, minute: endMinute),
        isAllDay: false,
        accent: accent,
        layer: layer,
        personID: personID
      )
    }

    return [
      event(
        "own-1", calendarID: "sample.work", title: "Veckoplanering",
        day: 1, startHour: 9, endHour: 10,
        accent: AccentPalette.violet, layer: .primary
      ),
      event(
        "own-2", calendarID: "sample.private", title: "Tandläkare",
        day: 2, startHour: 13, startMinute: 30, endHour: 14, endMinute: 30,
        accent: AccentPalette.blue, layer: .primary
      ),
      event(
        "own-3", calendarID: "sample.work", title: "Design review",
        day: 3, startHour: 10, endHour: 11, endMinute: 30,
        accent: AccentPalette.violet, layer: .primary
      ),
      event(
        "own-4", calendarID: "sample.private", title: "Handla",
        day: 5, startHour: 16, endHour: 17,
        accent: AccentPalette.blue, layer: .primary
      ),
      event(
        "elin-1", calendarID: "sample.elin", title: "Kundmöte",
        day: 1, startHour: 10, endHour: 12,
        accent: AccentPalette.coral, layer: .presence, personID: elinID
      ),
      event(
        "elin-2", calendarID: "sample.elin", title: "Yoga",
        day: 3, startHour: 17, startMinute: 30, endHour: 19,
        accent: AccentPalette.coral, layer: .presence, personID: elinID
      ),
      event(
        "elin-3", calendarID: "sample.elin", title: "Tåg till Stockholm",
        day: 4, startHour: 7, endHour: 10,
        accent: AccentPalette.coral, layer: .presence, personID: elinID
      ),
      event(
        "noah-1", calendarID: "sample.noah", title: "Träning",
        day: 2, startHour: 17, endHour: 18, endMinute: 30,
        accent: AccentPalette.mint, layer: .presence, personID: noahID
      ),
      event(
        "noah-2", calendarID: "sample.noah", title: "Skola",
        day: 4, startHour: 8, endHour: 15,
        accent: AccentPalette.mint, layer: .presence, personID: noahID
      ),
      event(
        "noah-3", calendarID: "sample.noah", title: "Bio",
        day: 6, startHour: 18, endHour: 20,
        accent: AccentPalette.mint, layer: .presence, personID: noahID
      ),
    ]
  }
}
