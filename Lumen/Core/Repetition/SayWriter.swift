import Foundation
import Observation

// A173 (D280, Ke99 §2a; the server's part is Kevin's K126): "Skriv åt mig" writes a short text to listen to from a
// subject, and "Sammanfatta" makes a pasted text shorter with what matters most. So one never has to record
// anything oneself. The text is put in the field, where it can be changed; nothing plays until Spela.

/// What writes and summarizes on the server. The tests use a pretend one.
@MainActor
protocol TextWriting: AnyObject {
    func write(about topic: String) async -> Result<String, ShortenFailure>
    func summarize(_ text: String) async -> Result<String, ShortenFailure>
}

/// `POST /exam {"action": "write", "topic"}` and `{"action": "summarize", "text"}` → `{"text"}` (K126, deployed 2026-11-30; no credits are counted for the text, the sound costs when it is read). Same limits
/// and answers as compress: the server's own words when the credits do not cover it, `provider_*` when its model is
/// down, 400 until the action is there.
extension TextShortenClient: TextWriting {
    func write(about topic: String) async -> Result<String, ShortenFailure> {
        await ask("write", ["topic": String(topic.prefix(SayWriter.maxTopic))])
    }

    func summarize(_ text: String) async -> Result<String, ShortenFailure> {
        await ask("summarize", ["text": String(text.prefix(Self.maxChars))])
    }
}

/// The mock mode (the Simulator tests and pictures, Debug only): no server and no model.
@MainActor
final class MockTextWriter: TextWriting {
    func write(about topic: String) async -> Result<String, ShortenFailure> { .success(Self.text(about: topic)) }
    func summarize(_ text: String) async -> Result<String, ShortenFailure> { .success(MockTextShortener.firstHalf(text)) }

    /// The subject as a heading and two lines under it, so the way through the app can be seen.
    static func text(about topic: String) -> String { "\(topic)\n\(topic) – 1.\n\(topic) – 2." }
}

/// D286 (Kelly Ke102): the words when the phone's own model wrote or summarized.
enum SayPhoneWriterText {
    static var byPhone: String { String(localized: "Skrivet med telefonens egen modell") }
}

@MainActor
@Observable
final class SayWriter {
    /// Kevin (K126): the subject is at most 500 characters.
    static let maxTopic = 500

    enum Written: Equatable, Sendable {
        case wrote(String)
        /// Nothing was written; one line says why.
        case failed(String)
    }

    @ObservationIgnored private let server: any TextWriting
    @ObservationIgnored private let phone: any OnDeviceModel
    /// D286 (K129): the server's crisis layer as the app carries it. Nil: nothing can be checked, so the phone's own
    /// model neither writes nor summarizes.
    @ObservationIgnored private let crisis: CrisisCheck?
    @ObservationIgnored private let language: @MainActor () -> String

    /// D286: "Skrivet med telefonens egen modell" after a Skriv åt mig or a Sammanfatta that the phone's own model
    /// made; nil when the server made it, when nothing was made, and when the answer is the support answer.
    private(set) var note: String?

    init(server: any TextWriting, phone: any OnDeviceModel, crisis: CrisisCheck? = CrisisCheck.bundled,
         language: @escaping @MainActor () -> String = { AppLanguage.current.code }) {
        self.server = server
        self.phone = phone
        self.crisis = crisis
        self.language = language
    }

    /// The text was changed or played: the line about who wrote it is not said any more.
    func clearNote() { note = nil }

    /// A text about `topic`. The server's model writes. When its model is down (503 `provider_*`), the phone's own
    /// model writes instead, once (D286): no credits, and nothing is sent anywhere.
    func write(about topic: String) async -> Written {
        note = nil
        let asked = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !asked.isEmpty else { return .failed(SayStartText.writeFailed) }
        switch await server.write(about: asked) {
        case .success(let text):
            let written = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return written.isEmpty ? .failed(SayStartText.writeFailed) : .wrote(String(written.prefix(SaidText.maxChars)))
        case .failure(.refused(let message)):
            return .failed(message)
        case .failure(.offline):
            return .failed(NetworkStatus.noNetworkLine)
        case .failure(.modelDown):
            return await writeOnPhone(about: asked)
        case .failure:
            return .failed(SayStartText.writeFailed)
        }
    }

    /// D286: the phone's own model writes. The crisis check comes first, as on the server: a strong hit gives the
    /// server's support answer and no script; a weak hit needs a second look that the phone cannot take, so nothing
    /// is written (D285 B). Without the check, or without a model for the language, the line is today's.
    private func writeOnPhone(about topic: String) async -> Written {
        let code = language()
        guard let crisis else { return .failed(SayStartText.writeFailed) }
        switch crisis.level(topic) {
        case .strong:
            Log.repetition.info("Write: the support answer, from the phone's own check (no text is written)")
            return .wrote(crisis.support(for: topic, appLanguage: code))
        case .weak:
            return .failed(SayStartText.writeFailed)
        case nil:
            break
        }
        guard phone.isAvailable(for: code),
              let reply = try? await phone.respond(to: topic, instructions: Self.writeInstructions(code, from: crisis.file)) else {
            return .failed(SayStartText.writeFailed)
        }
        // The model's own mark for what the words do not catch (as on the server, K127).
        if reply.contains(Self.crisisMark) { return .wrote(crisis.support(for: topic, appLanguage: code)) }
        let written = Self.cleaned(reply)
        guard !written.isEmpty else { return .failed(SayStartText.writeFailed) }
        Log.repetition.info("Write: the phone's model wrote the text (the server's model is down)")
        note = SayPhoneWriterText.byPhone
        return .wrote(String(written.prefix(SaidText.maxChars)))
    }

    static let crisisMark = "[[KRIS]]"

    /// What the phone's model is told when it writes: the server's rules from the file (K129), else these.
    static func writeInstructions(_ language: String, from file: CrisisFile? = nil) -> String {
        if let rules = file?.rules { return rules.write.line(english: language != "sv") }
        return language == "sv"
            ? "Du skriver en kort text som en elev ska höra uppläst. Du får ett ämne, en fråga eller en önskan. Skriv 150 till "
                + "250 ord om det, i hela meningar att lyssna på: inga rubriker, listor eller tecken. Skriv bara det du är säker "
                + "på och hitta inte på fakta, namn eller årtal. Ge bara texten, utan inledning. Svara på svenska. Handlar "
                + "ämnet om att skada sig själv eller någon annan, svara bara \(crisisMark)."
            : "You write a short text that a student will hear read aloud. You get a subject, a question or a request. Write "
                + "150 to 250 words about it, in whole sentences for listening: no headings, lists or symbols. Write only what "
                + "you are sure of and make up no facts, names or years. Give only the text, with no introduction. Answer in "
                + "English. If the subject is about hurting oneself or someone else, answer only \(crisisMark)."
    }

    static func summaryInstructions(_ language: String, from file: CrisisFile? = nil) -> String {
        if let rules = file?.rules { return rules.summarize.line(english: language != "sv") }
        return language == "sv"
            ? "Du sammanfattar en text till det viktigaste att höra, högst en tredjedel så lång. Använd bara det som står i "
                + "texten: lägg inte till fakta. Ge bara sammanfattningen, utan inledning. Svara på textens språk."
            : "You summarize a text to what matters most to hear, at most a third as long. Use only what the text says: "
                + "add no facts. Give only the summary, with no introduction. Answer in the text's language."
    }

    /// The model's text without a lead-in line ("Här är …:"), markdown or wrapping quotes (as the server's K120).
    static func cleaned(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let lead = text.range(of: #"^(?:här är|here is|here's|sammanfattning|summary)[^\n]*:\s*"#,
                                 options: [.regularExpression, .caseInsensitive]) {
            text.removeSubrange(lead)
        }
        text = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "__", with: "")
        text = text.replacingOccurrences(of: #"(?m)^#+\s*"#, with: "", options: .regularExpression)
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let quotes: Set<Character> = ["\"", "“", "”", "„", "«", "»", "'"]
        if text.count > 1, let first = text.first, let last = text.last, quotes.contains(first), quotes.contains(last) {
            text = String(text.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    /// The text made shorter with what matters most. The server's model first; when the server cannot (its model is
    /// down, it does not have the action, no network), the phone's own model if it is there (as Komprimera, D258):
    /// a summary takes only what the text already says. Only a text that really is shorter goes into the field.
    /// D286: before the phone's model is asked, the crisis check is run on the text. A strong hit gives the support
    /// answer as the line and the text stays; a weak hit, or no check, and the phone does not summarize.
    func summarize(_ text: String) async -> SayCompressor.Outcome {
        note = nil
        let original = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch await server.summarize(original) {
        case .success(let shorter):
            return SayCompressor.checked(shorter, against: original, by: .server)
        case .failure(.refused(let message)):
            return .failed(message)
        case .failure(let why):
            let failed = SayCompressor.Outcome.failed(why == .offline ? NetworkStatus.noNetworkLine : SayStartText.summarizeFailed)
            let code = language()
            guard let crisis else { return failed }
            switch crisis.level(original) {
            case .strong:
                Log.repetition.info("Summarize: the support answer, from the phone's own check (no summary is made)")
                return .failed(crisis.support(for: original, appLanguage: code))
            case .weak:
                return failed
            case nil:
                break
            }
            guard phone.isAvailable(for: code),
                  let reply = try? await phone.respond(to: original, instructions: Self.summaryInstructions(code, from: crisis.file)) else {
                return failed
            }
            if reply.contains(Self.crisisMark) { return .failed(crisis.support(for: original, appLanguage: code)) }
            Log.repetition.info("Summarize: the phone's model made the summary (the server could not)")
            let outcome = SayCompressor.checked(Self.cleaned(reply), against: original, by: .phone)
            if case .shortened = outcome { note = SayPhoneWriterText.byPhone }
            return outcome
        }
    }
}
