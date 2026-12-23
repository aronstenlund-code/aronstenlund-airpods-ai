import Foundation
import Testing
@testable import Lumen

/// N6 (D362, Kelly `docs/design/vandkort-ipad.md` del 1): the words and the card's texts in the flashcard views.
@MainActor
@Suite struct N6FlashcardViewTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    /// §1.4: the back shows the first sentence (the short answer, D145) and the rest after it, not twice.
    @Test func theBackSplitsTheShortAnswerFromTheRest() {
        let item = DrillItem(question: "Vad bildas vid fotosyntesen?", short: "Socker och syre.",
                             long: "Socker och syre. Det sker i kloroplasterna.")
        let face = FlashcardFace(item)
        #expect(face.short == "Socker och syre.")
        #expect(face.rest == "Det sker i kloroplasterna.")
        #expect(face.hasAnswer)
        #expect(!FlashcardFace(DrillItem(question: "Ny fråga", short: "", long: "")).hasAnswer)
    }

    /// §1.2, §1.7: the row's line and the end's words, with one and many.
    @Test func theWordsCountRight() {
        #expect(FlashcardText.rowLine(notYet: 0) == "Öva utan ljud, ett kort i taget.")
        #expect(FlashcardText.rowLine(notYet: 1) == "1 kort att öva mer på")
        #expect(FlashcardText.rowLine(notYet: 6) == "6 kort att öva mer på")
        #expect(FlashcardText.known(14, of: 20) == "Du kan 14 av 20.")
        #expect(FlashcardText.known(20, of: 20) == "Du kan alla 20.")
        #expect(FlashcardText.again(1) == "Öva på den igen")
        #expect(FlashcardText.again(6) == "Öva på de 6 igen")
    }

    /// §1.10: Vändkort is Flashcards in English (no longer "Flip cards").
    @Test func theEnglishWords() {
        #expect(en("Vändkort") == "Flashcards")
        #expect(en("Kan") == "I know it")
        #expect(en("Inte än") == "Not yet")
        #expect(en("Visa svar") == "Show answer")
    }
}
