import SwiftUI

struct MultiCalRootView: View {
  @Environment(CalendarWorkspaceModel.self) private var workspace

  var body: some View {
    NavigationSplitView {
      CalendarSidebarView()
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 340)
    } detail: {
      CalendarContentView()
    }
    .task {
      await workspace.start()
    }
  }
}

#Preview("MultiCal shell") {
  MultiCalRootView()
    .environment(CalendarWorkspaceModel())
    .frame(width: 1_240, height: 780)
}
