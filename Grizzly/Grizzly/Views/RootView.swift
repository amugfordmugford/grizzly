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
    @Environment(\.scenePhase) private var scenePhase
    @State private var dataStore = WritingDataStore()
    @AppStorage("has-asked-for-daily-goal") private var hasAskedForGoal = false
    @State private var isAskingForGoal = false

    private struct WidgetTrigger: Equatable {
        let source: AppSettingsStore.DataSource
        let isActive: Bool
    }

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
            Tab("Leaderboards", systemImage: "trophy") {
                NavigationStack {
                    LeaderboardsView()
                }
                .id(dataID)
            }
            Tab("More", systemImage: "ellipsis") {
                NavigationStack {
                    MoreView()
                }
            }
        }
        .environment(dataStore)
        .onChange(of: settings.dataSource) {
            // A new store, rather than a cleared one, so a request still in
            // flight for the old account can't write into the new one's data.
            dataStore = WritingDataStore()
            WidgetStore.clearWords()
        }
        .task(id: WidgetTrigger(source: settings.dataSource, isActive: scenePhase == .active)) {
            // Each time the app opens, pick up words logged elsewhere.
            guard scenePhase == .active else { return }
            await dataStore.updateWidget(using: settings)
        }
        .onReturnToForeground {
            await dataStore.refreshAfterReturning(using: settings)
        }
        .onAppear {
            // Once only, and not for someone who already has a goal.
            if !hasAskedForGoal && WidgetStore.dailyWordGoal == 0 {
                isAskingForGoal = true
            }
        }
        .sheet(isPresented: $isAskingForGoal) {
            hasAskedForGoal = true
        } content: {
            DailyGoalPromptView()
        }
    }

    /// Changes with the store, so the data tabs start over (selected project,
    /// open screens) instead of holding on to the previous account's items.
    /// More isn't included: Settings, inside it, needs to keep showing its
    /// connection result. History is there too, but it's always reopened after
    /// a change made in Settings.
    private var dataID: ObjectIdentifier {
        ObjectIdentifier(dataStore)
    }
}

#Preview {
    RootView()
        .environment(AppSettingsStore())
        .environment(ReminderStore())
}
