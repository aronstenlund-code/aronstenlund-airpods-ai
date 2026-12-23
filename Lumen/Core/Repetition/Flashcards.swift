import Foundation
import Observation

/// N6 for 1.1 (D334; Kelly Ke110, `docs/design/vandkort-ipad.md` part 1): an exam's questions as cards to tap
/// through without sound. The question on the front, the answer on the back; the user says "Kan" or "Inte än".
/// Everything is on the phone: no request, no sound, no credits, and nothing counts as an exam answer elsewhere.
struct Flashcard: Identifiable, Equatable, Sendable {
    let id: UUID
    var question: String
    /// The short answer: the answer's first sentence (D145), shown semibold.
    var lead: String
    /// The answer after its first sentence.
    var rest: String

    var hasAnswer: Bool { !lead.isEmpty }
    var answer: String { rest.isEmpty ? lead : lead + " " + rest }

    init(id: UUID = UUID(), question: String, answer: String) {
        self.id = id
        self.question = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let whole = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        let first = DrillItem.firstSentence(whole)
        lead = first
        rest = String(whole.dropFirst(first.count)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The texts the screen shows (A102), the short answer in front of the long one.
    init(_ item: DrillItem) {
        self.init(id: item.id, question: item.shownQuestion, answer: item.shownAnswer)
    }
}

/// What is kept on the phone per exam: which questions last got "Inte än", and the round that is under way.
struct FlashcardProgress: Codable, Equatable, Sendable {
    struct Round: Codable, Equatable, Sendable {
        var order: [UUID]
        var index: Int
        var known: [UUID]
        var missed: [UUID]
        /// "Öva på de 6 igen": a round with only the cards that got "Inte än".
        var onlyNotYet: Bool
    }

    /// The exam's questions in its own order when this was kept. A round goes on only while they are the same.
    var questions: [UUID]
    var notYet: [UUID]
    /// Nil between rounds: the next opening starts a new one.
    var round: Round?
    var savedAt: Date
}

/// One round of an exam's flashcards. A new round has the exam's own order (D143), the cards that got "Inte än"
/// last time first. A round closed half way goes on at the same card, unless the exam's questions have changed
/// since (removed, added, moved): then it starts over.
struct FlashcardDeck: Equatable, Sendable {
    /// The exam's questions in its own order.
    let questions: [UUID]
    private(set) var cards: [Flashcard]
    private(set) var index = 0
    private(set) var isTurned = false
    /// This round's answers.
    private(set) var answers: [UUID: Bool] = [:]
    /// The questions that last got "Inte än", kept between rounds. "Kan" takes a question out.
    private(set) var notYetIDs: Set<UUID>
    private(set) var isOnlyNotYet = false

    /// A text read aloud has no questions, and a question without words is no card.
    static func cards(of drill: Drill) -> [Flashcard] {
        guard !drill.isText else { return [] }
        return drill.items
            .filter { !$0.shownQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { Flashcard($0) }
    }

    init(drill: Drill, progress: FlashcardProgress? = nil) {
        self.init(cards: Self.cards(of: drill), progress: progress)
    }

    init(cards all: [Flashcard], progress: FlashcardProgress? = nil) {
        let ids = all.map(\.id)
        let present = Set(ids)
        let notYet = Set(progress?.notYet ?? []).intersection(present)
        questions = ids
        notYetIDs = notYet
        if let progress, progress.questions == ids, let round = progress.round,
           round.index >= 0, round.index < round.order.count,
           Set(round.order).count == round.order.count, Set(round.order).isSubset(of: present) {
            let byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            cards = round.order.compactMap { byID[$0] }
            index = round.index
            isOnlyNotYet = round.onlyNotYet
            let answered = Set(round.order.prefix(round.index))
            for id in round.known where answered.contains(id) { answers[id] = true }
            for id in round.missed where answered.contains(id) { answers[id] = false }
        } else {
            cards = all.filter { notYet.contains($0.id) } + all.filter { !notYet.contains($0.id) }
        }
    }

    var current: Flashcard? { index < cards.count ? cards[index] : nil }
    var isEmpty: Bool { cards.isEmpty }
    var isFinished: Bool { index >= cards.count }
    /// "7" in "7 av 20".
    var number: Int { min(index + 1, cards.count) }
    var total: Int { cards.count }
    var knownCount: Int { answers.values.filter { $0 }.count }
    /// This round's cards that got "Inte än", in the round's order.
    var notYet: [Flashcard] { cards.filter { answers[$0.id] == false } }

    /// Turns the card both ways.
    mutating func turn() {
        guard !isFinished else { return }
        isTurned.toggle()
    }

    /// "Kan" or "Inte än", once the answer shows. The next card comes with its front up.
    @discardableResult
    mutating func mark(known: Bool) -> Flashcard? {
        guard isTurned, let card = current else { return nil }
        answers[card.id] = known
        if known { notYetIDs.remove(card.id) } else { notYetIDs.insert(card.id) }
        index += 1
        isTurned = false
        return card
    }

    /// "Öva på de 6 igen": a round with only the cards that got "Inte än" in this one. Nil when all were known.
    func roundWithNotYet() -> FlashcardDeck? {
        let missed = notYet
        guard isFinished, !missed.isEmpty else { return nil }
        var next = self
        next.cards = missed
        next.index = 0
        next.isTurned = false
        next.answers = [:]
        next.isOnlyNotYet = true
        return next
    }

    /// What is kept: the questions that last got "Inte än", and the round while it is under way.
    func progress(at date: Date = Date()) -> FlashcardProgress {
        var round: FlashcardProgress.Round?
        if !isFinished {
            let order = cards.map(\.id)
            round = FlashcardProgress.Round(order: order, index: index, known: order.filter { answers[$0] == true },
                          missed: order.filter { answers[$0] == false }, onlyNotYet: isOnlyNotYet)
        }
        return FlashcardProgress(questions: questions, notYet: questions.filter { notYetIDs.contains($0) }, round: round, savedAt: date)
    }
}

/// The row "Vändkort" on the exam's screen.
struct FlashcardEntry: Equatable, Sendable {
    /// How many cards the exam has.
    var total: Int
    /// How many of them last got "Inte än".
    var notYet: Int
}

/// Where each exam's flashcards stand, in one file on the phone beside the exams. Nothing is sent anywhere.
@MainActor
@Observable
final class FlashcardStore {
    /// Exams that are gone do not pile up.
    static let maxExams = 200

    private(set) var all: [String: FlashcardProgress] = [:]
    private let file: LocalJSONFile

    init(file url: URL) {
        file = LocalJSONFile(url: url)
        all = (try? file.load([String: FlashcardProgress].self)) ?? [:]
    }

    func progress(for drill: UUID) -> FlashcardProgress? { all[drill.uuidString] }

    /// The round to show: the one under way, or a new one with the "Inte än" cards first.
    func deck(for drill: Drill) -> FlashcardDeck {
        FlashcardDeck(drill: drill, progress: progress(for: drill.id))
    }

    /// Nil: the exam gets no row (a text, or no question yet).
    func entry(for drill: Drill) -> FlashcardEntry? {
        let ids = FlashcardDeck.cards(of: drill).map(\.id)
        guard !ids.isEmpty else { return nil }
        let notYet = Set(progress(for: drill.id)?.notYet ?? [])
        return FlashcardEntry(total: ids.count, notYet: ids.filter { notYet.contains($0) }.count)
    }

    /// Kept after each card, and when a round begins or ends.
    func keep(_ deck: FlashcardDeck, for drill: UUID, now: Date = Date()) {
        let progress = deck.progress(at: now)
        if progress.round == nil, progress.notYet.isEmpty {
            all[drill.uuidString] = nil // every card is known and no round is under way: nothing to remember
        } else {
            all[drill.uuidString] = progress
        }
        if all.count > Self.maxExams {
            let newest = all.sorted { $0.value.savedAt > $1.value.savedAt }.prefix(Self.maxExams)
            all = Dictionary(uniqueKeysWithValues: newest.map { ($0.key, $0.value) })
        }
        save()
    }

    /// The exam was removed.
    func forget(_ drill: UUID) {
        guard all.removeValue(forKey: drill.uuidString) != nil else { return }
        save()
    }

    func deleteAll() {
        all = [:]
        save()
    }

    private func save() {
        do { try file.save(all) } catch {
            Log.session.error("Flashcards not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
