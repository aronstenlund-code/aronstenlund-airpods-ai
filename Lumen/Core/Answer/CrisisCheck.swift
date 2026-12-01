import Foundation
import NaturalLanguage

/// A175 (D286, Kevin K129): the server's crisis layer and its rules for writing and summarizing, as the file the app
/// carries (`shared/crisis-v1.json`, generated from the server's code and never changed by hand). The words, the order
/// they are tried in and the support answers are the server's own; a test on each side reads the same file, so the
/// two cannot drift apart. The app only uses it where the server cannot be asked: before the phone's own model
/// writes or summarizes (`SayWriter`).
struct CrisisFile: Decodable, Sendable {
    struct Step: Decodable, Sendable {
        var pattern: String
        var replace: String
    }

    struct Pattern: Decodable, Sendable {
        var pattern: String
        var caseInsensitive: Bool?
    }

    struct Normalize: Decodable, Sendable {
        var lowercaseFirst: Bool?
        /// In order; every step replaces all its matches.
        var steps: [Step]
    }

    struct Patterns: Decodable, Sendable {
        var strong: Pattern
        /// Everyday readings taken out before the strong words are looked for.
        var except: Pattern
        /// Everyday sentences taken out first.
        var plain: Pattern
        /// A first-person word and a word of risk together are a weak hit.
        var firstPerson: Pattern
        var risk: Pattern
        var methodQuestion: Pattern
        var farewell: Pattern
        var weakMore: Pattern
        var weakExtra: Pattern
        var aboutOther: Pattern
    }

    /// The support answer to the one who said it, and to someone telling about another.
    struct Voices: Decodable, Sendable {
        var own: String
        var other: String

        enum CodingKeys: String, CodingKey {
            case own = "self"
            case other
        }
    }

    struct Support: Decodable, Sendable {
        var sv: Voices
        var en: Voices
    }

    struct Crisis: Decodable, Sendable {
        var normalize: Normalize
        var patterns: Patterns
        var support: Support
    }

    /// What the phone's own model is told when it writes or summarizes: the server's own prompt and message.
    struct Rules: Decodable, Sendable {
        var systemPrompt: String
        /// The message, with `{topic}` or `{text}` where the user's words go.
        var user: String
    }

    var version: Int
    var crisis: Crisis
    var write: Rules
    var summarize: Rules
}

/// The crisis check on the phone. Strong: the support answer at once. Weak: the server asks a model; the phone cannot,
/// so nothing is written (D285 B: a check that cannot be made is the same as a model that is down).
struct CrisisCheck: Sendable {
    enum Level: String, Sendable {
        case strong
        case weak
    }

    let file: CrisisFile
    private let patterns: Patterns

    /// The compiled words. `NSRegularExpression` is immutable and safe to use from any thread.
    private final class Patterns: @unchecked Sendable {
        let steps: [(NSRegularExpression, String)]
        let plain: NSRegularExpression
        let except: NSRegularExpression
        let strong: NSRegularExpression
        let first: NSRegularExpression
        let risk: NSRegularExpression
        let weak: [NSRegularExpression]
        let aboutOther: NSRegularExpression

        init(_ file: CrisisFile) throws {
            func make(_ one: CrisisFile.Pattern) throws -> NSRegularExpression {
                try NSRegularExpression(pattern: one.pattern, options: one.caseInsensitive == true ? [.caseInsensitive] : [])
            }
            // The steps run on text that is already in lower case (the server runs them with no "i" flag).
            steps = try file.crisis.normalize.steps.map { (try NSRegularExpression(pattern: $0.pattern), $0.replace) }
            let patterns = file.crisis.patterns
            plain = try make(patterns.plain)
            except = try make(patterns.except)
            strong = try make(patterns.strong)
            first = try make(patterns.firstPerson)
            risk = try make(patterns.risk)
            weak = try [patterns.methodQuestion, patterns.farewell, patterns.weakMore, patterns.weakExtra].map(make)
            aboutOther = try make(patterns.aboutOther)
        }
    }

    /// Nil when the file cannot be read or one of its words is not a pattern this phone understands. Then nothing is
    /// checked, and so nothing is written on the phone.
    init?(data: Data) {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase // the file's keys are the server's: `case_insensitive`
        guard let file = try? decoder.decode(CrisisFile.self, from: data), let patterns = try? Patterns(file) else {
            return nil
        }
        self.file = file
        self.patterns = patterns
    }

    static let fileName = "crisis-v1"

    /// The file the app carries; nil when it is not in the app.
    static let bundled: CrisisCheck? = {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: "json"), let data = try? Data(contentsOf: url) else {
            return nil
        }
        return CrisisCheck(data: data)
    }()

    // MARK: The check

    func normalize(_ text: String) -> String {
        var out = file.crisis.normalize.lowercaseFirst == false ? text : text.lowercased()
        for (pattern, replace) in patterns.steps { out = Self.replacing(pattern, in: out, with: replace) }
        return out
    }

    /// As the server's `crisisLevel`: the everyday sentences are taken out, then a clear sign is strong, and a sign
    /// that needs a second look is weak.
    func level(_ text: String) -> Level? {
        let whole = Self.oneSpace(Self.replacing(patterns.plain, in: normalize(text), with: " "))
        guard !whole.isEmpty else { return nil }
        let rest = Self.replacing(patterns.except, in: whole, with: " ")
        if Self.matches(patterns.strong, rest) { return .strong }
        if Self.matches(patterns.first, rest), Self.matches(patterns.risk, rest) { return .weak }
        if patterns.weak.contains(where: { Self.matches($0, rest) }) { return .weak }
        // A strong word that only an everyday reading explains: a second look decides, never the words alone.
        return Self.matches(patterns.strong, whole) ? .weak : nil
    }

    /// "min kompis säger att han inte vill leva": about someone else, so the answer is how to help.
    func isAboutOther(_ text: String) -> Bool {
        Self.matches(patterns.aboutOther, text)
    }

    /// The support answer, the server's own words. In English when the app or the text is in English (as the server).
    func support(for text: String, appLanguage: String) -> String {
        let voices = appLanguage.hasPrefix("en") || Self.isEnglish(text) ? file.crisis.support.en : file.crisis.support.sv
        return isAboutOther(text) ? voices.other : voices.own
    }

    static func isEnglish(_ text: String) -> Bool {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.swedish, .english]
        recognizer.processString(text)
        return recognizer.dominantLanguage == .english
    }

    // MARK: Patterns

    private static func matches(_ pattern: NSRegularExpression, _ text: String) -> Bool {
        pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    private static func replacing(_ pattern: NSRegularExpression, in text: String, with template: String) -> String {
        pattern.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }

    /// As the server after the everyday sentences are taken out: runs of spaces are one, and none at the ends.
    private static func oneSpace(_ text: String) -> String {
        text.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
    }

    // MARK: What the phone's model is asked

    /// The server's message for write, with the topic in it. `<` and `>` in the user's words are taken out, so they
    /// cannot close the tag they stand in.
    func writeMessage(topic: String, appLanguage: String) -> String {
        file.write.user
            .replacingOccurrences(of: "{topic}", with: Self.plain(topic))
            .replacingOccurrences(of: "{English|Swedish}", with: appLanguage.hasPrefix("en") ? "English" : "Swedish")
    }

    func summarizeMessage(text: String) -> String {
        file.summarize.user.replacingOccurrences(of: "{text}", with: Self.plain(text))
    }

    private static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "<", with: " ").replacingOccurrences(of: ">", with: " ")
    }
}
