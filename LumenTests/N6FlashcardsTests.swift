import Foundation
import Testing
@testable import Lumen

/// N6 for 1.1 (D334; Kelly Ke110, `docs/design/vandkort-ipad.md` part 1): an exam's questions as flashcards. The
/// exam's own order with the "Inte än" cards first; the place and the "Inte än" cards are kept on the phone per
/// exam; no sound and no request.
@MainActor
@Suite struct N6FlashcardsTests {
    private static func exam(_ n: Int = 5) -> Drill {
        Drill(title: "Biologi åk 8", summary: DrillSummary(subject: "Biologi", grade: "åk 8", covers: "Fotosyntes"),
              items: (1...n).map { DrillItem(question: "Fråga \($0)?", short: "Kort \($0).", long: "Kort \($0). Mer om \($0). Ännu mer.") })
    }

    private static func answer(_ deck: inout FlashcardDeck, _ answers: [Bool]) {
        for known in answers {
            deck.turn()
            deck.mark(known: known)
        }
    }

    private static func file() -> URL {
        temporaryDirectory().appendingPathComponent("drills.flashcards.json")
    }

    // MARK: The cards

    @Test func aCardHasTheQuestionAndTheAnswerWithItsFirstSentenceApart() {
        let card = Flashcard(DrillItem(question: " Vad är klorofyll? ", short: "Det gröna ämnet i bladen.",
                                       long: "Det gröna ämnet i bladen. Det fångar ljusets energi. Utan det ingen fotosyntes."))
        #expect(card.question == "Vad är klorofyll?")
        #expect(card.lead == "Det gröna ämnet i bladen.")
        #expect(card.rest == "Det fångar ljusets energi. Utan det ingen fotosyntes.")
        #expect(card.answer == "Det gröna ämnet i bladen. Det fångar ljusets energi. Utan det ingen fotosyntes.")

        let short = Flashcard(DrillItem(question: "När?", short: "1856.", long: ""))
        #expect(short.lead == "1856" && short.rest.isEmpty && short.hasAnswer, "shown as the screen shows it (A102)")

        let none = Flashcard(DrillItem(question: "Egen fråga utan svar", short: "", long: ""))
        #expect(!none.hasAnswer && none.answer.isEmpty)
    }

    @Test func theScreensTextIsShownNotTheSpokenOne() {
        var item = DrillItem(question: "När var artonhundrafemtio?", short: "Artonhundrafemtio.", long: "Artonhundrafemtio. Då.")
        item.screen = DrillScreenText(question: "När var 1850?", short: "1850.", long: "1850. Då.")
        let card = Flashcard(item)
        #expect(card.question == "När var 1850?")
        #expect(card.answer.hasPrefix("1850"))
    }

    @Test func aTextReadAloudAndAnExamWithoutQuestionsHaveNoCards() {
        var text = Self.exam(3)
        text.kind = .text
        #expect(FlashcardDeck.cards(of: text).isEmpty)
        #expect(FlashcardDeck(drill: Self.exam(3)).total == 3)

        var blank = Self.exam(2)
        blank.items[0].question = "   "
        #expect(FlashcardDeck.cards(of: blank).map(\.question) == ["Fråga 2?"])

        let store = FlashcardStore(file: Self.file())
        #expect(store.entry(for: text) == nil, "no row on the exam's screen")
        let empty = Drill(title: "Tomt", summary: DrillSummary(subject: "", grade: "", covers: ""), items: [])
        #expect(store.entry(for: empty) == nil)
        #expect(FlashcardDeck(drill: empty).isEmpty)
    }

    // MARK: A round

    @Test func theFirstRoundIsInTheExamsOwnOrder() {
        let exam = Self.exam()
        var deck = FlashcardDeck(drill: exam)
        #expect(deck.cards.map(\.id) == exam.items.map(\.id))
        #expect(deck.number == 1 && deck.total == 5 && !deck.isTurned && !deck.isFinished)

        let early = deck.mark(known: true) // outside the macro: it changes the deck
        #expect(early == nil, "Kan and Inte än come with the answer")
        deck.turn()
        #expect(deck.isTurned)
        deck.turn()
        #expect(!deck.isTurned, "turned back to the question")
        deck.turn()
        let first = deck.mark(known: true)
        #expect(first?.question == "Fråga 1?")
        #expect(deck.number == 2 && !deck.isTurned, "the next card comes with its front up")
    }

    @Test func atTheEndTheCountAndTheOnesThatDidNotSit() throws {
        var deck = FlashcardDeck(drill: Self.exam())
        #expect(deck.roundWithNotYet() == nil, "not before the round is over")
        Self.answer(&deck, [true, false, true, false, true])
        #expect(deck.isFinished && deck.current == nil)
        #expect(deck.knownCount == 3 && deck.total == 5)
        #expect(deck.notYet.map(\.question) == ["Fråga 2?", "Fråga 4?"])
        deck.turn()
        #expect(!deck.isTurned, "nothing to turn at the end")

        // "Öva på de 2 igen": a round with only those, counted on its own.
        var again = try #require(deck.roundWithNotYet())
        #expect(again.cards.map(\.question) == ["Fråga 2?", "Fråga 4?"] && again.isOnlyNotYet)
        #expect(again.number == 1 && again.knownCount == 0)
        Self.answer(&again, [true, false])
        #expect(again.knownCount == 1 && again.total == 2)
        #expect(again.notYet.map(\.question) == ["Fråga 4?"])

        var all = FlashcardDeck(drill: Self.exam(2))
        Self.answer(&all, [true, true])
        #expect(all.roundWithNotYet() == nil && all.notYet.isEmpty, "all sat: only Klar")
    }

    // MARK: What is kept

    @Test func theNotYetCardsComeFirstNextTimeAndKanTakesACardOut() throws {
        let exam = Self.exam()
        let store = FlashcardStore(file: Self.file())
        var deck = store.deck(for: exam)
        Self.answer(&deck, [true, false, true, false, true])
        store.keep(deck, for: exam.id)
        #expect(store.entry(for: exam) == FlashcardEntry(total: 5, notYet: 2), "\"2 kort att öva mer på\"")

        var next = store.deck(for: exam) // the next opening: a new round
        #expect(next.cards.map(\.question) == ["Fråga 2?", "Fråga 4?", "Fråga 1?", "Fråga 3?", "Fråga 5?"])
        #expect(next.number == 1 && next.knownCount == 0)

        Self.answer(&next, [true, false, true, true, true]) // 2 is known now, 4 still not
        store.keep(next, for: exam.id)
        #expect(store.entry(for: exam)?.notYet == 1)
        #expect(store.deck(for: exam).cards.first?.question == "Fråga 4?")

        var last = store.deck(for: exam)
        Self.answer(&last, [true, true, true, true, true])
        store.keep(last, for: exam.id)
        #expect(store.entry(for: exam) == FlashcardEntry(total: 5, notYet: 0))
        #expect(store.progress(for: exam.id) == nil, "all known and no round under way: nothing is remembered")
        #expect(store.deck(for: exam).cards.map(\.id) == exam.items.map(\.id), "the cards start from question 1")
    }

    @Test func aRoundClosedHalfWayOpensOnTheSameCardAlsoAfterARestart() throws {
        let exam = Self.exam()
        let file = Self.file()
        let store = FlashcardStore(file: file)
        var deck = store.deck(for: exam)
        Self.answer(&deck, [true, false])
        deck.turn() // the third card's answer is showing when the cross is tapped
        store.keep(deck, for: exam.id)

        let again = FlashcardStore(file: file) // the app was closed and opened again
        let resumed = again.deck(for: exam)
        #expect(resumed.cards.map(\.id) == exam.items.map(\.id))
        #expect(resumed.number == 3 && resumed.current?.question == "Fråga 3?")
        #expect(!resumed.isTurned, "it opens on the question")
        #expect(resumed.knownCount == 1 && resumed.notYet.map(\.question) == ["Fråga 2?"])
        #expect(again.entry(for: exam)?.notYet == 1)
    }

    @Test func theRoundWithOnlyTheNotYetCardsGoesOnToo() throws {
        let exam = Self.exam()
        let store = FlashcardStore(file: Self.file())
        var deck = store.deck(for: exam)
        Self.answer(&deck, [false, true, false, true, false])
        var again = try #require(deck.roundWithNotYet())
        store.keep(again, for: exam.id)
        Self.answer(&again, [true])
        store.keep(again, for: exam.id)

        let resumed = store.deck(for: exam)
        #expect(resumed.isOnlyNotYet && resumed.total == 3 && resumed.number == 2)
        #expect(resumed.current?.question == "Fråga 3?")
        #expect(store.entry(for: exam)?.notYet == 2, "the first one is known now")
    }

    @Test func whenTheExamsQuestionsChangeTheRoundStartsOver() {
        var exam = Self.exam()
        let store = FlashcardStore(file: Self.file())
        var deck = store.deck(for: exam)
        Self.answer(&deck, [true, false, true])
        store.keep(deck, for: exam.id)
        #expect(store.deck(for: exam).number == 4)

        var reworded = exam // a changed text is the same question: the round goes on
        reworded.items[4].question = "Fråga fem, omskriven?"
        #expect(store.deck(for: reworded).number == 4)
        #expect(store.deck(for: reworded).cards.last?.question == "Fråga fem, omskriven?")

        exam.items.append(DrillItem(question: "Ny fråga?", short: "Nytt.", long: "Nytt."))
        let added = store.deck(for: exam)
        #expect(added.number == 1 && added.total == 6, "a question was added: from the beginning")
        #expect(added.cards.first?.question == "Fråga 2?", "with the Inte än card first")

        exam.items.removeAll { $0.question == "Fråga 2?" }
        let removed = store.deck(for: exam)
        #expect(removed.number == 1 && removed.total == 5)
        #expect(removed.cards.first?.question == "Fråga 1?", "the removed question is nobody's Inte än")
        #expect(store.entry(for: exam)?.notYet == 0)

        var moved = Self.exam()
        var half = store.deck(for: moved)
        Self.answer(&half, [true, true])
        store.keep(half, for: moved.id)
        moved.items.swapAt(0, 4)
        #expect(store.deck(for: moved).number == 1, "a new order: from the beginning")
    }

    @Test func aBrokenFileDoesNoHarm() throws {
        let exam = Self.exam(3)
        let ids = exam.items.map(\.id)
        let twice = FlashcardProgress(questions: ids, notYet: [], round: FlashcardProgress.Round(order: [ids[0], ids[0], ids[1]], index: 1, known: [], missed: [], onlyNotYet: false), savedAt: Date())
        #expect(FlashcardDeck(drill: exam, progress: twice).number == 1)
        let past = FlashcardProgress(questions: ids, notYet: [UUID()], round: FlashcardProgress.Round(order: ids, index: 3, known: ids, missed: [], onlyNotYet: false), savedAt: Date())
        let deck = FlashcardDeck(drill: exam, progress: past)
        #expect(deck.number == 1 && deck.cards.map(\.id) == ids && deck.notYetIDs.isEmpty)

        let file = Self.file()
        try Data("not json".utf8).write(to: file)
        #expect(FlashcardStore(file: file).deck(for: exam).total == 3)
    }

    @Test func whatIsKeptHoldsNoneOfTheExamsText() throws {
        var deck = FlashcardDeck(drill: Self.exam())
        Self.answer(&deck, [true, false])
        let json = String(decoding: try JSONEncoder().encode(deck.progress()), as: UTF8.self)
        #expect(!json.contains("Fråga") && !json.contains("Kort") && !json.contains("Biologi"))
    }

    @Test func eachExamHasItsOwnPlaceAndARemovedExamIsForgotten() {
        let store = FlashcardStore(file: Self.file())
        let biology = Self.exam(), history = Self.exam(4)
        var first = store.deck(for: biology)
        Self.answer(&first, [false])
        store.keep(first, for: biology.id)
        var second = store.deck(for: history)
        Self.answer(&second, [true, true, false])
        store.keep(second, for: history.id)
        #expect(store.deck(for: biology).number == 2 && store.deck(for: history).number == 4)

        store.forget(biology.id)
        #expect(store.progress(for: biology.id) == nil && store.deck(for: biology).number == 1)
        #expect(store.deck(for: history).number == 4)
        store.deleteAll()
        #expect(store.all.isEmpty)
    }

    // MARK: Through the repetition model

    @Test func flashcardsAskNothingOfTheServerAndGoWithTheExam() throws {
        let folder = try A79A81RepetitionTests.folder("n6")
        let cloud = A79A81RepetitionTests.MockCloud()
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let model = RepetitionModel(store: store,
                                    session: RepetitionSession(inputs: [], defaults: A79A81RepetitionTests.defaults(), activatesAudioSession: false),
                                    maker: MockDrillMaker(), audio: CloudDrillAudio(cloud: cloud, store: store, folder: folder,
                                                                          pollInterval: .milliseconds(1), maxPolls: 5),
                                    sharing: DrillShareClient(cloud: cloud), remote: RemoteCommandHub(), cloud: cloud,
                                    defaults: A79A81RepetitionTests.defaults())
        let exam = Self.exam()
        store.save(exam)
        #expect(model.flashcards.entry(for: exam) == FlashcardEntry(total: 5, notYet: 0))

        var deck = model.flashcards.deck(for: exam)
        for known in [true, false, false] {
            deck.turn()
            deck.mark(known: known)
            model.flashcards.keep(deck, for: exam.id)
        }
        #expect(model.flashcards.entry(for: exam)?.notYet == 2)
        #expect(cloud.saves.isEmpty && cloud.statusCalls == 0 && cloud.downloads.isEmpty, "nothing was asked of the server")
        #expect(model.session.drill == nil && !model.showsPlayer, "and the player is not touched")
        #expect(store.drill(exam.id) == exam, "nor the exam itself: nothing counts as an exam answer")
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("drills.flashcards.json").path))

        model.delete(exam)
        #expect(model.flashcards.progress(for: exam.id) == nil, "the exam is gone, and so is its place")
    }

    @Test func theRowsLineSaysHowManyCardsToPractiseMore() {
        let none = FlashcardEntry(total: 20, notYet: 0).subtitle
        let one = FlashcardEntry(total: 20, notYet: 1).subtitle
        let six = FlashcardEntry(total: 20, notYet: 6).subtitle
        #expect(!none.isEmpty && !none.contains(where: \.isNumber), "\"Öva utan ljud, ett kort i taget.\"")
        #expect(one.contains("1") && six.contains("6") && one != six)
    }
}
