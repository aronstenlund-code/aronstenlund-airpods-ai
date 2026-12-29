import Foundation
import Testing
@testable import Lumen

/// D367 point 16 (Kelly, "1.1 nästa"): words the app no longer uses must not come back in `Localizable.xcstrings`.
/// The tables are read as they stand in the built app, Swedish and English.
@Suite struct D367OldWordsTests {
    /// The Swedish words, looked for in every key and in both tables, and what the English said for them.
    /// "Stycke" has no English of its own here: "part" is the right word for "del" (Ke111 §11).
    static let oldWords = [
        "stycke", // Ke111 §11: "del"
        "frågor kvar", "questions left", // D351: credits, no longer a number of questions
        "tecken kvar", "characters left", // point 26: the weekly pass counts credits too (D351)
        "läser upp texten", "reads the text aloud", // D354: Nytt prov makes questions, it does not read aloud
        "av dina frågor", "of your questions", // Kelly 1.1 nästa, punkt 25: credits, not questions (D351)
        "practis", // punkt 27: American spelling, practice and practiced
    ]

    /// Where the words still are true, by key. Both are VoiceOver hints for a saved quiz that is a text to listen to
    /// (`Drill.isText`), which does read the text aloud.
    static let exceptions: Set<String> = [
        "Läser upp texten i dina AirPods. EarMind använder inte mikrofonen.", // the play button (RepetitionHomeSection)
        "Starta prov läser upp texten.", // the text on the quiz's screen (DrillView)
    ]

    /// The texts with an old word in the key or the value, as "key → value".
    static func found(in table: [String: [String]]) -> [String] {
        var found: [String] = []
        for (key, values) in table where !exceptions.contains(key) {
            for value in values where hasOldWord(key) || hasOldWord(value) { found.append("\(key) → \(value)") }
        }
        return found.sorted()
    }

    private static func hasOldWord(_ text: String) -> Bool {
        oldWords.contains { text.localizedCaseInsensitiveContains($0) }
    }

    /// A language's whole table: the plain texts, and those with plural forms (every form).
    private func table(_ language: String) throws -> [String: [String]] {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let folder = URL(fileURLWithPath: path)
        var table: [String: [String]] = [:]
        for name in ["Localizable.strings", "Localizable.stringsdict"] {
            guard let data = try? Data(contentsOf: folder.appendingPathComponent(name)) else { continue }
            let read = try PropertyListSerialization.propertyList(from: data, format: nil)
            for (key, value) in try #require(read as? [String: Any]) { table[key, default: []] += Self.texts(value) }
        }
        return table
    }

    private static func texts(_ value: Any) -> [String] {
        if let text = value as? String { return [text] }
        return (value as? [String: Any])?.values.flatMap { texts($0) } ?? []
    }

    @Test(arguments: ["sv", "en"]) func noOldWordStandsInTheTexts(language: String) throws {
        let table = try table(language)
        #expect(table.count > 1_000) // the whole table was read (about 1 930 texts when this was written)
        #expect(Self.found(in: table) == [])
        // An exception whose text is gone is taken off the list.
        #expect(Self.exceptions.subtracting(table.keys) == [])
    }

    // MARK: Point 47: no account

    /// Said to a new user: "Du behöver inte skapa något konto". So a text speaks of an account only here, by key.
    static let accountTexts: Set<String> = [
        // No account is needed.
        "Du behöver inte skapa något konto. Du kan ta bort allt under Inställningar.",
        "Inget konto. Testa nu betyder att du godkänner punkterna ovan.",
        // Inställningar › Konto, where everything is deleted (App Store 5.1.1(v)).
        "Konto", "Radera ditt konto och allt som hör till det.", "Radera kontot?", "Raderar kontot …", "Kontot är raderat",
        "Det gick inte att radera kontot just nu. Försök igen om en stund.",
        "Det gick inte att radera kontot, för telefonen har inget nät. Inget är raderat. Försök igen när du är uppkopplad.",
        "Har du veckokortet? Det avslutas inte när kontot raderas. Säg upp det i Inställningar › ditt namn › Prenumerationer.",
        // The school's own account at a web page.
        ", kan kräva skolkonto", ", kan kräva skolkonto.",
        // Only our own and the testers' phones.
        "Det här kontot har ingen gräns",
        "Servern tar inte emot testljud från det här kontot ännu. Inget ljud sparas eller skickas.",
    ]
    /// Always fine: Apple's account, and the name of the button that deletes everything.
    static let accountNames = ["Apple-konto", "Apple Account", "Radera konto", "Delete account"]

    static func accounts(in table: [String: [String]]) -> [String] {
        table.filter { key, values in
            !accountTexts.contains(key) && (values + [key]).contains { text in
                let rest = accountNames.reduce(text) { $0.replacingOccurrences(of: $1, with: "") }
                return ["konto", "account"].contains { rest.localizedCaseInsensitiveContains($0) }
            }
        }.keys.sorted()
    }

    @Test func noTextAsksForAnAccount() throws {
        for language in ["sv", "en"] {
            let table = try table(language)
            #expect(Self.accounts(in: table) == [])
            #expect(Self.accountTexts.subtracting(table.keys) == []) // an exception whose text is gone is taken off
        }
        // The guard itself: the two lines before point 46, and what may stand.
        let old = "Foton och dokument sparas inte. Det du vill spela igen sparas på ditt konto."
        let share = "Delar du provet får kompisarna samma frågor, svar och ljud. De behöver ett gratis EarMind-konto."
        #expect(Self.accounts(in: [old: [old], share: [share], "Dela": ["Needs an account"]]) == ["Dela", share, old])
        #expect(Self.accounts(in: ["Radera konto": ["Delete account"], "Betala med ditt Apple-konto.": ["Pay with your Apple Account."]]) == [])
    }

    /// The guard itself: each word is found in the key and in either language's text, whatever its capitals.
    @Test func anOldWordThatComesBackIsFound() {
        #expect(Self.found(in: ["Stycke %lld av %lld": ["Part %lld of %lld"]]).count == 1)
        #expect(Self.found(in: ["Du har %lld frågor kvar.": ["You have %lld left."]]).count == 1)
        #expect(Self.found(in: ["%@ av %@ tecken kvar i veckan": ["%@ of %@ left this week"]]).count == 1)
        #expect(Self.found(in: ["EarMind läser upp texten.": ["EarMind talks."]]).count == 1)
        #expect(Self.found(in: ["Kvar": ["5 Questions left"]]).count == 1)
        #expect(Self.found(in: ["Lyssna": ["Reads the text aloud"]]).count == 1)
        #expect(Self.found(in: ["Delar · %lld": ["Parts · %lld"], "Läs in texten": ["Read the text"]]) == [])
    }
}
