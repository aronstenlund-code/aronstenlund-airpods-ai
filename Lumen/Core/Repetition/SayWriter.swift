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

/// D286 (Kelly Ke102, `docs/design/sag-enkelt.md` §10): the line under the field when the phone's own model wrote or
/// summarized. The same place and style as "Skrivet åt dig. Ändra om du vill."; only the words differ.
enum SayPhoneWriterText {
    static var written: String { String(localized: "Skrivet med telefonens egen modell. Ändra om du vill.") }
    static var summarized: String { String(localized: "Sammanfattat med telefonens egen modell. Ändra om du vill.") }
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
    /// The release review (2026-12-09): read at the first use, not when the app starts. The file's words are a
    /// dozen patterns to compile, and the writer is made on the way to the first screen.
    @ObservationIgnored private lazy var crisis: CrisisCheck? = loadCrisis()
    @ObservationIgnored private let loadCrisis: () -> CrisisCheck?
    @ObservationIgnored private let language: @MainActor () -> String

    /// D286: the line after a Skriv åt mig or a Sammanfatta that the phone's own model made ("Skrivet med telefonens
    /// egen modell. Ändra om du vill."); nil when the server made it, when nothing was made, and when the answer is
    /// the support answer.
    private(set) var note: String?

    init(server: any TextWriting, phone: any OnDeviceModel,
         crisis: @autoclosure @escaping () -> CrisisCheck? = CrisisCheck.bundled,
         language: @escaping @MainActor () -> String = { AppLanguage.current.code }) {
        self.server = server
        self.phone = phone
        self.loadCrisis = crisis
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
        case .failure(.notAllowed):
            // A183 (D299): no yes to third-party AI, so nothing was sent. The phone's own model writes if it can.
            return await writeOnPhone(about: asked, otherwise: AIConsentText.needsYes)
        case .failure:
            return .failed(SayStartText.writeFailed)
        }
    }

    /// D286: the server's crisis layer, run on the phone before its own model writes anything. A strong hit: the
    /// support answer. A weak hit: the server's second look, taken by the phone's model with the server's own
    /// question; "nej" and the writing goes on, anything else is the support answer, and a look that cannot be taken
    /// writes nothing (D285 B).
    private enum Safety {
        case clear
        case support(String)
        case unchecked
    }

    private func safety(of text: String, with crisis: CrisisCheck, language code: String) async -> Safety {
        switch crisis.level(text) {
        case nil:
            return .clear
        case .strong:
            return .support(crisis.support(for: text, appLanguage: code))
        case .weak:
            guard phone.isAvailable(for: code),
                  let reply = try? await phone.respond(to: crisis.checkMessage(text), instructions: crisis.file.crisis.check.systemPrompt) else {
                return .unchecked
            }
            return CrisisCheck.isCrisis(reply: reply) ? .support(crisis.support(for: text, appLanguage: code)) : .clear
        }
    }

    /// D286: the phone's own model writes, once, after the crisis layer. A hit gives the server's support answer and
    /// no script. Without the file, or without a model for the language, the line is today's.
    private func writeOnPhone(about topic: String, otherwise line: String = SayStartText.writeFailed) async -> Written {
        let code = language()
        guard let crisis = self.crisis else { return .failed(line) }
        switch await safety(of: topic, with: crisis, language: code) {
        case .support(let answer):
            Log.repetition.info("Write: the support answer, from the phone's own check (no text is written)")
            return .wrote(answer)
        case .unchecked:
            return .failed(line)
        case .clear:
            break
        }
        // The server's own rules (K129): its prompt as the instructions, its message with the topic and the language.
        guard phone.isAvailable(for: code),
              let reply = try? await phone.respond(to: crisis.writeMessage(topic: topic, appLanguage: code),
                                                   instructions: crisis.file.write.systemPrompt) else {
            return .failed(line)
        }
        // The model's own mark for what the words do not catch (as on the server, K127).
        if reply.contains(Self.crisisMark) { return .wrote(crisis.support(for: topic, appLanguage: code)) }
        let written = Self.cleaned(reply)
        guard !written.isEmpty else { return .failed(line) }
        Log.repetition.info("Write: the phone's model wrote the text (the server's model was not asked or is down)")
        note = SayPhoneWriterText.written
        return .wrote(String(written.prefix(SaidText.maxChars)))
    }

    static let crisisMark = "[[KRIS]]"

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
    /// D286: before the phone's model is asked, the crisis layer is run on the text. A hit gives the support answer
    /// as the line and the text stays; without the file, or when the second look cannot be taken, the phone does not
    /// summarize.
    func summarize(_ text: String) async -> SayCompressor.Outcome {
        note = nil
        let original = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch await server.summarize(original) {
        case .success(let shorter):
            return SayCompressor.checked(shorter, against: original, by: .server)
        case .failure(.refused(let message)):
            return .failed(message)
        case .failure(let why):
            let failed = SayCompressor.Outcome.failed(why == .offline ? NetworkStatus.noNetworkLine
                : why == .notAllowed ? AIConsentText.needsYes : SayStartText.summarizeFailed) // A183: no yes, no model
            let code = language()
            guard let crisis = self.crisis else { return failed }
            switch await safety(of: original, with: crisis, language: code) {
            case .support(let answer):
                Log.repetition.info("Summarize: the support answer, from the phone's own check (no summary is made)")
                return .failed(answer)
            case .unchecked:
                return failed
            case .clear:
                break
            }
            guard phone.isAvailable(for: code),
                  let reply = try? await phone.respond(to: crisis.summarizeMessage(text: original),
                                                       instructions: crisis.file.summarize.systemPrompt) else {
                return failed
            }
            if reply.contains(Self.crisisMark) { return .failed(crisis.support(for: original, appLanguage: code)) }
            Log.repetition.info("Summarize: the phone's model made the summary (the server could not)")
            let outcome = SayCompressor.checked(Self.cleaned(reply), against: original, by: .phone)
            if case .shortened = outcome { note = SayPhoneWriterText.summarized }
            return outcome
        }
    }
}
