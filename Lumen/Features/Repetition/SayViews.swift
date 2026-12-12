import AVFoundation
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// A115 (D203, Kelly Ke69 `docs/design/sag-i-airpods.md`): "Säg i AirPods", the free text at the top of Start. A dark,
// calm field in the system's monospaced type (Terminal and the Xcode console, not a hacker film), with how long and the
// tempo under it and **Spela**. What it counts as is said before anything is made (D205), and without credits the
// text is shown and nothing is counted (D200). It only ever plays with the reading player on the screen, which says
// "Spelar i AirPods" all the time; nothing is scheduled and nothing makes the app look like something else.

/// The words and colours of the field (Ke69 §3–§4).
@MainActor
enum SayText {
    static let field = Color(red: 0x10 / 255, green: 0x13 / 255, blue: 0x19 / 255)
    static let fieldDark = Color(red: 0x15 / 255, green: 0x18 / 255, blue: 0x1F / 255)
    static let ink = Color(red: 0xE7 / 255, green: 0xE9 / 255, blue: 0xEF / 255)
    static let accent = Color(red: 0x7F / 255, green: 0x9B / 255, blue: 0xFF / 255)
    /// A178 (Aron 2026-12-01: "man ser inte så tydligt"): solid colours on the dark card in the place of see-through
    /// ones. A raised surface for what can be pressed, its edge, and the text that is second to the main text
    /// (9:1 on the card; the see-through text it replaces was 7:1 and looked greyed out).
    static let raised = Color(red: 0x24 / 255, green: 0x29 / 255, blue: 0x36 / 255)
    static let edge = Color(red: 0x3A / 255, green: 0x41 / 255, blue: 0x52 / 255)
    static let dim = Color(red: 0xB8 / 255, green: 0xBD / 255, blue: 0xCA / 255)
    /// Kelly Ke104 (1): the surface of a chosen answer (with a 2 pt edge in the accent colour). Not filled.
    static let chosen = Color(red: 0x2A / 255, green: 0x33 / 255, blue: 0x50 / 255)
    /// A148: the fields' placeholders. 0.45 was 3.8:1 on the card ("Contrast failed" in the audit); 0.6 is 6:1 and
    /// still clearly lighter than a written text.
    static let promptOpacity = 0.6

    /// A124 (D210, Aron 2026-11-17): how long the text goes round: 10 min to 1 hour in steps of 5. It replaces
    /// "En gång" and 5/10/20. Spela plays at once; nothing starts later.
    static let repeats = Array(stride(from: 10, through: 60, by: 5))
    static let defaultRepeat = 10
    /// A stored value that is no longer on offer (0 = "En gång", 5) becomes the default.
    static func repeatMinutes(_ stored: Int) -> Int { repeats.contains(stored) ? stored : defaultRepeat }

    #if DEBUG
    /// The screenshots: a text already written in the field.
    static var stagedForScreenshots: String?
    /// A163: the field after Komprimera (the shorter text), for the screenshots.
    static var stagedCompressed: String?
    /// A130: the line after a refused Spela, for the screenshots.
    static var stagedRefusal: String?
    /// A132: the server's cost, for the screenshots (no server there).
    static var stagedCost: Int?
    /// A136: a style already written, and the voice sheet open, for the screenshots.
    static var stagedStyle: String?
    static var stagedVoicesSheet = false
    /// A140: the voice the server chose from the style, for the screenshots (no server there).
    static var stagedPicked: (voiceID: String, reason: String?)?
    /// A171: the phone's own voice reads (D270), for the screenshots.
    static var stagedPhoneVoice = false
    /// A173: the three choices as they are when the phone can play clips (A174), "Mer" unfolded, and the sheet of
    /// "Skriv åt mig", for the screenshots.
    static var stagedClips = false
    /// A173: one of the choices already opened (Spela in, Bifoga en video), for the screenshots.
    static var stagedChoice: SayChoice?
    /// A173 (D281): the band waits for its time ("Startar om 59 min"), for the screenshots (no silence is played).
    static var stagedLater = false
    /// D298 (Ke107 §4): the band comes by its reminder tomorrow at 07:00 ("Påminnelse i morgon 07:00"), for the screenshots.
    static var stagedReminder = false
    /// A177 (D287): a chosen time (07:00), and one of the wheels open ("time" or "length"), for the screenshots.
    static var stagedTime = false
    static var stagedWheel: String?
    static var stagedMore = false
    /// A184 (D299): the sheet about third-party AI up ("sheet"), for the screenshots.
    static var stagedAI: String?
    static var stagedTopic: String?
    /// A135: the button is "Försök igen" (with a staged line), for the screenshots.
    static var stagedRetry = false
    /// A144: Spela still waits (the spinner), for the screenshots of the 8 s line.
    static var stagedStarting = false
    /// Toby (T36): the line on the playing card while the first sound is waited for, for the screenshots.
    static var stagedWaitNote: String?
    /// A150: the card goes through its states by itself, for the recording of how it moves.
    static var stagedMotion = false
    /// A150 (Kelly Ke83): the player pulls itself down, for the recording.
    static var stagedFold = false
    /// A153: the keyboard is up, with the big field ("text") or the style field ("style") in focus, for the
    /// screenshots; `stagedKeyboardNumbers` also writes where the button and the keyboard are under the card.
    static var stagedKeyboard: String?
    static var stagedKeyboardNumbers = false
    #endif

    /// "10 min" … "1 timme" on the button.
    /// A157 (K114): the server's refusal comes in the app's language, so the word is looked for in both.
    static func isAboutCredits(_ refusal: String) -> Bool {
        let words = refusal.lowercased()
        return words.contains("krediter") || words.contains("credit")
    }

    static func howLong(_ minutes: Int) -> String { minutes == 60 ? String(localized: "1 timme") : String(localized: "\(minutes) min") }

    /// "1,0×", "1,25×".
    static func tempo(_ tempo: Double) -> String {
        let text = tempo == tempo.rounded() || (tempo * 10) == (tempo * 10).rounded() ? String(format: "%.1f", tempo)
            : String(format: "%.2f", tempo)
        return AppLanguage.decimal(text) + "×" // A157: "1,5×" in Swedish, "1.5×" in English
    }

    /// Ke69 asks for 0,5 · 0,75 · 1,0 · 1,25 · 1,5. The tempos the player takes are decided in D151 (and pinned by
    /// `A84VoiceTempoTests`), and 1,25 is not one of them, so it is left out until that is decided.
    static let tempos: [Double] = [0.5, 0.75, 1.0, 1.5]

    /// "7:12".
    static func clock(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// The line under the field: what the text counts as, or why it cannot be played now.
    /// A122 (D209, Aron 2026-11-17): the phone does not have to be out. The player goes on with the screen locked
    /// (background audio) and is steered from the Lock Screen and the AirPods.
    /// A132 (D215.2, Kelly Ke72): shorter, and only until Spela has been pressed once.
    nonisolated static var lockLine: String { String(localized: "Du kan låsa telefonen. Det hörs i AirPods ändå.") }
    /// Kelly Ke93 (2026-11-27), D209: the line is not tried on a phone yet (TILL-ARON #29), so it is not said. Set to
    /// true once Aron has heard a text go on with the phone locked.
    nonisolated static let saysLockLine = false
    static let hasPlayedKey = "say.hasPlayed"

    /// A144 (D225, after Toby's T50 and Kevin's times: saving and starting a new text takes 9–10 s today). While
    /// Spela waits for a new text: after 8 s it says that it takes longer than usual, which is not an error (the
    /// spinner goes on); after 25 s, or as soon as the phone knows it has no network, it gives up with the error line
    /// and Försök igen. Sound that is already on the phone plays at once and never comes here.
    static let slowAfter: Duration = .seconds(8)
    static let giveUpAfter: Duration = .seconds(25)
    nonisolated static var slowServerLine: String { String(localized: "Det tar längre tid än vanligt.") } // Kelly
    nonisolated static var slowLine: String { String(localized: "Ljudet kunde inte hämtas. Kolla nätet.") } // Kelly: the button says the rest
    nonisolated static var failedLine: String { String(localized: "Ljudet kunde inte hämtas.") } // the network is up: it is not blamed
    static func slowLine(online: Bool) -> String { online ? failedLine : slowLine }

    enum Wait: Equatable { case quiet, slow, gaveUp }

    /// What Spela shows after this long without an answer (or, with the answer, without any sound yet).
    static func wait(after elapsed: Duration, online: Bool, giveUpAfter limit: Duration = giveUpAfter) -> Wait {
        if !online || elapsed >= limit { return .gaveUp }
        return elapsed >= slowAfter ? .slow : .quiet
    }

    /// Toby (T36 after K100): the server now answers in a second or two and the card says "Gör ljudet …" before
    /// there is any sound, so the same clock goes on until the first sound. Making the sound of a long first part
    /// takes its time, and that is not an error: a second more per 100 characters, at most two minutes in all.
    static func giveUpAfter(waitingForChars chars: Int) -> Duration {
        giveUpAfter + .seconds(min(95, max(0, chars) / 100))
    }

    /// A136 (D220, Kelly Ke75): the words of the style row and of "Skriv i takt".
    nonisolated static var stylePrompt: String { String(localized: "Hur ska det låta?") }
    nonisolated static var paceTitle: String { String(localized: "Skriv i takt") }
    nonisolated static var paceCapsule: String { String(localized: "I takt") }
    nonisolated static var voiceCapsule: String { String(localized: "Röst") } // no voice chosen: the server's own
    static let inPaceKey = "say.inPace"
    static let voiceKey = "say.voiceID"
    static let mixKey = "say.mixVoices"
    // A140 (D223): mine, for Kelly to review.
    nonisolated static var mixCapsule: String { String(localized: "Blandat") }

    /// A140 (K99, Kelly): why the server chose the voice in the capsule beside it: "Vald efter stilen · Lugn och tydlig."
    static func pickedLine(reason: String?) -> String {
        let why = (reason ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return why.isEmpty ? String(localized: "Vald efter stilen.") : String(localized: "Vald efter stilen · \(why)")
    }

    /// K124 (D270): who reads while the voice service is out, where a voice's name stands.
    static var phoneVoiceName: String { String(localized: "Telefonens röst") }

    /// A140 (D223): "Spelar i AirPods · Astrid" while it plays.
    static func playingLine(voice: String?) -> String { voice.map { String(localized: "Spelar i AirPods · \($0)") } ?? String(localized: "Spelar i AirPods") }

    /// Kelly (2026-12-09): the card's line does not show a voice's own name ("Astrid" says nothing to a new user, and
    /// the line became three rows); the name stands where the voice is chosen. That the phone's own voice reads is
    /// still shown: it is why it sounds different (Toby's T64).
    static func shownVoice(_ name: String?, phoneReads: Bool) -> String? { phoneReads ? name : nil }

    /// A171 (Ke98 §5): with the part that is being read, "Spelar i AirPods · Stycke 2 av 6".
    static func playingLine(voice: String?, part: (part: Int, of: Int)?) -> String {
        guard let part else { return playingLine(voice: voice) }
        return playingLine(voice: voice) + " · " + NoteText.place(part.part, of: part.of)
    }

    /// A132 (Ke72): the main button says how long: "Spela i 10 min", "Spela i 1 timme".
    static func playTitle(_ minutes: Int) -> String { String(localized: "Spela i \(howLong(minutes))") }

    /// A132 (Ke72): the cost as two words by the button: "120 krediter", "0 krediter", or "120 krediter · du har 88".
    static func creditsLine(cost: Int, left: Int) -> String {
        cost > left ? String(localized: "\(CreditText.credits(cost)) · du har \(CreditText.short(left, .down))") : CreditText.credits(cost)
    }

    /// A134 (Ke73 §3): the cost by the button with the weekly card. While the week covers the text it is "Ingår"; when
    /// nothing covers it, "Veckans tak är nått"; when the week is out and other credits pay, the usual line.
    static func costLine(cost: Int, left: Int, subscription: DrillQuota.Subscription?) -> String {
        guard let subscription, subscription.active == true else { return creditsLine(cost: cost, left: left) }
        if cost > left { return ShopText.weekIsOut }
        return ShopText.weekIsOut(subscription) ? creditsLine(cost: cost, left: left) : ShopText.included
    }

    /// A173 (Ke99 §5): the small line under the button. What the text costs in plain words ("Gratis", "Kostar 120
    /// krediter. Upprepningar är gratis."); the weekly card's words and a cost the credits do not cover stand as they are.
    static func buttonCostLine(cost: Int, left: Int, subscription: DrillQuota.Subscription?) -> String {
        let line = costLine(cost: cost, left: left, subscription: subscription)
        return line == CreditText.credits(cost) ? SayStartText.cost(cost) : line
    }

    /// A134 (Ke73 §2): "120 krediter · du har 88 · Fyll på" as one text, the last words in the accent colour.
    static func refillLine(_ line: String) -> AttributedString {
        var all = AttributedString("\(line) · ")
        all.foregroundColor = ink
        var link = AttributedString(ShopText.refill)
        link.foregroundColor = accent
        all.append(link)
        return all
    }

    /// A136 (Kelly's review): what a capsule in "Senaste" says after the text: the style's first word, else the name
    /// of the chosen voice. Nil for a text with the server's own voice and no style.
    /// Kelly (stil-och-roster.md, A136 point 2): the voice's name only when it is not the default voice.
    static func soundMark(_ drill: Drill, voices: [SayVoice], defaultName: String? = nil) -> String? {
        if let style = Drill.cleanStyle(drill.style), let word = style.split(whereSeparator: { $0 == " " || $0 == "," }).first {
            return String(word)
        }
        if drill.mixVoices == true { return mixCapsule } // A140
        guard let id = drill.voiceID, let name = voices.first(where: { $0.voice_id == id })?.name, name != defaultName else { return nil }
        return name
    }

    // MARK: A148 (Kelly Ke79): what VoiceOver says

    /// "Kostar 120 krediter", "Kostar 120 krediter, du har 88". "Ingår" and "Veckans tak är nått" stand as they are.
    static func spokenCost(_ line: String) -> String {
        let spoken = line.replacingOccurrences(of: " · ", with: ", ")
        return spoken.first?.isNumber == true ? String(localized: "Kostar \(spoken)") : spoken
    }

    /// "Tempo, normal" for 1,0×; "Tempo, 1,25 gånger" else.
    static func spokenTempo(_ value: Double) -> String {
        value == 1 ? String(localized: "Tempo, normal") : String(localized: "Tempo, \(tempo(value).replacingOccurrences(of: "×", with: String(localized: " gånger")))")
    }

    /// A capsule in Senaste: the whole text (the screen cuts it with "…"), then its style or voice.
    static func spokenCapsule(_ text: String, mark: String?) -> String {
        let flat = text.split(whereSeparator: \.isNewline).joined(separator: " ")
        let whole = flat.count > 300 ? String(flat.prefix(300)) : flat
        return mark.map { "\(whole), \($0)" } ?? whole
    }

    /// The card while it plays, as one: "Spelar i AirPods med Astrid, 7 minuter kvar". The minutes are the ones on
    /// the clock (7:07 is "7 minuter kvar", Kelly Ke79 round 5), and the last minute is "under en minut kvar".
    static func spokenPlaying(voice: String?, secondsLeft: Int, paused: Bool, once: Bool = false, untilStopped: Bool = false) -> String {
        let minutes = max(0, secondsLeft) / 60
        let left = untilStopped ? SayStartText.untilStopped // A177: no end, so no minutes
            : once ? String(localized: "en gång") // A173: read once, nothing counts down
            : minutes == 0 ? String(localized: "under en minut kvar") : minutes == 1 ? String(localized: "1 minut kvar") : String(localized: "\(minutes) minuter kvar")
        return String(localized: "Spelar i AirPods") + (voice.map { String(localized: " med \($0)") } ?? "") + ", \(left)" + (paused ? String(localized: ", pausad") : "")
    }

    /// A132 (Ke72): a said text as a capsule under the field: its beginning, at most about 24 characters.
    static func capsule(_ text: String) -> String {
        let flat = text.split(whereSeparator: \.isNewline).joined(separator: " ")
        return flat.count > 24 ? String(flat.prefix(23)).trimmingCharacters(in: .whitespaces) + "…" : flat
    }

    /// Kelly (review of A173): what a text is called under Senaste and on the band: its first line only (a heading
    /// stands alone, not run together with what follows), cut as a capsule.
    static func name(_ text: String) -> String {
        let first = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? ""
        return capsule(first)
    }

    static func costLine(counts: Int, left: Int?, readingAloudOff: Bool) -> String {
        if readingAloudOff { return CloudDrillAudio.unavailableLine }
        if let left, counts > left {
            return String(localized: "Texten räknas som \(DrillText.questions(counts)), och du har \(left) kvar. ")
                + String(localized: "Korta texten eller vänta till den 1 \(ChatGPTImportView.nextMonth()).")
        }
        return String(localized: "Räknas som \(DrillText.questions(counts)). Upprepningar kostar inget.")
    }
}

/// From when the wait after Spela is counted. Toby (T64, 2026-12-01 00:40) and Angela Schrute: the server answered
/// Starta after 23 s, the card then waited for the first sound on a clock that had counted from the press, and gave
/// up 12 s before the phone's own voice (K124) had made its sound. Each thing that is waited for has its own time:
/// the server's answer from the press, the first sound from when the card began to wait for it, and the phone's
/// voice from when it took over. While the phone makes the sound nothing is said to take longer than usual.
struct SayWaitClock: Equatable {
    private(set) var started: ContinuousClock.Instant
    private(set) var isOnCard = false
    private(set) var phoneReads = false

    init(pressed: ContinuousClock.Instant) { started = pressed }

    /// Looked at once a second. `onCard`: the server has answered and the card waits for the first sound.
    /// `phoneReads`: the voice service is out and the phone's own voice makes the sound.
    mutating func look(onCard: Bool, phoneReads reads: Bool, now: ContinuousClock.Instant) {
        if onCard, !isOnCard {
            isOnCard = true
            started = now
        }
        if reads, !phoneReads {
            phoneReads = true
            started = now
        }
    }

    func elapsed(at now: ContinuousClock.Instant) -> Duration { now - started }

    /// "Det tar längre tid än vanligt." is not said while the phone makes the sound: it needs its seconds.
    func says(_ wait: SayText.Wait) -> SayText.Wait { phoneReads && wait == .slow ? .quiet : wait }
}

/// Ke69 `prov-tom.png` and `prov-text.png`: the field with its controls.
struct SayInAirPodsField: View {
    let model: RepetitionModel
    @State private var text = ""
    @State private var isStarting = false
    /// A130 (D212): what the server said when Spela started nothing; cleared when the text changes.
    @State private var refused: String?
    /// D215.2: the line about the locked phone is said until Spela has been pressed once.
    @AppStorage(SayText.hasPlayedKey) private var hasPlayed = false
    /// Ke72: the clipboard has text (asked without reading it, so the system shows no notice).
    @State private var clipboardHasText = false
    /// A135: which press is waited for, and that the last one took too long (the button is then Försök igen).
    @State private var attempt = 0
    @State private var canRetry = false
    /// Toby (T36): said on the playing card while the first sound is still waited for (D225: after 8 s).
    @State private var waitNote: String?
    /// K92: the server's answer for the text it was asked about.
    @State private var asked: (text: String, sound: SaySound, cost: Int, left: Int?, voiceID: String?, reason: String?)?
    /// A140 (D223): "Blanda röster", off by default, kept to the next time.
    @AppStorage(SayText.mixKey) private var mixVoices = false
    /// A136 (D220.2): "Hur ska det låta?", for this text. Empty = no style.
    @State private var style = ""
    @FocusState private var styleFocused: Bool
    /// A136 (D220.3): the chosen catalog voice ("" = the server's own), kept to the next time.
    @AppStorage(SayText.voiceKey) private var storedVoice = ""
    @State private var showsVoices = false
    /// A134 (Ke73 §2): "Fyll på" by the cost opens the credits sheet with the packs.
    @State private var showsCredits = false
    /// A136 (D220.1): "Skriv i takt" instead of a tempo, kept to the next time.
    @AppStorage(SayText.inPaceKey) private var inPace = false
    @Environment(\.scenePhase) private var scenePhase
    /// A173 (D280, Ke99): which of the three choices is open; nil = the question and the choices.
    @State private var choice: SayChoice?
    /// A173 (Ke99 §4): "Hur länge?", kept to the next time. Until one has chosen it plays once (D281).
    @AppStorage(SayHowLong.key) private var storedHowLong = SayHowLong.notChosen
    private var howLong: SayHowLong { SayHowLong.chosen(stored: storedHowLong) }
    /// A173 (Ke99 §7): voice, style, speed, Komprimera, the other ways to add text and the parts are one step in.
    @State private var showsMore = false
    /// A172 (Ke98 §5): the line about the AirPods' presses is said the first time a text of several parts plays.
    @AppStorage("say.seenTaps") private var seenTaps = false
    /// A173 (K126): "Skriv åt mig" asks what the text should be about; "Sammanfatta" works on the text in the field.
    @State private var askingTopic = false
    @State private var isSummarizing = false
    /// D285: "Egna kommandon" under Mer opens the same setting as Inställningar (D37).
    @State private var showsCommands = false
    /// A173 (Ke99 §3, D281): "När?" for the text in the field. Now, until one says otherwise.
    @State private var when: SayWhen = .now
    /// Ke104 (part 2): a low screen (an iPhone SE). The card is a little tighter there, so Spela is in sight.
    @State private var isLowScreen = false
    /// A low screen: "När?" and "Hur länge?" are one row until "Ändra" is pressed.
    @State private var answersUnfolded = false
    /// A177 (D287): the wheels of "Välj tid…" and "Välj längd…".
    @State private var askingTime = false
    @State private var askingLength = false
    @AppStorage(RepetitionModel.tempoKey) private var tempo: Double = 1
    // A116 (D204, Ke69 `material.png`): "+" takes photos, pictures, a file or a link. What is read from the material is
    // put in the field, so one sees what will be read aloud.
    @State private var isTakingPhotos = false
    /// A171 (D276, Ke98 §2): the pages just photographed (or chosen), on their way to "Kolla texten".
    @State private var noteCheck: NoteCheck?
    @State private var takenPages: [Data] = []
    @State private var isPickingPhotos = false
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var isImporting = false
    @State private var askingLink = false
    @State private var link = ""
    @State private var isReadingMaterial = false
    @State private var materialNote: String?
    /// A163 (D259): Komprimera: the original for Ångra, the line under the field, and the wait.
    @State private var compression = SayCompression()
    @State private var isCompressing = false
    @FocusState private var focused: Bool
    /// A153 (D238): the card's own Spela is behind the keyboard, so Spela stands in the row above the keyboard.
    @State private var playHidden = false
    @State private var keyboard = SayKeyboard.Geometry()
    /// A153: how wide the card is; a narrow screen has room for three of the style's suggestions beside Spela.
    @State private var cardWidth: CGFloat = 0
    #if DEBUG
    @State private var keyboardNumbers = ""
    #endif
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    /// A184 (D299): the sheet about third-party AI, to know when it is up (the wait is not counted then). After
    /// "Inte nu" the card says nothing of its own: the phone's voice reads, and the line under the button says so
    /// ("Läses med telefonens röst – gratis", `readByPhone`; Kelly 2026-12-02 11:11).
    @Environment(AIDisclosureDesk.self) private var aiDesk: AIDisclosureDesk?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { SayMotion.reduces(systemReduceMotion) }

    /// A150 (D231): what decides how the card looks. When any of it changes, the card moves to its new shape with a
    /// spring that does not overshoot (a cross-fade with Reduce Motion) instead of jumping there. Typing does not
    /// animate anything: only the first and the last character change the shape.
    private struct CardLook: Hashable {
        var plays: Bool
        var isEmpty: Bool
        var cost: Int?
        var left: Int?
        var refused: String?
        var waitNote: String?
        var picked: String?
        var materialNote: String?
        var hasPlayed: Bool
        var canRetry: Bool
        var isStarting: Bool
        var isReading: Bool
        var hasVoices: Bool
        var waitsForSound: Bool
        var more = false
        var canUndo = false
        var answers = false
        /// D313 (the pass for what jumps): the lines under "När?" and above Spela come and go with the answers
        /// ("Det börjar …", "Du får en påminnelse …", "I 1 tim 30 min. …"); the rows under them moved in one step.
        var laterLine: String?
        var underLine: String?
    }

    private var shape: CardLook {
        CardLook(plays: playing != nil, isEmpty: isEmpty, cost: credits?.cost, left: credits?.left, refused: refused,
              waitNote: waitNote, picked: picked?.voiceID, materialNote: materialNote, hasPlayed: hasPlayed,
              canRetry: canRetry, isStarting: isStarting, isReading: isReadingMaterial, hasVoices: !model.sayVoices.isEmpty,
                 waitsForSound: playing.map { $0.reader.phase == .waitingForAudio && !$0.reader.hasSounded } ?? false,
                 more: showsMore, canUndo: compression.canUndo, answers: answersUnfolded,
                 laterLine: SayBandText.laterLine(when, now: Date()), underLine: SayStartText.underLine(when, howLong))
    }

    /// A173: a recording and a video are clips, played by the band (A174, `model.band`). Without it (tests and
    /// scenes that do not have it) the text is the one choice, and the field is open at once.
    private var offered: [SayChoice] {
        #if DEBUG
        if SayText.stagedClips { return SayStart.choices(clips: true) }
        #endif
        return SayStart.choices(clips: model.band != nil)
    }
    /// D281: what waits for its time, if something does.
    private var waiting: SayLater? {
        #if DEBUG
        if SayText.stagedLater { return SayLater(at: Date().addingTimeInterval(3_570), repeatMinutes: nil) }
        if SayText.stagedReminder, let at = SayWhen.time(hour: 7, minute: 0, after: Date()).date(from: Date()) {
            return SayLater(at: at, howLong: .once, clock: true, byReminder: true)
        }
        #endif
        return model.band?.later
    }
    /// The band has clips, or waits for its time: it stands where the three choices stood.
    private var bandIsShown: Bool {
        model.band.map { SayStart.front(clips: $0.clips.count, waits: waiting != nil).band } ?? false
    }
    private var bandHasClips: Bool { !(model.band?.clips.isEmpty ?? true) }
    private var face: SayStart.Face { SayStart.face(chosen: choice, plays: playing != nil, offered: offered) }

    /// Ke104 (4): the text is shown cut to three rows with "…" over the field while it is not written in.
    private var showsCutText: Bool { !focused && !isEmpty }
    /// The field's rows while it is not written in: three; two on a low screen and at the largest text.
    private var restingRows: Int { isLowScreen || typeSize.isAccessibilitySize ? 2 : 3 }
    private var chars: Int { SaidText.chars(text) }
    private var counts: Int { SaidText.countsAs(text, perQuestion: model.quota?.prices?.read?.chars_per_question) }
    private var isEmpty: Bool { chars == 0 }
    /// The exam of this very text, if it was played before.
    private var sameAsMade: Drill? {
        model.saidDrill(for: text, sound: sound) // A132: also a text put back from "Senaste"
    }
    /// A136: the chosen voice, if the catalog still has it.
    private var voice: SayVoice? { model.sayVoices.first { $0.voice_id == storedVoice } }
    /// A136: how the text is to sound. The same text with another voice or style is new sound (and another exam).
    private var sound: SaySound { SaySound(voiceID: voice?.voice_id, style: style, mix: mixVoices && !model.sayVoices.isEmpty) }
    /// A140 (K99): with a style and no chosen voice the server chooses one. What it chose for this text: from its
    /// answer about the cost, or from the text as it was played before.
    private var picked: (voiceID: String, reason: String?)? {
        guard sound.serverPicksVoice else { return nil }
        #if DEBUG
        if let staged = SayText.stagedPicked { return staged }
        #endif
        if let same = sameAsMade, same.voicePicked == true, let id = same.voiceID { return (id, same.voiceReason) }
        if let asked, asked.text == text, asked.sound == sound, let id = asked.voiceID { return (id, asked.reason) }
        return nil
    }
    private var readingAloudOff: Bool { sameAsMade.map(model.isReadingAloudOff) ?? false }
    /// D270: the phone's own voice reads the text that is in the field (the voice service is out).
    private var readByPhone: Bool {
        #if DEBUG
        if SayText.stagedPhoneVoice { return !isEmpty }
        #endif
        return sameAsMade.map(model.isReadByPhone) ?? false
    }
    /// The month does not cover the text (only a new text counts; the same sound again is free).
    private var tooMany: Bool {
        if let credits { return credits.cost > credits.left } // A131
        guard sameAsMade == nil, let quota = model.quota else { return false }
        return counts > quota.left
    }

    /// A131 (D213), A132 (D215.8, K92): the month in credits, and what Spela costs as the server says it: asked a
    /// moment after the typing stops, without saving anything (`cost`). A text that is already an exam and started
    /// costs 0. While the server has not answered, nothing is said (Ke72), and the server answers at Spela anyway.
    /// A133 (D216): an account without a limit is told no cost.
    private var credits: (cost: Int, left: Int, resetsDay: String?)? {
        guard let quota = model.quota, quota.isCredits, !quota.isUnlimited, !isEmpty else { return nil }
        #if DEBUG
        if let staged = SayText.stagedCost { return (staged, quota.left, quota.resetsDay) }
        #endif
        if let same = sameAsMade, !model.awaitsAudioStart(same) { return (0, quota.left, quota.resetsDay) }
        if let asked, asked.text == text, asked.sound == sound { return (asked.cost, asked.left ?? quota.left, quota.resetsDay) }
        if let known = sameAsMade?.startCost { return (known, quota.left, quota.resetsDay) }
        return nil
    }

    /// K92: asks the server what this text costs, 0.7 s after the last key (at most 20 a minute there).
    private func askCost(for text: String, sound: SaySound) async {
        guard model.quota?.isCredits == true, model.quota?.isUnlimited != true, SaidText.chars(text) > 0 else { return }
        try? await Task.sleep(for: .milliseconds(700))
        guard !Task.isCancelled, let answer = await model.sayCost(text, sound: sound), !Task.isCancelled else { return }
        asked = (text, sound, answer.cost, answer.remaining, answer.voice_id, answer.voice_reason)
    }

    /// What the cost is asked about: asked again when the text, the style or the voice changes.
    private struct Asked: Hashable {
        var text: String
        var sound: SaySound
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            #if DEBUG
            if SayText.stagedKeyboardNumbers { Text(verbatim: keyboardNumbers).font(.caption2.monospaced()) }
            #endif
            heading
            // D281: what waits for its time is always on the screen, whatever else is open, with Avbryt.
            if let band = model.band, let later = waiting {
                SayWaitingCard(band: band, session: model.session, later: later).transition(SayMotion.appear)
            }
            faces
        }
        .animation(SayMotion.change(reduceMotion), value: waiting != nil)
        .animation(SayMotion.change(reduceMotion), value: bandIsShown)
        .animation(SayMotion.change(reduceMotion), value: face)
        .animation(SayMotion.change(reduceMotion), value: noteParts.count > 1)
        .animation(SayMotion.change(reduceMotion), value: showsMore)
        // A150: the phone answers what the eye may miss: a no from the server or a Spela that gave up is felt once.
        .sensoryFeedback(trigger: refused) { (_: String?, new: String?) -> SensoryFeedback? in
            guard let new, new != SayText.slowServerLine else { return nil }
            return .error
        }
        .task(id: Asked(text: text, sound: sound)) { await askCost(for: text, sound: sound) } // cancelled and asked again
        .task { await model.loadSayVoices() }
        #if DEBUG
        .task { if SayText.stagedMotion { await runMotionDemo() } }
        #endif
        .onChange(of: sound) { refused = nil; canRetry = false }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { cardWidth = $0 }
        // The row above the keyboard. It is set here, outside the card: inside it the row took the card's own
        // look (always dark, light ink, monospaced), and its words could not be read on the row's glass when the
        // glass changed with what lay behind it (seen in the pictures of 2026-11-19).
        .toolbar {
            if focused {
                // A153 (D238, Toby T53): the field has many rows, so return makes a new row and nothing put the
                // keyboard down. "Klar" does, where the system has it; and Spela stands beside it when the
                // card's own Spela is behind the keyboard (the largest text, a small screen).
                ToolbarItemGroup(placement: .keyboard) {
                    if playStandsAboveKeyboard { keyboardPlay(compact: false) }
                    Spacer()
                    Button("Klar") { focused = false }.fontWeight(.semibold)
                }
            } else if styleFocused {
                // Ke75 §2: four suggestions above the keyboard; a tap writes the word.
                ToolbarItemGroup(placement: .keyboard) {
                    // A153 (Kelly): Spela stands where it stands for the big field, first in the row.
                    if playStandsAboveKeyboard { keyboardPlay(compact: true) }
                    ForEach(styleSuggestions, id: \.self) { word in
                        Button(word) { style = SaySound.adding(word, to: style) }
                    }
                    Spacer()
                }
            }
        }
        // A153: where the keyboard begins, as the system says it before it moves.
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            keyboard.keyboardTop = SayKeyboard.top(from: note)
            lookAtPlay()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboard.keyboardTop = nil
            lookAtPlay()
        }
        #if DEBUG
        .task {
            guard let field = SayText.stagedKeyboard else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if field == "style" { styleFocused = true } else { focused = true }
        }
        #endif
        .onChange(of: isEmpty) { _, empty in
            if empty { style = "" } // the style belongs to the text
            else { choice = .write } // A173: a text that came into the field (Senaste, a link) is shown in it
        }
        .onAppear { lookAtClipboard(); setStage() }
        .onAppear {
            let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            isLowScreen = SayStart.isLow(screenHeight: scene.map { Double($0.screen.bounds.height) })
        }
        #if DEBUG
        .onAppear { stageForScreenshots() }
        #endif
        .onChange(of: scenePhase) { _, phase in if phase == .active { lookAtClipboard() } }
        .onReceive(NotificationCenter.default.publisher(for: UIPasteboard.changedNotification)) { _ in lookAtClipboard() }
        .onChange(of: isEmpty) { setStage() }
        .onChange(of: bandHasClips) { setStage() }
        .onChange(of: tooMany) { setStage() }
        .onChange(of: model.isSayingOnCard) { _, plays in
            setStage()
            // What was counted while it played shows in the capsule when it has stopped.
            if !plays { Task { await model.refreshQuota() } }
            if !plays, noteParts.count > 1 { seenTaps = true } // A172: the line has been there for one text
            // A text that has played and stopped leaves no press waiting: Spela can be pressed again, whatever became
            // of the answer that press waited for.
            if !plays, isStarting {
                Log.repetition.info("Say: the card stopped while a press still waited; Spela is free again")
                isStarting = false
            }
        }
        // Toby (T36 44312213280, without a network): the press on Spela did not reach `play()` at all (the keyboard
        // stayed up and Senaste got no new text), so the button could not be pressed. Why is in the log from now on.
        .onChange(of: blocked) { _, why in
            let line = why.map { "cannot be pressed (" + $0 + ")" } ?? "can be pressed"
            Log.repetition.info("Say: Spela \(line, privacy: .public)")
        }
    }

    #if DEBUG
    /// The screenshots: what a scene has staged is put in place when the screen appears. (At the top of the view,
    /// not on the card: with the three choices the card is not there until a text is.)
    private func stageForScreenshots() {
        if let staged = SayText.stagedForScreenshots, text.isEmpty { text = staged }
        if let shorter = SayText.stagedCompressed, !compression.canUndo { // A163
            text = compression.took(.shortened(shorter, by: .server), for: text)
        }
        if let line = SayText.stagedRefusal { // after the text's own onChange
            Task {
                refused = line
                canRetry = SayText.stagedRetry
                if SayText.stagedStarting { isStarting = true }
            }
        }
        if SayText.stagedVoicesSheet { showsVoices = true }
        // What "Mer" holds is staged in several older scenes (a style, the voices, the keyboard in the style field).
        if SayText.stagedMore || SayText.stagedStyle != nil || SayText.stagedPicked != nil || SayText.stagedVoicesSheet
            || SayText.stagedKeyboard == "style" { showsMore = true }
        if SayText.stagedTopic != nil { askingTopic = true }
        if let note = SayText.stagedWaitNote { waitNote = note }
        if let staged = SayText.stagedChoice { choice = staged }
        if SayText.stagedTime { when = SayWhen.time(hour: 7, minute: 0, after: Date()) } // A177
        if SayText.stagedWheel == "time" { askingTime = true }
        if SayText.stagedWheel == "length" { askingLength = true }
        if !text.isEmpty, SayText.stagedChoice == nil { choice = .write }
    }
    #endif

    /// A173: what stands under the question. The three choices (or the band, when it has clips or waits for its
    /// time), one opened choice, or the card of what plays.
    @ViewBuilder
    private var faces: some View {
        if face == .choices {
            if let band = model.band, bandIsShown {
                // A173 (Ke99 §6): what is to be played, or waits for its time, with "Lägg till fler".
                SayBandCard(band: band, waits: waiting != nil, compact: isLowScreen, storedHowLong: $storedHowLong) { choice = $0 }
                    .transition(SayMotion.appear)
            } else {
                choiceCards.transition(SayMotion.appear)
                recents.transition(SayMotion.appear)
            }
        } else if face == .open(.record), let band = model.band {
            SayRecordCard(band: band, onDone: { choice = nil }, onClose: { choice = nil })
                .transition(SayMotion.appear)
        } else if face == .open(.video), let band = model.band {
            SayVideoCard(band: band, onDone: { choice = nil }, onClose: { choice = nil })
                .transition(SayMotion.appear)
        } else {
            card
            underCard
        }
    }

    /// A171 (Ke98 §3): a text of several parts shows them under the card, in the place of Senaste.
    @ViewBuilder
    private var underCard: some View {
        // A173 (Ke99 §7): the parts are one step in. While the text plays they are shown: where it is, and a tap
        // goes to another part.
        if showsMore || currentPart != nil, noteParts.count > 1 {
            if currentPart != nil, !seenTaps { // A172 (Ke98 §5): the first time, what the AirPods do here
                Text(verbatim: NoteText.taps)
                    .font(.footnote)
                    .foregroundStyle(LumenColor.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .accessibilityIdentifier("say.taps")
                    .transition(SayMotion.appear)
            }
            partsList.transition(SayMotion.appear)
        } else if playing == nil, !SayStart.canClose(offered: offered) { // with the three choices Senaste stands under them
            recents.transition(SayMotion.appear)
        }
    }

    // MARK: A173, the question and the three choices (D280, Ke99 §1)

    @ViewBuilder
    private var heading: some View {
        // Kelly Ke104 (3): the screen's one question is its big heading (Large Title, bold), with a little air under.
        // Once a choice is open (or the band stands there) the question is answered: it is smaller then, so that
        // Spela is in sight on a small phone too (on an iPhone SE the big heading pushed it under the edge).
        Text(verbatim: SayStartText.question)
            .font(face == .choices && !bandIsShown ? .largeTitle.bold() : .title2.bold())
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.bottom, 2)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1) // at the largest text it must not fill the screen
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("say.question")
        // A178 (the pictures at the largest text, 2026-12-01): there the sentence filled the screen and pushed the
        // three choices out of sight. The choices say the same, each on its own card, so it is left out then.
        if face == .choices, !bandIsShown, !typeSize.isAccessibilitySize {
            Text(verbatim: SayStartText.intro)
                .font(.subheadline)
                .foregroundStyle(LumenColor.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
                .transition(SayMotion.appear)
        }
    }

    /// One card per choice, the whole width: the symbol, the title and one line under it.
    private var choiceCards: some View {
        VStack(spacing: 10) {
            ForEach(offered, id: \.self) { kind in
                Button {
                    choice = kind
                } label: {
                    SayChoiceCard(choice: kind, draft: kind == .write && !isEmpty ? SayText.name(text) : nil)
                }
                .buttonStyle(.pressFeedback)
                .accessibilityIdentifier("say.choice.\(kind.rawValue)")
            }
        }
    }

    private var partsList: some View {
        NotePartsList(parts: noteParts, tempo: inPace ? 0.85 : tempo, current: currentPart,
                      canCompress: model.compressor != nil, isBusy: isCompressing || isStarting,
                      onPlay: { part in
                          // A172: while this text plays a tap goes to the part in what plays; else Spela from it.
                          if currentPart != nil { model.session.read(fromSection: part.id) } else { play(fromLine: part.lines.lowerBound) }
                      },
                      onCompress: { part in if let compressor = model.compressor { compress(part, with: compressor) } },
                      onDelete: { part in deletePart(part) },
                      repeating: currentPart == nil ? nil : playing?.reader.repeatingSection,
                      onRepeat: currentPart == nil ? nil : { part in
                          model.session.setRepeat(section: playing?.reader.repeatingSection == part.id ? nil : part.id)
                      })
    }

    private func deletePart(_ part: NotePart) {
        if let shorter = NoteParts.replacing(part: part.id, with: nil, in: text) { text = shorter }
    }

    /// A171: the parts of the text in the field.
    private var noteParts: [NotePart] { NoteParts.split(text) }

    /// A171 (Ke98 §5): the part being read, when what plays is the text in the field.
    private var currentPart: Int? {
        guard let playing, playing.drill.items.map(\.long) == SaidText.parts(text), let place = model.sayingPart else { return nil }
        return place.part - 1
    }

    /// A153: the answer changes the row above the keyboard; the numbers behind it change all the time.
    private func lookAtPlay() {
        let hidden = keyboard.hidesPlay
        if hidden != playHidden { playHidden = hidden }
        #if DEBUG
        if SayText.stagedKeyboardNumbers {
            let button = keyboard.button.map { "\(Int($0.lowerBound))–\(Int($0.upperBound))" } ?? "-"
            keyboardNumbers = "knapp \(button) · tangentbord \(keyboard.keyboardTop.map { String(Int($0)) } ?? "-") · \(hidden ? "skymd" : "syns")"
        }
        #endif
    }

    /// A153 (D238): Spela in the row above the keyboard, when the card's own is behind the keyboard. The same
    /// button: the same words, the same press. In the style row there is room for the symbol only.
    @ViewBuilder
    private func keyboardPlay(compact: Bool) -> some View {
        // The row above the keyboard keeps the button's own words (on a narrow screen it shows the first word only,
        // and "Gör" would say nothing); the keyboard goes down when Spela is pressed.
        let title = SayStartText.playTitle(starting: false, sheetIsUp: false, canRetry: canRetry, when: when, howLong: howLong)
        let narrow = SayKeyboard.isNarrow(cardWidth: cardWidth, largeText: typeSize.isAccessibilitySize)
        let cost = compact ? nil : keyboardCost
        if creditsShort, !compact {
            // Kelly (2026-11-19): the credits do not cover the text, so the button is the way to more of them.
            // (In the style row there is no room for the words: Spela stands there greyed out, see below.)
            Button {
                focused = false
                styleFocused = false
                showsCredits = true
            } label: {
                HStack(spacing: 8) {
                    Text(verbatim: ShopText.refill).font(.subheadline.weight(.semibold))
                    if let cost { keyboardCostWords(cost, narrow: narrow) }
                }
                .fixedSize()
                .foregroundStyle(Color.black)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(SayText.accent)
            .accessibilityLabel(cost.map { "\(SayText.spokenCost($0)). \(ShopText.refill)" } ?? ShopText.refill)
            .accessibilityIdentifier(SayKeyboard.rowButtonID(leadsToCredits: true))
        } else {
            Button {
                play()
            } label: {
                // Black on the accent, as on the card (the bar's own white is too weak on this light blue).
                HStack(spacing: 8) {
                    Image(systemName: canRetry ? "arrow.clockwise" : "play.fill")
                    if !compact {
                        Text(verbatim: SayKeyboard.playWords(title, narrow: narrow, withCost: cost != nil && !canRetry))
                            .font(.subheadline.weight(.semibold))
                        // Kelly (2026-11-19): at the largest text the card's cost is behind the keyboard, so it is
                        // said here, in the button it is the price of.
                        if let cost, !canRetry { keyboardCostWords(cost, narrow: narrow) }
                    }
                }
                .fixedSize()
                .foregroundStyle(tooMany ? Color.primary : Color.black)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(SayText.accent)
            .disabled(isStarting || tooMany)
            // The whole of it, also when the row has room for "Spela" or the symbol only; then the cost. Kelly
            // (2026-11-19): greyed out for want of credits it says so, so that the press does not end in a no.
            .accessibilityLabel(tooMany && model.quota?.isCredits == true ? String(localized: "\(title), krediterna räcker inte")
                                : cost.map { "\(title). \(SayText.spokenCost($0))" } ?? title)
            .accessibilityIdentifier(SayKeyboard.rowButtonID(leadsToCredits: false))
        }
    }

    /// The cost inside the button above the keyboard: smaller and lighter than the button's own words.
    private func keyboardCostWords(_ cost: String, narrow: Bool) -> some View {
        Text(verbatim: SayKeyboard.costWords(cost, narrow: narrow))
            .font(.footnote)
            .monospacedDigit()
            .opacity(0.75)
    }

    /// The credits do not cover this text, and there is a shop to get more from.
    private var creditsShort: Bool { model.shop != nil && (credits.map { $0.cost > $0.left } ?? false) }

    /// A153: the cost as the card says it ("120 krediter", "120 krediter · du har 88", "Ingår"), for the row above
    /// the keyboard. Nil while the server has not said it, and for an account without a limit.
    private var keyboardCost: String? {
        credits.map { SayText.costLine(cost: $0.cost, left: $0.left, subscription: model.quota?.subscription) }
    }

    /// A153: Spela stands in the row above the keyboard: a field of the card has the keyboard, there is a text,
    /// and the card's own Spela is behind the keyboard. The card's own then steps aside (one Spela at a time).
    private var playStandsAboveKeyboard: Bool { playHidden && !isEmpty && (focused || styleFocused) }

    /// A153: the style's suggestions that have room. Beside Spela on a narrow screen the last one gives way.
    private var styleSuggestions: [String] {
        let all = SaySound.suggestions
        return playStandsAboveKeyboard && cardWidth < SayKeyboard.widthForAllSuggestions ? Array(all.dropLast()) : all
    }

    /// Why Spela cannot be pressed although there is a text; nil when it can (or the field is empty).
    private var blocked: String? {
        // (Not a second press that is refused: this is said after every press, while its answer is waited for. Toby.)
        isEmpty ? nil : isStarting ? "a press is waiting for its answer" : tooMany ? "the text costs more than is left" : nil
    }

    private func lookAtClipboard() { clipboardHasText = UIPasteboard.general.hasStrings }

    #if DEBUG
    /// A150 (D231): the card's changes, one after another, for the Simulator recording that Kelly reviews: a text
    /// arrives, the cost comes and changes, Spela waits, the card plays, and Spela gives up. No server, no sound.
    private func runMotionDemo() async {
        func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        await pause(2.5)
        text = String(localized: "Fotosyntes: koldioxid + vatten + ljus blir socker och syre.")
        await pause(1.5)
        asked = (text, sound, 120, nil, nil, nil)
        await pause(1.5)
        asked = (text, sound, 1251, nil, nil, nil)
        await pause(1.5)
        isStarting = true
        await pause(1)
        refused = SayText.slowServerLine
        await pause(1.5)
        isStarting = false
        refused = nil
        RepetitionDemo.stagePlaying(model, text: text, waiting: true)
        await pause(1.5)
        waitNote = SayText.slowServerLine
        await pause(1.5)
        waitNote = nil
        RepetitionDemo.stagePlaying(model, text: text, waiting: false)
        await pause(2)
        model.end()
        refused = SayText.failedLine
        canRetry = true
    }
    #endif

    /// D215.1: at most one filled button on Start. Spela is filled when there is a text that can be played (or one
    /// plays); then Starta prov is toned down.
    private func setStage() { model.sayHoldsTheStage = model.isSayingOnCard || (!isEmpty && !tooMany) || bandHasClips }

    /// A132 (D215.3, Kelly Ke72): "Senaste". The three latest said texts as capsules in a row under the card. A168: a
    /// tap plays the text again; a long press puts it back in the field (to change it first) or removes it. They are not exams: they are never
    /// "Nästa prov" and never among "Andra prov".
    /// A136 (Ke75 §7.3): a said text back in the field with its voice and its style.
    private func putBack(_ drill: Drill) {
        text = String(drill.noteText.prefix(SaidText.maxChars)) // A171: with a blank line between its parts
        style = drill.style ?? ""
        storedVoice = drill.voicePicked == true ? "" : drill.voiceID ?? "" // a voice the server chose is chosen again
        mixVoices = drill.mixVoices == true
    }

    @ViewBuilder
    private var recents: some View {
        let said = Array(model.recentSaid.prefix(3)) // A135 (D219.4): every text once
        if !said.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Text("Senaste").font(.footnote).foregroundStyle(LumenColor.secondaryText)
                    // A172 (Ke98 §7): the text listened to last goes on from the part it was left in.
                    if let resumable = model.lastResumable {
                        Button {
                            putBack(resumable.drill)
                            hasPlayed = true
                            Task { await model.sayOn(resumable.drill, repeatMinutes: howLong.repeatMinutes, inPace: inPace) }
                        } label: {
                            Label(NoteText.continueAt(resumable.point.section + 1), systemImage: "play.fill")
                                .font(.footnote.weight(.semibold))
                                .lineLimit(1)
                        }
                        .buttonStyle(SayRecentCapsuleStyle(accent: true)) // D215.1: toned, the one filled button on Start is Spela
                        .accessibilityLabel(Text(verbatim: "\(NoteText.continueAt(resumable.point.section + 1)). \(SayText.name(resumable.drill.saidText))"))
                        .accessibilityIdentifier("say.continue")
                        .disabled(isStarting)
                    }
                    ForEach(said) { drill in
                        Button {
                            // A168 (Deangelo 2026-11-27): one tap plays it again. Its sound is on the phone already,
                            // so it plays at once and nothing is counted (A135, D219.2).
                            putBack(drill)
                            Task { @MainActor in
                                await Task.yield() // the field holds the text before Spela reads it
                                play()
                            }
                        } label: {
                            // Kelly (review of A136): the text is cut first; what tells two sounds apart stays.
                            HStack(spacing: 4) {
                                Text(verbatim: SayText.name(drill.saidText))
                                if let mark = SayText.soundMark(drill, voices: model.sayVoices, defaultName: model.sayDefaultVoice) {
                                    Text(verbatim: "· \(mark)").foregroundStyle(LumenColor.secondaryText)
                                }
                            }
                            .font(.footnote)
                            .lineLimit(1)
                        }
                        .buttonStyle(SayRecentCapsuleStyle()) // Ke104 (6): white with an edge, not grey on grey
                        // Ke79: the whole text and its style or voice, not the cut one with "…".
                        .accessibilityLabel(SayText.spokenCapsule(drill.saidText, mark: SayText.soundMark(drill, voices: model.sayVoices, defaultName: model.sayDefaultVoice)))
                        .accessibilityHint(String(localized: "Spelar texten igen i dina AirPods"))
                        .accessibilityIdentifier("say.recent")
                        .disabled(isStarting)
                        .contextMenu {
                            // The text back in the field, to change it before it is played.
                            Button(String(localized: "Lägg i fältet"), systemImage: "square.and.pencil") { putBack(drill) }
                            Button("Ta bort", systemImage: "trash", role: .destructive) { model.delete(drill) }
                        }
                        .transition(SayMotion.appear)
                    }
                }
                .animation(SayMotion.change(reduceMotion), value: said.map(\.id)) // A150: a removed capsule fades, the rest close the gap
                .padding(.horizontal, 2)
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    // MARK: A132, playing on the card (D215.6)

    /// The text that is being read on the card, if one is.
    private var playing: (reader: ReadingPlayer, drill: Drill)? {
        guard model.isSayingOnCard, let reader = model.session.reader, let drill = model.session.drill else { return nil }
        return (reader, drill)
    }

    /// Ke72 "Spelar": "● Spelar i AirPods", the text (a tap opens the player with the sentences), pause, the time
    /// that is left and Stoppa. It is always seen that something plays, and it is stopped with one tap.
    @ViewBuilder
    private func playingCard(_ reader: ReadingPlayer, _ drill: Drill) -> some View {
        let waiting = reader.phase == .waitingForAudio
        // Ke79: every 20 s, so the minutes VoiceOver says are the ones on the clock below.
        TimelineView(.periodic(from: .now, by: 20)) { _ in
            HStack(spacing: 6) {
                Circle().fill(SayText.accent).frame(width: 8, height: 8).accessibilityHidden(true)
                // A140 (D223): which voice speaks now (the part's own when they are mixed).
                Text(verbatim: waiting ? String(localized: "Gör ljudet …")
                     : model.playingBandClip.map { SayStartText.playing(clip: $0.clip, of: $0.of) } // A173: "Klipp 2 av 3"
                     ?? SayText.playingLine(voice: SayText.shownVoice(speaker(drill, reader), phoneReads: model.isReadByPhone(drill)),
                                            part: model.sayingPart))
                    .font(.footnote.weight(.semibold))
            }
            .foregroundStyle(SayText.accent)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .accessibilityElement(children: .ignore)
            // Ke79: the row as one: "Spelar i AirPods med Astrid, 7 minuter kvar". The clock below is for the eye.
            .accessibilityLabel(waiting ? String(localized: "Gör ljudet") : SayText.spokenPlaying(voice: speaker(drill, reader),
                                                                               secondsLeft: Int(model.session.repeatSecondsLeft), paused: reader.isPaused,
                                                                               once: playsOnce, untilStopped: playsWithoutEnd))
            .accessibilityAddTraits(.isStaticText) // Ke79 round 5: it is read, not pressed
        }
        if waiting, !reader.hasSounded, let waitNote {
            Text(verbatim: waitNote)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .transition(SayMotion.appear)
        }
        Button {
            Log.repetition.info("Say: the text on the card pressed (the player opens)")
            model.showsPlayer = true
        } label: {
            // A173: while a band plays, the clip that is heard now (its first words, "Inspelning 0:42").
            Text(verbatim: model.playingBandClip != nil ? reader.currentSection?.title ?? drill.saidText : drill.saidText)
                .font(.body.monospaced())
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .opacity(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressFeedback) // A150: answers the touch on the way down
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .accessibilityHint("Öppnar spelaren med meningarna")
        HStack(spacing: 12) {
            if waiting, !reader.hasSounded {
                // Kelly Ke83: nothing is heard yet, so there is nothing to pause. A small spinner stands where the
                // pause button will be; Stoppa is there all the time.
                ProgressView()
                    .controlSize(.small)
                    .tint(SayText.ink)
                    .frame(width: 44, height: 44)
                    .background(SayText.accent.opacity(0.25), in: Circle())
                    .accessibilityHidden(true) // the row above says "Gör ljudet"
                    .transition(SayMotion.appear)
            } else {
            Button {
                model.session.press(.long)
            } label: {
                Image(systemName: reader.isPaused ? "play.fill" : "pause.fill")
                    .contentTransition(.symbolEffect(.replace)) // A150: the symbol changes in place
                    .font(.headline)
                    .foregroundStyle(Color.black)
                    .frame(width: 44, height: 44)
                    .background(SayText.accent, in: Circle())
            }
            .buttonStyle(.pressFeedbackRound)
            .accessibilityLabel(reader.isPaused ? String(localized: "Fortsätt") : String(localized: "Pausa"))
            .transition(SayMotion.appear)
            }
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                // A173: a text read once has no time that counts down.
                Text(verbatim: (playsWithoutEnd ? SayStartText.untilStopped : playsOnce ? SayStartText.playsOnce
                                : String(localized: "\(SayText.clock(model.session.repeatSecondsLeft)) kvar")) + (reader.isPaused ? String(localized: " · pausad") : ""))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityHidden(true) // Ke79: said in the row above, in minutes
            }
            Spacer(minLength: 8)
            Button {
                model.end()
            } label: {
                Text("Stoppa").font(.body).lineLimit(1).fixedSize()
                    .frame(minHeight: 44) // A150: a whole finger's height to hit
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressFeedback)
            .foregroundStyle(SayText.accent)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// A173 (Ke99 §4): "En gång": the text is read once and then it stops.
    private var playsOnce: Bool { model.session.saying.map { $0.repeatMinutes == nil && !$0.untilStopped } ?? false }
    /// A177 (D287): "Tills jag stoppar": round and round with no end; the card says so where the time left stands.
    private var playsWithoutEnd: Bool { model.session.saying?.untilStopped == true }

    /// Who reads now. Toby (T64, K124): while the voice service is out the phone's own voice reads, and the card
    /// said the cloud voice's name all the same.
    private func speaker(_ drill: Drill, _ reader: ReadingPlayer) -> String? {
        model.isReadByPhone(drill) ? SayText.phoneVoiceName : model.speakingVoice(drill, part: reader.position?.part)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            // A150 (D231): the two faces of the card change by fading where they stand, and the card takes its new
            // height with a spring that does not overshoot.
            if let playing {
                Group { playingCard(playing.reader, playing.drill) }.transition(SayMotion.swap(reduceMotion))
            } else {
                Group { writingCard }.transition(SayMotion.swap(reduceMotion))
            }
        }
        // The card grows and shrinks from its top edge, and what is on its way in or out stays inside it.
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .animation(SayMotion.change(reduceMotion), value: shape)
        .onChange(of: text) { _, new in
            refused = nil
            canRetry = false
            compression.edited(new) // A163: an emptied field forgets the original
            model.writer?.clearNote() // A175: the line about who wrote it belongs to the text as it was written
        }
        .padding(16)
        .foregroundStyle(SayText.ink)
        .background(scheme == .dark ? SayText.fieldDark : SayText.field, in: RoundedRectangle(cornerRadius: 16))
        // Kelly S3: in dark mode the field is almost the colour of the screen, so a hairline shows where it ends.
        .overlay { if scheme == .dark { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5) } }
        .clipShape(RoundedRectangle(cornerRadius: 16)) // A150: nothing shows outside the card while it changes
        .environment(\.colorScheme, .dark) // the system's controls are dark inside the field, in light mode too
        // A116: presented from outside the field's dark colour scheme, so the system's sheets look as usual.
        .sheet(isPresented: $isTakingPhotos, onDismiss: checkTakenPages) { camera.ignoresSafeArea() }
        // A171: the text of the photos, read on the phone, to correct before it goes into the field.
        .sheet(item: $noteCheck) { check in
            CheckTextSheet(pages: check.pages, reader: model.noteReader) { add($0) }
        }
        .sheet(isPresented: $showsVoices) { SayVoicesSheet(model: model, chosen: $storedVoice, mix: $mixVoices) }
        .sheet(isPresented: $showsCredits) { CreditsSheet(model: model) }
        .sheet(isPresented: $showsCommands) {
            if let commands = model.ownCommands { OwnCommandsSheet(store: commands) }
        }
        .modifier(SayWheels(askingTime: $askingTime, askingLength: $askingLength, when: $when, storedHowLong: $storedHowLong))
        // A173 (K126): "Skriv åt mig". What comes back is put in the field, to read and change before Spela.
        .sheet(isPresented: $askingTopic) {
            if let writer = model.writer {
                WriteForMeSheet(writer: writer) { written in
                    let before = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    text = String((before.isEmpty ? written : before + "\n\n" + written).prefix(SaidText.maxChars))
                    // A175 (D286): when the phone's own model wrote (the server's was down), the line says so.
                    let line = writer.note ?? SayStartText.written
                    materialNote = line
                    AccessibilityNotification.Announcement(line).post()
                }
            }
        }
        .photosPicker(isPresented: $isPickingPhotos, selection: $photoItems, maxSelectionCount: 20, matching: .images)
        .onChange(of: photoItems) { _, items in Task { await addPhotos(items) } }
        .fileImporter(isPresented: $isImporting,
                      allowedContentTypes: [.pdf, .plainText, .text, UTType("org.openxmlformats.wordprocessingml.document") ?? .data],
                      allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first { Task { await addFile(url) } }
        }
        .alert("Klistra in länk", isPresented: $askingLink) {
            TextField("https://", text: $link)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            Button("Lägg till") {
                let pasted = link
                Task { await addLink(pasted) }
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("EarMind läser sidans text och lägger den i fältet.")
        }
    }

    /// A173 (D280, Ke99 §2a–§5): the opened choice "Skriv eller klistra in". The field; under it "Skriv åt mig" and
    /// "Sammanfatta" and the small link to the camera; and when there is a text, "Hur länge?", the one button that
    /// says what happens, and the cost in a small line under it. The rest is under "Mer".
    @ViewBuilder
    private var writingCard: some View {
        if SayStart.canClose(offered: offered) {
            SayOpenHeader(choice: .write) {
                focused = false
                styleFocused = false
                choice = nil
            }
        }
        HStack(alignment: .top, spacing: 8) { // the empty field keeps three rows: the mark stands at the first
            Text(verbatim: "›").foregroundStyle(SayText.accent).accessibilityHidden(true)
            TextField("", text: $text, prompt: Text(typeSize.isAccessibilitySize ? String(localized: "Skriv här") : SayStartText.fieldPrompt).foregroundStyle(SayText.ink.opacity(SayText.promptOpacity)),
                      axis: .vertical)
                // A132 (D215.4): at most 5 rows, then it scrolls inside; 3 rows when it is not being written in.
                .lineLimit(focused ? (typeSize.isAccessibilitySize ? 2...5 : 3...5) : restingRows...restingRows)
                .focused($focused)
                .tint(SayText.accent)
                // Kelly Ke104 (4): while it is not written in, the text is shown sharp, at most three rows and then
                // "…" (the rows faded downwards before, and that was the most unclear thing on the card). The field
                // itself is there under it all the time, so a tap writes in it.
                .foregroundStyle(showsCutText ? Color.clear : SayText.ink)
                .overlay(alignment: .topLeading) {
                    if showsCutText {
                        Text(verbatim: text)
                            .lineLimit(restingRows)
                            .truncationMode(.tail)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityLabel("Säg i AirPods") // Ke79: VoiceOver says "textfält" itself
        }
        .font(.body.monospaced())
        .dynamicTypeSize(...DynamicTypeSize.accessibility3) // the field stays a field on a small screen
        if isReadingMaterial || materialNote != nil {
            HStack(spacing: 8) {
                if isReadingMaterial { ProgressView().controlSize(.small) }
                Text(verbatim: isReadingMaterial ? String(localized: "Läser materialet …") : materialNote ?? "")
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
        helpRow
        if !hasPlayed, SayText.saysLockLine { // D215.2: said until Spela has been pressed once, then never
            Text(verbatim: SayText.lockLine)
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .fixedSize(horizontal: false, vertical: true)
                .transition(SayMotion.appear)
        }
        if !isEmpty, let band = model.band, bandHasClips {
            // A173 (Ke99 §6): the band already has clips; the text is one more. When and how long are the band's.
            addToBandButton(band).transition(SayMotion.appear)
        } else if !isEmpty {
            Group {
                if SayStart.foldsAnswers(lowScreen: isLowScreen, unfolded: answersUnfolded) {
                    SayAnswersRow(words: model.band != nil ? SayStartText.answers(when, howLong) : SayStartText.title(howLong)) {
                        answersUnfolded = true
                    }
                } else {
                    if model.band != nil { whenRow }
                    howLongRow
                }
                mainButton
                costRow
            }
            .transition(SayMotion.appear)
        }
        if !isEmpty, let band = model.band, !bandHasClips {
            // A173 (Ke99 §6): "+ Lägg till fler" makes a band: the text is its first clip, and the choices come back.
            Button {
                putOnBand(band)
            } label: {
                // Kelly Ke104 (2): a text button, so Spela is the one big thing on the card.
                Label(SayStartText.addMore, systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressFeedback)
            .foregroundStyle(SayText.accent)
            .disabled(isStarting)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .accessibilityIdentifier("say.band.add")
        }
        // What "Mer" unfolds stands right above its button, under Spela: the button that was pressed stays where
        // the finger is, and Spela does not move away (seen in the pictures of an iPhone SE, 2026-12-01).
        if showsMore { Group { moreRows }.transition(SayMotion.appear) }
        moreButton
    }

    /// The text in the field becomes a clip on the band (read by a voice when the band plays), and the field is
    /// empty for the next one.
    private func putOnBand(_ band: SayBandModel) {
        guard band.addText(text, sound: sound) != nil else { return }
        focused = false
        styleFocused = false
        text = ""
        choice = nil
    }

    private func addToBandButton(_ band: SayBandModel) -> some View {
        Button {
            putOnBand(band)
        } label: {
            Label(SayStartText.addToBand, systemImage: "plus")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 34)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(SayText.accent)
        .foregroundStyle(Color.black)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityIdentifier("say.band.addText")
    }

    /// A173 (Ke99 §3, D281): "När?": now, or in an hour (then the line says what happens). A177 (D287, Ke103): or at
    /// a time of one's own, from the wheel ("Välj tid…"; the answer then says the time, "07:00", "I morgon 07:00").
    @ViewBuilder
    private var whenRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: SayStartText.when)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            SaySegments(options: SayWhen.allCases, title: { (option: SayWhen) in SayStartText.title(option) },
                        selection: $when, identifier: "say.when", firstRow: 2,
                        choose: (SayStartText.pickTime, { askingTime = true }), compact: isLowScreen)
            if let line = SayBandText.laterLine(when, now: Date()) {
                Text(verbatim: line)
                    .font(.footnote)
                    .foregroundStyle(SayText.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // D281: in the test mode only, a wait of two minutes, to try on a phone what an hour does.
        .contextMenu {
            if let band = model.band, let delay = band.testDelay {
                Button(SayStartText.inTwoMinutes, systemImage: "clock") { playLater(on: band, after: delay) }
            }
        }
    }

    /// A173 (Ke99 §2a, Kevin's K126): the two helpers under the field, so one never has to record or even write
    /// oneself: "Skriv åt mig" (a sheet asks what it should be about) and, for a long text, "Sammanfatta" (then
    /// Ångra). With an empty field and text on the clipboard, "Klistra in". Under them the line that says what
    /// happened to the text, and the small link to the camera (D276: read on the phone).
    @ViewBuilder
    private var helpRow: some View {
        // Side by side when they fit, else under each other. Their words are never cut (on an iPhone SE "Skriv åt
        // mig" was "Skriv åt…" beside Sammanfatta, seen in the pictures of 2026-12-01).
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { helpers }
            VStack(alignment: .leading, spacing: 8) { helpers }
        }
        .animation(SayMotion.change(reduceMotion), value: compression)
        if let note = compression.note, !isCompressing {
            Text(verbatim: note)
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
        // Kelly Ke104 (5): less weight than the two helpers: the camera and the words in the accent colour, no
        // capsule, on a row of its own. (Still a finger high.)
        Button {
            takePhotos()
        } label: {
            Label(SayStartText.orSnap, systemImage: "camera")
                .font(.subheadline)
                .lineLimit(1)
                .frame(minHeight: isLowScreen ? 36 : 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressFeedback)
        .foregroundStyle(SayText.accent)
        .disabled(isReadingMaterial)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityIdentifier("say.snap")
    }

    /// The helpers themselves: "Skriv åt mig", "Klistra in" (an empty field and text on the clipboard), and
    /// "Sammanfatta" or, after it, "Ångra".
    @ViewBuilder
    private var helpers: some View {
            if model.writer != nil {
                Button {
                    focused = false
                    styleFocused = false
                    askingTopic = true
                } label: {
                    // (Not a `Label`: with its ideal size asked for it gave only the symbol, and the button stood
                    // without its words. Seen in the pictures of an iPhone SE, 2026-12-01.)
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles").accessibilityHidden(true)
                        Text(verbatim: SayStartText.writeForMe).lineLimit(1)
                    }
                    .fixedSize()
                }
                .helpSayControl()
                .disabled(isCompressing || isStarting || isReadingMaterial)
                .accessibilityHint(SayStartText.writeHint)
                .accessibilityIdentifier("say.writeForMe")
            }
            if isEmpty, clipboardHasText {
                Button {
                    if let pasted = UIPasteboard.general.string { text = String(pasted.prefix(SaidText.maxChars)) }
                } label: {
                    Text("Klistra in").lineLimit(1).fixedSize()
                }
                .helpSayControl()
                .accessibilityIdentifier("say.paste")
            }
            if compression.canUndo {
                Button {
                    if let original = compression.undo() { text = original }
                } label: {
                    Text(verbatim: SayCompressText.undo).lineLimit(1).fixedSize()
                }
                .helpSayControl()
                .disabled(isCompressing || isStarting)
                .accessibilityIdentifier("say.undo")
            } else if let writer = model.writer, isSummarizing || SayCompression.offers(text) {
                Button {
                    summarize(with: writer)
                } label: {
                    HStack(spacing: 6) {
                        if isSummarizing { ProgressView().controlSize(.small).accessibilityHidden(true) }
                        Text(verbatim: isSummarizing ? SayStartText.summarizing : SayStartText.summarize).lineLimit(1).fixedSize()
                    }
                }
                .helpSayControl()
                .disabled(isCompressing || isStarting)
                .accessibilityHint(SayStartText.summarizeHint)
                .accessibilityIdentifier("say.summarize")
            }
    }

    /// A173 (K126): the text made shorter with what matters most, in the field; Ångra gives the original back.
    private func summarize(with writer: SayWriter) {
        guard !isCompressing else { return }
        let asked = text
        isCompressing = true
        isSummarizing = true
        Task {
            let outcome = await writer.summarize(asked)
            isCompressing = false
            isSummarizing = false
            guard text == asked else { return } // the text was changed meanwhile: it stays
            text = compression.took(outcome, for: asked, saying: writer.note ?? SayStartText.summarized) // A175: who made it
            if let note = compression.note { AccessibilityNotification.Announcement(note).post() }
        }
    }

    /// A173 (Ke99 §7): one step in. How it sounds (the voice and "Hur ska det låta?"), the other ways to add text
    /// (+), the speed and the own commands; and for a text of several parts, how many and how long one round is (the parts
    /// themselves stand under the card).
    @ViewBuilder
    private var moreRows: some View {
        if !isEmpty { styleRow }
        // Kelly (review of A173): no Komprimera here: Sammanfatta under the field is the one way to make the whole
        // text shorter. One part is still compressed with a long press on it.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                addMenu
                tempoMenu
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 8) {
                addMenu
                tempoMenu
            }
        }
        if SayStart.showsOwnCommands, model.ownCommands != nil {
            // D285 (Deangelo): "Egna kommandon" is one step in, and it is the same setting as in Inställningar (D37).
            // D289: hidden until one's own words steer the band (Angela Schrute's A179); see `showsOwnCommands`.
            Button {
                focused = false
                styleFocused = false
                showsCommands = true
            } label: {
                HStack(spacing: 4) {
                    Text(verbatim: SettingsRow.customCommands.title).lineLimit(1)
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).accessibilityHidden(true)
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressFeedback)
            .foregroundStyle(SayText.accent)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .accessibilityIdentifier("say.commands")
        }
        if noteParts.count > 1 {
            // A171 (Ke98 §4): how many parts and about how long one round is.
            Text(verbatim: NoteText.round(parts: noteParts.count,
                                          seconds: NoteParts.seconds(chars: SaidText.chars(text), tempo: inPace ? 0.85 : tempo)))
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .monospacedDigit()
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityIdentifier("say.round")
        }
    }

    /// "Mer" unfolds the card; while it is folded its button says what is not as usual ("Mer · Astrid · 1,5×"), so
    /// nothing changes the sound unseen.
    private var moreButton: some View {
        let changed = SayStart.changed(voice: voice?.name, style: style,
                                       tempo: inPace ? SayText.paceCapsule : tempo == 1 ? nil : SayText.tempo(tempo))
        return Button {
            showsMore.toggle()
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: showsMore ? SayStartText.less : changed.map { "\(SayStartText.more) · \($0)" } ?? SayStartText.more)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .rotationEffect(.degrees(showsMore ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressFeedback)
        .foregroundStyle(SayText.accent)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityHint(showsMore ? "" : SayStartText.moreHint)
        .accessibilityIdentifier("say.more")
    }

    /// A173 (Ke99 §4): "Hur länge?" as three buttons side by side (under each other when they do not fit).
    private var howLongRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: SayStartText.howLong)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            // A177 (D287, Ke103): "Tills jag stoppar" and a length of one's own ("Välj längd…"); on a narrow screen
            // the three first answers stand on one row and the two new ones on the next.
            SaySegments(options: SayHowLong.offered, title: { (option: SayHowLong) in SayStartText.title(option) },
                        selection: Binding(get: { howLong }, set: { storedHowLong = $0.rawValue }),
                        identifier: "say.howLong", firstRow: 3,
                        choose: (SayStartText.pickLength, { askingLength = true }), compact: isLowScreen)
            // Kelly (2026-12-01 21:40): the length, where the button says the time only, and the battery's words.
            if let line = SayStartText.underLine(when, howLong) {
                Text(verbatim: line)
                    .font(.footnote)
                    .foregroundStyle(SayText.dim)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("say.battery")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// A171 (Ke98 §3): Komprimera for one part. The shorter part takes its place; Ångra gives the whole text back.
    private func compress(_ part: NotePart, with compressor: SayCompressor) {
        guard !isCompressing else { return }
        let asked = text
        isCompressing = true
        Task {
            let outcome = await compressor.shorten(part.text)
            isCompressing = false
            guard text == asked else { return } // the text was changed meanwhile: it stays
            text = compression.took(outcome, forPart: part.id, in: asked)
            if let note = compression.note { AccessibilityNotification.Announcement(note).post() }
        }
    }

    /// A136 (D220, Kelly Ke75 §1): everything about how it sounds on one row, only when the field has text: the voice
    /// as a capsule (when the server has voices to choose) and the style as a free line. With the largest text the
    /// two stand on a row each.
    @ViewBuilder
    private var styleRow: some View {
        Rectangle().fill(SayText.edge).frame(height: 1).accessibilityHidden(true)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            if !model.sayVoices.isEmpty {
                Button {
                    focused = false
                    styleFocused = false
                    showsVoices = true
                } label: {
                    HStack(spacing: 4) {
                        Text(verbatim: voiceLabel).lineLimit(1)
                        Image(systemName: "chevron.down").font(.caption2.weight(.semibold)).accessibilityHidden(true)
                    }
                }
                .accessibilityLabel("Röst, \(voiceLabel)")
                .smallSayControl()
            }
            TextField("", text: $style, prompt: Text(verbatim: SayText.stylePrompt).foregroundStyle(SayText.ink.opacity(SayText.promptOpacity)))
                .font(.subheadline)
                .focused($styleFocused)
                .tint(SayText.accent)
                .submitLabel(.done)
                .onChange(of: style) { _, new in
                    if new.count > SaidText.maxStyleChars { style = String(new.prefix(SaidText.maxStyleChars)) }
                }
                .accessibilityLabel(SayText.stylePrompt)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                // A148: a finger's size. The field itself stays one line high (the audit still measures that line), so
                // the 44 points around it take the tap and put the cursor in the field.
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .onTapGesture { styleFocused = true }
        }
        #if DEBUG
        .onAppear { if let staged = SayText.stagedStyle, style.isEmpty { style = staged } }
        #endif
        // A140 (K99): the voice the server chose for this style, and why. The capsule changes it before Spela.
        if let picked, model.sayVoiceName(picked.voiceID) != nil {
            Text(verbatim: SayText.pickedLine(reason: picked.reason))
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
    }

    /// The voice capsule: "Blandat", the chosen voice, the one the server chose from the style, else the server's own
    /// voice by name (Kelly), else "Röst".
    private var voiceLabel: String {
        if sound.mix { return SayText.mixCapsule }
        return voice?.name ?? picked.flatMap { model.sayVoiceName($0.voiceID) } ?? model.sayDefaultVoice ?? SayText.voiceCapsule
    }

    /// A173 (Ke99 §5): the cost as a small line under the button; the server's own line when it refused (D212).
    @ViewBuilder
    private var costRow: some View {
        // Kelly (kop.md §2): after the server's no (402) the row is the same as before it, "120 krediter · du har 88 ·
        // Fyll på", when the credits are known; the sheet that Fyll på opens says when new credits come.
        if let refused, !isEmpty, !creditsShort {
            Text(verbatim: refused)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.updatesFrequently)
            if refused == SayBandText.needsReminders { SayNotificationsButton() } // D298 (Ke107 §4)
            // A134 (D218): the server said the credits do not cover it; the packs are one tap away.
            if model.shop != nil, tooMany || SayText.isAboutCredits(refused) {
                // D313: the 44 points are in the label, so the whole height takes the tap (outside the button it
                // only made room).
                Button { showsCredits = true } label: {
                    Text(verbatim: ShopText.refill).frame(minHeight: 44).contentShape(Rectangle())
                }
                .font(.footnote.weight(.semibold))
                .buttonStyle(.pressFeedback)
                .foregroundStyle(SayText.accent)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
        } else if readingAloudOff {
            Text(verbatim: CloudDrillAudio.unavailableLine).font(.footnote).foregroundStyle(SayText.dim).fixedSize(horizontal: false, vertical: true)
        } else if readByPhone {
            // A171 (Ke98 §4, D270): no cost to show: the phone reads, and nothing is counted.
            Text(verbatim: NoteText.phoneVoice)
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .center)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityIdentifier("say.phoneVoice")
        } else if let credits {
            let short = credits.cost > credits.left
            let line = SayText.buttonCostLine(cost: credits.cost, left: credits.left, subscription: model.quota?.subscription)
            Group {
                if short, model.shop != nil {
                    // A134 (Ke73 §2): "120 krediter · du har 88 · Fyll på"; the last words open the packs.
                    Button {
                        showsCredits = true
                    } label: {
                        // Kelly (review of A134): one text that flows, so "Fyll på" breaks like any word.
                        Text(SayText.refillLine(line))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: 44) // A148: a finger's size (the audit: "Hit area is too small")
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressFeedback) // A150: answers the touch on the way down
                    .accessibilityLabel("\(SayText.spokenCost(line)). \(ShopText.refill)") // Ke79
                } else {
                    // A150: the number rolls in place when the server's answer comes or the text changes.
                    Text(verbatim: line).contentTransition(SayMotion.number(reduceMotion))
                        .accessibilityLabel(SayText.spokenCost(line)) // Ke79: "Kostar 120 krediter"
                }
            }
            .font(short ? .footnote.weight(.semibold) : .footnote)
            .monospacedDigit()
            .foregroundStyle(short ? SayText.ink : SayText.dim)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, alignment: .center)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        } else if !isEmpty, model.quota?.isCredits != true {
            // A server that still counts questions.
            Text(verbatim: SayText.costLine(counts: counts, left: sameAsMade == nil ? model.quota?.left : nil, readingAloudOff: false))
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var addMenu: some View {
        Menu {
            Button(NoteText.snap, systemImage: "camera") { takePhotos() } // A171 (Ke98): first, and read on the phone
            Button("Välj bilder", systemImage: "photo") { isPickingPhotos = true }
            Button("Lägg till fil", systemImage: "doc") { isImporting = true }
            Button("Klistra in länk", systemImage: "link") {
                link = ""
                askingLink = true
            }
        } label: {
            // Kelly (review of A173): a "+" alone says nothing to a child.
            Label(SayStartText.addFile, systemImage: "plus").lineLimit(1)
        }
        .accessibilityLabel("Lägg till material")
        .disabled(isReadingMaterial)
        .smallSayControl()
    }

    private var tempoMenu: some View {
        // A136 (D220.1, Ke75 §3): "Skriv i takt" stands first; it is a tempo of its own (0,85× and pauses).
        let choice = Binding<Double>(get: { inPace ? Self.paceTag : tempo },
                                     set: { new in
                                         inPace = new == Self.paceTag
                                         if new != Self.paceTag { tempo = new }
                                     })
        return Menu {
            Picker("Tempo", selection: choice) {
                Text(verbatim: SayText.paceTitle).tag(Self.paceTag)
                ForEach(SayText.tempos, id: \.self) { Text(verbatim: SayText.tempo($0)).tag($0) }
            }
        } label: {
            // Kelly (review of A173): the number with its word, "Hastighet 1,0×".
            Text(verbatim: inPace ? SayText.paceCapsule : SayStartText.speed(SayText.tempo(tempo))).monospacedDigit().lineLimit(1).fixedSize()
        }
        .accessibilityLabel(inPace ? String(localized: "Tempo, \(SayText.paceTitle)") : SayText.spokenTempo(tempo)) // Ke79
        .smallSayControl()
    }

    /// The menu's tag for "Skriv i takt" (not a tempo).
    private static let paceTag: Double = -1

    /// What the button says: exactly what happens ("Spela nu", "Spela i en kvart"); after a Spela that gave up,
    /// "Försök igen".
    private var playTitle: String {
        SayStartText.playTitle(starting: isStarting, sheetIsUp: aiDesk?.flow.isAsking == true, canRetry: canRetry, when: when, howLong: howLong)
    }

    /// A173 (Ke99 §5; D215.1): the one big filled button, the whole width, there when there is a text to play.
    private var mainButton: some View {
        Button {
            play()
        } label: {
            HStack(spacing: 8) {
                // Kelly: Försök igen must not look as if it plays at once.
                if isStarting { ProgressView().controlSize(.small) } else { Image(systemName: canRetry ? "arrow.clockwise" : "play.fill").contentTransition(.symbolEffect(.replace)).accessibilityHidden(true) }
                // The three dots keep to the word before them: on two rows they never stand alone ("Making audio"
                // and then "…" on a row of its own, seen at the largest text on an iPhone SE).
                Text(verbatim: playTitle.replacingOccurrences(of: " …", with: "\u{00A0}…"))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    // Kelly (2026-12-09): with two rows the button is two rows high; the words are never cut.
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.title3.weight(.semibold)) // Ke104 (1): the one filled button, and the biggest words on the card
            .frame(maxWidth: .infinity, minHeight: 34)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(SayText.accent)
        // A148: a button that cannot be pressed still says what it is. Black on the dimmed fill was unreadable
        // ("Contrast failed" in the audit); the card's own text colour is 9:1 on it.
        .foregroundStyle(isStarting || tooMany ? SayText.ink.opacity(0.85) : Color.black)
        .disabled(isStarting || tooMany)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // A153: while Spela stands above the keyboard this one is behind the keyboard, wholly or half. It
        // steps aside (it keeps its place), so there is one Spela to see and one for VoiceOver to find.
        .opacity(playStandsAboveKeyboard ? 0 : 1)
        .accessibilityHidden(playStandsAboveKeyboard)
        .animation(SayMotion.change(reduceMotion), value: playStandsAboveKeyboard)
        // A153: where this button is on the screen, to know when the keyboard is in front of it.
        .onGeometryChange(for: ClosedRange<CGFloat>.self) { proxy in
            let frame = proxy.frame(in: .global)
            return min(frame.minY, frame.maxY)...max(frame.minY, frame.maxY)
        } action: { span in
            keyboard.button = span
            lookAtPlay()
        }
        .accessibilityIdentifier("say.play")
    }

    // MARK: A116, material into the field

    /// A171 (D276): the camera for notes. The pages' text is read on the phone ("Kolla texten"); the photos are
    /// never sent anywhere. (Before A171 they went to the server to be read.)
    private var camera: some View {
        NoteCamera { pages in
            takenPages = pages
            isTakingPhotos = false
        } onCancel: {
            isTakingPhotos = false
        }
    }

    /// The camera's sheet is down: the sheet with the text comes (two sheets cannot change places at once).
    private func checkTakenPages() {
        guard !takenPages.isEmpty else { return }
        noteCheck = NoteCheck(pages: takenPages)
        takenPages = []
    }

    /// As in Nytt prov (Ke50 §2): after a no to the camera the form says what to do instead of opening a black camera.
    private func takePhotos() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .denied || status == .restricted {
            materialNote = String(localized: "EarMind får inte använda kameran. Tillåt den i Inställningar, eller välj bilder ur bildbiblioteket.")
        } else {
            materialNote = nil
            isTakingPhotos = true
        }
    }

    private func addPhotos(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        var pages: [Data] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data),
               let jpeg = ExamMaterials.jpeg(image) {
                pages.append(jpeg)
            }
        }
        photoItems = []
        if !pages.isEmpty { noteCheck = NoteCheck(pages: pages) } // A171: read on the phone, as the camera's pages
    }

    /// Photos are read by the server (`/exam read`, K70): the pages' text, cleaned for reading aloud. Nothing is
    /// saved and nothing is counted by reading; the photos are not kept.
    private func readPages(_ pages: [Data]) async {
        guard !pages.isEmpty else { return }
        await reading {
            let draft = try await model.readText(DrillMaterial(pages: pages))
            return draft.parts.map(\.long).joined(separator: "\n")
        }
    }

    private func addFile(_ url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let name = url.lastPathComponent
        if url.pathExtension.lowercased() == "docx" {
            guard let data = try? Data(contentsOf: url) else { materialNote = String(localized: "\(name) gick inte att öppna."); return }
            await reading { try await model.maker.documentText(docx: data) } // iOS cannot read Word; the server does
            return
        }
        if let text = try? DocumentText.read(url) {
            add(text)
        } else if url.pathExtension.lowercased() == "pdf" {
            let scanned = await ExamMaterials.pages(from: url) // a scanned PDF has no text: its pages go as photos
            if scanned.isEmpty { materialNote = String(localized: "\(name) har ingen text som går att läsa. Fota sidorna i stället.") } else { await readPages(scanned) }
        } else {
            materialNote = String(localized: "\(name) har ingen text som går att läsa. Fota sidorna i stället.")
        }
    }

    /// D204 (Kevin's K81): the server reads the page; only its readable text comes back.
    private func addLink(_ pasted: String) async {
        guard let address = FetchedPage.address(pasted) else {
            materialNote = String(localized: "Det ser inte ut som en länk.")
            return
        }
        await reading { try await model.maker.fetchPage(address).text }
    }

    /// Runs one reading with "Läser materialet …", then puts the text in the field or says why not.
    private func reading(_ work: () async throws -> String) async {
        isReadingMaterial = true
        materialNote = nil
        do {
            let read = try await work()
            if read.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { materialNote = FetchedPage.unreadableLine } else { add(read) }
        } catch DrillMakingError.refused(let message) {
            materialNote = message // the server's own Swedish words (a blocked address, too big, not text …)
        } catch DrillMakingError.offline {
            materialNote = NetworkStatus.noNetworkLine
        } catch {
            materialNote = FetchedPage.unreadableLine
        }
        isReadingMaterial = false
    }

    /// After what is already there, and never more than the server reads.
    private func add(_ more: String) {
        let joined = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? more : text + "\n" + more
        text = String(joined.prefix(SaidText.maxChars))
    }

    /// "Spela om en timme": the text becomes the band's clip, and the band waits for its time. It is shown where
    /// the choices stood, with its countdown and Avbryt. When the band cannot wait (`band.problem` says why), the
    /// text stays in the field.
    private func playLater(on band: SayBandModel, after delay: TimeInterval? = nil) {
        guard let clip = band.addText(text, sound: sound) else { return }
        isStarting = true
        refused = nil
        let (when, howLong) = (self.when, self.howLong)
        Task {
            // A177: in an hour or at the chosen time, for as long as chosen. (The test mode's two minutes: `delay`.)
            let waits: Bool
            if let delay {
                waits = await band.playLater(after: delay, repeatMinutes: howLong.repeatMinutes)
            } else {
                waits = await band.playLater(when, howLong)
            }
            isStarting = false
            if waits {
                text = ""
                self.when = .now
                choice = nil
            } else {
                refused = band.problem
                band.remove(clip.id)
            }
        }
    }

    /// Spela: the same text again plays the sound that is already made; a new text is saved and started (counted
    /// then, D185). Either way the reading player comes up, and that is where it plays.
    private func play(fromLine: Int = 0) {
        focused = false
        styleFocused = false
        hasPlayed = true
        if when.isLater, let band = model.band { // A173 (D281), A177: the text waits on the band for its time
            playLater(on: band)
            return
        }
        isStarting = true
        let text = self.text
        let minutes: Int? = howLong.repeatMinutes // A173: once, or round for the chosen time
        let untilStopped = howLong.isUntilStopped // A177 (D287): or round and round until Stoppa
        let sound = self.sound // A136: its voice and style
        let inPace = self.inPace
        let picked = self.picked // A140: the voice the server chose, as it was shown
        refused = nil
        canRetry = false
        attempt += 1
        let mine = attempt
        // Toby (T36, 2026-11-18 18:00: without a network a new text said nothing at all): what Spela did is in the
        // log, one line per step, so the next run shows where it stopped.
        Log.repetition.info("Say: Spela pressed (attempt \(mine, privacy: .public), online \(NetworkStatus.shared.isOnline, privacy: .public))")
        Task {
            // A130: the model knows whether this text is already an exam (the same text never becomes two).
            let drill = await model.say(text, repeatMinutes: minutes, sound: sound, inPace: inPace, picked: picked, fromLine: fromLine,
                                        untilStopped: untilStopped)
            guard mine == attempt, isStarting else { // given up meanwhile: the line below stands
                Log.repetition.info("Say: answered after it was given up (attempt \(mine, privacy: .public))")
                return
            }
            if let drill {
                refused = model.sayRefusal(drill)
                if let refused { AccessibilityNotification.Announcement(refused).post() }
            }
            // Never silent: a Spela that neither plays nor has a line says the plain one.
            if refused == nil, !model.isSayingOnCard, !model.showsPlayer {
                refused = SayText.slowLine(online: NetworkStatus.shared.isOnline)
                canRetry = true
            }
            Log.repetition.info("Say: answered (plays \(model.isSayingOnCard || model.showsPlayer, privacy: .public), line \(refused ?? "-", privacy: .public))")
            isStarting = false
        }
        Task {
            // A135 (D219.3, Aron's phone 20:24): no spinner without an end. A144 (D225): looked at once a second.
            // After 8 s the line says that it takes longer than usual and the spinner goes on; after 25 s, or without
            // a network, it gives up: the error line and Försök igen. Nothing starts to play by itself later.
            // Toby (T36 after K100): the server answers fast now, and the card turns to "Gör ljudet …" before there
            // is any sound. The same clock goes on there until the first sound is heard; a text that plays is left
            // alone, and so is the player with the text on the screen.
            var clock = SayWaitClock(pressed: ContinuousClock.now)
            let firstPart = SaidText.parts(text).first?.count ?? 0
            var saidSlow = false
            waitNote = nil
            while true {
                try? await Task.sleep(for: .seconds(1))
                guard mine == attempt else { waitNote = nil; return }
                // A184 (D299): the sheet about third-party AI is up. Nothing is waited for until it is answered, so
                // reading it never ends in "Ljudet kunde inte hämtas"; the wait counts from the answer.
                if aiDesk?.flow.isAsking == true {
                    clock = SayWaitClock(pressed: ContinuousClock.now)
                    continue
                }
                // The text plays (or is read on the screen): nothing is waited for any more, so the button must not
                // stay "starting" after this, even if the call that started it has not come back.
                guard !model.showsPlayer else { waitNote = nil; isStarting = false; return }
                let onCard = model.isSayingOnCard
                if onCard {
                    guard let reader = model.session.reader, !reader.hasSounded else { waitNote = nil; isStarting = false; return }
                    if reader.isPaused { continue }
                } else if !isStarting {
                    return
                }
                let online = NetworkStatus.shared.isOnline
                let limit = onCard ? SayText.giveUpAfter(waitingForChars: firstPart) : SayText.giveUpAfter
                // Toby (T64): the first sound is waited for from when the server answered, and the phone's own
                // voice from when it took over; not from the press.
                let phoneReads = onCard && (model.session.drill.map(model.isReadByPhone) ?? false)
                let before = clock
                clock.look(onCard: onCard, phoneReads: phoneReads, now: ContinuousClock.now)
                if clock != before {
                    waitNote = nil
                    Log.repetition.info("Say: the wait counts from now (on the card \(onCard, privacy: .public), the phone reads \(phoneReads, privacy: .public))")
                }
                switch clock.says(SayText.wait(after: clock.elapsed(at: ContinuousClock.now), online: online, giveUpAfter: limit)) {
                case .quiet:
                    continue
                case .slow:
                    if onCard { waitNote = SayText.slowServerLine } else { refused = SayText.slowServerLine }
                    if !saidSlow {
                        saidSlow = true
                        AccessibilityNotification.Announcement(SayText.slowServerLine).post()
                    }
                case .gaveUp:
                    Log.repetition.info("Say: gave up (on the card \(onCard, privacy: .public), online \(online, privacy: .public))")
                    model.giveUpSay()
                    if onCard { model.end() } // back to the field; the sound goes on being made for Försök igen
                    waitNote = nil
                    isStarting = false
                    canRetry = true
                    let line = SayText.slowLine(online: online)
                    refused = line
                    AccessibilityNotification.Announcement(line).post()
                    return
                }
            }
        }
    }
}

private extension View {
    /// A173 (Ke99 §2a): the helpers under the field: toned capsules, a size a finger hits.
    func helpSayControl() -> some View {
        buttonStyle(SayCapsuleStyle()) // A178: solid, with an edge, a finger high
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// The field's small buttons: bordered, small, and growing no further than the app's other bars.
    func smallSayControl() -> some View {
        buttonStyle(.bordered)
            .controlSize(.small)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}
