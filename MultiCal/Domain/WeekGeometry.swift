import CoreGraphics
import Foundation

enum WeekGeometry {
  static func weekInterval(containing date: Date, calendar: Calendar) -> DateInterval {
    calendar.dateInterval(of: .weekOfYear, for: date)
      ?? DateInterval(start: calendar.startOfDay(for: date), duration: 7 * 86_400)
  }

  static func days(startingAt weekStart: Date, calendar: Calendar) -> [Date] {
    (0..<7).compactMap { offset in
      calendar.date(byAdding: .day, value: offset, to: weekStart)
    }
  }

  static func dayInterval(containing date: Date, calendar: Calendar) -> DateInterval {
    calendar.dateInterval(of: .day, for: date)
      ?? DateInterval(start: calendar.startOfDay(for: date), duration: 86_400)
  }

  static func overlaps(_ event: CalendarEventValue, day: Date, calendar: Calendar) -> Bool {
    let dayInterval = dayInterval(containing: day, calendar: calendar)
    let eventEnd = max(event.endDate, event.startDate.addingTimeInterval(60))
    return event.startDate < dayInterval.end && eventEnd > dayInterval.start
  }

  static func timedFrame(
    for event: CalendarEventValue,
    on day: Date,
    hourHeight: CGFloat,
    calendar: Calendar
  ) -> TimedEventFrame {
    let dayInterval = dayInterval(containing: day, calendar: calendar)
    let clippedStart = max(event.startDate, dayInterval.start)
    let clippedEnd = min(max(event.endDate, clippedStart.addingTimeInterval(60)), dayInterval.end)
    let startHours = clippedStart.timeIntervalSince(dayInterval.start) / 3_600
    let durationHours = clippedEnd.timeIntervalSince(clippedStart) / 3_600

    return TimedEventFrame(
      y: CGFloat(startHours) * hourHeight,
      height: max(8, CGFloat(durationHours) * hourHeight)
    )
  }
}

struct TimedEventFrame: Equatable, Sendable {
  let y: CGFloat
  let height: CGFloat
}
