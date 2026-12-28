import Foundation
import Observation

// A173 (D280, Kelly Ke99 `docs/design/sag-enkelt.md`): "Säg i AirPods" so simple that a child understands it: one
// question, three big choices, two small questions and one button. What the screen shows and says is decided here,
// so it can be tested without a screen. Everything else (voice, style, speed, Komprimera, the parts of D276) is one
// step in, under "Mer".

/// What one wants to hear in the ear: the three big choices.
enum SayChoice: String, CaseIterable, Sendable {
    case write
    case record
    case video

    var symbol: String {
        switch self {
        case .write: "square.and.pencil"
        case .record: "mic"
        case .video: "video"
        }
    }
}

/// "När?" D287 (Aron 2026-12-01: "när som helst, inte bara om en timma"): now, in an hour, or at a clock time today
/// or tomorrow. The wait is the same for all of them (D281): silence plays and the Lock Screen counts down.
enum SayWhen: Hashable, Sendable, CaseIterable, RawRepresentable {
    case now
    case inAnHour
    /// A clock time. One that has passed is the same time the next day.
    case at(Date)

    /// The choices that stand on the row by themselves; a chosen time is one more (A177).
    static var allCases: [SayWhen] { [.now, .inAnHour] }

    var rawValue: String {
        switch self {
        case .now: "now"
        case .inAnHour: "inAnHour"
        case .at(let date): "at:\(Int(date.timeIntervalSince1970))"
        }
    }

    init?(rawValue: String) {
        switch rawValue {
        case "now": self = .now
        case "inAnHour": self = .inAnHour
        default:
            guard rawValue.hasPrefix("at:"), let seconds = TimeInterval(rawValue.dropFirst(3)) else { return nil }
            self = .at(Date(timeIntervalSince1970: seconds))
        }
    }

    var isLater: Bool { self != .now }

    /// The clock time `hour:minute` as the next time it comes: today when it is still ahead, else tomorrow.
    static func time(hour: Int, minute: Int, after now: Date, calendar: Calendar = .current) -> SayWhen {
        .at(next(hour: hour, minute: minute, after: now, calendar: calendar))
    }

    static func next(hour: Int, minute: Int, after now: Date, calendar: Calendar = .current) -> Date {
        let time = DateComponents(hour: min(max(hour, 0), 23), minute: min(max(minute, 0), 59), second: 0)
        return calendar.nextDate(after: now, matching: time, matchingPolicy: .nextTime) ?? now.addingTimeInterval(24 * 3_600)
    }

    /// The moment it begins; nil for now. A clock time that has passed is taken as the next day's.
    func date(from now: Date, calendar: Calendar = .current) -> Date? {
        switch self {
        case .now:
            return nil
        case .inAnHour:
            return now.addingTimeInterval(3_600)
        case .at(let date):
            guard date <= now else { return date }
            let time = calendar.dateComponents([.hour, .minute], from: date)
            return Self.next(hour: time.hour ?? 0, minute: time.minute ?? 0, after: now, calendar: calendar)
        }
    }
}

/// "Hur länge?" D287 (Aron: "upprepa hur länge som helst"): once, for some minutes, or until Stoppa.
enum SayHowLong: Hashable, Sendable, CaseIterable, RawRepresentable {
    case once
    /// The whole of it again until this many minutes have passed.
    case minutes(Int)
    /// "Tills jag stoppar": again and again, with no end, until Stoppa.
    case untilStopped

    static let quarter = SayHowLong.minutes(15)
    static let hour = SayHowLong.minutes(60)
    /// The three that have stood on the row since D281.
    static var allCases: [SayHowLong] { [.once, .quarter, .hour] }
    /// D287: the row with "Tills jag stoppar"; "Välj längd…" gives `.minutes` of any length (A177).
    static var offered: [SayHowLong] { [.once, .quarter, .hour, .untilStopped] }

    static let key = "say.howLong"
    /// Stored while nothing is chosen.
    static let notChosen = -1
    static let storedUntilStopped = -2
    /// "Välj längd…": at most a day.
    static let longest = 24 * 60

    var rawValue: Int {
        switch self {
        case .once: 0
        case .minutes(let minutes): minutes
        case .untilStopped: Self.storedUntilStopped
        }
    }

    init?(rawValue: Int) {
        switch rawValue {
        case 0: self = .once
        case Self.storedUntilStopped: self = .untilStopped
        case 1...Self.longest: self = .minutes(rawValue)
        default: return nil
        }
    }

    /// Nil = read once, or with no end (`RepetitionSession.SayOptions`).
    var repeatMinutes: Int? {
        if case .minutes(let minutes) = self { return minutes }
        return nil
    }

    var isUntilStopped: Bool { self == .untilStopped }

    init(repeatMinutes: Int?, untilStopped: Bool = false) {
        self = untilStopped ? .untilStopped : (repeatMinutes.map { SayHowLong.minutes($0) } ?? .once)
    }

    /// D281 (Aron 2026-11-30): one press on Spela is enough. Until one says otherwise it plays once, now.
    static func chosen(stored: Int) -> SayHowLong { SayHowLong(rawValue: stored) ?? .once }
}

enum SayStart {
    /// The choices on offer. A recording and a video are clips, played by the phone's clip player (A174); until it
    /// is there only the text is offered, and the screen opens on it at once.
    static func choices(clips: Bool) -> [SayChoice] { clips ? SayChoice.allCases : [.write] }

    enum Face: Equatable, Sendable {
        /// The question and the big choices.
        case choices
        /// One choice, opened where it stood.
        case open(SayChoice)
        /// Something plays: the card says so, and stops it.
        case playing
    }

    static func face(chosen: SayChoice?, plays: Bool, offered: [SayChoice]) -> Face {
        if plays { return .playing }
        if let chosen, offered.contains(chosen) { return .open(chosen) }
        if offered.count == 1, let only = offered.first { return .open(only) }
        return .choices
    }

    /// An opened choice is closed (back to the three) only when there are others to choose.
    static func canClose(offered: [SayChoice]) -> Bool { offered.count > 1 }

    /// With clips on the band, or a band that waits for its time, the band stands where the three choices stood:
    /// what is to be played, and what waits, is always on the screen.
    static func showsBand(clips: Int, waits: Bool) -> Bool { clips > 0 || waits }

    /// A178 (Aron's phone 2026-12-01: after a recording he found no way to make another one; the three choices
    /// were replaced by the band, and "Lägg till fler" was a small line that had to be unfolded first). What stands
    /// under the question while no choice is open: without clips the three big choices; with clips the band, and
    /// on it the three choices as buttons, always there. So one more clip is one press away whatever the band
    /// holds, and when the last clip is removed the big choices are back at once.
    struct Front: Equatable, Sendable {
        var band: Bool
        var bigChoices: Bool
        /// The three choices as buttons on the band ("Lägg till fler").
        var addRow: Bool
    }

    static func front(clips: Int, waits: Bool) -> Front {
        let band = showsBand(clips: clips, waits: waits)
        return Front(band: band, bigChoices: !band, addRow: clips > 0)
    }

    /// Kelly Ke104 (part 2): on a low screen (an iPhone SE, 667 points) Spela must be in sight without scrolling when
    /// a choice is open. There the card is a little tighter: the field shows two rows while it is not written in,
    /// and the answers and the small rows are lower. (An iPhone mini is 812 points and has the room.)
    static func isLow(screenHeight: Double?) -> Bool { screenHeight.map { $0 < 700 } ?? false }

    /// D289 (Deangelo 2026-12-01, after Kelly's Ke102): the row "Egna kommandon" under Mer is not shown until one's
    /// own words steer the band (Angela Schrute's A179). Today the commands are heard only in the listening modes, and
    /// "Säg i AirPods" has no microphone while something plays, so the row would promise what does not happen.
    /// Set to true when A179 is green on main.
    static let showsOwnCommands = false

    /// Kelly §19.6: "Mer" in the sheet Uppspelning is one folded row for the one who only wants to listen. A style
    /// already written opens it, so a word that changes the sound is not folded away.
    static func moreStartsOpen(style: String) -> Bool { !style.trimmingCharacters(in: .whitespaces).isEmpty }

    /// What "Mer" hides that is not as it usually is, so nothing changes the sound unseen: the chosen voice, the
    /// style's first word, another speed. Nil when all of it is as usual.
    static func changed(voice: String?, style: String, tempo: String?) -> String? {
        let word = style.split(whereSeparator: { $0 == " " || $0 == "," }).first.map(String.init)
        let all = [voice, word, tempo].compactMap { $0 }.filter { !$0.isEmpty }
        return all.isEmpty ? nil : all.joined(separator: " · ")
    }

    // MARK: Ke111 (D335, Kelly's review `docs/design/genomgang-1-1.md` §2–§4)

    /// What stands under the question. Ke111 §2: the field for the notes lies open, nothing is chosen first. A
    /// recording and a video open where the field stood; with clips on the band the band stands there (A178), and
    /// "Skriv" on it opens the field. What plays has its card above all of it (§6): the field stays under it, the
    /// band and an opened choice step aside until it has stopped.
    enum Stand: Equatable, Sendable {
        case field
        case band
        /// Spela in or Bifoga en video.
        case open(SayChoice)
        /// Only the card of what plays.
        case nothing
    }

    static func stand(chosen: SayChoice?, plays: Bool, bandShown: Bool, offered: [SayChoice]) -> Stand {
        if let chosen, chosen != .write, offered.contains(chosen) { return plays ? .nothing : .open(chosen) }
        if chosen == nil, bandShown { return plays ? .nothing : .band }
        return .field
    }

    /// The field was opened from the band ("Skriv" under Lägg till fler): it then has a way back to the band.
    static func goesBackToBand(chosen: SayChoice?, bandShown: Bool) -> Bool { chosen == .write && bandShown }

    /// Ke111 §2: Spela in and Bifoga en video are two plain rows under the empty field. With a text there is one
    /// button instead; nothing is recorded while something plays; and the band has its own three choices.
    static func rows(isEmpty: Bool, plays: Bool, bandShown: Bool, offered: [SayChoice]) -> [SayChoice] {
        guard isEmpty, !plays, !bandShown else { return [] }
        return offered.filter { $0 != .write }
    }

    /// Ke111 §16 (Toby's T78, Kelly), D357: with an empty field the menu "Fler sätt" has Lägg till fil, Klistra in
    /// länk and Välj bilder. With a text they are under Ändra (Mer in Uppspelning).
    static func showsMaterialRow(isEmpty: Bool, plays: Bool, bandShown: Bool) -> Bool { isEmpty && !plays && !bandShown }

    /// The third button under the field. Ke111 §2: "Skriv åt mig" becomes "Sammanfatta" when the text is long enough
    /// to shorten (`SayCompression.offers`), and after it "Ångra".
    enum Helper: Equatable, Sendable { case write, summarize, undo }

    static func helper(canUndo: Bool, offersSummary: Bool, hasWriter: Bool) -> Helper? {
        if canUndo { return .undo }
        guard hasWriter else { return nil }
        return offersSummary ? .summarize : .write
    }

    /// Kelly §19.8: while something plays, an empty field under its card looked as if something new had to be put
    /// in. It is one row then ("Lägg in något nytt") and opens with a tap. Never while it is written in or says
    /// something (a share, a page being read, a note), and never once it has been opened.
    static func foldsField(plays: Bool, isEmpty: Bool, opened: Bool, writing: Bool, saysSomething: Bool) -> Bool {
        plays && isEmpty && !opened && !writing && !saysSomething
    }

    /// Kelly Ke104 (3): the screen's one question is its big heading while the open field stands under it. It is
    /// smaller when the band or an opened choice stands there, and on a low screen once there is a text or something
    /// plays, so that Spela is in sight there too.
    static func bigQuestion(stand: Stand, lowScreen: Bool, isEmpty: Bool, plays: Bool) -> Bool {
        stand == .field && !(lowScreen && (!isEmpty || plays))
    }

    /// Ke111 §3: the field shows at most six rows and then "…". Four on a low screen (an iPhone SE) and three at
    /// the largest text sizes, so the button is in sight without scrolling (Ke104 part 2).
    static func fieldRows(lowScreen: Bool, largeText: Bool) -> Int { largeText ? 3 : lowScreen ? 4 : 6 }

    /// Ke111 §2: the empty field is at least this high (it is seen to be a place to write in).
    static func fieldMinHeight(lowScreen: Bool) -> Double { lowScreen ? 72 : 104 }

    /// The line under the button: when and how long, who reads, what it costs. An unknown part leaves no gap.
    static func line(summary: String, voice: String?, cost: String?) -> [String] {
        [summary, voice, cost].compactMap { $0 }.filter { !$0.isEmpty }
    }

    /// Ke111 §2: the bottom row of Start (Nytt prov) lay over the card's lower part on a small phone. It is hidden
    /// while the field has a text or the keyboard is up.
    static func hidesBottomRow(fieldHasText: Bool, keyboardIsUp: Bool) -> Bool { fieldHasText || keyboardIsUp }

    /// Ke111 §3: the text in the field has a place it was left in, and it is to play now: the button goes on from
    /// that place ("Fortsätt"). Spela never writes over the place unless "Börja om" was chosen. What is to start at
    /// a later time starts from its beginning.
    static func continues(hasPlace: Bool, when: SayWhen) -> Bool { hasPlace && when == .now }

    /// Ke111 §4: "När?" as the system's segments: Nu · Om en timme · a time of one's own.
    static func whenSegment(_ when: SayWhen) -> Int {
        switch when {
        case .now: 0
        case .inAnHour: 1
        case .at: 2
        }
    }

    /// Ke111 §12 (Kelly, 17 Dec): a band's line says who reads, as a text's does. Every text clip keeps the voice
    /// it was made with, so there is a name to say only when they all have the same one ("Blandat" when they all
    /// mix); nothing when they differ, when the band has no text, or when the name is not known.
    static func bandVoice(_ sounds: [SaySound], name: (String) -> String?, defaultName: String?, mixTitle: String) -> String? {
        guard let first = sounds.first, sounds.allSatisfy({ $0.voiceID == first.voiceID && $0.mix == first.mix }) else { return nil }
        if first.mix { return mixTitle }
        if let id = first.voiceID { return name(id) }
        return defaultName
    }

    /// Ke111 §12 (Kelly, 17 Dec): the system's segments do not grow with the text, so from the first of the largest
    /// text sizes "När?" is a row with a menu, as "Hur länge?" is. Below that it is the segments.
    static func whenIsARow(largeText: Bool) -> Bool { largeText }
}

/// Ke111 §2: what Start needs to know about the field: the bottom row steps aside while it has a text, and the
/// credits come back to the bar only when they do not cover that text. Set by the field, read by Start.
@MainActor
@Observable
final class SayStage {
    var fieldHasText = false
    var creditsShort = false
    /// D340: set by Start. A page of Start's own is open over the field (an exam's page, Skolans prov), so a share
    /// waits. (Sheets and the player are seen by the field itself.)
    var startIsCovered = false
    /// D340: counted up by the field when it has taken a share. Start then shows itself from its top.
    var shareArrivals = 0
}

/// Kelly's words (Ke99 §8). No technical words on the first screen.
enum SayStartText {
    static var question: String { String(localized: "Vad vill du höra i örat?") }

    static func title(_ choice: SayChoice) -> String {
        switch choice {
        case .write: String(localized: "Skriv eller klistra in")
        case .record: String(localized: "Spela in")
        case .video: String(localized: "Bifoga en video")
        }
    }

    static func line(_ choice: SayChoice) -> String {
        switch choice {
        case .write: String(localized: "Skriv själv, eller låt oss skriva åt dig.") // (the band's own row; the field has no line)
        // D281 (Aron): what one records is played just as it is: no made voice and no credits.
        case .record: String(localized: "Din egen röst, gratis.")
        case .video: String(localized: "Ljudet spelas i dina AirPods.") // Ke111 §2: one row's worth
        }
    }

    // Ke111 (D335) §2–§4
    static var notesPrompt: String { String(localized: "Skriv eller klistra in dina anteckningar") }
    static var paste: String { String(localized: "Klistra in") }
    static var snap: String { String(localized: "Fota") }
    static var clear: String { String(localized: "Rensa texten") }
    static var playInAirPods: String { String(localized: "Spela i AirPods") }
    static var notEnough: String { String(localized: "Krediterna räcker inte") }
    static var playback: String { String(localized: "Uppspelning") }
    static var voice: String { String(localized: "Röst") }
    static var speedTitle: String { String(localized: "Hastighet") }
    static var time: String { String(localized: "Tid") }
    static var repeatsAreFree: String { String(localized: "Upprepningar kostar inget. En ny röst blir nytt ljud.") }
    /// What VoiceOver says "Ändra" leads to.
    static var changeHint: String { String(localized: "När, hur länge, röst och hastighet") }
    /// The band's Ändra: its sheet has when and for how long.
    static var bandChangeHint: String { String(localized: "När och hur länge") }
    /// Ke111 §6: where the reading is, on the card of what plays: "Mening 4 av 12".
    static func sentence(_ number: Int, of count: Int) -> String { String(localized: "Mening \(number) av \(count)") }

    /// The one button follows when it plays (Ke99/Ke103): "Spela i AirPods" now, else "Spela om en timme",
    /// "Spela 07:00", "Spela i morgon 07:00". How long stands in the line under it.
    static func playNow(_ when: SayWhen, now: Date = Date(), calendar: Calendar = .current, locale: Locale = .current) -> String {
        when == .now ? playInAirPods : play(when, .once, now: now, calendar: calendar, locale: locale)
    }

    /// What the button says while Spela waits (as `playTitle`, without the length).
    static func mainTitle(starting: Bool, sheetIsUp: Bool, canRetry: Bool, when: SayWhen, continues: Bool = false) -> String {
        if canRetry { return String(localized: "Försök igen") }
        if starting, !sheetIsUp { return String(localized: "Gör ljudet …") }
        return continues ? goOn : playNow(when)
    }

    /// Ke111 §3: a text that was left in the middle: the button goes on from there, and the line under it says
    /// where ("Mening 7 av 12") with "Börja om" beside it.
    static var goOn: String { String(localized: "Fortsätt") }
    static var startOver: String { String(localized: "Börja om") }
    /// `sentence` is the saved one, counted from 0.
    static func leftAt(sentence: Int, of count: Int) -> String { self.sentence(min(sentence + 1, count), of: count) }

    /// How long, as it stands after the time in the line: "en gång", "i en kvart", "i 1 tim 30 min".
    static func lengthWords(_ howLong: SayHowLong) -> String {
        switch howLong {
        case .once: String(localized: "en gång")
        case .minutes(15): String(localized: "i en kvart")
        case .minutes(60): String(localized: "i en timme")
        case .minutes(let minutes): String(localized: "i \(length(minutes))")
        case .untilStopped: String(localized: "tills jag stoppar")
        }
    }

    /// The first words of the line under the button: "Nu, en gång", "Om en timme, i en kvart".
    static func summary(_ when: SayWhen, _ howLong: SayHowLong, now: Date = Date(), calendar: Calendar = .current,
                        locale: Locale = .current) -> String {
        String(localized: "\(title(when, now: now, calendar: calendar, locale: locale)), \(lengthWords(howLong))")
    }

    // Spela in (Ke99 §2b)
    static var recordPrompt: String { String(localized: "Spela in här vad du vill säga.") }
    static var listen: String { String(localized: "Lyssna") }
    static var stopListening: String { String(localized: "Sluta lyssna") }
    static var recordAgain: String { String(localized: "Spela in igen") }
    static var recordStays: String { String(localized: "Ljudet stannar på din telefon. Det är gratis.") }
    static var microphoneOnly: String { String(localized: "Mikrofonen används bara medan du spelar in.") }

    // Bifoga en video (Ke99 §2c)
    static var chooseVideo: String { String(localized: "Välj video") }
    static var fromFiles: String { String(localized: "Välj i Filer") }
    static var takingOut: String { String(localized: "Tar ut ljudet …") }
    static var videoStays: String { String(localized: "Vi tar bara ljudet. Videon lämnar inte din telefon. Det är gratis.") }

    // Lägg till fler (Ke99 §6)
    /// A178: the three choices as small buttons on the band, one word each.
    static func short(_ choice: SayChoice) -> String {
        switch choice {
        case .write: String(localized: "Skriv")
        case .record: String(localized: "Spela in")
        case .video: String(localized: "Video")
        }
    }
    static var clipActions: String { String(localized: "Mer om klippet") }
    /// D313 (the VoiceOver pass): a clip's button says which clip it is for ("Mer om klippet, Fotosyntesen"): every
    /// row of the band has the same buttons, and they all said the same.
    static func spoken(_ action: String, clip name: String) -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? action : "\(action), \(name)"
    }
    /// Kelly §19.8: the folded field while something plays.
    static var putInNew: String { String(localized: "Lägg in något nytt") }
    static var addMore: String { String(localized: "Lägg till en text till") } // Kelly §19.2
    /// Punkt 43 (Kelly): the heading over Skriv, Spela in and Video on the band; they add more than a text.
    static var addMoreHeading: String { String(localized: "Lägg till mer") }
    static var addToBand: String { String(localized: "Lägg till") }
    static var moveUp: String { String(localized: "Flytta upp") }
    static var moveDown: String { String(localized: "Flytta ned") }
    static var remove: String { String(localized: "Ta bort") }

    // Om en timme (D281). The countdown's words are the Lock Screen's (`SayBandText.startsIn`).
    static var cancelLater: String { String(localized: "Avbryt") }
    /// The hidden choice in the test mode, for trying the wait on a phone without waiting an hour.
    static var inTwoMinutes: String { String(localized: "Om 2 minuter (test)") }
    /// The card while a band plays: "Spelar i AirPods · Klipp 2 av 3".
    static func playing(clip: Int, of count: Int) -> String {
        String(localized: "Spelar i AirPods") + " · " + SayBandText.place(clip, of: count)
    }

    // Skriv eller klistra in
    static var writeForMe: String { String(localized: "Skriv åt mig") }
    static var writing: String { String(localized: "Skriver …") }
    static var summarize: String { String(localized: "Sammanfatta") }
    static var summarizing: String { String(localized: "Sammanfattar …") }
    static var about: String { String(localized: "Vad ska det handla om?") }
    static var example: String { String(localized: "T.ex. glosor vecka 12, eller fotosyntesen för åk 8") }
    static var write: String { String(localized: "Skriv") }
    static var written: String { String(localized: "Skrivet åt dig. Ändra om du vill.") }
    static var summarized: String { String(localized: "Kortare nu. Ändra om du vill.") }
    /// Ke102 (D286): neither the server nor the phone's model could write: a way on is said.
    static var writeFailed: String { String(localized: "Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv.") }
    static var summarizeFailed: String { String(localized: "Det gick inte att sammanfatta just nu. Försök igen om en stund.") }
    static var writeHint: String { String(localized: "Skriver en kort text om det du ber om. Inget spelas förrän du trycker Spela.") }
    static var summarizeHint: String { String(localized: "Gör texten kortare med det viktigaste. Inget spelas förrän du trycker Spela.") }

    // När? and Hur länge?
    static var when: String { String(localized: "När?") }
    static func title(_ when: SayWhen, now: Date = Date(), calendar: Calendar = .current, locale: Locale = .current) -> String {
        switch when {
        case .now: String(localized: "Nu")
        case .inAnHour: String(localized: "Om en timme")
        // D287 (Ke103): the chosen time as the choice says it: "07:00", "I morgon 07:00".
        case .at: SayBandText.clockTitle(when.date(from: now, calendar: calendar) ?? now, now: now, calendar: calendar, locale: locale)
        }
    }
    /// D287 (Ke103): the choice that opens the wheel.
    static var pickTime: String { String(localized: "Välj tid…") }
    static var pickLength: String { String(localized: "Välj längd…") }
    /// Until it is tried on a phone that the app can begin by itself with the screen locked, the reminder's line is
    /// the true one (Ke99 §3 and §9, D209).
    static var laterReminder: String { String(localized: "Om en timme får du en påminnelse. Tryck på den, så börjar det.") }
    static var laterStarts: String { String(localized: "Det börjar om en timme. Ha dina AirPods i.") }

    static var howLong: String { String(localized: "Hur länge?") }
    static func title(_ howLong: SayHowLong) -> String {
        switch howLong {
        case .once: String(localized: "En gång")
        case .minutes(15): String(localized: "I en kvart")
        case .minutes(60): String(localized: "I en timme")
        case .minutes(let minutes): length(minutes) // D287: a chosen length, as its choice says it: "1 tim 30 min"
        case .untilStopped: String(localized: "Tills jag stoppar")
        }
    }

    /// D287 (Ke103): a length chosen freely: "45 min", "2 tim", "1 tim 30 min".
    static func length(_ minutes: Int) -> String {
        let (hours, rest) = (minutes / 60, minutes % 60)
        if hours == 0 { return String(localized: "\(minutes) min") }
        return rest == 0 ? String(localized: "\(hours) tim") : String(localized: "\(hours) tim \(rest) min")
    }

    /// The one button says exactly what happens (Ke99 §5; Ke103 for a chosen time, a chosen length and no end:
    /// "Spela 07:00", "Spela i morgon 07:00, i en timme", "Spela nu, tills jag stoppar", "Spela nu, i 1 tim 30 min").
    static func play(_ when: SayWhen, _ howLong: SayHowLong, now: Date = Date(), calendar: Calendar = .current,
                     locale: Locale = .current) -> String {
        switch (when, howLong) {
        case (.now, .minutes(15)): return String(localized: "Spela i en kvart")
        case (.now, .minutes(60)): return String(localized: "Spela i en timme")
        case (.inAnHour, .minutes(15)): return String(localized: "Spela om en timme, i en kvart")
        case (.inAnHour, .minutes(60)): return String(localized: "Spela om en timme, i en timme")
        default: break
        }
        let start: String
        switch when {
        case .now:
            start = String(localized: "Spela nu")
        case .inAnHour:
            start = String(localized: "Spela om en timme")
        case .at:
            let date = when.date(from: now, calendar: calendar) ?? now
            let clock = SayBandText.clock(date, calendar: calendar, locale: locale)
            start = calendar.isDate(date, inSameDayAs: now) ? String(localized: "Spela \(clock)") : String(localized: "Spela i morgon \(clock)")
        }
        let length: String
        switch howLong {
        case .once: return start
        case .minutes(15): length = String(localized: "i en kvart")
        case .minutes(60): length = String(localized: "i en timme")
        case .minutes(let minutes): length = String(localized: "i \(Self.length(minutes))")
        case .untilStopped: length = String(localized: "tills jag stoppar")
        }
        return String(localized: "\(start), \(length)")
    }

    /// Kelly (2026-12-01 21:40): a chosen clock time and a length do not fit the button on one row
    /// ("Spela i morgon 07:00, i 1 tim 30 min"). The button then says the time only, and the length stands in the
    /// line above it. Nu and Om en timme keep the length in the button.
    static func splitsLength(_ when: SayWhen, _ howLong: SayHowLong) -> Bool {
        if case .at = when { return howLong != .once }
        return false
    }

    /// What the one button says: `play`, without the length where it has its own line.
    static func button(_ when: SayWhen, _ howLong: SayHowLong, now: Date = Date(), calendar: Calendar = .current,
                       locale: Locale = .current) -> String {
        play(when, splitsLength(when, howLong) ? .once : howLong, now: now, calendar: calendar, locale: locale)
    }

    /// The small line above the button: the length where the button does not say it, and the battery's words for
    /// a long wait or no end. "I 1 tim 30 min. Det drar batteri. Ladda gärna telefonen."
    static func underLine(_ when: SayWhen, _ howLong: SayHowLong, now: Date = Date(), calendar: Calendar = .current) -> String? {
        var parts: [String] = []
        if splitsLength(when, howLong) { parts.append(lengthLine(howLong)) }
        if SayBandText.saysBattery(when, howLong, now: now, calendar: calendar) { parts.append(SayBandText.battery) }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// A length as a sentence of its own: "I en kvart.", "I 1 tim 30 min.", "Tills du stoppar."
    static func lengthLine(_ howLong: SayHowLong) -> String {
        switch howLong {
        case .once, .minutes(15), .minutes(60): title(howLong) + "."
        case .minutes(let minutes): String(localized: "I \(length(minutes)).")
        case .untilStopped: String(localized: "Tills du stoppar.")
        }
    }

    /// What Spela says. Kelly (2026-12-09): while the sound is made the button was grey with only a spinner; it says
    /// "Gör ljudet …" then. Not while the sheet about third-party AI is up: nothing is made before the answer.
    static func playTitle(starting: Bool, sheetIsUp: Bool, canRetry: Bool, when: SayWhen, howLong: SayHowLong) -> String {
        if canRetry { return String(localized: "Försök igen") }
        if starting, !sheetIsUp { return String(localized: "Gör ljudet …") }
        return button(when, howLong)
    }

    /// D287: the card while it repeats with no end.
    static var untilStopped: String { String(localized: "Upprepas tills du stoppar") }

    // The small line under the button
    static var free: String { String(localized: "Gratis") }
    /// "Kostar 120 krediter. Upprepningar är gratis."; nothing to pay is "Gratis".
    static func cost(_ credits: Int) -> String {
        credits <= 0 ? free : String(localized: "Kostar \(CreditText.credits(credits)). Upprepningar är gratis.")
    }

    // Mer
    /// Kelly (review of A173): the two small buttons under Mer have words: "+ Lägg till fil", "Hastighet 1,0×".
    static var addFile: String { String(localized: "Lägg till fil") }
    /// D357 (Kelly §19.1): the one row under the empty field that opens the menu with a file, a link, pictures, a
    /// recording and a video. Without clips (no band, A174) the menu has a file, a link and pictures only.
    static var moreWays: String { String(localized: "Fler sätt") }
    static func moreWaysLine(clips: Bool) -> String {
        clips ? String(localized: "Fil, länk, inspelning eller video.") : fileOrLinkLine
    }
    static var fileOrLinkLine: String { String(localized: "Pdf, Word, bilder eller en webbsida.") }
    static func speed(_ tempo: String) -> String { String(localized: "Hastighet \(tempo)") }
    static var more: String { String(localized: "Mer") }
    static var less: String { String(localized: "Mindre") }
    static var moreHint: String { String(localized: "Röst, hastighet och fler sätt att lägga till text") }
    static var close: String { String(localized: "Tillbaka till valen") }

    /// The card while a text plays once: nothing counts down.
    static var playsOnce: String { String(localized: "Spelas en gång") }

    // A177 (D287, Kelly Ke103 §11): the wheels of "Välj tid…" and "Välj längd…" (the choices' own words are
    // `pickTime` and `pickLength`).
    static var whenStart: String { String(localized: "När ska det börja?") }
    static var hoursUnit: String { String(localized: "tim") }
    static var minutesUnit: String { String(localized: "min") }
    /// The two answers as one row on a low screen: "Nu · En gång", "07:00 · Tills jag stoppar".
    static func answers(_ when: SayWhen, _ howLong: SayHowLong, now: Date = Date()) -> String {
        "\(title(when, now: now)) · \(title(howLong))"
    }
    /// The button that unfolds the two questions. Kelly (2026-12-01): in English it is "Change" ("Edit", which the
    /// catalog has for "Ändra", sounds like editing the text; here one changes the time and the length). The
    /// catalog's keys are the Swedish words, and "Ändra" is one key, so the English stands here.
    static var change: String { AppLanguage.current == .en ? "Change" : String(localized: "Ändra") }
    /// The waiting card, under the time it starts.
    static var keepAirPodsIn: String { String(localized: "Ha dina AirPods i.") }
}
