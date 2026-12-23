import Foundation

/// A46 (N6): the study cards as flip cards on the screen, without the voice. The question shows; a tap turns the card;
/// the wearer says whether they knew it ("Kunde" / "Kunde inte"). Each answer counts like a quiz answer: the card's own
/// right/wrong, the concept stats the tutor gets, and the study plan's history (A19).
struct FlipDeck: Equatable, Sendable {
    static let maxCards = 20

    private(set) var cards: [StudyCard]
    private(set) var index = 0
    private(set) var isFlipped = false
    private(set) var knew: [UUID: Bool] = [:]

    init(cards: [StudyCard]) {
        self.cards = Array(cards.prefix(Self.maxCards))
    }

    /// The exam's cards (a card without a subject belongs to every exam), the most often missed first, then the
    /// oldest. Nil when there is none.
    init?(from cards: [StudyCard], subject: String) {
        let mine = cards.filter { card in
            guard let own = card.subject, !own.isEmpty else { return true }
            return own.caseInsensitiveCompare(subject) == .orderedSame
        }
        guard !mine.isEmpty else { return nil }
        self.init(cards: mine.sorted { ($0.wrong - $0.right, $1.createdAt) > ($1.wrong - $1.right, $0.createdAt) })
    }

    /// N6 (D334): a round as it is kept between openings: the cards' order, how far it got and what was answered.
    /// Only the cards' ids; their texts stay in the study cards.
    struct Saved: Codable, Equatable, Sendable {
        var order: [UUID]
        var index: Int
        var known: [UUID]
        var missed: [UUID]
        var savedAt: Date
    }

    func saved(at date: Date = Date()) -> Saved {
        Saved(order: cards.map(\.id), index: index,
              known: cards.map(\.id).filter { knew[$0] == true }, missed: cards.map(\.id).filter { knew[$0] == false },
              savedAt: date)
    }

    /// N6 (D334): the round goes on where it stopped, in the order it had, with the cards as they are now. A card
    /// that has been removed since is left out. Nil when no card is left to answer: the next round is a new one.
    init?(resuming saved: Saved, from cards: [StudyCard]) {
        let byID = Dictionary(cards.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let done = max(0, min(saved.index, saved.order.count))
        let answered = saved.order.prefix(done).compactMap { byID[$0] }
        let left = saved.order.dropFirst(done).compactMap { byID[$0] }
        guard !left.isEmpty else { return nil }
        self.cards = Array((answered + left).prefix(Self.maxCards))
        self.index = min(answered.count, self.cards.count)
        let known = Set(saved.known)
        let missed = Set(saved.missed)
        for card in answered {
            if known.contains(card.id) { knew[card.id] = true } else if missed.contains(card.id) { knew[card.id] = false }
        }
    }

    var current: StudyCard? { index < cards.count ? cards[index] : nil }
    var isFinished: Bool { index >= cards.count }
    var knewCount: Int { knew.values.filter { $0 }.count }
    var missed: [StudyCard] { cards.filter { knew[$0.id] == false } }

    /// "3 av 12": the card being shown.
    var position: String { String(localized: "\(min(index + 1, cards.count)) av \(cards.count)") }

    /// Turns the card both ways (the answer can be hidden again).
    mutating func flip() {
        guard !isFinished else { return }
        isFlipped.toggle()
    }

    /// Only once the answer has been seen. Returns the card that was marked, for the stores.
    @discardableResult
    mutating func mark(knew didKnow: Bool) -> StudyCard? {
        guard isFlipped, let card = current else { return nil }
        knew[card.id] = didKnow
        index += 1
        isFlipped = false
        return card
    }

    /// "Öva på de 4 igen": a new round with the cards that were missed.
    func againWithMissed() -> FlipDeck? {
        let missed = missed
        return missed.isEmpty ? nil : FlipDeck(cards: missed)
    }

    var summary: String { String(localized: "Du kunde \(knewCount) av \(cards.count).") }

    /// The concept a card counts for: the exam's topic it mentions ("fotosyntes" in "Vad behöver fotosyntesen?"),
    /// else the question itself, shortened. Cards have no concept of their own yet.
    static func concept(for card: StudyCard, topics: String) -> String {
        let text = (card.question + " " + card.answer).lowercased()
        let topic = StudyPlanAPI.topics(topics).first { topic in
            let key = topic.lowercased()
            return !key.isEmpty && (text.contains(key) || (key.count > 5 && text.contains(key.prefix(key.count - 1))))
        }
        return topic ?? String(card.question.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
    }
}
