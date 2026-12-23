import SwiftUI

struct RootView: View {
    @Environment(AppSettingsStore.self) private var settings

    var body: some View {
        if settings.isConfigured {
            MainTabView()
        } else {
            NavigationStack {
                SettingsView(isOnboarding: true)
            }
        }
    }
}

/// The signed-in (or demo) app. It owns the data cache, so signing out or
/// leaving the demo without a token discards everything that was loaded.
private struct MainTabView: View {
    @Environment(AppSettingsStore.self) private var settings
    @State private var dataStore = WritingDataStore()

    var body: some View {
        TabView {
            Tab("Log", systemImage: "pencil.and.scribble") {
                NavigationStack {
                    LogProgressView()
                }
                .id(dataID)
            }
            Tab("Projects", systemImage: "books.vertical") {
                NavigationStack {
                    ProjectsView()
                }
                .id(dataID)
            }
            Tab("History", systemImage: "clock.arrow.circlepath") {
                NavigationStack {
                    HistoryView()
                }
                .id(dataID)
            }
            Tab("Leaderboards", systemImage: "trophy") {
                NavigationStack {
                    LeaderboardsView()
                }
                .id(dataID)
            }
            Tab("Reminders", systemImage: "bell.badge") {
                NavigationStack {
                    ReminderView()
                }
            }
            Tab("Settings", systemImage: "gearshape") {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .environment(dataStore)
        .onChange(of: settings.dataSource) {
            // A new store, rather than a cleared one, so a request still in
            // flight for the old account can't write into the new one's data.
            dataStore = WritingDataStore()
        }
    }

    /// Changes with the store, so the data tabs start over (selected project,
    /// open screens) instead of holding on to the previous account's items.
    /// Settings isn't included: it needs to keep showing its connection result.
    private var dataID: ObjectIdentifier {
        ObjectIdentifier(dataStore)
    }
}

#Preview {
    RootView()
        .environment(AppSettingsStore())
        .environment(ReminderStore())
}
