import SwiftData
import SwiftUI

@main
struct PoopLogApp: App {
    private let container: ModelContainer = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demo") { return Demo.container() }
        #endif
        do {
            return try ModelContainer(for: Visit.self)
        } catch {
            fatalError("could not open the log: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.locale, .app)
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Log", systemImage: "plus.circle.fill") { LogView() }
            Tab("Timeline", systemImage: "calendar.day.timeline.left") { TimelineTab() }
            Tab("Statistics", systemImage: "chart.bar.fill") { StatsView() }
            Tab("Settings", systemImage: "gearshape.fill") { SettingsView() }
        }
    }
}
