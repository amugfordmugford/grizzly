import SwiftUI

/// The screens that don't need a tab of their own. iPhones only fit five tabs;
/// with six, iOS made its own More screen and chose what went in it.
struct MoreView: View {
    var body: some View {
        List {
            NavigationLink {
                HistoryView()
            } label: {
                Label("History", systemImage: "clock.arrow.circlepath")
            }
            NavigationLink {
                ReminderView()
            } label: {
                Label("Reminders", systemImage: "bell.badge")
            }
            NavigationLink {
                SettingsView()
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        }
        .warmBackground()
        .navigationTitle("More")
    }
}

#Preview {
    NavigationStack {
        MoreView()
    }
    .environment(AppSettingsStore())
    .environment(WritingDataStore())
    .environment(ReminderStore())
}
