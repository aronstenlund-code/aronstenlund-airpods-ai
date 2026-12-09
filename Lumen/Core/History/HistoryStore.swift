import Foundation
import Observation

/// One saved exchange (D56): the user's own words and the assistant's answer word for word, plus the server's
/// summary. Speech from other people is never stored here: `question` stays nil when the words were not the user's.
struct HistoryEntry: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var createdAt: Date
    var question: String?
    var answer: String
    var summary: String?
    /// Rizzläge: the suggestions that were offered.
    var suggestions: [String]
    /// The mode and backend persona of the turn, uploaded with shared history (D82). Nil in entries before D82.
    var mode: String?
    var persona: String?
    /// A19 (K19): the link Lumen sent with the answer.
    var link: LearningLink? = nil

    init(id: UUID = UUID(), createdAt: Date = Date(), question: String?, answer: String, summary: String?, suggestions: [String] = [],
         mode: String? = nil, persona: String? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.question = question
        self.answer = answer
        self.summary = summary
        self.suggestions = suggestions
        self.mode = mode
        self.persona = persona
    }

    /// The list line: the summary, else what was asked, else the answer.
    var title: String {
        let source = summary ?? question ?? suggestions.first ?? answer
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count > 90 ? String(trimmed.prefix(87)) + "…" : trimmed
    }

    /// Kelly Ke95 (1): a row's lines. The question is always the heading (black) with the answer grey under it; without
    /// a question (asked without "Lumen", D56) the answer is the heading after a grey "Svar". `answerIsHeading`: that case.
    var rowLines: (heading: String, answerIsHeading: Bool, under: String?) {
        let answer = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        if let question = question?.trimmingCharacters(in: .whitespacesAndNewlines), !question.isEmpty {
            return (question, false, answer.isEmpty ? nil : answer)
        }
        if !answer.isEmpty { return (answer, true, nil) }
        return (suggestions.first ?? summary ?? "", false, nil)
    }

    /// The flow: Historik's search. Every word that is typed is in the question, the answer, the summary or a
    /// suggestion; case and accents do not matter ("fotosyntes" finds "Fotosyntesen", "ar" finds "är").
    func matches(_ search: String) -> Bool {
        let words = search.split(whereSeparator: \.isWhitespace).map { Self.folded(String($0)) }
        guard !words.isEmpty else { return true }
        let text = Self.folded(([question, answer, summary].compactMap { $0 } + suggestions).joined(separator: " "))
        return words.allSatisfy { text.contains($0) }
    }

    static func matching(_ entries: [HistoryEntry], _ search: String) -> [HistoryEntry] {
        entries.filter { $0.matches(search) }
    }

    /// Historik: the rows under their day, the newest first ("I dag", "I går", then the date).
    struct Day: Identifiable, Equatable {
        var id: Date { start }
        var start: Date
        var title: String
        var entries: [HistoryEntry]
    }

    static func days(_ entries: [HistoryEntry], now: Date = Date(), calendar: Calendar = .current) -> [Day] {
        let sorted = entries.sorted { $0.createdAt > $1.createdAt }
        var days: [Day] = []
        for entry in sorted {
            let start = calendar.startOfDay(for: entry.createdAt)
            if days.last?.start == start {
                days[days.count - 1].entries.append(entry)
            } else {
                days.append(Day(start: start, title: dayTitle(start, now: now, calendar: calendar), entries: [entry]))
            }
        }
        return days
    }

    static func dayTitle(_ day: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(day, inSameDayAs: now) { return String(localized: "I dag") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(day, inSameDayAs: yesterday) {
            return String(localized: "I går")
        }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    private static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}

/// How long history and memories live (D49).
enum Retention {
    static let years = 2

    /// One calendar for every entry (a fast start: it was built anew for each row of the history at every launch).
    static let gregorian = Calendar(identifier: .gregorian)

    static func expiry(from date: Date, calendar: Calendar = gregorian) -> Date {
        calendar.date(byAdding: .year, value: years, to: date) ?? date
    }

    static func isExpired(_ date: Date, at now: Date) -> Bool {
        expiry(from: date) <= now
    }
}

/// Historik: one JSON file in Application Support, complete file protection, never synced or uploaded.
@MainActor
@Observable
final class HistoryStore {
    static let fileName = "history.json"

    /// Newest first.
    private(set) var entries: [HistoryEntry] = []
    private(set) var lastError: String?
    private let file: LocalJSONFile

    init(directory: URL = NotesStore.defaultDirectory, now: Date = Date()) {
        file = LocalJSONFile(url: directory.appending(path: Self.fileName))
        do {
            entries = (try file.load([HistoryEntry].self) ?? []).sorted { $0.createdAt > $1.createdAt }
        } catch {
            Log.diagnostics.error("Could not read history: \(error.localizedDescription, privacy: .public)")
            lastError = StoredDataText.unreadable // the system's words go to the log, never to the screen
        }
        purgeExpired(now: now)
    }

    func record(_ entry: HistoryEntry, now: Date = Date()) {
        entries.insert(entry, at: 0)
        entries.removeAll { Retention.isExpired($0.createdAt, at: now) }
        persist()
    }

    /// A19 (K19): the link that came with the answer recorded at `createdAt`.
    func attachLink(_ link: LearningLink, at createdAt: Date) {
        guard let index = entries.firstIndex(where: { $0.createdAt == createdAt }) else { return }
        entries[index].link = link
        persist()
    }

    func delete(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        persist()
    }

    func deleteAll() {
        entries.removeAll()
        persist()
    }

    /// Automatic deletion after two years.
    /// When the history was last gone through; a second time within the hour is skipped (the launch did it, and
    /// `prepareBackend` asked again right after).
    private(set) var purgedAt: Date?

    func purgeExpired(now: Date = Date()) {
        if let purgedAt, now.timeIntervalSince(purgedAt) < 3_600, now >= purgedAt { return }
        purgedAt = now
        let kept = entries.filter { !Retention.isExpired($0.createdAt, at: now) }
        guard kept.count != entries.count else { return }
        entries = kept
        persist()
    }

    private func persist() {
        do {
            try file.save(entries)
            lastError = nil
        } catch {
            Log.diagnostics.error("Could not save history: \(error.localizedDescription, privacy: .public)")
            lastError = StoredDataText.unsaved
        }
    }
}

/// Reads and writes one Codable value, on this device only.
struct LocalJSONFile: Sendable {
    let url: URL

    func load<Value: Decodable>(_ type: Value.Type) throws -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: data)
    }

    func save(_ value: some Encodable) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(value).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
