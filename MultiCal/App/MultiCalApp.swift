import SwiftUI

@main
@MainActor
struct MultiCalApp: App {
  @State private var workspace = CalendarWorkspaceModel()

  var body: some Scene {
    WindowGroup {
      MultiCalRootView()
        .environment(workspace)
        .tint(AccentPalette.blue.color)
    }
    .defaultSize(width: 1_280, height: 800)

    #if os(macOS)
      Settings {
        MultiCalSettingsView()
          .environment(workspace)
      }
    #endif
  }
}
