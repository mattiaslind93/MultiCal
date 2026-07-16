import SwiftUI

struct MultiCalSettingsView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @AppStorage("week.hour-height") private var hourHeight = MultiCalTheme.defaultHourHeight
  @AppStorage("events.default-time-zone-id") private var defaultTimeZoneID = "automatic"
  @AppStorage("calendar.show-secondary-time-zone") private var showSecondaryTimeZone = false
  @AppStorage("calendar.secondary-time-zone-id") private var secondaryTimeZoneID = "UTC"

  var body: some View {
    TabView {
      displaySettings
        .tabItem { Label("Visning", systemImage: "rectangle.3.group") }

      calendarSettings
        .tabItem { Label("Kalendrar", systemImage: "calendar") }

      notificationSettings
        .tabItem { Label("Notiser", systemImage: "bell") }

      privacySettings
        .tabItem { Label("Integritet", systemImage: "hand.raised") }
    }
    .frame(width: 560, height: 430)
  }

  private var displaySettings: some View {
    Form {
      Section("Tidsrutnät") {
        HStack {
          Text("Hur lång en timme är visuellt")
          Spacer()
          Text("\(Int(hourHeight)) px")
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }

        Slider(value: $hourHeight, in: 44...104, step: 4) {
          Text("Timhöjd")
        } minimumValueLabel: {
          Image(systemName: "rectangle.compress.vertical")
        } maximumValueLabel: {
          Image(systemName: "rectangle.expand.vertical")
        }

        Text("I en normal fönsterhöjd syns ungefär \(estimatedVisibleHours) timmar samtidigt. Ändringen visas direkt i dag- och veckovyn.")
          .font(.caption)
          .foregroundStyle(.secondary)

        HourHeightPreview(hourHeight: hourHeight)
      }

      Section("Extra tidszon") {
        Toggle("Visa en andra tidszon vid tidsaxeln", isOn: $showSecondaryTimeZone)
        if showSecondaryTimeZone {
          Picker("Tidszon", selection: $secondaryTimeZoneID) {
            ForEach(Self.timeZoneChoices, id: \.identifier) { zone in
              Text(Self.timeZoneTitle(zone)).tag(zone.identifier)
            }
          }
        }
      }
    }
    .formStyle(.grouped)
    .padding(16)
  }

  private var calendarSettings: some View {
    Form {
      Section("Apple Kalender") {
        Label(
          "MultiCal använder EventKit och läser samma lokala kalenderdatabas som Apples Kalender. Konton läggs därför till och hanteras i macOS, inte med separata inloggningar i MultiCal.",
          systemImage: "checkmark.icloud"
        )
        .foregroundStyle(.secondary)

        LabeledContent("Status", value: calendarStatus)

        if workspace.isDemoOnlySession {
          Text("Säker testsession: anslutning till riktiga kalendrar är avstängd.")
            .font(.caption)
            .foregroundStyle(.secondary)
        } else if workspace.accessState != .fullAccess {
          Button("Anslut Apple Kalender") {
            Task { await workspace.connectAppleCalendar() }
          }
          .disabled(workspace.isLoading)
        }
      }

      Section("Kalenderkällor") {
        ForEach(workspace.calendars) { calendar in
          HStack(spacing: 10) {
            Circle().fill(calendar.accent.color).frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 2) {
              Text(calendar.title)
              Text(calendar.sourceTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
          }
        }
      }

      Section("Nya event") {
        Picker("Förvald tidszon", selection: $defaultTimeZoneID) {
          Text("Systemets tidszon").tag("automatic")
          ForEach(Self.timeZoneChoices, id: \.identifier) { zone in
            Text(Self.timeZoneTitle(zone)).tag(zone.identifier)
          }
        }
        Text("Plats och tidszon sparas med eventet. Deltagare kan läsas från EventKit, men Apple kräver att nya inbjudningar skickas i Kalender.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .padding(16)
  }

  private var notificationSettings: some View {
    Form {
      Section("Behörighet") {
        LabeledContent("Status", value: notificationStatus)
        Text("Påminnelser schemaläggs lokalt på den här Macen och innehåller eventets titel.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Section("Test") {
        Button(workspace.isTestingNotification ? "Schemalägger…" : "Skicka testnotis") {
          Task { await workspace.runNotificationTest() }
        }
        .disabled(workspace.isTestingNotification)

        if let message = workspace.notificationTestMessage {
          Label(
            message,
            systemImage: workspace.notificationAuthorizationState == .denied
              ? "exclamationmark.triangle" : "checkmark.circle"
          )
          .font(.caption)
          .foregroundStyle(workspace.notificationAuthorizationState == .denied ? .orange : .secondary)
        }
      }
    }
    .formStyle(.grouped)
    .padding(16)
    .task { await workspace.refreshNotificationAuthorizationState() }
  }

  private var privacySettings: some View {
    Form {
      Section("Lokal data") {
        Text(
          "Kalenderdata läses lokalt via EventKit och lagras inte i MultiCals inställningar. MultiCal sparar bara personprofiler, kalenderklassificeringar och visningsval."
        )
        .foregroundStyle(.secondary)
      }

      Section("Inbjudningar") {
        Text("MultiCal skickar inga inbjudningar i bakgrunden. När en deltagare behöver läggas till öppnas Apple Kalender för det steget.")
          .foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .padding(16)
  }

  private var estimatedVisibleHours: Int {
    max(5, Int((590 / hourHeight).rounded(.down)))
  }

  private var calendarStatus: String {
    if workspace.isDemoOnlySession { return "Demoläge" }
    return switch workspace.accessState {
    case .notDetermined: "Inte ansluten"
    case .restricted: "Begränsad"
    case .denied: "Åtkomst nekad"
    case .writeOnly: "Endast skrivåtkomst"
    case .fullAccess: "Ansluten"
    case .failed: "Fel"
    }
  }

  private var notificationStatus: String {
    switch workspace.notificationAuthorizationState {
    case .notDetermined: "Inte tillfrågad"
    case .denied: "Avstängda"
    case .authorized: "Tillåtna"
    }
  }

  static var timeZoneChoices: [TimeZone] {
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

  static func timeZoneTitle(_ zone: TimeZone) -> String {
    let city = zone.identifier.split(separator: "/").last.map(String.init)?
      .replacingOccurrences(of: "_", with: " ") ?? zone.identifier
    return "\(city) (\(zone.abbreviation() ?? zone.identifier))"
  }
}

private struct HourHeightPreview: View {
  let hourHeight: CGFloat

  var body: some View {
    VStack(spacing: 0) {
      previewHour("09:00")
      previewHour("10:00")
    }
    .frame(maxWidth: .infinity)
    .background(Color.secondary.opacity(0.035), in: RoundedRectangle(cornerRadius: 8))
    .clipShape(RoundedRectangle(cornerRadius: 8))
  }

  private func previewHour(_ label: String) -> some View {
    HStack(alignment: .top, spacing: 10) {
      Text(label)
        .font(.caption2.monospacedDigit())
        .foregroundStyle(.secondary)
        .frame(width: 42, alignment: .trailing)
        .offset(y: -5)
      Rectangle()
        .fill(Color.secondary.opacity(0.18))
        .frame(height: 1)
    }
    .frame(height: min(hourHeight, 76), alignment: .top)
  }
}
