import Foundation
import Testing
@testable import Lumen

/// N6 (D362, Kelly `docs/design/vandkort-ipad.md` §1.2, §1.10): the words of the flashcard views.
@MainActor
@Suite struct N6FlashcardViewTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    /// §1.2: the line under "Vändkort" on the quiz's screen, with none, one and many cards left.
    @Test func theRowSaysWhatIsLeft() {
        #expect(FlashcardEntry(total: 20, notYet: 0).subtitle == "Öva utan ljud, ett kort i taget.")
        #expect(FlashcardEntry(total: 20, notYet: 1).subtitle == "1 kort att öva mer på")
        #expect(FlashcardEntry(total: 20, notYet: 6).subtitle == "6 kort att öva mer på")
    }

    /// §1.10: Vändkort is Flashcards in English (no longer "Flip cards").
    @Test func theEnglishWords() {
        #expect(en("Vändkort") == "Flashcards")
        #expect(en("Kan") == "I know it")
        #expect(en("Inte än") == "Not yet")
        #expect(en("Visa svar") == "Show answer")
        #expect(en("Öva utan ljud, ett kort i taget.") == "Practise without sound, one card at a time.")
    }
}
