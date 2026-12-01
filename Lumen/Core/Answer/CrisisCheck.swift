import Foundation
import NaturalLanguage

/// A175 (D286, Kevin K129): the server's crisis layer as a file the app carries. The words, the order they are tried
/// in and the support answers are the server's own; a test on each side runs the file's cases, so the two cannot
/// drift apart. The app only uses it where the server cannot be asked: before the phone's own model writes or
/// summarizes (`SayWriter`).
struct CrisisFile: Decodable, Sendable {
    struct Step: Decodable, Sendable {
        var pattern: String
        var replace: String
    }

    struct Lines: Decodable, Sendable {
        var sv: String
        var en: String

        func line(english: Bool) -> String { english ? en : sv }
    }

    struct Texts: Decodable, Sendable {
        var own: Lines
        var other: Lines

        enum CodingKeys: String, CodingKey {
            case own = "self"
            case other
        }
    }

    /// What the phone's own model is told when it writes or summarizes: the server's rules, in short.
    struct Rules: Decodable, Sendable {
        var write: Lines
        var summarize: Lines
    }

    struct Case: Decodable, Sendable {
        var text: String
        /// "strong", "weak" or nil.
        var level: String?
        /// "self" or "other", for a hit.
        var who: String?
    }

    var version: Int
    /// After lower-casing, in order: the spoken forms and the punctuation.
    var normalize: [Step]
    /// Everyday sentences taken out first.
    var plain: String?
    /// Everyday readings taken out before the strong words are looked for.
    var except: String?
    var strong: String
    /// A first-person word and a word of risk together are a weak hit.
    var first: String?
    var risk: String?
    var weak: [String]
    var aboutOther: String?
    var texts: Texts
    var rules: Rules?
    var cases: [Case]?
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
        let plain: NSRegularExpression?
        let except: NSRegularExpression?
        let strong: NSRegularExpression
        let first: NSRegularExpression?
        let risk: NSRegularExpression?
        let weak: [NSRegularExpression]
        let aboutOther: NSRegularExpression?

        init(_ file: CrisisFile) throws {
            func make(_ source: String) throws -> NSRegularExpression {
                try NSRegularExpression(pattern: source, options: [.caseInsensitive])
            }
            steps = try file.normalize.map { (try make($0.pattern), $0.replace) }
            plain = try file.plain.map(make)
            except = try file.except.map(make)
            strong = try make(file.strong)
            first = try file.first.map(make)
            risk = try file.risk.map(make)
            weak = try file.weak.map(make)
            aboutOther = try file.aboutOther.map(make)
        }
    }

    /// Nil when the file cannot be read or one of its words is not a pattern this phone understands. Then nothing is
    /// checked, and so nothing is written on the phone.
    init?(data: Data) {
        guard let file = try? JSONDecoder().decode(CrisisFile.self, from: data), let patterns = try? Patterns(file) else {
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
        var out = text.lowercased()
        for (pattern, replace) in patterns.steps { out = Self.replacing(pattern, in: out, with: replace) }
        return Self.oneSpace(out)
    }

    /// As the server's `crisisLevel`: the everyday sentences are taken out, then a clear sign is strong, and a sign
    /// that needs a second look is weak.
    func level(_ text: String) -> Level? {
        var whole = normalize(text)
        if let plain = patterns.plain { whole = Self.oneSpace(Self.replacing(plain, in: whole, with: " ")) }
        guard !whole.isEmpty else { return nil }
        let rest = patterns.except.map { Self.replacing($0, in: whole, with: " ") } ?? whole
        if Self.matches(patterns.strong, rest) { return .strong }
        if let first = patterns.first, let risk = patterns.risk, Self.matches(first, rest), Self.matches(risk, rest) { return .weak }
        if patterns.weak.contains(where: { Self.matches($0, rest) }) { return .weak }
        // A strong word that only an everyday reading explains: a second look decides, never the words alone.
        return Self.matches(patterns.strong, whole) ? .weak : nil
    }

    /// "min kompis säger att han inte vill leva": about someone else, so the answer is how to help.
    func isAboutOther(_ text: String) -> Bool {
        patterns.aboutOther.map { Self.matches($0, text) } ?? false
    }

    /// The support answer, the server's own words. In English when the app or the text is in English (as the server).
    func support(for text: String, appLanguage: String) -> String {
        let english = appLanguage.hasPrefix("en") || Self.isEnglish(text)
        return (isAboutOther(text) ? file.texts.other : file.texts.own).line(english: english)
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

    private static func oneSpace(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
