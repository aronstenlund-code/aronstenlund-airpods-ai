import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, point 71: "What to Test" in `docs/appstore/whats-new.md` calls the buttons what the app calls them. (It
/// said "Spela nu" long after the button had become "Spela i AirPods".)
@MainActor
@Suite struct P71StoreTextNamesTests {
    /// The button names in the text, Swedish and English.
    static let names: [(swedish: String, english: String)] = [
        ("Spela i AirPods", "Play in AirPods"), ("Ändra", "Change"), ("En gång", "Once"), ("I en kvart", "For 15 minutes"),
        ("Tills jag stoppar", "Until I stop"), ("Fota", "Snap"), ("Fler sätt", "More ways"),
        ("Lägg till en text till", "Add another text"), ("När?", "When?"), ("Om en timme", "In an hour"),
        ("Nytt prov", "New quiz"), ("Skapa frågor", "Create questions"), ("Inställningar", "Settings"),
        ("Feedback och förslag", "Feedback and suggestions"),
    ]
    /// Words with a capital letter that are no button.
    static let products = ["AirPods", "EarMind", "TestFlight"]

    /// The quoted lines under "**What to Test, <language>**", as one text.
    static func whatToTest(_ language: String, in file: String) -> String {
        guard let start = file.range(of: "**What to Test, \(language)**\n") else { return "" }
        return file[start.upperBound...].components(separatedBy: "\n").prefix { $0.hasPrefix(">") }
            .map { $0.dropFirst().trimmingCharacters(in: .whitespaces) }.joined(separator: " ")
    }

    /// Words with a capital letter inside a sentence that are neither one of `names` nor a product: a button the list
    /// does not know. (The first word of a sentence always has a capital, so it says nothing.)
    static func unknown(in text: String, names: [String]) -> [String] {
        var rest = text
        for name in (names + products).sorted(by: { $0.count > $1.count }) { rest = rest.replacingOccurrences(of: name, with: "·") }
        return rest.replacingOccurrences(of: "\n", with: " ").matches(of: /([^\s]+)\s+(\p{Lu}[\p{L}]*)/).compactMap { match in
            ".!?:".contains(match.output.1.last ?? " ") ? nil : String(match.output.2)
        }
    }

    private func storeText() throws -> String {
        // From the source, as the widget guard (point 63): the Simulator reads the Mac's files.
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("docs/appstore/whats-new.md")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test func whatToTestUsesTheAppsNames() throws {
        let file = try storeText()
        let swedish = Self.whatToTest("svenska", in: file), english = Self.whatToTest("English", in: file)
        #expect(swedish.count > 400 && english.count > 400) // the file was read
        for name in Self.names {
            #expect(swedish.contains(name.swedish), "\(name.swedish) is no longer in the text: take it off the list")
            #expect(english.contains(name.english), "\(name.english) is no longer in the text: take it off the list")
            let inApp = AppLanguage.en.bundle.localizedString(forKey: name.swedish, value: "(missing)", table: nil)
            #expect(inApp == name.english || (inApp != "(missing)" && K33HelpNamesTests.otherBrackets[name.swedish] == name.english),
                    "\(name.swedish) (\(name.english)), in the app \(inApp)")
        }
        #expect(Self.unknown(in: swedish, names: Self.names.map(\.swedish)) == [])
        #expect(Self.unknown(in: english, names: Self.names.map(\.english)) == [])
    }

    @Test func aNameTheAppDoesNotHaveIsFound() {
        #expect(Self.unknown(in: "1. Skriv en text, tryck Spela nu och\nlyssna. Prova Fota.", names: ["Fota"]) == ["Spela"])
        #expect(Self.unknown(in: "Tap Snap, then\nPlay now.", names: ["Snap"]) == ["Play"])
    }
}
