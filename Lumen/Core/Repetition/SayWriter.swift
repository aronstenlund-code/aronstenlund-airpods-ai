import Foundation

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

@MainActor
final class SayWriter {
    /// Kevin (K126): the subject is at most 500 characters.
    static let maxTopic = 500

    enum Written: Equatable, Sendable {
        case wrote(String)
        /// Nothing was written; one line says why.
        case failed(String)
    }

    private let server: any TextWriting
    private let phone: any OnDeviceModel
    private let language: @MainActor () -> String

    init(server: any TextWriting, phone: any OnDeviceModel,
         language: @escaping @MainActor () -> String = { AppLanguage.current.code }) {
        self.server = server
        self.phone = phone
        self.language = language
    }

    /// A text about `topic`. Only the server's model writes: a text to study from must not come from a small model
    /// that makes up facts, so the phone's own model is not asked here.
    func write(about topic: String) async -> Written {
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
        case .failure:
            return .failed(SayStartText.writeFailed)
        }
    }

    static func summaryInstructions(_ language: String) -> String {
        language == "sv"
            ? "Du sammanfattar en text till det viktigaste att höra, högst en tredjedel så lång. Använd bara det som står i "
                + "texten: lägg inte till fakta. Ge bara sammanfattningen, utan inledning. Svara på textens språk."
            : "You summarize a text to what matters most to hear, at most a third as long. Use only what the text says: "
                + "add no facts. Give only the summary, with no introduction. Answer in the text's language."
    }

    /// The text made shorter with what matters most. The server's model first; when the server cannot (its model is
    /// down, it does not have the action, no network), the phone's own model if it is there (as Komprimera, D258):
    /// a summary takes only what the text already says. Only a text that really is shorter goes into the field.
    func summarize(_ text: String) async -> SayCompressor.Outcome {
        let original = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch await server.summarize(original) {
        case .success(let shorter):
            return SayCompressor.checked(shorter, against: original, by: .server)
        case .failure(.refused(let message)):
            return .failed(message)
        case .failure(let why):
            let code = language()
            if phone.isAvailable(for: code),
               let shorter = try? await phone.respond(to: original, instructions: Self.summaryInstructions(code)) {
                Log.repetition.info("Summarize: the phone's model made the summary (the server could not)")
                return SayCompressor.checked(shorter, against: original, by: .phone)
            }
            return .failed(why == .offline ? NetworkStatus.noNetworkLine : SayStartText.summarizeFailed)
        }
    }
}
