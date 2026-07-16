import SwiftUI

struct DayColumnView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @AppStorage("events.default-calendar-id") private var defaultCalendarID = "sample.private"
  let day: Date
  let events: [CalendarEventValue]
  let people: [CalendarPerson]
  let focusedPersonID: UUID?
  let hourHeight: CGFloat
  let calendar: Calendar
  let onSelectEvent: (CalendarEventValue) -> Void
  let onCreateEvent: (Date, Date) -> Void
  let onMoveEvent: (CalendarEventValue, CGPoint) -> Void
  let onResizeEvent: (CalendarEventValue, EventResizeEdge, Int) -> Void

  @State private var creationDraft: TimeSelectionDraft?
  @State private var isDropTargeted = false

  private var primaryEvents: [CalendarEventValue] {
    events.filter { !$0.isAllDay && $0.layer != .presence }
  }

  private var presenceEvents: [CalendarEventValue] {
    events.filter { !$0.isAllDay && $0.layer == .presence }
  }

  var body: some View {
    GeometryReader { geometry in
      ZStack(alignment: .topLeading) {
        HourGrid(hourHeight: hourHeight)

        GridCreationLayer(
          draft: $creationDraft,
          day: day,
          events: primaryEvents,
          hourHeight: hourHeight,
          calendar: calendar,
          accent: creationAccent,
          onCreateEvent: onCreateEvent
        )
        .zIndex(1)

        ForEach(primaryEvents) { event in
          InteractiveEventCard(
            event: event,
            day: day,
            columnWidth: geometry.size.width,
            hourHeight: hourHeight,
            calendar: calendar,
            isDimmed: focusedPersonID != nil,
            onSelectEvent: onSelectEvent,
            onMoveEvent: onMoveEvent,
            onResizeEvent: onResizeEvent
          )
        }

        PresenceRailView(
          events: presenceEvents,
          people: people,
          day: day,
          focusedPersonID: focusedPersonID,
          hourHeight: hourHeight,
          calendar: calendar
        )
        .zIndex(10)
      }
      .contentShape(Rectangle())
      .background(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
      .dropDestination(
        for: String.self,
        action: { ids, location in
          guard let id = ids.first else { return false }
          let minutes = Int((location.y / hourHeight) * 60)
          workspace.moveDemoEvent(id: id, to: day, minuteOfDay: minutes)
          return true
        },
        isTargeted: { isDropTargeted = $0 }
      )
    }
    .frame(height: hourHeight * 24)
    .background(calendar.isDateInToday(day) ? Color.accentColor.opacity(0.035) : Color.clear)
    .overlay(alignment: .trailing) {
      Divider()
    }
  }

  private var creationAccent: Color {
    workspace.ownCalendars.first(where: { $0.id == defaultCalendarID })?.accent.color
      ?? workspace.ownCalendars.first?.accent.color
      ?? Color.accentColor
  }

}

enum EventResizeEdge: Equatable {
  case start
  case end
}

private struct InteractiveEventCard: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  let event: CalendarEventValue
  let day: Date
  let columnWidth: CGFloat
  let hourHeight: CGFloat
  let calendar: Calendar
  let isDimmed: Bool
  let onSelectEvent: (CalendarEventValue) -> Void
  let onMoveEvent: (CalendarEventValue, CGPoint) -> Void
  let onResizeEvent: (CalendarEventValue, EventResizeEdge, Int) -> Void

  @State private var moveOffset = CGSize.zero
  @State private var isMoving = false
  @State private var resizeEdge: EventResizeEdge?
  @State private var resizeMinuteDelta = 0

  private var baseFrame: TimedEventFrame {
    WeekGeometry.timedFrame(for: event, on: day, hourHeight: hourHeight, calendar: calendar)
  }

  private var cardWidth: CGFloat { max(44, columnWidth - 28) }
  private var baseHeight: CGFloat { max(24, baseFrame.height) }

  private var previewY: CGFloat {
    guard resizeEdge == .start else { return baseFrame.y }
    return baseFrame.y + CGFloat(resizeMinuteDelta) / 60 * hourHeight
  }

  private var previewHeight: CGFloat {
    let delta = CGFloat(resizeMinuteDelta) / 60 * hourHeight
    switch resizeEdge {
    case .start: return max(24, baseHeight - delta)
    case .end: return max(24, baseHeight + delta)
    case nil: return baseHeight
    }
  }

  private var displayedStartDate: Date {
    if isMoving {
      let dayStart = calendar.startOfDay(for: day)
      return calendar.date(byAdding: .minute, value: snappedMoveMinuteOfDay, to: dayStart) ?? event.startDate
    }
    if resizeEdge == .start {
      return calendar.date(byAdding: .minute, value: resizeMinuteDelta, to: event.startDate) ?? event.startDate
    }
    return event.startDate
  }

  private var displayedEndDate: Date {
    if isMoving {
      let duration = max(15 * 60, event.endDate.timeIntervalSince(event.startDate))
      return displayedStartDate.addingTimeInterval(duration)
    }
    if resizeEdge == .end {
      return calendar.date(byAdding: .minute, value: resizeMinuteDelta, to: event.endDate) ?? event.endDate
    }
    return event.endDate
  }

  private var snappedMoveMinuteOfDay: Int {
    let topY = baseFrame.y + moveOffset.height
    let rawMinutes = Int((topY / hourHeight) * 60)
    let clampedMinutes = min(max(rawMinutes, 0), 23 * 60 + 45)
    return (clampedMinutes / 15) * 15
  }

  var body: some View {
    ZStack {
      PrimaryEventCard(
        event: event,
        displayedStartDate: displayedStartDate,
        displayedEndDate: displayedEndDate
      )
        .frame(width: cardWidth, height: previewHeight)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { onSelectEvent(event) }
        .highPriorityGesture(moveGesture)

      VStack(spacing: 0) {
        EventResizeHandle(
          edge: .start,
          accent: event.accent.color,
          onChanged: { updateResize(.start, translation: $0) },
          onEnded: { finishResize(.start, translation: $0) }
        )
        Spacer(minLength: 0)
        EventResizeHandle(
          edge: .end,
          accent: event.accent.color,
          onChanged: { updateResize(.end, translation: $0) },
          onEnded: { finishResize(.end, translation: $0) }
        )
      }
      .frame(width: cardWidth, height: previewHeight)
    }
    .frame(width: cardWidth, height: previewHeight)
    .position(
      x: 6 + cardWidth / 2 + moveOffset.width,
      y: previewY + previewHeight / 2 + moveOffset.height
    )
    .opacity(isDimmed ? 0.48 : 1)
    .scaleEffect(isMoving ? 1.025 : 1)
    .shadow(
      color: Color.black.opacity(isMoving ? 0.22 : 0),
      radius: isMoving ? 12 : 0,
      x: 0,
      y: isMoving ? 6 : 0
    )
    .zIndex(isMoving || resizeEdge != nil ? 20 : 2)
    .animation(resizeAnimation, value: resizeMinuteDelta)
    .animation(liftAnimation, value: isMoving)
    .help("Dubbelklicka för att redigera — dra mitten för att flytta — dra kanten för att ändra längd")
    .contextMenu {
      Button("15 minuter tidigare") { workspace.shiftDemoEvent(id: event.id, minutes: -15) }
      Button("15 minuter senare") { workspace.shiftDemoEvent(id: event.id, minutes: 15) }
      Divider()
      Button("Föregående dag") { workspace.shiftDemoEvent(id: event.id, days: -1) }
      Button("Nästa dag") { workspace.shiftDemoEvent(id: event.id, days: 1) }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("week.event.\(event.id)")
    .accessibilityAction(named: "Flytta 15 minuter tidigare") {
      workspace.shiftDemoEvent(id: event.id, minutes: -15)
    }
    .accessibilityAction(named: "Flytta 15 minuter senare") {
      workspace.shiftDemoEvent(id: event.id, minutes: 15)
    }
    .accessibilityAction(named: "Börja 15 minuter tidigare") {
      onResizeEvent(event, .start, -15)
    }
    .accessibilityAction(named: "Sluta 15 minuter senare") {
      onResizeEvent(event, .end, 15)
    }
  }

  private var moveGesture: some Gesture {
    DragGesture(minimumDistance: 4, coordinateSpace: .named("time-grid"))
      .onChanged { value in
        guard resizeEdge == nil else { return }
        isMoving = true
        moveOffset = snappedMoveOffset(for: value.translation)
      }
      .onEnded { value in
        guard resizeEdge == nil else { return }
        let finalOffset = snappedMoveOffset(for: value.translation)
        let eventTopLocation = CGPoint(
          x: value.location.x,
          y: baseFrame.y + finalOffset.height
        )
        isMoving = false
        moveOffset = .zero
        onMoveEvent(event, eventTopLocation)
      }
  }

  private func snappedMoveOffset(for translation: CGSize) -> CGSize {
    let proposedTopY = baseFrame.y + translation.height
    let rawMinutes = Int((proposedTopY / hourHeight) * 60)
    let clampedMinutes = min(max(rawMinutes, 0), 23 * 60 + 45)
    let snappedMinutes = (clampedMinutes / 15) * 15
    let snappedTopY = CGFloat(snappedMinutes) / 60 * hourHeight
    return CGSize(width: translation.width, height: snappedTopY - baseFrame.y)
  }

  private var resizeAnimation: Animation? {
    reduceMotion ? nil : .spring(response: 0.14, dampingFraction: 0.86)
  }

  private var liftAnimation: Animation? {
    reduceMotion ? nil : .spring(response: 0.18, dampingFraction: 0.78)
  }

  private func updateResize(_ edge: EventResizeEdge, translation: CGFloat) {
    isMoving = false
    moveOffset = .zero
    resizeEdge = edge
    resizeMinuteDelta = clampedResizeMinutes(edge: edge, translation: translation)
  }

  private func finishResize(_ edge: EventResizeEdge, translation: CGFloat) {
    let minutes = clampedResizeMinutes(edge: edge, translation: translation)
    resizeEdge = nil
    resizeMinuteDelta = 0
    guard minutes != 0 else { return }
    onResizeEvent(event, edge, minutes)
  }

  private func clampedResizeMinutes(edge: EventResizeEdge, translation: CGFloat) -> Int {
    let rawMinutes = Double(translation / hourHeight * 60)
    let snapped = Int((rawMinutes / 15).rounded()) * 15
    let duration = max(15, Int(event.endDate.timeIntervalSince(event.startDate) / 60))
    let dayInterval = WeekGeometry.dayInterval(containing: day, calendar: calendar)

    switch edge {
    case .start:
      let minutesFromDayStart = max(0, Int(event.startDate.timeIntervalSince(dayInterval.start) / 60))
      return min(max(snapped, -minutesFromDayStart), duration - 15)
    case .end:
      let minutesToDayEnd = max(0, Int(dayInterval.end.timeIntervalSince(event.endDate) / 60))
      return min(max(snapped, -(duration - 15)), minutesToDayEnd)
    }
  }
}

private struct EventResizeHandle: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  let edge: EventResizeEdge
  let accent: Color
  let onChanged: (CGFloat) -> Void
  let onEnded: (CGFloat) -> Void

  @State private var isHovered = false

  var body: some View {
    ZStack {
      Color.clear
      Capsule()
        .fill(accent.opacity(isHovered ? 0.95 : 0.30))
        .frame(height: isHovered ? 3 : 1)
        .padding(.horizontal, 5)
    }
    .frame(height: 10)
    .contentShape(Rectangle())
    .onHover { isHovered = $0 }
    .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isHovered)
    .highPriorityGesture(
      DragGesture(minimumDistance: 2)
        .onChanged { onChanged($0.translation.height) }
        .onEnded { onEnded($0.translation.height) }
    )
    .accessibilityLabel(edge == .start ? "Ändra starttid" : "Ändra sluttid")
  }
}

private struct TimeSelectionDraft {
  let startMinute: Int
  let endMinute: Int
}

private struct GridCreationLayer: View {
  @Binding var draft: TimeSelectionDraft?
  let day: Date
  let events: [CalendarEventValue]
  let hourHeight: CGFloat
  let calendar: Calendar
  let accent: Color
  let onCreateEvent: (Date, Date) -> Void

  var body: some View {
    GeometryReader { geometry in
      ZStack(alignment: .topLeading) {
        Rectangle()
          .fill(Color.clear)
          .contentShape(Rectangle())

        if let draft {
          VStack(alignment: .leading, spacing: 2) {
            Text("Nytt event")
              .font(.caption.weight(.semibold))
            Text(timeRange(for: draft))
              .font(.caption2.monospacedDigit())
          }
          .padding(.horizontal, 7)
          .padding(.vertical, 5)
          .frame(
            width: max(44, geometry.size.width - 28),
            height: max(24, CGFloat(draft.endMinute - draft.startMinute) / 60 * hourHeight),
            alignment: .topLeading
          )
          .background(accent.opacity(0.18), in: RoundedRectangle(cornerRadius: MultiCalTheme.cornerRadius))
          .overlay {
            RoundedRectangle(cornerRadius: MultiCalTheme.cornerRadius)
              .stroke(accent, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
          }
          .offset(x: 6, y: CGFloat(draft.startMinute) / 60 * hourHeight)
          .allowsHitTesting(false)
        }
      }
      .gesture(creationGesture(columnWidth: geometry.size.width))
    }
  }

  private func creationGesture(columnWidth: CGFloat) -> some Gesture {
    DragGesture(minimumDistance: 4, coordinateSpace: .local)
      .onChanged { value in
        guard !isPointOnEvent(value.startLocation, columnWidth: columnWidth) else {
          draft = nil
          return
        }
        let anchor = snappedMinute(at: value.startLocation.y)
        let current = snappedMinute(at: value.location.y)
        let start = min(anchor, current)
        let end = min(24 * 60, max(anchor, current, start + 15))
        draft = TimeSelectionDraft(startMinute: start, endMinute: end)
      }
      .onEnded { _ in
        guard let draft else { return }
        let dayStart = calendar.startOfDay(for: day)
        guard
          let startDate = calendar.date(byAdding: .minute, value: draft.startMinute, to: dayStart),
          let endDate = calendar.date(byAdding: .minute, value: draft.endMinute, to: dayStart)
        else {
          self.draft = nil
          return
        }
        self.draft = nil
        onCreateEvent(startDate, endDate)
      }
  }

  private func isPointOnEvent(_ point: CGPoint, columnWidth: CGFloat) -> Bool {
    guard point.x >= 6, point.x <= columnWidth - 22 else { return false }
    return events.contains { event in
      let frame = WeekGeometry.timedFrame(
        for: event,
        on: day,
        hourHeight: hourHeight,
        calendar: calendar
      )
      return point.y >= frame.y && point.y <= frame.y + max(24, frame.height)
    }
  }

  private func snappedMinute(at y: CGFloat) -> Int {
    let rawMinutes = Double(y / hourHeight * 60)
    let snapped = Int((rawMinutes / 15).rounded()) * 15
    return min(max(snapped, 0), 24 * 60)
  }

  private func timeRange(for draft: TimeSelectionDraft) -> String {
    let dayStart = calendar.startOfDay(for: day)
    let start = calendar.date(byAdding: .minute, value: draft.startMinute, to: dayStart) ?? dayStart
    let end = calendar.date(byAdding: .minute, value: draft.endMinute, to: dayStart) ?? dayStart
    return "\(start.formatted(.dateTime.hour().minute()))–\(end.formatted(.dateTime.hour().minute()))"
  }
}

private struct HourGrid: View {
  let hourHeight: CGFloat

  var body: some View {
    VStack(spacing: 0) {
      ForEach(0..<24, id: \.self) { _ in
        Rectangle()
          .fill(Color.secondary.opacity(0.14))
          .frame(height: 1)
          .frame(height: hourHeight, alignment: .top)
      }
    }
  }
}

private struct PrimaryEventCard: View {
  let event: CalendarEventValue
  let displayedStartDate: Date
  let displayedEndDate: Date

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 4) {
        if event.layer == .unclassified {
          Image(systemName: "questionmark.circle")
            .font(.caption2)
        }
        Text(event.title)
          .font(.caption.weight(.semibold))
          .lineLimit(2)
      }

      Text(timeRange)
        .font(.caption2.monospacedDigit())
        .foregroundStyle(.secondary)

      if !event.location.isEmpty {
        Label(event.location, systemImage: "mappin.and.ellipse")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
    }
    .padding(.horizontal, 7)
    .padding(.vertical, 5)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(
      event.accent.color.opacity(0.16),
      in: RoundedRectangle(cornerRadius: MultiCalTheme.cornerRadius)
    )
    .overlay(alignment: .leading) {
      RoundedRectangle(cornerRadius: 2)
        .fill(event.accent.color)
        .frame(width: 3)
        .padding(.vertical, 4)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(event.title), \(timeRange)")
  }

  private var timeRange: String {
    let start = displayedStartDate.formatted(.dateTime.hour().minute())
    let end = displayedEndDate.formatted(.dateTime.hour().minute())
    return "\(start)–\(end)"
  }
}
