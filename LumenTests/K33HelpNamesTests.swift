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
        "Börja vid del 2", // "Börja vid del %lld": `theHelpNamesEveryWidget…` and P55To59 look at it
        "Starta EarMind", "EarMind lyssnar", // the controls' own catalog: `theHelpNamesEveryWidget`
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

    /// Point 63: everything the widget extension offers, and its name in the help. The live activity has no name; the
    /// help says that the listening is shown on the lock screen.
    static let widgets: [String: (help: String, english: String)] = [
        "PracticeWidget": ("Fortsätt öva", "Keep practicing"),
        "StartListeningControl": ("Starta EarMind", "Start EarMind"),
        "ListeningControl": ("EarMind lyssnar", "EarMind listening"),
        "ListeningLiveActivity": ("Pausa", "Pause"),
    ]

    /// D373: in the code but not offered, and so not in the help either.
    static let hiddenWidgets = ["ExamWidget": "Nästa prov"]

    /// The names in the extension's bundle: "PracticeWidget() // A170" → PracticeWidget.
    static func bundled(in source: String) -> [String] {
        guard let start = source.range(of: ": WidgetBundle {"), let end = source.range(of: "\n}", range: start.upperBound..<source.endIndex)
        else { return [] }
        return source[start.upperBound..<end.lowerBound].matches(of: /(?m)^\s+(\w+)\(\)/).map { String($0.output.1) }
    }

    @Test func theHelpNamesEveryWidget() throws {
        // The source as it was compiled: the Simulator reads the Mac's files (Xcode copies no .swift as a resource).
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("LumenControls/LumenControls.swift")
        let offered = Self.bundled(in: try String(contentsOf: url, encoding: .utf8))
        #expect(offered.count >= 4) // the file was read
        #expect(Set(offered) == Set(Self.widgets.keys)) // a new widget is written in the help, and here
        let text = try help()
        for name in offered {
            guard let widget = Self.widgets[name] else { continue }
            #expect(text.contains("**\(widget.help)** (\(widget.english))"), "\(name) is not in the help")
        }
        for (name, title) in Self.hiddenWidgets {
            #expect(!offered.contains(name) && !text.contains("**\(title)**"), "\(name) is hidden (D373)")
        }
        // The controls' Swedish names, from the extension's own table.
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let table = plugIns.appendingPathComponent("LumenControls.appex/sv.lproj/Localizable.strings")
        let swedish = try #require(try PropertyListSerialization.propertyList(from: Data(contentsOf: table), format: nil) as? [String: Any])
        #expect(swedish["Start EarMind"] as? String == "Starta EarMind")
        #expect(swedish["EarMind listening"] as? String == "EarMind lyssnar")
        // Point 68: the action's name in the help is the app's.
        #expect(String(localized: "Börja vid del \(2)") == "Börja vid del 2" && text.contains("**Börja vid del 2** (Start at part 2)"))
    }

    /// Point 18 (D375, Aron): "svar på A-nivå", never "A-svar", in the app and in the help.
    @Test func theAnswerIsCalledAnAnswerOnALevel() throws {
        let text = try help()
        #expect(text.contains("1 tryck = det långa svaret på A-nivå. 2 tryck = det korta svaret på A-nivå, en till två meningar."))
        #expect(!text.localizedCaseInsensitiveContains("A-svar"))
        let path = try #require(Bundle.main.path(forResource: "sv", ofType: "lproj"))
        let data = try Data(contentsOf: URL(fileURLWithPath: path).appendingPathComponent("Localizable.strings"))
        let table = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(table.count > 1_000) // the app's own table was read
        #expect(table.values.compactMap { $0 as? String }.filter { $0.localizedCaseInsensitiveContains("A-svar") } == [])
        #expect(Self.english("Tryck 1 gång för svaret på A-nivå.") == "Press once for the long answer.")
        #expect(Self.english("Tryck 2 gånger för ett kort svar på A-nivå, en till två meningar.") == "Press twice for the short answer, one to two sentences.")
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
