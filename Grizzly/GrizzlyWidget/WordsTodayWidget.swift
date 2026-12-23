import SwiftUI
import WidgetKit

/// Lock Screen gauge: words written today against the daily goal.
struct WordsTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetStore.wordsTodayKind, provider: WordsTodayProvider()) { entry in
            WordsTodayView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Words Today")
        .description("Your words today, against your daily goal.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct WordsTodayEntry: TimelineEntry {
    let date: Date
    let words: Int
    let goal: Int
}

struct WordsTodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> WordsTodayEntry {
        WordsTodayEntry(date: Date(), words: 350, goal: 500)
    }

    func getSnapshot(in context: Context, completion: @escaping (WordsTodayEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry(for: Date()))
    }

    /// Now, plus an entry at midnight so the count starts over on its own.
    func getTimeline(in context: Context, completion: @escaping (Timeline<WordsTodayEntry>) -> Void) {
        let now = Date()
        var entries = [entry(for: now)]
        let calendar = Calendar.current
        if let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) {
            entries.append(entry(for: midnight))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(for date: Date) -> WordsTodayEntry {
        WordsTodayEntry(date: date, words: WidgetStore.words(on: date), goal: WidgetStore.dailyWordGoal)
    }
}

struct WordsTodayView: View {
    let entry: WordsTodayEntry

    var body: some View {
        if entry.goal > 0 {
            // Full means the goal is met. The number keeps counting past it.
            Gauge(value: Double(min(entry.words, entry.goal)), in: 0...Double(entry.goal)) {
                Text("🐻")
            } currentValueLabel: {
                Text(shortCount)
            }
            .gaugeStyle(.accessoryCircular)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(entry.words) of \(entry.goal) words today")
        } else {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Text(shortCount)
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("words")
                        .font(.caption2)
                }
                .padding(4)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(entry.words) words today")
        }
    }

    /// 850 stays 850; 1,234 becomes 1.2K so it fits in the circle.
    private var shortCount: String {
        entry.words.formatted(.number.notation(.compactName))
    }
}

#Preview(as: .accessoryCircular) {
    WordsTodayWidget()
} timeline: {
    WordsTodayEntry(date: .now, words: 0, goal: 500)
    WordsTodayEntry(date: .now, words: 350, goal: 500)
    WordsTodayEntry(date: .now, words: 12_400, goal: 500)
    WordsTodayEntry(date: .now, words: 350, goal: 0)
}
