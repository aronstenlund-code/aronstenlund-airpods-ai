import AppIntents
import SwiftUI
import WidgetKit

/// A44 (N2): the nearest exam on the home screen: the days left, the streak, and "Förhör mig" (opens Lumen in the
/// quiz). Small: the exam and the button. Medium: also how ready the student is (A43). The app writes the snapshot
/// (`ExamWidgetSnapshot`); the timeline turns over at midnight so the days left stay right without the app.
/// D373: not in the widget list in 1.1 (`LumenControlsBundle`).
struct ExamWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ExamWidgetSnapshot.kind, provider: ExamWidgetProvider()) { entry in
            ExamWidgetFace(entry: entry)
                .environment(\.locale, AppLanguage.current.locale) // D253: the language chosen in the app
                .containerBackground(for: .widget) { LumenColor.background }
        }
        .configurationDisplayName("Nästa prov")
        .description("Dagar kvar, din svit och Förhör mig.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct ExamWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: ExamWidgetSnapshot?
}

struct ExamWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> ExamWidgetEntry {
        ExamWidgetEntry(date: Date(), snapshot: Self.demo)
    }

    func getSnapshot(in context: Context, completion: @escaping (ExamWidgetEntry) -> Void) {
        completion(ExamWidgetEntry(date: Date(), snapshot: ExamWidgetSnapshot.load() ?? (context.isPreview ? Self.demo : nil)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ExamWidgetEntry>) -> Void) {
        let now = Date()
        let snapshot = ExamWidgetSnapshot.load()
        let calendar = Calendar.current
        // Today, and each of the next days at midnight: "5 dagar kvar" becomes "4 dagar kvar" without the app.
        let entries = (0..<4).compactMap { offset -> ExamWidgetEntry? in
            guard offset > 0 else { return ExamWidgetEntry(date: now, snapshot: snapshot) }
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) else { return nil }
            return ExamWidgetEntry(date: day, snapshot: snapshot)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    static var demo: ExamWidgetSnapshot { ExamWidgetSnapshot(examName: String(localized: "Biologiprovet"), examDate: Calendar.current.date(byAdding: .day, value: 5, to: Date()),
                                         streak: 3, doneToday: true, readyPct: 68, updatedAt: Date()) }
}

private struct ExamWidgetFace: View {
    let entry: ExamWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        ExamWidgetView(snapshot: entry.snapshot, now: entry.date, isMedium: family == .systemMedium)
    }
}
