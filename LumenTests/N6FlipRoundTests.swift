import Foundation
import Testing
@testable import Lumen

/// N6 for 1.1 (D334): the flip cards (A46) keep their round. A round closed half way goes on where it stopped, in
/// the same order; it is on the phone only, makes no sound and asks nothing of the network.
@MainActor
@Suite struct N6FlipRoundTests {
    private static let start = Date(timeIntervalSince1970: 1_797_000_000)

    private static func card(_ question: String, age: Double = 0) -> StudyCard {
        StudyCard(question: question, answer: "Ett svar som är långt nog att spara.", subject: "Biologi", examDate: nil,
                  createdAt: start.addingTimeInterval(age))
    }

    private static func fiveCards() -> [StudyCard] {
        ["A", "B", "C", "D", "E"].enumerated().map { card("Fråga \($0.element)", age: Double($0.offset)) }
    }

    private static func answer(_ deck: inout FlipDeck, _ answers: [Bool]) {
        for knew in answers {
            deck.flip()
            deck.mark(knew: knew)
        }
    }

    // MARK: The round as it is kept

    @Test func aRoundClosedHalfWayGoesOnWhereItStoppedInTheSameOrder() throws {
        var cards = Self.fiveCards()
        var deck = FlipDeck(cards: cards)
        Self.answer(&deck, [true, false])
        deck.flip() // the third card's answer is showing when the screen is closed
        let saved = deck.saved(at: Self.start)

        // Since then the counts have changed (a new round would put B first), and the cards come in another order.
        cards[0].right += 1
        cards[1].wrong += 1
        let resumed = try #require(FlipDeck(resuming: saved, from: cards.reversed()))
        #expect(resumed.cards.map(\.question) == ["Fråga A", "Fråga B", "Fråga C", "Fråga D", "Fråga E"])
        #expect(resumed.index == 2 && resumed.position == "3 av 5")
        #expect(resumed.current?.question == "Fråga C")
        #expect(!resumed.isFlipped, "it opens on the question")
        #expect(resumed.knewCount == 1 && resumed.missed.map(\.question) == ["Fråga B"])
        #expect(resumed.cards[1].wrong == 1, "the cards as they are now")
    }

    @Test func aCardRemovedSinceIsLeftOut() throws {
        let cards = Self.fiveCards()
        var deck = FlipDeck(cards: cards)
        Self.answer(&deck, [true, false])
        let saved = deck.saved(at: Self.start)

        let kept = cards.filter { !["Fråga A", "Fråga D"].contains($0.question) }
        let resumed = try #require(FlipDeck(resuming: saved, from: kept))
        #expect(resumed.cards.map(\.question) == ["Fråga B", "Fråga C", "Fråga E"])
        #expect(resumed.index == 1 && resumed.current?.question == "Fråga C")
        #expect(resumed.knewCount == 0 && resumed.missed.map(\.question) == ["Fråga B"])
    }

    @Test func aRoundWithNoCardLeftToAnswerIsNotGoneOnWith() {
        let cards = Self.fiveCards()
        var done = FlipDeck(cards: cards)
        Self.answer(&done, [true, true, true, true, true])
        #expect(FlipDeck(resuming: done.saved(at: Self.start), from: cards) == nil)

        var half = FlipDeck(cards: cards)
        Self.answer(&half, [true, true, true])
        #expect(FlipDeck(resuming: half.saved(at: Self.start), from: Array(cards.prefix(3))) == nil, "the two left were removed")
        #expect(FlipDeck(resuming: half.saved(at: Self.start), from: []) == nil)
    }

    @Test func aBrokenSavedRoundDoesNoHarm() throws {
        let cards = Self.fiveCards()
        let ids = cards.map(\.id)
        let tooFar = FlipDeck.Saved(order: ids, index: 99, known: [], missed: [], savedAt: Self.start)
        #expect(FlipDeck(resuming: tooFar, from: cards) == nil)
        let negative = FlipDeck.Saved(order: ids, index: -3, known: [], missed: [], savedAt: Self.start)
        #expect(FlipDeck(resuming: negative, from: cards)?.index == 0)
    }

    @Test func theKeptRoundHoldsNoneOfTheCardsText() throws {
        var deck = FlipDeck(cards: Self.fiveCards())
        Self.answer(&deck, [true])
        let json = String(decoding: try JSONEncoder().encode(deck.saved(at: Self.start)), as: UTF8.self)
        #expect(!json.contains("Fråga") && !json.contains("svar"))
    }

    // MARK: The store

    @Test func theRoundIsStillThereWhenTheAppStartsAgain() throws {
        let directory = temporaryDirectory()
        let exam = UUID()
        var deck = FlipDeck(cards: Self.fiveCards())
        Self.answer(&deck, [true, false, true])
        FlipRoundStore(directory: directory).keep(deck, for: exam, now: Self.start)

        let again = FlipRoundStore(directory: directory)
        let saved = try #require(again.round(for: exam, now: Self.start.addingTimeInterval(3_600)))
        #expect(saved.order == deck.cards.map(\.id) && saved.index == 3)
        #expect(saved.known.count == 2 && saved.missed.count == 1)
        #expect(again.round(for: UUID(), now: Self.start) == nil, "another exam has no round")
    }

    @Test func aFinishedRoundIsForgotten() {
        let store = FlipRoundStore(directory: temporaryDirectory())
        let exam = UUID()
        var deck = FlipDeck(cards: Self.fiveCards())
        Self.answer(&deck, [true, false])
        store.keep(deck, for: exam, now: Self.start)
        #expect(store.round(for: exam, now: Self.start) != nil)
        Self.answer(&deck, [true, true, true])
        store.keep(deck, for: exam, now: Self.start)
        #expect(store.round(for: exam, now: Self.start) == nil)
    }

    @Test func aRoundLeftForAWeekStartsOver() {
        let store = FlipRoundStore(directory: temporaryDirectory())
        let exam = UUID()
        var deck = FlipDeck(cards: Self.fiveCards())
        Self.answer(&deck, [true])
        store.keep(deck, for: exam, now: Self.start)
        #expect(store.round(for: exam, now: Self.start.addingTimeInterval(6 * 86_400)) != nil)
        #expect(store.round(for: exam, now: Self.start.addingTimeInterval(7 * 86_400)) == nil)
    }

    @Test func eachExamHasItsOwnRoundAndOneCanBeForgotten() {
        let store = FlipRoundStore(directory: temporaryDirectory())
        let biology = UUID(), history = UUID()
        var first = FlipDeck(cards: Self.fiveCards())
        Self.answer(&first, [true])
        var second = FlipDeck(cards: Self.fiveCards())
        Self.answer(&second, [false, false, false])
        store.keep(first, for: biology, now: Self.start)
        store.keep(second, for: history, now: Self.start)
        #expect(store.round(for: biology, now: Self.start)?.index == 1)
        #expect(store.round(for: history, now: Self.start)?.index == 3)
        store.forget(biology)
        #expect(store.round(for: biology, now: Self.start) == nil && store.round(for: history, now: Self.start) != nil)
    }

    @Test func roundsOfExamsLongGoneDoNotPileUp() {
        let store = FlipRoundStore(directory: temporaryDirectory())
        var deck = FlipDeck(cards: Self.fiveCards())
        Self.answer(&deck, [true])
        for minute in 0..<45 { store.keep(deck, for: UUID(), now: Self.start.addingTimeInterval(Double(minute) * 60)) }
        #expect(store.rounds.count == FlipRoundStore.maxRounds)
    }

    @Test func deletingAllStudyCardsForgetsTheRounds() {
        let directory = temporaryDirectory()
        let cards = StudyCardStore(directory: directory)
        var deck = FlipDeck(cards: Self.fiveCards())
        Self.answer(&deck, [true])
        cards.flipRounds.keep(deck, for: UUID())
        #expect(FlipRoundStore(directory: directory).rounds.count == 1)
        cards.deleteAll()
        #expect(FlipRoundStore(directory: directory).rounds.isEmpty)
    }

    // MARK: Through the app's model

    private struct Rig {
        let model: ListeningModel
        let cards: StudyCardStore
        let http: FakeHTTP
        let apple: FakeTTSProvider
        let playback: FakePlaybackService
    }

    private let exam = ExamPlan(grade: .y9, area: .no, subject: "Biologi", date: Date().addingTimeInterval(5 * 86_400), topics: "fotosyntes")

    private func makeRig(directory: URL) -> Rig {
        let h = ControllerHarness()
        let suite = "lumen.tests.n6.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "sb_publishable_test")
        let http = FakeHTTP()
        let auth = SupabaseAuth(config: config, store: InMemorySessionStore(), http: http)
        let apple = FakeTTSProvider(name: "apple")
        let cards = StudyCardStore(directory: directory)
        let model = ListeningModel(controller: h.controller, consent: FakeConsentStore(granted: true),
                                   transcription: makeTestCoordinator(h.controller), activation: makeTestActivation(),
                                   answers: makeTestAnswerEngine(), speaker: makeTestSpeaker(h.playback, apple: apple),
                                   voices: makeTestVoiceCatalog(), notes: makeTestNotes(), prep: makeTestPrep(),
                                   modeSettings: ModeSettings(defaults: defaults), studyCards: cards,
                                   studyCardsClient: StudyCardsClient(config: config, auth: auth, http: http),
                                   studyPlanClient: StudyPlanClient(config: config, auth: auth, http: http))
        return Rig(model: model, cards: cards, http: http, apple: apple, playback: h.playback)
    }

    /// Four cards for the biology exam, the oldest first in a new round.
    private func fill(_ store: StudyCardStore) {
        var profile = StudyProfile()
        profile.subject = "Biologi"
        let questions = ["Vad behöver fotosyntesen för att fungera?", "Var i cellen sker cellandningen?",
                         "Vad gör klorofyllet i ett blad?", "Vad är en klyvöppning för något?"]
        for (offset, question) in questions.enumerated() {
            store.add(question: question, answer: "Ett svar som är långt nog för att bli ett kort.", profile: profile,
                      now: Date().addingTimeInterval(Double(offset) - 60))
        }
    }

    @Test func theModelGoesOnWithTheRoundThatWasKept() throws {
        let directory = temporaryDirectory()
        let first = makeRig(directory: directory)
        fill(first.cards)
        var deck = try #require(first.model.flipDeck(for: exam))
        let order = deck.cards.map(\.id)
        #expect(order.count == 4 && !first.model.hasFlipRoundToContinue(for: exam))

        for knew in [true, false] { // what the screen does for each card
            deck.flip()
            let marked = deck.mark(knew: knew) // outside the macro: it changes the deck
            let card = try #require(marked)
            first.model.recordFlip(card, knew: knew, for: exam)
            first.model.keepFlipRound(deck, for: exam)
        }

        let second = makeRig(directory: directory) // the app was closed and opened again
        #expect(second.model.hasFlipRoundToContinue(for: exam))
        let resumed = try #require(second.model.flipDeck(for: exam))
        #expect(resumed.cards.map(\.id) == order, "the order it had, though the first card is now the best known")
        #expect(resumed.index == 2 && resumed.knewCount == 1 && resumed.missed.count == 1)

        let fresh = try #require(second.model.startFlipDeckOver(for: exam))
        #expect(fresh.index == 0 && fresh.knew.isEmpty)
        #expect(fresh.cards.first?.id == order[1], "a new round: the missed card first")
        #expect(fresh.cards.last?.id == order[0], "and the one that was known last")
        #expect(!second.model.hasFlipRoundToContinue(for: exam))
    }

    @Test func afterTheLastCardTheNextRoundIsANewOne() throws {
        let rig = makeRig(directory: temporaryDirectory())
        fill(rig.cards)
        var deck = try #require(rig.model.flipDeck(for: exam))
        for knew in [true, true, false, true] {
            deck.flip()
            let marked = deck.mark(knew: knew) // outside the macro: it changes the deck
            let card = try #require(marked)
            rig.model.recordFlip(card, knew: knew, for: exam)
            rig.model.keepFlipRound(deck, for: exam)
        }
        #expect(deck.isFinished && !rig.model.hasFlipRoundToContinue(for: exam))
        #expect(rig.model.flipDeck(for: exam)?.index == 0)

        // "Öva på det igen": the round with the missed one is the one to go on with.
        let again = try #require(deck.againWithMissed())
        rig.model.keepFlipRound(again, for: exam)
        #expect(rig.model.flipDeck(for: exam)?.cards.map(\.id) == again.cards.map(\.id))
    }

    @Test func flipCardsMakeNoSoundAndAskNothingOfTheNetwork() throws {
        let rig = makeRig(directory: temporaryDirectory())
        fill(rig.cards)
        let before = rig.http.requests.count
        var deck = try #require(rig.model.flipDeck(for: exam))
        for knew in [true, false, true] {
            deck.flip()
            let marked = deck.mark(knew: knew) // outside the macro: it changes the deck
            let card = try #require(marked)
            rig.model.recordFlip(card, knew: knew, for: exam)
            rig.model.keepFlipRound(deck, for: exam)
        }
        _ = rig.model.hasFlipRoundToContinue(for: exam)
        _ = rig.model.flipDeck(for: exam)
        _ = rig.model.startFlipDeckOver(for: exam)

        #expect(rig.http.requests.count == before && before == 0, "no request at all: it works without a network, and no model is asked")
        #expect(rig.apple.calls.isEmpty && rig.playback.played.isEmpty, "nothing is said")
        #expect(!rig.model.speaker.hasPendingSpeech)
        #expect(rig.cards.cards.map { $0.right + $0.wrong }.reduce(0, +) == 3, "and the answers are kept on the phone")
    }
}
