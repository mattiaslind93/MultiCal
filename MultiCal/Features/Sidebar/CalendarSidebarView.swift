import SwiftUI

struct CalendarSidebarView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @State private var presentedSheet: SidebarSheet?

  private var mine: [CalendarSource] {
    workspace.calendars.filter { workspace.assignment(for: $0.id).role == .mine }
  }

  private var others: [CalendarSource] {
    workspace.calendars.filter { workspace.assignment(for: $0.id).role == .person }
  }

  private var unclassified: [CalendarSource] {
    workspace.calendars.filter { workspace.assignment(for: $0.id).role == .unclassified }
  }

  var body: some View {
    List {
      Section {
        Button {
          workspace.goToToday()
        } label: {
          Label("Idag", systemImage: "calendar")
        }

        ForEach(CalendarViewMode.allCases) { mode in
          Button {
            workspace.setViewMode(mode)
          } label: {
            Label(mode.title, systemImage: mode.systemImage)
              .fontWeight(workspace.viewMode == mode ? .semibold : .regular)
          }
          .accessibilityIdentifier("sidebar.\(mode.rawValue)")
        }
      }

      Section {
        if workspace.people.isEmpty {
          Text("Lägg till en person och koppla sedan en delad kalender.")
            .font(.caption)
            .foregroundStyle(.secondary)
        } else {
          ForEach(workspace.people) { person in
            Button {
              workspace.toggleFocus(person.id)
            } label: {
              HStack(spacing: 10) {
                AvatarView(person: person, size: 26)
                Text(person.name)
                Spacer()
                if workspace.focusedPersonID == person.id {
                  Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(person.accent.color)
                }
              }
              .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
          }
        }

        if !workspace.isDemoMode {
          Button {
            presentedSheet = .addPerson
          } label: {
            Label("Lägg till person", systemImage: "person.badge.plus")
          }
        }
      } header: {
        Text("Personer")
      }

      calendarSection("Mina kalendrar", calendars: mine)
      calendarSection("Andras kalendrar", calendars: others)

      if !unclassified.isEmpty {
        calendarSection("Oklassificerade", calendars: unclassified)
      }

      Section("Data") {
        if workspace.isDemoMode {
          Label(workspace.isDemoOnlySession ? "Säkert testläge" : "Demodata", systemImage: "sparkles")
            .foregroundStyle(.secondary)

          if workspace.isDemoOnlySession {
            Label("Kalenderkonton avstängda", systemImage: "lock.shield")
              .font(.caption)
              .foregroundStyle(.secondary)
          } else {
            Button {
              Task {
                await workspace.connectAppleCalendar()
              }
            } label: {
              if workspace.isLoading {
                HStack {
                  ProgressView()
                    .controlSize(.small)
                  Text("Ansluter…")
                }
              } else {
                Label("Anslut Apple Calendar", systemImage: "calendar.badge.plus")
              }
            }
            .disabled(workspace.isLoading)
          }
        } else {
          Label("Apple Calendar ansluten", systemImage: "checkmark.shield")
            .foregroundStyle(.secondary)
        }

        if let message = workspace.lastErrorMessage {
          Text(message)
            .font(.caption)
            .foregroundStyle(.red)
        }
      }
    }
    .listStyle(.sidebar)
    .navigationTitle("MultiCal")
    .sheet(item: $presentedSheet) { sheet in
      switch sheet {
      case .addPerson:
        NavigationStack {
          AddPersonView()
            .environment(workspace)
        }
      }
    }
  }

  @ViewBuilder
  private func calendarSection(_ title: String, calendars: [CalendarSource]) -> some View {
    if !calendars.isEmpty {
      Section(title) {
        ForEach(calendars) { calendar in
          CalendarRowView(calendar: calendar)
        }
      }
    }
  }
}

private enum SidebarSheet: String, Identifiable {
  case addPerson

  var id: String { rawValue }
}

private struct CalendarRowView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  let calendar: CalendarSource

  private var assignment: CalendarAssignment {
    workspace.assignment(for: calendar.id)
  }

  var body: some View {
    HStack(spacing: 8) {
      Circle()
        .fill(calendar.accent.color)
        .frame(width: 9, height: 9)

      VStack(alignment: .leading, spacing: 1) {
        Text(calendar.title)
          .lineLimit(1)
        Text(subtitle)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }

      Spacer(minLength: 4)

      if !workspace.isDemoMode {
        Menu {
          Button("Oklassificerad") {
            workspace.setAssignment(.unclassified, for: calendar.id)
          }

          Button("Min kalender") {
            workspace.setAssignment(.mine, for: calendar.id)
          }

          if !workspace.people.isEmpty {
            Section("Tillhör person") {
              ForEach(workspace.people) { person in
                Button(person.name) {
                  workspace.setAssignment(.person(person.id), for: calendar.id)
                }
              }
            }
          }

          Divider()

          Button("Ignorera") {
            workspace.setAssignment(.ignored, for: calendar.id)
          }
        } label: {
          Image(systemName: assignmentSymbol)
            .foregroundStyle(.secondary)
            .frame(width: 22, height: 22)
        }
        .menuStyle(.borderlessButton)
        .accessibilityLabel("Klassificera \(calendar.title)")
      }
    }
  }

  private var subtitle: String {
    if assignment.role == .person,
      let person = workspace.person(for: assignment.personID)
    {
      return person.name
    }
    return calendar.sourceTitle
  }

  private var assignmentSymbol: String {
    switch assignment.role {
    case .unclassified: "questionmark.circle"
    case .mine: "person.crop.circle"
    case .person: "person.2.circle"
    case .ignored: "eye.slash"
    }
  }
}

private struct AddPersonView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace
  @Environment(\.dismiss) private var dismiss
  @State private var name = ""

  var body: some View {
    Form {
      TextField("Namn", text: $name)
      Text(
        "Profilbild och färgval läggs till i nästa milestone. En färg och ett monogram skapas nu automatiskt."
      )
      .font(.caption)
      .foregroundStyle(.secondary)
    }
    .padding()
    .frame(minWidth: 360, minHeight: 180)
    .navigationTitle("Ny person")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Avbryt") { dismiss() }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("Lägg till") {
          workspace.addPerson(named: name)
          dismiss()
        }
        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
    }
  }
}
