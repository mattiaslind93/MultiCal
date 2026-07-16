import SwiftUI

#if os(macOS)
  import AppKit
#endif

struct CalendarContentView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @AppStorage("week.hour-height") private var hourHeight = MultiCalTheme.defaultHourHeight
  @AppStorage("events.default-calendar-id") private var defaultCalendarID = "sample.private"
  @AppStorage("calendar.show-secondary-time-zone") private var showSecondaryTimeZone = false
  @AppStorage("calendar.secondary-time-zone-id") private var secondaryTimeZoneID = "UTC"
  @State private var editorTarget: EventEditorTarget?

  var body: some View {
    VStack(spacing: 0) {
      CalendarToolbar(
        selectedCalendarID: $defaultCalendarID,
        onAdd: {
          editorTarget = .new(
            on: workspace.selectedDate,
            calendar: workspace.calendar,
            calendarID: resolvedDefaultCalendarID
          )
        }
      )
      Divider()

      if workspace.viewMode != .month {
        PersonFocusBar()
        Divider()
      }

      if workspace.isDemoMode {
        DemoBanner()
      }

      switch workspace.viewMode {
      case .day:
        TimeCalendarGrid(
          days: [workspace.selectedDate],
          hourHeight: hourHeight,
          showSecondaryTimeZone: showSecondaryTimeZone,
          secondaryTimeZoneID: secondaryTimeZoneID,
          onSelectEvent: edit,
          onCreateEvent: create
        )
      case .week:
        TimeCalendarGrid(
          days: workspace.weekDays,
          hourHeight: hourHeight,
          showSecondaryTimeZone: showSecondaryTimeZone,
          secondaryTimeZoneID: secondaryTimeZoneID,
          onSelectEvent: edit,
          onCreateEvent: create
        )
      case .month:
        MonthCalendarView(
          onSelectEvent: edit,
          onCreateEvent: {
            editorTarget = .new(
              on: $0,
              calendar: workspace.calendar,
              calendarID: resolvedDefaultCalendarID
            )
          }
        )
      }
    }
    .background(Color.primary.opacity(0.018))
    .navigationTitle(workspace.viewMode.title)
    .sheet(item: $editorTarget) { target in
      EventEditorView(target: target)
        .environment(workspace)
    }
    .task { normalizeDefaultCalendar() }
  }

  private func edit(_ event: CalendarEventValue) {
    editorTarget = EventEditorTarget(
      event: event,
      defaultDate: event.startDate,
      defaultEndDate: event.endDate,
      defaultCalendarID: event.calendarID
    )
  }

  private func create(startDate: Date, endDate: Date) {
    editorTarget = .new(
      startDate: startDate,
      endDate: endDate,
      calendarID: resolvedDefaultCalendarID
    )
  }

  private var resolvedDefaultCalendarID: String {
    workspace.ownCalendars.contains(where: { $0.id == defaultCalendarID })
      ? defaultCalendarID
      : (workspace.ownCalendars.first?.id ?? defaultCalendarID)
  }

  private func normalizeDefaultCalendar() {
    defaultCalendarID = resolvedDefaultCalendarID
  }
}

private struct EventEditorTarget: Identifiable {
  let id = UUID()
  let event: CalendarEventValue?
  let defaultDate: Date
  let defaultEndDate: Date
  let defaultCalendarID: String

  static func new(on date: Date, calendar: Calendar, calendarID: String) -> EventEditorTarget {
    let day = calendar.startOfDay(for: date)
    let start = calendar.date(byAdding: .hour, value: 9, to: day) ?? day
    return new(
      startDate: start,
      endDate: start.addingTimeInterval(60 * 60),
      calendarID: calendarID
    )
  }

  static func new(startDate: Date, endDate: Date, calendarID: String) -> EventEditorTarget {
    EventEditorTarget(
      event: nil,
      defaultDate: startDate,
      defaultEndDate: max(endDate, startDate.addingTimeInterval(15 * 60)),
      defaultCalendarID: calendarID
    )
  }
}

private struct CalendarToolbar: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @Binding var selectedCalendarID: String
  let onAdd: () -> Void

  var body: some View {
    HStack(spacing: 8) {
      Button { workspace.movePeriod(by: -1) } label: {
        Image(systemName: "chevron.left")
      }
      .accessibilityLabel("Föregående period")
      .accessibilityIdentifier("calendar.previous")

      Button("Idag") { workspace.goToToday() }
        .accessibilityIdentifier("calendar.today")

      Button { workspace.movePeriod(by: 1) } label: {
        Image(systemName: "chevron.right")
      }
      .accessibilityLabel("Nästa period")
      .accessibilityIdentifier("calendar.next")

      Text(periodTitle)
        .font(.title3.weight(.semibold))
        .padding(.leading, 6)
        .accessibilityIdentifier("calendar.period-title")

      Spacer()

      Picker("Vy", selection: viewModeBinding) {
        ForEach(CalendarViewMode.allCases) { mode in
          Label(mode.title, systemImage: mode.systemImage).tag(mode)
        }
      }
      .pickerStyle(.segmented)
      .frame(width: 270)
      .accessibilityIdentifier("calendar.view-picker")

      Picker("Kalender", selection: $selectedCalendarID) {
        ForEach(workspace.ownCalendars) { calendar in
          Text(calendar.title).tag(calendar.id)
        }
      }
      .labelsHidden()
      .frame(maxWidth: 150)
      .help("Kalender för nya event")
      .accessibilityLabel("Kalender för nya event")
      .accessibilityIdentifier("calendar.default-calendar")

      Button(action: onAdd) {
        Label("Nytt event", systemImage: "plus")
      }
      .buttonStyle(.borderedProminent)
      .disabled(!workspace.isDemoMode)
      .help(workspace.isDemoMode ? "Skapa ett lokalt testevent" : "Eventredigering för EventKit kommer senare")
      .accessibilityIdentifier("calendar.add-event")
    }
    .buttonStyle(.borderless)
    .padding(.horizontal, 16)
    .frame(height: 52)
  }

  private var viewModeBinding: Binding<CalendarViewMode> {
    Binding(get: { workspace.viewMode }, set: { workspace.setViewMode($0) })
  }

  private var periodTitle: String {
    switch workspace.viewMode {
    case .day:
      return workspace.selectedDate.formatted(
        .dateTime.weekday(.wide).day().month(.wide).year().locale(Locale(identifier: "sv_SE"))
      )
    case .week:
      let end = workspace.calendar.date(byAdding: .day, value: 6, to: workspace.weekStart) ?? workspace.weekStart
      let locale = Locale(identifier: "sv_SE")
      let startText = workspace.weekStart.formatted(.dateTime.day().month(.abbreviated).locale(locale))
      let endText = end.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))
      return "\(startText) – \(endText)"
    case .month:
      return workspace.selectedDate.formatted(
        .dateTime.month(.wide).year().locale(Locale(identifier: "sv_SE"))
      )
    }
  }
}

private struct PersonFocusBar: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace

  var body: some View {
    HStack(spacing: 12) {
      Text("Fokusera")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)

      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          Button("Alla") { workspace.toggleFocus(nil) }
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(
              workspace.focusedPersonID == nil ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.08),
              in: Capsule()
            )
            .buttonStyle(.plain)

          ForEach(workspace.people) { person in
            Button { workspace.toggleFocus(person.id) } label: {
              HStack(spacing: 6) {
                AvatarView(person: person, size: 28)
                  .overlay {
                    if workspace.focusedPersonID == person.id {
                      Circle().stroke(person.accent.color, lineWidth: 2).padding(-3)
                    }
                  }
                Text(person.name).font(.caption)
              }
              .padding(.horizontal, 4)
              .frame(height: 34)
            }
            .buttonStyle(.plain)
            .opacity(workspace.focusedPersonID.map { $0 == person.id ? 1 : 0.28 } ?? 1)
            .accessibilityLabel("Fokusera på \(person.name)")
          }
        }
        .padding(.vertical, 4)
      }

      Spacer(minLength: 0)

      if workspace.isFocused {
        Button("Rensa fokus") { workspace.toggleFocus(nil) }
          .font(.caption)
          .buttonStyle(.borderless)
      }
    }
    .padding(.horizontal, 16)
    .frame(minHeight: 44)
  }
}

private struct DemoBanner: View {
  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: "sparkles")
      Text("Säkert demoläge — eventen är lokala och inga kalenderkonton används.")
      Spacer()
    }
    .font(.caption)
    .foregroundStyle(.secondary)
    .padding(.horizontal, 16)
    .frame(height: 30)
    .background(AccentPalette.amber.color.opacity(0.10))
  }
}

private struct TimeCalendarGrid: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  let days: [Date]
  let hourHeight: CGFloat
  let showSecondaryTimeZone: Bool
  let secondaryTimeZoneID: String
  let onSelectEvent: (CalendarEventValue) -> Void
  let onCreateEvent: (Date, Date) -> Void

  var body: some View {
    GeometryReader { geometry in
      let dayCount = max(days.count, 1)
      let timeGutterWidth = showSecondaryTimeZone ? 92.0 : MultiCalTheme.timeGutterWidth
      let minimumWidth = days.count == 1 ? 360.0 : MultiCalTheme.minimumDayWidth
      let dayWidth = max(minimumWidth, (geometry.size.width - timeGutterWidth) / CGFloat(dayCount))
      let contentWidth = timeGutterWidth + dayWidth * CGFloat(dayCount)

      ScrollView(.horizontal) {
        VStack(spacing: 0) {
          TimeHeaderRow(days: days, dayWidth: dayWidth, timeGutterWidth: timeGutterWidth)
          Divider()
          AllDayRow(
            days: days,
            dayWidth: dayWidth,
            timeGutterWidth: timeGutterWidth,
            onSelectEvent: onSelectEvent
          )
          Divider()

          ScrollViewReader { proxy in
            ScrollView(.vertical) {
              HStack(alignment: .top, spacing: 0) {
                TimeAxisView(
                  hourHeight: hourHeight,
                  width: timeGutterWidth,
                  referenceDay: days.first ?? workspace.selectedDate,
                  calendar: workspace.calendar,
                  secondaryTimeZone: showSecondaryTimeZone
                    ? TimeZone(identifier: secondaryTimeZoneID) : nil
                )
                ForEach(days, id: \.self) { day in
                  DayColumnView(
                    day: day,
                    events: workspace.events(on: day),
                    people: workspace.people,
                    focusedPersonID: workspace.focusedPersonID,
                    hourHeight: hourHeight,
                    calendar: workspace.calendar,
                    onSelectEvent: onSelectEvent,
                    onCreateEvent: onCreateEvent,
                    onMoveEvent: { event, location in
                      let dayIndex = Int((location.x - timeGutterWidth) / dayWidth)
                      guard days.indices.contains(dayIndex) else { return }
                      let minuteOfDay = Int((location.y / hourHeight) * 60)
                      workspace.moveDemoEvent(
                        id: event.id,
                        to: days[dayIndex],
                        minuteOfDay: minuteOfDay
                      )
                    },
                    onResizeEvent: { event, edge, minuteDelta in
                      switch edge {
                      case .start:
                        let newStart = workspace.calendar.date(
                          byAdding: .minute,
                          value: minuteDelta,
                          to: event.startDate
                        )
                        workspace.resizeDemoEvent(id: event.id, newStartDate: newStart)
                      case .end:
                        let newEnd = workspace.calendar.date(
                          byAdding: .minute,
                          value: minuteDelta,
                          to: event.endDate
                        )
                        workspace.resizeDemoEvent(id: event.id, newEndDate: newEnd)
                      }
                    }
                  )
                  .frame(width: dayWidth)
                }
              }
              .coordinateSpace(name: "time-grid")
            }
            .frame(height: max(0, geometry.size.height - MultiCalTheme.dayHeaderHeight - 34))
            .task(id: workspace.selectedDate) { proxy.scrollTo(8, anchor: .top) }
          }
        }
        .frame(width: contentWidth, height: geometry.size.height, alignment: .top)
      }
      .scrollIndicators(.visible)
    }
  }
}

private struct AllDayRow: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  let days: [Date]
  let dayWidth: CGFloat
  let timeGutterWidth: CGFloat
  let onSelectEvent: (CalendarEventValue) -> Void

  var body: some View {
    HStack(spacing: 0) {
      Text("Heldag")
        .font(.caption2)
        .foregroundStyle(.secondary)
        .frame(width: timeGutterWidth - 8, alignment: .trailing)
        .padding(.trailing, 8)

      ForEach(days, id: \.self) { day in
        HStack(spacing: 3) {
          ForEach(workspace.events(on: day).filter(\.isAllDay).prefix(2)) { event in
            HStack(spacing: 0) {
              Text(event.title)
                .font(.caption2)
                .lineLimit(1)
                .padding(.horizontal, 5)
                .frame(height: 22)
                .background(event.accent.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 5))
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2) { onSelectEvent(event) }
            .help("Dubbelklicka för att redigera")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onSelectEvent(event) }
          }
          Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .frame(width: dayWidth, height: 33)
        .overlay(alignment: .trailing) { Divider() }
        .dropDestination(for: String.self) { ids, _ in
          guard let id = ids.first else { return false }
          workspace.moveDemoEvent(id: id, to: day)
          return true
        }
      }
    }
  }
}

private struct TimeHeaderRow: View {
  let days: [Date]
  let dayWidth: CGFloat
  let timeGutterWidth: CGFloat

  var body: some View {
    HStack(spacing: 0) {
      Color.clear.frame(width: timeGutterWidth)
      ForEach(days, id: \.self) { day in
        DayHeader(day: day).frame(width: dayWidth, height: MultiCalTheme.dayHeaderHeight)
      }
    }
  }
}

private struct DayHeader: View {
  @Environment(\.calendar) private var calendar
  let day: Date

  var body: some View {
    VStack(spacing: 2) {
      Text(
        day.formatted(
          .dateTime.weekday(.abbreviated).locale(Locale(identifier: "sv_SE"))
        )
      )
      .font(.caption)
      .foregroundStyle(.secondary)
      Text(day.formatted(.dateTime.day()))
        .font(.headline)
        .frame(width: 28, height: 28)
        .background(calendar.isDateInToday(day) ? Color.accentColor : Color.clear, in: Circle())
        .foregroundStyle(calendar.isDateInToday(day) ? Color.white : Color.primary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .overlay(alignment: .trailing) { Divider() }
  }
}

private struct TimeAxisView: View {
  let hourHeight: CGFloat
  let width: CGFloat
  let referenceDay: Date
  let calendar: Calendar
  let secondaryTimeZone: TimeZone?

  var body: some View {
    VStack(spacing: 0) {
      ForEach(0..<24, id: \.self) { hour in
        VStack(alignment: .trailing, spacing: 1) {
          Text(String(format: "%02d:00", hour))
            .foregroundStyle(.secondary)
          if let secondaryTimeZone {
            Text(secondaryHourLabel(hour, in: secondaryTimeZone))
              .foregroundStyle(Color.accentColor)
          }
        }
        .font(.caption2.monospacedDigit())
        .frame(width: width - 8, height: hourHeight, alignment: .topTrailing)
        .offset(y: -6)
        .id(hour)
      }
    }
    .frame(width: width)
  }

  private func secondaryHourLabel(_ hour: Int, in timeZone: TimeZone) -> String {
    let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: referenceDay)
      ?? referenceDay
    return date.formatted(
      Date.FormatStyle(date: .omitted, time: .shortened, timeZone: timeZone)
    )
  }
}

private struct MonthCalendarView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  let onSelectEvent: (CalendarEventValue) -> Void
  let onCreateEvent: (Date) -> Void

  private var weekdaySymbols: [String] {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "sv_SE")
    let symbols = formatter.shortStandaloneWeekdaySymbols ?? workspace.calendar.shortStandaloneWeekdaySymbols
    let offset = max(0, workspace.calendar.firstWeekday - 1)
    return Array(symbols[offset...] + symbols[..<offset])
  }

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        ForEach(weekdaySymbols, id: \.self) { symbol in
          Text(symbol.uppercased())
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
        }
      }
      .frame(height: 28)

      GeometryReader { geometry in
        let rowHeight = max(72, geometry.size.height / 6)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
          ForEach(workspace.monthGridDays, id: \.self) { day in
            MonthDayCell(
              day: day,
              rowHeight: rowHeight,
              onSelectEvent: onSelectEvent,
              onCreateEvent: onCreateEvent
            )
          }
        }
      }
    }
  }
}

private struct MonthDayCell: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  let day: Date
  let rowHeight: CGFloat
  let onSelectEvent: (CalendarEventValue) -> Void
  let onCreateEvent: (Date) -> Void

  private var dayEvents: [CalendarEventValue] { workspace.events(on: day) }
  private var isInMonth: Bool { workspace.calendar.isDate(day, equalTo: workspace.selectedDate, toGranularity: .month) }

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      HStack {
        Button {
          workspace.selectDate(day)
          workspace.setViewMode(.day)
        } label: {
      Text(day.formatted(.dateTime.day()))
            .font(.caption.weight(workspace.calendar.isDateInToday(day) ? .bold : .medium))
            .frame(width: 24, height: 24)
            .background(workspace.calendar.isDateInToday(day) ? Color.accentColor : Color.clear, in: Circle())
            .foregroundStyle(workspace.calendar.isDateInToday(day) ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        Spacer()
        Button { onCreateEvent(day) } label: { Image(systemName: "plus") }
          .buttonStyle(.plain)
          .foregroundStyle(.secondary)
          .help("Nytt event den här dagen")
      }

      ForEach(dayEvents.prefix(3)) { event in
        HStack(spacing: 4) {
          Circle().fill(event.accent.color).frame(width: 5, height: 5)
          Text(event.isAllDay ? event.title : "\(event.startDate.formatted(.dateTime.hour().minute())) \(event.title)")
            .lineLimit(1)
        }
        .font(.caption2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .frame(height: 18)
        .background(event.accent.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { onSelectEvent(event) }
        .help("Dubbelklicka för att redigera")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onSelectEvent(event) }
        .draggable(event.id) {
          HStack(spacing: 4) {
            Circle().fill(event.accent.color).frame(width: 5, height: 5)
            Text(event.isAllDay ? event.title : "\(event.startDate.formatted(.dateTime.hour().minute())) \(event.title)")
              .lineLimit(1)
          }
          .font(.caption2)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, 4)
          .frame(height: 18)
          .background(event.accent.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
        }
        .accessibilityIdentifier("month.event.\(event.id)")
      }

      if dayEvents.count > 3 {
        Text("+\(dayEvents.count - 3) fler").font(.caption2).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .padding(5)
    .frame(maxWidth: .infinity, minHeight: rowHeight, maxHeight: rowHeight, alignment: .topLeading)
    .background(isInMonth ? Color.clear : Color.secondary.opacity(0.035))
    .overlay { Rectangle().stroke(Color.secondary.opacity(0.13), lineWidth: 0.5) }
    .contentShape(Rectangle())
    .dropDestination(for: String.self) { ids, _ in
      guard let id = ids.first else { return false }
      workspace.moveDemoEvent(id: id, to: day)
      return true
    }
  }
}

private struct EventEditorView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @Environment(\.dismiss) private var dismiss
  @AppStorage("events.default-calendar-id") private var defaultCalendarID = "sample.private"
  @AppStorage("events.default-time-zone-id") private var defaultTimeZoneID = "automatic"
  let target: EventEditorTarget

  @State private var title: String
  @State private var calendarID: String
  @State private var startDate: Date
  @State private var endDate: Date
  @State private var isAllDay: Bool
  @State private var location: String
  @State private var notes: String
  @State private var timeZoneIdentifier: String
  @State private var reminderMinutesBefore: Int?
  @State private var isSaving = false
  @State private var notificationMessage: String?
  @FocusState private var isTitleFocused: Bool

  init(target: EventEditorTarget) {
    self.target = target
    let event = target.event
    _title = State(initialValue: event?.title ?? "")
    _calendarID = State(initialValue: event?.calendarID ?? target.defaultCalendarID)
    _startDate = State(initialValue: event?.startDate ?? target.defaultDate)
    _endDate = State(initialValue: event?.endDate ?? target.defaultEndDate)
    _isAllDay = State(initialValue: event?.isAllDay ?? false)
    _location = State(initialValue: event?.location ?? "")
    _notes = State(initialValue: event?.notes ?? "")
    _timeZoneIdentifier = State(
      initialValue: event?.timeZoneIdentifier ?? TimeZone.autoupdatingCurrent.identifier
    )
    _reminderMinutesBefore = State(initialValue: event?.reminderMinutesBefore)
  }

  var body: some View {
    NavigationStack {
      Form {
        TextField("Titel", text: $title)
          .textFieldStyle(.roundedBorder)
          .focused($isTitleFocused)
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.title")

        Picker("Kalender", selection: $calendarID) {
          ForEach(workspace.ownCalendars) { calendar in
            Text(calendar.title).tag(calendar.id)
          }
        }
        .disabled(!workspace.isDemoMode)
        .accessibilityIdentifier("event.calendar")

        Toggle("Heldag", isOn: $isAllDay)
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.all-day")

        DatePicker("Start", selection: $startDate, displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute])
          .environment(\.timeZone, selectedTimeZone)
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.start")
        DatePicker("Slut", selection: $endDate, in: startDate..., displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute])
          .environment(\.timeZone, selectedTimeZone)
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.end")

        TextField("Plats eller videolänk", text: $location)
          .textFieldStyle(.roundedBorder)
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.location")

        if !isAllDay {
          Picker("Tidszon", selection: $timeZoneIdentifier) {
            ForEach(Self.timeZoneChoices, id: \.identifier) { zone in
              Text(Self.timeZoneTitle(zone)).tag(zone.identifier)
            }
          }
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.time-zone")
        }

        TextField("Anteckningar", text: $notes, axis: .vertical)
          .lineLimit(3...6)
          .disabled(!workspace.isDemoMode)
          .accessibilityIdentifier("event.notes")

        Picker("Påminnelse", selection: $reminderMinutesBefore) {
          Text("Ingen").tag(Int?.none)
          Text("När eventet börjar").tag(Int?.some(0))
          Text("5 minuter före").tag(Int?.some(5))
          Text("15 minuter före").tag(Int?.some(15))
          Text("30 minuter före").tag(Int?.some(30))
          Text("1 timme före").tag(Int?.some(60))
          Text("1 dag före").tag(Int?.some(1_440))
        }
        .disabled(!workspace.isDemoMode)
        .accessibilityIdentifier("event.reminder")

        Section("Inbjudningar") {
          if target.event?.participants.isEmpty == false {
            ForEach(target.event?.participants ?? []) { participant in
              HStack(spacing: 10) {
                Image(systemName: participant.isCurrentUser ? "person.crop.circle.fill" : "person.crop.circle")
                  .foregroundStyle(participant.isCurrentUser ? Color.accentColor : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                  Text(participant.name)
                  Text(participant.status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
              }
            }
          } else {
            Text(
              workspace.isDemoMode
                ? "Demoläget skickar inga inbjudningar."
                : "Det här eventet har inga inlästa deltagare."
            )
            .foregroundStyle(.secondary)
          }

          Label(
            "Apple tillåter att deltagare visas via EventKit, men nya deltagare måste bjudas in i Kalender.",
            systemImage: "person.crop.circle.badge.exclamationmark"
          )
          .font(.caption)
          .foregroundStyle(.secondary)

          #if os(macOS)
            Button("Öppna Apple Kalender") { openAppleCalendar() }
          #endif
        }

        if let notificationMessage {
          VStack(alignment: .leading, spacing: 8) {
            Label(notificationMessage, systemImage: "exclamationmark.triangle")
              .font(.caption)
              .foregroundStyle(.orange)
            Button("Stäng") { dismiss() }
          }
        }

        if target.event != nil {
          Button("Radera testevent", role: .destructive) {
            if let id = target.event?.id { workspace.deleteDemoEvent(id: id) }
            dismiss()
          }
          .accessibilityIdentifier("event.delete")
        }
      }
      .formStyle(.grouped)
      .padding()
      .frame(minWidth: 460, minHeight: 430)
      .navigationTitle(target.event == nil ? "Nytt event" : "Redigera event")
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button(isSaving ? "Sparar…" : "Spara") {
            isSaving = true
            Task {
              let result = await workspace.saveDemoEvent(
                id: target.event?.id,
                title: title,
                calendarID: calendarID,
                startDate: startDate,
                endDate: endDate,
                isAllDay: isAllDay,
                location: location,
                notes: notes,
                timeZoneIdentifier: isAllDay ? nil : timeZoneIdentifier,
                reminderMinutesBefore: reminderMinutesBefore
              )
              isSaving = false
              guard let result else { return }
              defaultCalendarID = calendarID
              if let message = result.notificationResult.message {
                notificationMessage = message
              } else {
                dismiss()
              }
            }
          }
          .keyboardShortcut(.defaultAction)
          .disabled(
            isSaving
              || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
              || workspace.ownCalendars.isEmpty
              || !workspace.isDemoMode
          )
          .accessibilityIdentifier("event.save")
        }
      }
      .onAppear {
        if !workspace.ownCalendars.contains(where: { $0.id == calendarID }),
          let firstCalendar = workspace.ownCalendars.first
        {
          calendarID = firstCalendar.id
        }
        if target.event == nil { isTitleFocused = true }
        if target.event == nil, defaultTimeZoneID != "automatic" {
          timeZoneIdentifier = defaultTimeZoneID
        }
      }
    }
  }

  private var selectedTimeZone: TimeZone {
    TimeZone(identifier: timeZoneIdentifier) ?? .autoupdatingCurrent
  }

  private static var timeZoneChoices: [TimeZone] {
    let identifiers = [
      TimeZone.autoupdatingCurrent.identifier,
      "Europe/Stockholm",
      "Europe/London",
      "UTC",
      "America/New_York",
      "America/Los_Angeles",
      "Asia/Tokyo",
    ]
    return Array(Set(identifiers)).compactMap(TimeZone.init(identifier:)).sorted {
      timeZoneTitle($0) < timeZoneTitle($1)
    }
  }

  private static func timeZoneTitle(_ zone: TimeZone) -> String {
    let city = zone.identifier.split(separator: "/").last.map(String.init)?
      .replacingOccurrences(of: "_", with: " ") ?? zone.identifier
    return "\(city) (\(zone.abbreviation() ?? zone.identifier))"
  }

  #if os(macOS)
    private func openAppleCalendar() {
      NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
    }
  #endif
}
