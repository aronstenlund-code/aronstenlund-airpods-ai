import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, point 33 (Kelly): the help (`docs/HJALP.md`, what "Fråga om EarMind" answers from) calls the buttons
/// what the app calls them. Every name in bold is a text in `Localizable.xcstrings`, and the English in the brackets
/// right after it is that text's English. A bold name that ends with a colon is the line's own heading, not a button.
@MainActor
@Suite struct K33HelpNamesTests {
    /// Bold words that are no button in the app.
    static let notButtons: Set<String> = [
        "Uppdatera texten när en funktion ändras.", // to whoever edits the file
        "Menyn med tre punkter", "Ljudet görs automatiskt", "Trycken", "1 kredit = 1 tecken nytt ljud.",
        "Spelas inget när skärmen är låst?", "När du har fotat", "Hör du inga åtgärder när du sveper?",
        "Redigera", "Lägg till widget", // the iPhone's own, on the home screen
    ]
    /// Where the English on the screen is not the catalog's, or the brackets hold something else.
    static let otherBrackets: [String: String] = [
        "Ändra": "Change", // `SayStartText.change`: "Edit" is the same Swedish word elsewhere
        "Fråga om EarMind": "`/help`, K57, D166",
    ]

    struct Name: Equatable { var swedish: String; var brackets: String? }

    /// The bold names of a text, headings left out.
    static func names(in text: String) -> [Name] {
        text.matches(of: /\*\*([^*\n]+)\*\*(?: \(([^)\n]+)\))?/).compactMap { match in
            let name = String(match.output.1)
            return name.hasSuffix(":") ? nil : Name(swedish: name, brackets: match.output.2.map { String($0) })
        }
    }

    /// What is wrong in a text, one line per name. `english` gives a Swedish text's English, nil when the app has no
    /// such text.
    static func problems(in text: String, english: (String) -> String?) -> [String] {
        names(in: text).compactMap { name in
            if notButtons.contains(name.swedish) { return nil }
            guard let expected = english(name.swedish) else { return "not in the app: \(name.swedish)" }
            guard let brackets = name.brackets, brackets != expected, otherBrackets[name.swedish] != brackets else { return nil }
            return "\(name.swedish): \(brackets), in the app \(expected)"
        }
    }

    private final class Token {}

    private func help() throws -> String {
        let url = try #require(Bundle(for: Token.self).url(forResource: "HJALP", withExtension: "md"))
        return try String(contentsOf: url, encoding: .utf8)
    }

    private static func english(_ key: String) -> String? {
        let text = AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil)
        return text == "(missing)" ? nil : text
    }

    @Test func theHelpUsesTheAppsNames() throws {
        let text = try help()
        #expect(Self.names(in: text).count > 60) // the file was read
        #expect(Self.problems(in: text, english: { Self.english($0) }) == [])
        // An exception that is no longer in the text is taken off the list.
        let used = Set(Self.names(in: text).map(\.swedish))
        #expect(Self.notButtons.union(Self.otherBrackets.keys).subtracting(used) == [])
    }

    /// Point 41: a name of one word is never broken in the widgets; it shrinks on its one line.
    @Test func aOneWordNameHasOneLine() {
        #expect(WidgetTextSize.lines("Biologiprovet") == 1 && WidgetTextSize.lines("The biology quiz") == 2)
    }

    /// The guard itself, on the lines the help had before point 30.
    @Test func anOldNameIsFound() {
        let old = "- **Bandet:** med **Lägg till fler** (Add more) och **Nytt prov** (New exam), sedan **Fota sidor** (Take photos)."
        #expect(Self.problems(in: old, english: { Self.english($0) }) == ["not in the app: Lägg till fler", "Nytt prov: New exam, in the app New quiz"])
    }
}
