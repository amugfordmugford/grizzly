import SwiftUI

/// Asks for a daily word goal. Shown once, the first time the main app opens.
struct DailyGoalPromptView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var goalText = ""
    @FocusState private var isFocused: Bool

    private var goal: Int {
        Int(goalText) ?? 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Words per day") {
                        TextField("500", text: $goalText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .focused($isFocused)
                    }
                } header: {
                    Text("How many words would you like to write each day?")
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .textCase(nil)
                } footer: {
                    Text("You can follow your progress with the Words Today widget on your Lock Screen, and change your goal at any time in More > Settings.")
                }
            }
            .warmBackground()
            .navigationTitle("Daily Word Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not Now") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set Goal") {
                        WidgetStore.dailyWordGoal = goal
                        dismiss()
                    }
                    .disabled(goal == 0)
                }
            }
            .onChange(of: goalText) {
                let digits = goalText.goalDigits
                if digits != goalText { goalText = digits }
            }
            .onAppear { isFocused = true }
        }
    }
}

extension String {
    /// The digits in a typed word goal, up to six.
    var goalDigits: String {
        String(filter { ("0"..."9").contains($0) }.prefix(6))
    }
}

#Preview {
    DailyGoalPromptView()
}
