import SwiftUI
import Charts

/// One project's running total over time, for a single measure.
struct ProjectProgressChart: View {
    let tallies: [Tally]
    let startingBalance: MeasureCounts?
    let measure: Measure

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Date", point.date, unit: .day),
                y: .value(measure.displayName, point.total)
            )
            .foregroundStyle(Color.accentColor)
            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        // A project with a big head start would otherwise be a flat line.
        .chartYScale(domain: .automatic(includesZero: false))
    }

    struct Point: Identifiable {
        let date: Date
        let total: Int
        var id: Date { date }
    }

    /// One point per day with an entry. The line begins at the starting balance
    /// (which TrackBear counts in a project's total) on the day before the
    /// first entry, so even a single day of writing draws a line.
    private var points: [Point] {
        var countsByDay: [Date: Int] = [:]
        for tally in tallies where tally.measure == measure {
            guard let date = DateFormatter.trackBearDate.date(from: tally.date) else { continue }
            countsByDay[date, default: 0] += tally.count
        }
        let days = countsByDay.keys.sorted()
        guard let firstDay = days.first,
              let dayBefore = Calendar.current.date(byAdding: .day, value: -1, to: firstDay) else { return [] }

        var total = startingBalance?.value(for: measure) ?? 0
        var points = [Point(date: dayBefore, total: total)]
        for day in days {
            total += countsByDay[day, default: 0]
            points.append(Point(date: day, total: total))
        }
        return points
    }
}

#Preview {
    ProjectProgressChart(
        tallies: DemoData.tallies(forWorkId: 101),
        startingBalance: DemoData.projects[0].startingBalance,
        measure: .word
    )
    .frame(height: 180)
    .padding()
}
