import SwiftUI

struct LogProgressView: View {
    @Environment(AppSettingsStore.self) private var settings
    @Environment(WritingDataStore.self) private var dataStore
    @Environment(\.dismiss) private var dismiss

    /// Set when the form is shown as a sheet for one project. The project is
    /// then fixed, and the sheet closes itself after a successful log.
    private let fixedProject: Project?
    private let onLogged: () async -> Void

    @State private var selectedProjectId: Int?
    @State private var measure: Measure
    @State private var countText = ""
    @State private var date = Date()
    @State private var note = ""
    /// Remembered between logs and launches, and shared by the tab and the sheet.
    @AppStorage("log-as-new-total") private var setTotal = false
    @State private var isSubmitting = false
    @State private var resultMessage: String?
    @State private var resultSucceeded = false
    @State private var confettiTrigger = 0
    @State private var isFinished = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case count, note
    }

    /// The Log tab: any project can be picked.
    init() {
        fixedProject = nil
        onLogged = {}
        _measure = State(initialValue: .word)
    }

    /// A sheet for logging to one project.
    init(project: Project, measure: Measure, onLogged: @escaping () async -> Void) {
        fixedProject = project
        self.onLogged = onLogged
        _selectedProjectId = State(initialValue: project.id)
        _measure = State(initialValue: measure)
    }

    var body: some View {
        Form {
            Section("Project") {
                if let fixedProject {
                    Text(fixedProject.title)
                } else if dataStore.projects.isEmpty {
                    Text("No projects found. Pull to refresh, or create one in TrackBear.")
                        .foregroundStyle(.secondary)
                } else {
                    Picker("Project", selection: $selectedProjectId) {
                        if selectedProjectId == nil {
                            Text("Select a project").tag(Optional<Int>.none)
                        }
                        ForEach(dataStore.projects) { project in
                            Text(project.title).tag(Optional(project.id))
                        }
                    }
                }
            }

            Section("Progress") {
                Picker("Measure", selection: $measure) {
                    ForEach(Measure.allCases) { measure in
                        Text(measure.displayName).tag(measure)
                    }
                }
                HStack {
                    TextField(setTotal ? "New total \(measure.unitHint)" : "\(measure.unitHint.capitalized) added", text: $countText)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .count)
                    Text(measure.unitHint)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .listRowSeparator(.hidden)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(Color(.separator))
                        .frame(height: 0.5)
                }
                Toggle("This is my new total, not an addition", isOn: $setTotal)
                DatePicker("Date", selection: $date, displayedComponents: .date)
            }

            Section("Note") {
                TextField("Optional note", text: $note, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($focusedField, equals: .note)
            }

            Section {
                HStack {
                    Spacer()
                    Button {
                        Task { await submit() }
                    } label: {
                        if isSubmitting {
                            ProgressView()
                        } else {
                            Text("Log Progress")
                                .font(.headline)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .foregroundStyle(canSubmit ? Color.accentColor : Color.secondary)
                    .glassCard(cornerRadius: 16)
                    .opacity(canSubmit ? 1 : 0.6)
                    .disabled(!canSubmit || isSubmitting)
                    Spacer()
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

                if let resultMessage {
                    Label(resultMessage, systemImage: resultSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(resultSucceeded ? .green : .red)
                        .font(.footnote)
                }
            }
        }
        .disabled(isFinished)
        .warmBackground()
        .navigationTitle("Log Progress")
        .navigationBarTitleDisplayMode(fixedProject == nil ? .automatic : .inline)
        .interactiveDismissDisabled(isSubmitting)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
            if fixedProject != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSubmitting || isFinished)
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Image("AppIconGraphic")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
                }
            }
        }
        .task {
            if dataStore.projects.isEmpty {
                await dataStore.refreshProjects(using: settings)
            }
            if selectedProjectId == nil {
                selectedProjectId = dataStore.projects.first?.id
            }
        }
        .refreshable {
            await dataStore.refreshProjects(using: settings)
        }
        .overlay {
            ConfettiView(trigger: confettiTrigger)
        }
        .sensoryFeedback(.success, trigger: confettiTrigger)
    }

    private var canSubmit: Bool {
        selectedProjectId != nil && Int(countText) != nil
    }

    private func submit() async {
        guard let workId = selectedProjectId, let count = Int(countText) else { return }
        isSubmitting = true
        resultMessage = nil
        defer { isSubmitting = false }

        let request = TallyCreateRequest(
            date: DateFormatter.trackBearDate.string(from: date),
            measure: measure,
            count: count,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            workId: workId,
            setTotal: setTotal
        )

        switch await dataStore.logProgress(request, using: settings) {
        case .success:
            resultSucceeded = true
            resultMessage = "Logged!"
            countText = ""
            note = ""
            confettiTrigger += 1
            if fixedProject != nil {
                isFinished = true
                focusedField = nil
                await onLogged()
                // Leave the confetti on screen for a moment before closing.
                try? await Task.sleep(for: .seconds(1.2))
                dismiss()
            }
        case .failure(let error):
            resultSucceeded = false
            resultMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        LogProgressView()
            .environment(AppSettingsStore())
            .environment(WritingDataStore())
    }
}
