import Foundation
import Observation

@MainActor
@Observable
final class CalendarWorkspaceModel {
  let calendar: Calendar

  private let calendarProvider: any CalendarDataProviding
  private let preferencesStore: CalendarPreferencesStore
  private let notificationScheduler: any EventNotificationScheduling
  private var hasStarted = false
  private var demoSeededWeekStarts: Set<Date> = []

  private(set) var weekStart: Date
  private(set) var selectedDate: Date
  private(set) var calendars: [CalendarSource]
  private(set) var people: [CalendarPerson]
  private(set) var assignments: [String: CalendarAssignment]
  private(set) var events: [CalendarEventValue]
  private(set) var eventsByDay: [Date: [CalendarEventValue]] = [:]
  private(set) var accessState: CalendarAccessState = .notDetermined
  private(set) var isDemoMode = true
  private(set) var isLoading = false
  private(set) var lastErrorMessage: String?
  private(set) var isDemoOnlySession: Bool
  private(set) var notificationAuthorizationState: NotificationAuthorizationState = .notDetermined
  private(set) var notificationTestMessage: String?
  private(set) var isTestingNotification = false

  var focusedPersonID: UUID?
  var viewMode: CalendarViewMode = .week

  init(
    calendar: Calendar = .autoupdatingCurrent,
    calendarProvider: any CalendarDataProviding = EventKitCalendarProvider(),
    preferencesStore: CalendarPreferencesStore = CalendarPreferencesStore(),
    notificationScheduler: any EventNotificationScheduling = EventNotificationScheduler()
  ) {
    self.calendar = calendar
    self.calendarProvider = calendarProvider
    self.preferencesStore = preferencesStore
    self.notificationScheduler = notificationScheduler
    self.isDemoOnlySession = ProcessInfo.processInfo.arguments.contains("--demo-only")

    let today = Date()
    let initialWeekStart = WeekGeometry.weekInterval(containing: today, calendar: calendar).start
    self.weekStart = initialWeekStart
    self.selectedDate = calendar.startOfDay(for: today)
    self.calendars = SampleData.calendars
    self.people = SampleData.people
    self.assignments = SampleData.assignments
    self.events = SampleData.events(for: initialWeekStart, calendar: calendar)
    self.demoSeededWeekStarts = [initialWeekStart]
    rebuildEventBuckets()
  }

  var weekDays: [Date] {
    WeekGeometry.days(startingAt: weekStart, calendar: calendar)
  }

  var displayedDays: [Date] {
    switch viewMode {
    case .day:
      [calendar.startOfDay(for: selectedDate)]
    case .week:
      weekDays
    case .month:
      monthGridDays
    }
  }

  var monthGridDays: [Date] {
    let monthStart = calendar.dateInterval(of: .month, for: selectedDate)?.start ?? selectedDate
    let gridStart = WeekGeometry.weekInterval(containing: monthStart, calendar: calendar).start
    return (0..<42).compactMap { calendar.date(byAdding: .day, value: $0, to: gridStart) }
  }

  var ownCalendars: [CalendarSource] {
    calendars.filter { assignment(for: $0.id).role == .mine }
  }

  var isFocused: Bool {
    focusedPersonID != nil
  }

  func start() async {
    guard !hasStarted else { return }
    hasStarted = true

    if isDemoOnlySession {
      accessState = .notDetermined
      return
    }

    accessState = await calendarProvider.authorizationState()
    if accessState == .fullAccess {
      await loadLiveData()
    }
  }

  func connectAppleCalendar() async {
    guard !isDemoOnlySession else {
      lastErrorMessage = "Kalenderanslutning är avstängd i den här säkra testsessionen."
      return
    }
    isLoading = true
    lastErrorMessage = nil
    defer { isLoading = false }

    do {
      let alreadyGranted = await calendarProvider.authorizationState() == .fullAccess
      let granted: Bool
      if alreadyGranted {
        granted = true
      } else {
        granted = try await calendarProvider.requestFullAccess()
      }
      accessState = await calendarProvider.authorizationState()

      if granted {
        await loadLiveData()
      } else {
        lastErrorMessage = "Kalenderåtkomst nekades. Du kan fortsätta utforska demovyn."
      }
    } catch {
      accessState = .failed(error.localizedDescription)
      lastErrorMessage = "MultiCal kunde inte läsa Apple Calendar: \(error.localizedDescription)"
    }
  }

  func moveWeek(by offset: Int) {
    guard let newStart = calendar.date(byAdding: .weekOfYear, value: offset, to: weekStart) else {
      return
    }

    weekStart = newStart
    selectedDate = calendar.date(byAdding: .weekOfYear, value: offset, to: selectedDate) ?? newStart
    focusedPersonID = nil

    if isDemoMode {
      refreshDemoData()
    } else {
      Task { [weak self] in
        await self?.reloadLiveEvents()
      }
    }
  }

  func goToToday() {
    selectedDate = calendar.startOfDay(for: Date())
    weekStart = WeekGeometry.weekInterval(containing: selectedDate, calendar: calendar).start
    focusedPersonID = nil

    if isDemoMode {
      refreshDemoData()
    } else {
      Task { [weak self] in
        await self?.reloadLiveEvents()
      }
    }
  }

  func setViewMode(_ mode: CalendarViewMode) {
    viewMode = mode
    weekStart = WeekGeometry.weekInterval(containing: selectedDate, calendar: calendar).start
    focusedPersonID = nil
    refreshVisibleData()
  }

  func movePeriod(by offset: Int) {
    let component: Calendar.Component
    switch viewMode {
    case .day: component = .day
    case .week: component = .weekOfYear
    case .month: component = .month
    }
    guard let date = calendar.date(byAdding: component, value: offset, to: selectedDate) else { return }
    selectDate(date)
  }

  func selectDate(_ date: Date) {
    selectedDate = calendar.startOfDay(for: date)
    weekStart = WeekGeometry.weekInterval(containing: selectedDate, calendar: calendar).start
    focusedPersonID = nil
    refreshVisibleData()
  }

  func toggleFocus(_ personID: UUID?) {
    if focusedPersonID == personID {
      focusedPersonID = nil
    } else {
      focusedPersonID = personID
    }
  }

  func events(on day: Date) -> [CalendarEventValue] {
    eventsByDay[calendar.startOfDay(for: day)] ?? []
  }

  func event(withID id: String) -> CalendarEventValue? {
    events.first { $0.id == id }
  }

  func saveDemoEvent(
    id: String?,
    title rawTitle: String,
    calendarID: String,
    startDate: Date,
    endDate: Date,
    isAllDay: Bool,
    location: String,
    notes: String,
    timeZoneIdentifier: String?,
    reminderMinutesBefore: Int?
  ) async -> DemoEventSaveResult? {
    guard isDemoMode else { return nil }
    let title = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !title.isEmpty, let source = calendars.first(where: { $0.id == calendarID }) else {
      return nil
    }
    let safeEnd = max(endDate, startDate.addingTimeInterval(15 * 60))

    if let id, let index = events.firstIndex(where: { $0.id == id }) {
      events[index].title = title
      events[index].calendarID = calendarID
      events[index].startDate = startDate
      events[index].endDate = safeEnd
      events[index].isAllDay = isAllDay
      events[index].location = location.trimmingCharacters(in: .whitespacesAndNewlines)
      events[index].notes = notes
      events[index].timeZoneIdentifier = timeZoneIdentifier
      events[index].reminderMinutesBefore = reminderMinutesBefore
      events[index].accent = source.accent
      events[index].layer = .primary
      events[index].personID = nil
      rebuildEventBuckets()
      let result = await updateNotification(for: events[index])
      return DemoEventSaveResult(eventID: id, notificationResult: result)
    }

    let newID = "demo-user-\(UUID().uuidString)"
    events.append(
      CalendarEventValue(
        id: newID,
        calendarID: calendarID,
        title: title,
        startDate: startDate,
        endDate: safeEnd,
        isAllDay: isAllDay,
        location: location.trimmingCharacters(in: .whitespacesAndNewlines),
        notes: notes,
        timeZoneIdentifier: timeZoneIdentifier,
        reminderMinutesBefore: reminderMinutesBefore,
        accent: source.accent,
        layer: .primary,
        personID: nil
      )
    )
    rebuildEventBuckets()
    guard let event = event(withID: newID) else { return nil }
    let result = await updateNotification(for: event)
    return DemoEventSaveResult(eventID: newID, notificationResult: result)
  }

  func deleteDemoEvent(id: String) {
    guard isDemoMode else { return }
    events.removeAll { $0.id == id }
    rebuildEventBuckets()
    Task { await notificationScheduler.cancel(eventID: id) }
  }

  func refreshNotificationAuthorizationState() async {
    notificationAuthorizationState = await notificationScheduler.authorizationState()
  }

  func runNotificationTest() async {
    guard !isTestingNotification else { return }
    isTestingNotification = true
    notificationTestMessage = nil
    defer { isTestingNotification = false }

    let result = await notificationScheduler.schedule(
      eventID: "settings-notification-test",
      title: "MultiCal-notis fungerar",
      startDate: Date().addingTimeInterval(6),
      minutesBefore: 0
    )
    notificationAuthorizationState = await notificationScheduler.authorizationState()

    switch result {
    case .scheduled:
      notificationTestMessage = "Testnotisen är schemalagd och visas om några sekunder."
      try? await Task.sleep(for: .seconds(8))
      if await notificationScheduler.wasDelivered(eventID: "settings-notification-test") {
        notificationTestMessage = "Testnotisen levererades av macOS."
      } else {
        notificationTestMessage = "Notisen schemalades, men macOS rapporterade ännu ingen leverans."
      }
    case .denied:
      notificationTestMessage = "Notiser är avstängda för MultiCal i Systeminställningar."
    case .invalidDate:
      notificationTestMessage = "Testtiden hann passera. Försök igen."
    case .failed(let message):
      notificationTestMessage = "Testnotisen kunde inte schemaläggas: \(message)"
    case .notRequested:
      notificationTestMessage = "Ingen testnotis schemalades."
    }
  }

  func moveDemoEvent(id: String, to day: Date, minuteOfDay: Int? = nil) {
    guard isDemoMode, let index = events.firstIndex(where: { $0.id == id }) else { return }
    let duration = max(15 * 60, events[index].endDate.timeIntervalSince(events[index].startDate))
    let oldComponents = calendar.dateComponents([.hour, .minute], from: events[index].startDate)
    let minutes = min(max(minuteOfDay ?? ((oldComponents.hour ?? 9) * 60 + (oldComponents.minute ?? 0)), 0), 23 * 60 + 45)
    let roundedMinutes = (minutes / 15) * 15
    let dayStart = calendar.startOfDay(for: day)
    guard let newStart = calendar.date(byAdding: .minute, value: roundedMinutes, to: dayStart) else { return }
    events[index].startDate = newStart
    events[index].endDate = newStart.addingTimeInterval(duration)
    events[index].isAllDay = false
    selectedDate = dayStart
    weekStart = WeekGeometry.weekInterval(containing: dayStart, calendar: calendar).start
    rebuildEventBuckets()
    let movedEvent = events[index]
    Task { [notificationScheduler] in
      guard let minutes = movedEvent.reminderMinutesBefore else { return }
      _ = await notificationScheduler.schedule(
        eventID: movedEvent.id,
        title: movedEvent.title,
        startDate: movedEvent.startDate,
        minutesBefore: minutes
      )
    }
  }

  func resizeDemoEvent(id: String, newStartDate: Date? = nil, newEndDate: Date? = nil) {
    guard isDemoMode, let index = events.firstIndex(where: { $0.id == id }) else { return }
    let proposedStart = newStartDate ?? events[index].startDate
    let proposedEnd = newEndDate ?? events[index].endDate
    guard proposedEnd.timeIntervalSince(proposedStart) >= 15 * 60 else { return }

    events[index].startDate = proposedStart
    events[index].endDate = proposedEnd
    events[index].isAllDay = false
    rebuildEventBuckets()

    let resizedEvent = events[index]
    Task { [notificationScheduler] in
      guard let minutes = resizedEvent.reminderMinutesBefore else { return }
      _ = await notificationScheduler.schedule(
        eventID: resizedEvent.id,
        title: resizedEvent.title,
        startDate: resizedEvent.startDate,
        minutesBefore: minutes
      )
    }
  }

  func shiftDemoEvent(id: String, days: Int = 0, minutes: Int = 0) {
    guard isDemoMode, let event = event(withID: id) else { return }
    guard let shiftedDay = calendar.date(byAdding: .day, value: days, to: event.startDate),
      let shiftedStart = calendar.date(byAdding: .minute, value: minutes, to: shiftedDay)
    else { return }
    let minuteOfDay = calendar.component(.hour, from: shiftedStart) * 60 + calendar.component(.minute, from: shiftedStart)
    moveDemoEvent(id: id, to: shiftedStart, minuteOfDay: minuteOfDay)
  }

  func assignment(for calendarID: String) -> CalendarAssignment {
    assignments[calendarID] ?? .unclassified
  }

  func person(for id: UUID?) -> CalendarPerson? {
    guard let id else { return nil }
    return people.first { $0.id == id }
  }

  func addPerson(named rawName: String) {
    let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty else { return }

    let accent = AccentPalette.people[people.count % AccentPalette.people.count]
    people.append(CalendarPerson(name: name, accent: accent))
    persistPreferences()
  }

  func setAssignment(_ assignment: CalendarAssignment, for calendarID: String) {
    guard !isDemoMode else { return }
    assignments[calendarID] = assignment
    persistPreferences()

    Task { [weak self] in
      await self?.reloadLiveEvents()
    }
  }

  private func loadLiveData() async {
    let preferences = await preferencesStore.load()
    let importedCalendars = await calendarProvider.calendars()
    let interval = WeekGeometry.weekInterval(containing: weekStart, calendar: calendar)
    let importedEvents = await calendarProvider.events(
      in: interval,
      assignments: preferences.assignments
    )

    isDemoMode = false
    people = preferences.people
    assignments = preferences.assignments
    calendars = importedCalendars
    events = importedEvents
    rebuildEventBuckets()
  }

  private func refreshVisibleData() {
    if isDemoMode {
      refreshDemoData()
    } else {
      Task { [weak self] in await self?.reloadLiveEvents() }
    }
  }

  private func updateNotification(for event: CalendarEventValue) async -> EventNotificationResult {
    guard let minutes = event.reminderMinutesBefore else {
      await notificationScheduler.cancel(eventID: event.id)
      return .notRequested
    }
    return await notificationScheduler.schedule(
      eventID: event.id,
      title: event.title,
      startDate: event.startDate,
      minutesBefore: minutes
    )
  }

  private func refreshDemoData() {
    let weekStarts = Set(displayedDays.map {
      WeekGeometry.weekInterval(containing: $0, calendar: calendar).start
    })
    for start in weekStarts where !demoSeededWeekStarts.contains(start) {
      events.append(contentsOf: SampleData.events(for: start, calendar: calendar))
      demoSeededWeekStarts.insert(start)
    }
    rebuildEventBuckets()
  }

  private func reloadLiveEvents() async {
    guard !isDemoMode else { return }
    guard let first = displayedDays.first, let last = displayedDays.last else { return }
    let interval = DateInterval(
      start: calendar.startOfDay(for: first),
      end: calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: last)) ?? last
    )
    events = await calendarProvider.events(in: interval, assignments: assignments)
    rebuildEventBuckets()
  }

  private func persistPreferences() {
    let preferences = WorkspacePreferences(people: people, assignments: assignments)
    Task {
      await preferencesStore.save(preferences)
    }
  }

  private func rebuildEventBuckets() {
    var buckets: [Date: [CalendarEventValue]] = [:]

    for day in displayedDays {
      let key = calendar.startOfDay(for: day)
      buckets[key] =
        events
        .filter { WeekGeometry.overlaps($0, day: day, calendar: calendar) }
        .sorted { lhs, rhs in
          if lhs.startDate == rhs.startDate {
            return lhs.endDate < rhs.endDate
          }
          return lhs.startDate < rhs.startDate
        }
    }

    eventsByDay = buckets
  }
}
