import SwiftUI

struct ProjectDetailView: View {
    @Environment(AppSettingsStore.self) private var settings
    @Environment(WritingDataStore.self) private var dataStore

    /// The project as it was when this screen opened. Use `project` for display.
    private let initialProject: Project

    @State private var tallies: [Tally] = []
    @State private var chosenMeasure: Measure?
    @State private var isLogging = false
    @State private var isLoading = false
    @State private var lastError: String?
    /// Counts loads and deletions, so a slow load can't overwrite newer entries.
    @State private var latestLoad = 0

    init(project: Project) {
        initialProject = project
    }

    /// The latest copy from the shared store, so totals follow new and deleted
    /// entries while this screen is open.
    private var project: Project {
        dataStore.projects.first { $0.id == initialProject.id } ?? initialProject
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(project.title)
                            .font(.title2.bold())
                        if project.starred == true {
                            Image(systemName: "star.fill")
                                .foregroundStyle(.yellow)
                        }
                    }
                    if let phase = project.phase, !phase.isEmpty {
                        Text(phase)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            if !tallies.isEmpty {
                Section("Progress") {
                    if loggedMeasures.count > 1 {
                        Picker("Measure", selection: measureBinding) {
                            ForEach(loggedMeasures) { measure in
                                Text(measure.displayName).tag(measure)
                            }
                        }
                    }
                    ProjectProgressChart(
                        tallies: tallies,
                        startingBalance: project.startingBalance,
                        measure: displayedMeasure
                    )
                    .frame(height: 180)
                    .padding(.vertical, 4)
                }
            }

            Section("Totals") {
                if totalsRows.isEmpty {
                    Text("No progress logged yet")
                        .foregroundStyle(.secondary)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 16)], alignment: .leading, spacing: 16) {
                        ForEach(totalsRows, id: \.0) { measure, value in
                            StatNumber(value: value.formatted(), label: measure.displayName)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Section("History") {
                if tallies.isEmpty && !isLoading {
                    Text("No entries logged for this project yet.")
                        .foregroundStyle(.secondary)
                }
                ForEach(tallies) { tally in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(tally.count) \(tally.measure.unitHint)")
                                .font(.headline)
                            Spacer()
                            Text(tally.date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let note = tally.note, !note.isEmpty {
                            Text(note)
                                .font(.footnote)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onDelete(perform: delete)
            }
        }
        .navigationTitle(project.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let url = settings.webURL(forProjectId: project.id) {
                ToolbarItem(placement: .topBarTrailing) {
                    Link(destination: url) {
                        Label("Open in TrackBear", systemImage: "safari")
                    }
                    .tint(Color.secondary)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isLogging = true
                } label: {
                    Label("Log Progress", systemImage: "square.and.pencil")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .sheet(isPresented: $isLogging) {
            NavigationStack {
                LogProgressView(project: project, measure: displayedMeasure) {
                    await load()
                }
            }
        }
        .refreshable {
            await dataStore.refreshProjects(using: settings)
            await load()
        }
        .task {
            await load()
        }
        .onReturnToForeground {
            // The totals come from the shared store, which refreshes itself.
            await load(quietly: true)
        }
        .overlay {
            if isLoading && tallies.isEmpty {
                ProgressView()
            }
        }
        .alert("Something Went Wrong", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(lastError ?? "")
        }
    }

    private var totalsRows: [(Measure, Int)] {
        guard let totals = project.totals else { return [] }
        return Measure.allCases.compactMap { measure in
            let value = totals.value(for: measure)
            return value > 0 ? (measure, value) : nil
        }
    }

    /// Measures with at least one entry, most-used first.
    private var loggedMeasures: [Measure] {
        let counts = Dictionary(grouping: tallies, by: \.measure).mapValues(\.count)
        return Measure.allCases
            .filter { counts[$0] != nil }
            .sorted { counts[$0, default: 0] > counts[$1, default: 0] }
    }

    private var displayedMeasure: Measure {
        if let chosenMeasure, loggedMeasures.contains(chosenMeasure) {
            return chosenMeasure
        }
        return loggedMeasures.first ?? totalsRows.first?.0 ?? .word
    }

    private var measureBinding: Binding<Measure> {
        Binding(get: { displayedMeasure }, set: { chosenMeasure = $0 })
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { lastError != nil },
            set: { if !$0 { lastError = nil } }
        )
    }

    /// A quiet load leaves the last results on screen if it fails, instead of
    /// showing an error.
    private func load(quietly: Bool = false) async {
        if settings.isDemoMode {
            if !dataStore.hasLoadedTallies {
                await dataStore.refreshTallies(using: settings)
            }
            tallies = dataStore.tallies
                .filter { $0.workId == project.id }
                .sorted { $0.date > $1.date }
            return
        }
        guard let client = settings.makeClient() else {
            lastError = TrackBearError.notConfigured.errorDescription
            return
        }
        latestLoad += 1
        let thisLoad = latestLoad
        if !quietly { isLoading = true }
        defer { if !quietly { isLoading = false } }
        do {
            let fetched = try await client.listTallies(workId: project.id)
            guard thisLoad == latestLoad else { return }
            tallies = fetched.sorted { $0.date > $1.date }
        } catch {
            guard !quietly else { return }
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func delete(at offsets: IndexSet) {
        let toDelete = offsets.map { tallies[$0] }
        tallies.remove(atOffsets: offsets)
        latestLoad += 1
        Task {
            do {
                for tally in toDelete {
                    try await dataStore.removeTally(tally, using: settings)
                    // A load during the deletion may have brought it back.
                    latestLoad += 1
                    tallies.removeAll { $0.id == tally.id }
                }
            } catch {
                // Put back anything TrackBear didn't delete, then say why.
                await load()
                lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProjectDetailView(project: Project(
            id: 1, uuid: nil, createdAt: nil, updatedAt: nil, state: nil, ownerId: nil,
            title: "My Novel", description: nil, phase: "Drafting",
            startingBalance: nil, cover: nil, starred: true, displayOnProfile: nil,
            totals: MeasureCounts(word: 12000, time: nil, page: nil, chapter: nil, scene: nil, line: nil),
            lastUpdated: nil
        ))
        .environment(AppSettingsStore())
        .environment(WritingDataStore())
    }
}
