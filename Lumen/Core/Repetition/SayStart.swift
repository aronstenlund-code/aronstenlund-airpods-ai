import Foundation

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

/// "När?"
enum SayWhen: String, CaseIterable, Sendable {
    case now
    case inAnHour
}

/// "Hur länge?"
enum SayHowLong: Int, CaseIterable, Sendable {
    case once = 0
    case quarter = 15
    case hour = 60

    static let key = "say.howLong"
    /// Stored while nothing is chosen.
    static let notChosen = -1

    /// Nil = read once (`RepetitionSession.SayOptions`).
    var repeatMinutes: Int? { self == .once ? nil : rawValue }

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

    /// D289 (Deangelo 2026-12-01, after Kelly's Ke102): the row "Egna kommandon" under Mer is not shown until one's
    /// own words steer the band (Angela Schrute's A179). Today the commands are heard only in the listening modes, and
    /// "Säg i AirPods" has no microphone while something plays, so the row would promise what does not happen.
    /// Set to true when A179 is green on main.
    static let showsOwnCommands = false

    /// What "Mer" hides that is not as it usually is, so nothing changes the sound unseen: the chosen voice, the
    /// style's first word, another speed. Nil when all of it is as usual.
    static func changed(voice: String?, style: String, tempo: String?) -> String? {
        let word = style.split(whereSeparator: { $0 == " " || $0 == "," }).first.map(String.init)
        let all = [voice, word, tempo].compactMap { $0 }.filter { !$0.isEmpty }
        return all.isEmpty ? nil : all.joined(separator: " · ")
    }
}

/// Kelly's words (Ke99 §8). No technical words on the first screen.
enum SayStartText {
    static var question: String { String(localized: "Vad vill du höra i örat?") }
    static var intro: String {
        String(localized: "Du kan spela in här vad du vill säga, eller så kan du bifoga en video, så tar vi ut ljudet och spelar det i dina AirPods.")
    }

    static func title(_ choice: SayChoice) -> String {
        switch choice {
        case .write: String(localized: "Skriv eller klistra in")
        case .record: String(localized: "Spela in")
        case .video: String(localized: "Bifoga en video")
        }
    }

    static func line(_ choice: SayChoice) -> String {
        switch choice {
        case .write: String(localized: "Skriv själv, eller låt oss skriva åt dig.")
        // D281 (Aron): what one records is played just as it is: no made voice and no credits.
        case .record: String(localized: "Din egen röst, gratis.")
        case .video: String(localized: "Vi tar ut ljudet och spelar det i dina AirPods.")
        }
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
    static var addMore: String { String(localized: "Lägg till fler") }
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
    static var fieldPrompt: String { String(localized: "Skriv eller klistra in här") }
    static var writeForMe: String { String(localized: "Skriv åt mig") }
    static var writing: String { String(localized: "Skriver …") }
    static var summarize: String { String(localized: "Sammanfatta") }
    static var summarizing: String { String(localized: "Sammanfattar …") }
    static var about: String { String(localized: "Vad ska det handla om?") }
    static var example: String { String(localized: "T.ex. glosor vecka 12, eller fotosyntesen för åk 8") }
    static var write: String { String(localized: "Skriv") }
    static var orSnap: String { String(localized: "eller fota en sida") }
    static var written: String { String(localized: "Skrivet åt dig. Ändra om du vill.") }
    static var summarized: String { String(localized: "Kortare nu. Ändra om du vill.") }
    static var writeFailed: String { String(localized: "Det gick inte att skriva just nu. Försök igen om en stund.") }
    static var summarizeFailed: String { String(localized: "Det gick inte att sammanfatta just nu. Försök igen om en stund.") }
    static var writeHint: String { String(localized: "Skriver en kort text om det du ber om. Inget spelas förrän du trycker Spela.") }
    static var summarizeHint: String { String(localized: "Gör texten kortare med det viktigaste. Inget spelas förrän du trycker Spela.") }

    // När? and Hur länge?
    static var when: String { String(localized: "När?") }
    static func title(_ when: SayWhen) -> String {
        switch when {
        case .now: String(localized: "Nu")
        case .inAnHour: String(localized: "Om en timme")
        }
    }
    /// Until it is tried on a phone that the app can begin by itself with the screen locked, the reminder's line is
    /// the true one (Ke99 §3 and §9, D209).
    static var laterReminder: String { String(localized: "Om en timme får du en påminnelse. Tryck på den, så börjar det.") }
    static var laterStarts: String { String(localized: "Det börjar om en timme. Ha dina AirPods i.") }

    static var howLong: String { String(localized: "Hur länge?") }
    static func title(_ howLong: SayHowLong) -> String {
        switch howLong {
        case .once: String(localized: "En gång")
        case .quarter: String(localized: "I en kvart")
        case .hour: String(localized: "I en timme")
        }
    }

    /// The one button says exactly what happens (Ke99 §5).
    static func play(_ when: SayWhen, _ howLong: SayHowLong) -> String {
        switch (when, howLong) {
        case (.now, .once): String(localized: "Spela nu")
        case (.now, .quarter): String(localized: "Spela i en kvart")
        case (.now, .hour): String(localized: "Spela i en timme")
        case (.inAnHour, .once): String(localized: "Spela om en timme")
        case (.inAnHour, .quarter): String(localized: "Spela om en timme, i en kvart")
        case (.inAnHour, .hour): String(localized: "Spela om en timme, i en timme")
        }
    }

    // The small line under the button
    static var free: String { String(localized: "Gratis") }
    /// "Kostar 120 krediter. Upprepningar är gratis."; nothing to pay is "Gratis".
    static func cost(_ credits: Int) -> String {
        credits <= 0 ? free : String(localized: "Kostar \(CreditText.credits(credits)). Upprepningar är gratis.")
    }

    // Mer
    /// Kelly (review of A173): the two small buttons under Mer have words: "+ Lägg till fil", "Hastighet 1,0×".
    static var addFile: String { String(localized: "Lägg till fil") }
    static func speed(_ tempo: String) -> String { String(localized: "Hastighet \(tempo)") }
    static var more: String { String(localized: "Mer") }
    static var less: String { String(localized: "Mindre") }
    static var moreHint: String { String(localized: "Röst, hastighet och fler sätt att lägga till text") }
    static var close: String { String(localized: "Tillbaka till valen") }

    /// The card while a text plays once: nothing counts down.
    static var playsOnce: String { String(localized: "Spelas en gång") }

    // A177 (D287, Kelly Ke103 §11): the free answers of "När?" and "Hur länge?"
    static var chooseTime: String { String(localized: "Välj tid…") }
    static var whenStart: String { String(localized: "När ska det börja?") }
    static var chooseLength: String { String(localized: "Välj längd…") }
    static var hoursUnit: String { String(localized: "tim") }
    static var minutesUnit: String { String(localized: "min") }
}
