import SwiftUI

@main
struct GrizzlyApp: App {
    @State private var settings = AppSettingsStore()
    @State private var reminderStore = ReminderStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(reminderStore)
                .onChange(of: settings.isConfigured, initial: true) { _, isConfigured in
                    // Signed out: don't leave someone's word count on the Lock Screen.
                    if !isConfigured { WidgetStore.clearWords() }
                }
        }
    }
}
