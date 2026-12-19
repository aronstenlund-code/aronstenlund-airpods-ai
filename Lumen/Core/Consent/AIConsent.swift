import Foundation
import Observation

/// A183 (D299, App Store 5.1.2(i)): the user's yes or no to sending content to third-party AI outside the listening
/// modes: the text that ElevenLabs reads aloud, and the text or photo that Claude from Anthropic writes from,
/// summarizes or makes exam questions of. The listening modes have their own consent (`ConsentStore`).
///
/// The answer is saved on the phone and can be changed in Inställningar. Without a yes nothing of the kind is sent:
/// `permits` is asked before every such call, and what the phone can do by itself (own recordings, video sound, the
/// phone's own voice and model) goes on working.
@MainActor
@Observable
final class AIConsent {
    enum Answer: String, Sendable {
        case yes
        case no
    }

    /// What is about to be sent, for the sheet's words.
    enum Use: String, Sendable, CaseIterable {
        /// A text to be read aloud (ElevenLabs).
        case voice
        /// Skriv åt mig, Sammanfatta, Komprimera (Anthropic).
        case write
        case summarize
        case compress
        /// Nytt prov from photos, text or documents, and photographed pages read in Säg (Anthropic).
        case newExam
        /// D308: a question in the help chat, "Fråga om EarMind" (Anthropic).
        case help
        /// D308: Mina svar: a suggested answer, a recorded answer made into one, the spelling check (Anthropic).
        case myAnswers
    }

    static let answerKey = "consent.ai.answer"
    static let dateKey = "consent.ai.answeredAt"

    /// Whether the app asks at all. It was off until the sheet was in the app: with the block on and no way to say
    /// yes, everything that needs the server would stop. A184 (Angela Fable) turned it on in the same change as the
    /// sheet (`AIDisclosureDesk`); the tests run with it on.
    nonisolated static let isRequiredInApp = true

    private(set) var answer: Answer?
    private(set) var answeredAt: Date?
    let isRequired: Bool

    /// The sheet (A184): shows what is sent and to whom, and comes back with Ja (true) or Inte nu (false). Nil: no
    /// way to ask, so what is not allowed stays unsent.
    @ObservationIgnored var asker: (@MainActor (Use) async -> Bool)?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: @Sendable () -> Date
    /// One question at a time: a second call while the sheet is up waits for the same answer.
    @ObservationIgnored private var asking: Task<Bool, Never>?

    init(defaults: UserDefaults = .standard, isRequired: Bool = AIConsent.isRequiredInApp,
         now: @escaping @Sendable () -> Date = { Date() }) {
        self.defaults = defaults
        self.isRequired = isRequired
        self.now = now
        self.answer = defaults.string(forKey: Self.answerKey).flatMap(Answer.init(rawValue:))
        self.answeredAt = defaults.object(forKey: Self.dateKey) as? Date
    }

    /// May content be sent now, without asking.
    var allows: Bool { !isRequired || answer == .yes }

    /// A yes is saved (what the switch in Inställningar shows).
    var isGranted: Bool { answer == .yes }
    /// The next thing that would be sent is asked about first: no yes, and the block is on.
    var wouldAsk: Bool { !allows }

    func grant() { set(.yes) }
    func revoke() { set(.no) }

    /// Ja or Inte nu on the sheet, and the switch in Inställningar.
    func set(_ answer: Answer) {
        self.answer = answer
        answeredAt = now()
        defaults.set(answer.rawValue, forKey: Self.answerKey)
        defaults.set(answeredAt, forKey: Self.dateKey)
        Log.repetition.info("Third-party AI: \(answer.rawValue, privacy: .public)")
    }

    /// The block before every call that sends content to third-party AI. True: it may be sent. `asks`: the user
    /// asked for this just now (pressed Spela, Skriv åt mig …), so the question may be put when there is no yes;
    /// work in the background passes false and never opens a sheet.
    func permits(_ use: Use, asks: Bool = true) async -> Bool {
        if allows { return true }
        guard asks, let asker else { return false }
        if let asking { return await asking.value }
        let task = Task { @MainActor in await asker(use) }
        asking = task
        let yes = await task.value
        asking = nil
        set(yes ? .yes : .no)
        return yes
    }
}

/// The words. Kelly's sheet is in `docs/design/upplysning-ai-och-mikrofon.md`; this is the line where something
/// could not be done without the yes and the phone has no way of its own.
enum AIConsentText {
    /// D308: the help chat's line in the place of an answer.
    static var helpNeedsYes: String { String(localized: "Svaret görs av en AI-tjänst och behöver ditt ja. Slå på det i Inställningar › Integritet och samtycke.") }
    static var needsYes: String {
        String(localized: "Det här görs av en AI-tjänst och behöver ditt ja. Slå på det i Inställningar › Integritet och samtycke. Du kan spela in själv och bifoga video utan det.")
    }
}
