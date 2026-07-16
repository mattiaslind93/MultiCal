import Foundation

actor CalendarPreferencesStore {
  private let defaults: UserDefaults
  private let storageKey = "multical.workspace-preferences.v1"

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  func load() -> WorkspacePreferences {
    guard
      let data = defaults.data(forKey: storageKey),
      let preferences = try? JSONDecoder().decode(WorkspacePreferences.self, from: data)
    else {
      return .empty
    }

    return preferences
  }

  func save(_ preferences: WorkspacePreferences) {
    guard let data = try? JSONEncoder().encode(preferences) else { return }
    defaults.set(data, forKey: storageKey)
  }
}
