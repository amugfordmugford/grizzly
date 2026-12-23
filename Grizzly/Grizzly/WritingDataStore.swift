import Foundation
import Observation

/// Shared, in-memory cache of TrackBear data for the current session.
/// Centralizing this avoids every tab re-fetching the same projects/tallies.
@Observable
final class WritingDataStore {
    var projects: [Project] = []
    var tallies: [Tally] = []
    var leaderboards: [Leaderboard] = []
    var isLoadingProjects = false
    var isLoadingTallies = false
    var isLoadingLeaderboards = false
    /// Whether `tallies` holds the full history. Checking `tallies.isEmpty`
    /// isn't enough: logging an entry before History has loaded puts a single
    /// entry in the cache, which would then pass for the whole list.
    private(set) var hasLoadedTallies = false
    private(set) var hasLoadedLeaderboards = false
    var lastError: String?
    /// Counts widget updates, so a slow one can't overwrite a newer one.
    @ObservationIgnored private var latestWidgetUpdate = 0
    /// Counts entries logged and deleted, so a background refresh that started
    /// before one can't undo it on screen.
    @ObservationIgnored private var changeCount = 0

    /// Picks up changes made elsewhere, such as on the TrackBear website, when
    /// the app comes back from the background. Failures are silent: nobody
    /// asked for this refresh, so the last results stay on screen.
    func refreshAfterReturning(using settings: AppSettingsStore) async {
        guard !settings.isDemoMode, let client = settings.makeClient() else { return }
        let changesAtStart = changeCount

        if let fetched = try? await client.listProjects(), changesAtStart == changeCount {
            projects = fetched.sorted { ($0.lastUpdated ?? "") > ($1.lastUpdated ?? "") }
        }
        if hasLoadedTallies, let fetched = try? await client.listTallies(), changesAtStart == changeCount {
            tallies = fetched.sorted { $0.date > $1.date }
        }
        if hasLoadedLeaderboards, let fetched = try? await client.listLeaderboards() {
            leaderboards = fetched
        }
    }

    func refreshProjects(using settings: AppSettingsStore) async {
        if settings.isDemoMode {
            if projects.isEmpty {
                projects = DemoData.projects
            }
            lastError = nil
            return
        }
        guard let client = settings.makeClient() else {
            lastError = TrackBearError.notConfigured.errorDescription
            return
        }
        isLoadingProjects = true
        defer { isLoadingProjects = false }
        do {
            projects = try await client.listProjects()
                .sorted { ($0.lastUpdated ?? "") > ($1.lastUpdated ?? "") }
            lastError = nil
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func refreshTallies(using settings: AppSettingsStore) async {
        if settings.isDemoMode {
            if tallies.isEmpty {
                tallies = DemoData.tallies.sorted { $0.date > $1.date }
            }
            hasLoadedTallies = true
            lastError = nil
            return
        }
        guard let client = settings.makeClient() else {
            lastError = TrackBearError.notConfigured.errorDescription
            return
        }
        isLoadingTallies = true
        defer { isLoadingTallies = false }
        do {
            tallies = try await client.listTallies()
                .sorted { $0.date > $1.date }
            hasLoadedTallies = true
            lastError = nil
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    @discardableResult
    func logProgress(_ request: TallyCreateRequest, using settings: AppSettingsStore) async -> Result<Tally, Error> {
        if settings.isDemoMode {
            if !hasLoadedTallies {
                await refreshTallies(using: settings)
            }
            let created = makeDemoTally(from: request)
            tallies.insert(created, at: 0)
            adjustDemoTotal(workId: created.workId, measure: created.measure, by: created.count)
            await updateWidget(using: settings)
            return .success(created)
        }
        guard let client = settings.makeClient() else {
            return .failure(TrackBearError.notConfigured)
        }
        do {
            let created = try await client.createTally(request)
            changeCount += 1
            // A refresh may have picked it up already.
            tallies.removeAll { $0.id == created.id }
            tallies.insert(created, at: 0)
            await refreshProjects(using: settings)
            await updateWidget(using: settings)
            return .success(created)
        } catch {
            return .failure(error)
        }
    }

    /// Deletes an entry everywhere it's shown: on TrackBear, in the shared
    /// history, and in its project's totals. Throws so the calling screen can
    /// report the failure itself.
    func removeTally(_ tally: Tally, using settings: AppSettingsStore) async throws {
        if settings.isDemoMode {
            guard tallies.contains(where: { $0.id == tally.id }) else { return }
            tallies.removeAll { $0.id == tally.id }
            adjustDemoTotal(workId: tally.workId, measure: tally.measure, by: -tally.count)
            await updateWidget(using: settings)
            return
        }
        guard let client = settings.makeClient() else { throw TrackBearError.notConfigured }
        try await client.deleteTally(id: tally.id)
        changeCount += 1
        tallies.removeAll { $0.id == tally.id }
        await refreshProjects(using: settings)
        await updateWidget(using: settings)
    }

    /// Gives the Lock Screen widget the past week's word counts. Failures are
    /// silent: the widget keeps its last numbers and the next update fixes it.
    func updateWidget(using settings: AppSettingsStore) async {
        latestWidgetUpdate += 1
        let thisUpdate = latestWidgetUpdate
        let source = settings.dataSource

        let recent: [Tally]
        if settings.isDemoMode {
            if !hasLoadedTallies {
                await refreshTallies(using: settings)
            }
            recent = tallies.filter { $0.measure == .word }
        } else {
            let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            guard let client = settings.makeClient(),
                  let fetched = try? await client.listWordTallies(since: WidgetStore.dayKey(for: weekAgo)) else { return }
            recent = fetched
        }
        // Skip if a newer update has started or the account has changed.
        guard thisUpdate == latestWidgetUpdate, source == settings.dataSource else { return }
        WidgetStore.save(wordsByDay: Dictionary(recent.map { ($0.date, $0.count) }, uniquingKeysWith: +))
    }

    func deleteTally(_ tally: Tally, using settings: AppSettingsStore) async {
        do {
            try await removeTally(tally, using: settings)
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func refreshLeaderboards(using settings: AppSettingsStore) async {
        if settings.isDemoMode {
            if leaderboards.isEmpty {
                leaderboards = DemoData.leaderboards
            }
            lastError = nil
            return
        }
        guard let client = settings.makeClient() else {
            lastError = TrackBearError.notConfigured.errorDescription
            return
        }
        isLoadingLeaderboards = true
        defer { isLoadingLeaderboards = false }
        do {
            leaderboards = try await client.listLeaderboards()
            hasLoadedLeaderboards = true
            lastError = nil
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    @discardableResult
    func joinLeaderboard(joinCode: String, displayName: String, using settings: AppSettingsStore) async -> Result<Leaderboard, Error> {
        if settings.isDemoMode {
            // The sample board is already in the list; pretend the join succeeded.
            let board = DemoData.leaderboards.first { $0.uuid == "demo-sprint" } ?? DemoData.leaderboards[0]
            await refreshLeaderboards(using: settings)
            return .success(board)
        }
        guard let client = settings.makeClient() else {
            return .failure(TrackBearError.notConfigured)
        }
        do {
            let board = try await client.getLeaderboard(joinCode: joinCode)
            let request = LeaderboardJoinRequest(
                displayName: displayName,
                color: "",
                isParticipant: true,
                goal: LeaderboardGoal(measure: .word, count: 0)
            )
            _ = try await client.joinLeaderboard(uuid: board.uuid, request)
            await refreshLeaderboards(using: settings)
            return .success(board)
        } catch {
            return .failure(error)
        }
    }

    // MARK: Demo helpers

    /// Builds a `Tally` for a locally-logged demo entry, giving it an id below
    /// any existing one so it never collides with the fixtures.
    private func makeDemoTally(from request: TallyCreateRequest) -> Tally {
        let nextId = (tallies.map(\.id).min() ?? 0) - 1
        let work = request.workId.flatMap { id in projects.first { $0.id == id } }
        // Like the real API, store "set as new total" as the difference.
        let currentTotal = work?.totals?.value(for: request.measure) ?? 0
        let count = (request.setTotal ?? false) ? request.count - currentTotal : request.count
        return Tally(
            id: nextId, uuid: "demo-tally-\(nextId)", createdAt: nil, updatedAt: nil,
            state: "active", ownerId: 1,
            date: request.date, measure: request.measure, count: count,
            note: request.note.isEmpty ? nil : request.note,
            workId: request.workId, work: work, tags: nil
        )
    }

    /// Reflects a logged or deleted demo entry in the affected project's
    /// running totals so every screen updates immediately.
    private func adjustDemoTotal(workId: Int?, measure: Measure, by delta: Int) {
        guard let workId,
              let index = projects.firstIndex(where: { $0.id == workId }) else { return }
        var totals = projects[index].totals ?? MeasureCounts(word: nil, time: nil, page: nil, chapter: nil, scene: nil, line: nil)
        let newValue = totals.value(for: measure) + delta
        switch measure {
        case .word: totals.word = newValue
        case .time: totals.time = newValue
        case .page: totals.page = newValue
        case .chapter: totals.chapter = newValue
        case .scene: totals.scene = newValue
        case .line: totals.line = newValue
        }
        projects[index].totals = totals
    }
}
