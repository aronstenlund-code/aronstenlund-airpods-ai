import Foundation
import Observation

/// A174 (D280, Kelly Ke99 §6): one thing to hear in "Säg i AirPods". A text read by a voice, the user's own recording,
/// or the sound of a video. Recordings and video sound are files on this phone only; nothing of them is sent anywhere.
struct SayClip: Codable, Identifiable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable { case text, recording, video }

    var id = UUID()
    var kind: Kind
    /// A text: the words as written. It is read by a voice when the band is played, as the same said text as before
    /// (the same words and voice are the same sound, so nothing is made or counted twice).
    var text: String?
    /// A136: how a text should sound.
    var voiceID: String?
    var style: String?
    var mixVoices: Bool?
    /// A recording or a video's sound: its file in the band's own folder.
    var file: String?
    /// A video: its first picture (JPEG) in the same folder, for the card.
    var poster: String?
    /// Its length in seconds. A text's is about, from its characters.
    var seconds: Double

    var sound: SaySound { SaySound(voiceID: voiceID, style: style, mix: mixVoices == true) }

    static func text(_ text: String, sound: SaySound = .plain) -> SayClip {
        SayClip(kind: .text, text: text, voiceID: sound.voiceID, style: sound.style, mixVoices: sound.mix ? true : nil,
                seconds: NoteParts.seconds(chars: text.count))
    }

    /// The row in "Ditt band": the first words, "Inspelning 0:42" or "Video 2:14".
    var line: String {
        switch kind {
        case .text: NoteParts.firstWords(text ?? "", max: ReadingSections.titleLimit)
        case .recording: String(localized: "Inspelning \(SayBandText.clock(seconds))")
        case .video: String(localized: "Video \(SayBandText.clock(seconds))")
        }
    }
}

/// A174 (D280, D281): "Om en timme". The band begins at this time; until then the app waits with silence playing and
/// the Lock Screen counts down. Kept with the band, so the wait is taken up again if the app was closed.
struct SayLater: Codable, Equatable, Sendable {
    var at: Date
    var repeatMinutes: Int?
    /// D287: again and again until Stoppa. Nil in plans from before.
    var untilStopped: Bool?

    var howLong: SayHowLong { SayHowLong(repeatMinutes: repeatMinutes, untilStopped: untilStopped == true) }

    init(at: Date, repeatMinutes: Int? = nil, untilStopped: Bool? = nil) {
        self.at = at
        self.repeatMinutes = repeatMinutes
        self.untilStopped = untilStopped
    }

    init(at: Date, howLong: SayHowLong) {
        self.init(at: at, repeatMinutes: howLong.repeatMinutes, untilStopped: howLong.isUntilStopped ? true : nil)
    }
}

enum SayBandStart: Equatable, Sendable {
    case playing
    /// Nothing to play (no clips, or the wait was given up).
    case empty
    /// A text could not get its sound (no credits, no network). The line says why.
    case refused(String)
}

/// The words around the band (Kelly Ke99 §8). "Band" is "playlist" in English.
enum SayBandText {
    /// "0:42", "2:14", "1:02:05".
    static func clock(_ seconds: Double) -> String {
        let whole = max(0, Int(seconds.rounded()))
        let (h, m, s) = (whole / 3_600, whole / 60 % 60, whole % 60)
        return h > 0 ? "\(h):\(String(format: "%02d", m)):\(String(format: "%02d", s))" : "\(m):\(String(format: "%02d", s))"
    }

    /// "Ditt band · 3 klipp · ca 4 min".
    static func summary(clips: Int, seconds: Double) -> String {
        let minutes = max(1, Int((seconds / 60).rounded()))
        return String(localized: "Ditt band · \(clips) klipp · ca \(minutes) min")
    }

    /// "Klipp 2 av 3".
    static func place(_ clip: Int, of count: Int) -> String { String(localized: "Klipp \(clip) av \(count)") }
    static var bandName: String { String(localized: "Ditt band") }

    /// D281: the Lock Screen's line while the band waits: "Startar om 59 min"; under a minute, "Startar strax".
    static func startsIn(_ seconds: TimeInterval) -> String {
        guard seconds >= 60 else { return String(localized: "Startar strax") }
        let minutes = Int((seconds / 60).rounded(.up))
        return String(localized: "Startar om \(minutes) min")
    }
    /// D287: the wait's line for any time. Under an hour it counts the minutes ("Startar om 12 min"); a time further
    /// off is said as the clock time ("Startar kl. 07:00", "Startar i morgon kl. 07:00").
    static func starts(at date: Date, now: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        let left = date.timeIntervalSince(now)
        guard left > 3_600 else { return startsIn(left) }
        return String(localized: "Startar \(clockWords(date, now: now, calendar: calendar, locale: locale))")
    }

    /// "kl. 07:00" today, "i morgon kl. 07:00" tomorrow.
    static func clockWords(_ date: Date, now: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.locale = locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        let clock = date.formatted(style)
        return calendar.isDate(date, inSameDayAs: now) ? String(localized: "kl. \(clock)") : String(localized: "i morgon kl. \(clock)")
    }

    /// The first letter in upper case, for a row's title ("Kl. 07:00").
    static func capitalized(_ words: String) -> String { words.prefix(1).uppercased() + words.dropFirst() }

    static var waitsForAirPods: String { String(localized: "Väntar på dina AirPods") }
    /// D281: what "Om en timme" does, said before Spela (Kelly Ke99 §3, the first of her two lines).
    static var laterLine: String { String(localized: "Det börjar om en timme. Ha dina AirPods i.") }
    static var reminderTitle: String { String(localized: "Dags att lyssna") }
    static var reminderBody: String { String(localized: "Tryck här, så börjar det i dina AirPods.") }
    static var noSoundInVideo: String { String(localized: "Videon har inget ljud. Välj en annan.") }
    static var videoFailed: String { String(localized: "Det gick inte att ta ut ljudet ur videon. Försök med en annan.") }
    static var soundFailed: String { String(localized: "Det gick inte att göra ljudet just nu. Försök igen.") }
}

/// A174: where the band is kept. One file with the clips and a folder with their sound, in the app's own Application
/// Support. The folder is kept out of the iCloud backup, so recordings and video sound stay on this phone; deleting a
/// clip removes its files, and deleting the account (`LocalWipe`) removes everything.
@MainActor
@Observable
final class SayBandStore {
    private(set) var clips: [SayClip] = []
    private(set) var later: SayLater?
    /// The band's own id: where it was left is kept under it, as for a text.
    private(set) var bandID = UUID()
    @ObservationIgnored let folder: URL

    static var defaultFolder: URL {
        URL.applicationSupportDirectory.appending(path: "SayBand", directoryHint: .isDirectory)
    }

    var audioFolder: URL { folder.appending(path: "audio", directoryHint: .isDirectory) }
    private var fileURL: URL { folder.appending(path: "band.json") }

    private struct Saved: Codable {
        var id: UUID
        var clips: [SayClip]
        var later: SayLater?
    }

    init(folder: URL? = nil) {
        self.folder = folder ?? Self.defaultFolder
        try? FileManager.default.createDirectory(at: audioFolder, withIntermediateDirectories: true)
        OwnDeckStore.keepOutOfBackup(audioFolder)
        if let data = try? Data(contentsOf: fileURL), let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            bandID = saved.id
            clips = saved.clips
            later = saved.later
        }
    }

    func url(_ name: String) -> URL { audioFolder.appending(path: name) }

    func newFileURL(fileExtension: String) -> URL { url("\(UUID().uuidString).\(fileExtension)") }

    func set(_ clips: [SayClip]) {
        self.clips = clips
        write()
    }

    func set(later: SayLater?) {
        self.later = later
        write()
    }

    /// A clip's sound and picture, when it has files of its own.
    func removeFiles(of clip: SayClip) {
        for name in [clip.file, clip.poster].compactMap({ $0 }) {
            try? FileManager.default.removeItem(at: url(name))
        }
    }

    private func write() {
        guard let data = try? JSONEncoder().encode(Saved(id: bandID, clips: clips, later: later)) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

/// A174: the band as the reading player takes it. Every clip is one or more parts (a text's lines, or one file), and
/// the clips are the player's "stycken": 2 and 3 presses go to the next and the previous clip, and the Lock Screen
/// says "Klipp 2 av 3" (D279). The drill is only for the player; it is never saved and never sent.
struct SayBandPlan: Equatable, Sendable {
    struct Piece: Equatable, Sendable {
        /// The clip it belongs to (its place among the clips that can be played).
        var clip: Int
        /// A text's part: the said text and the part's place in it.
        var drillID: UUID?
        var part: Int = 0
        /// A recording's or a video's file.
        var file: URL?
        var seconds: Double = 0
    }

    var drill: Drill
    /// One per part of `drill`.
    var pieces: [Piece]
    /// Where each clip begins among the parts, and what it is called.
    var starts: [Int]
    var titles: [String]

    /// `texts`: the said text of each text clip (by the clip's id). A text clip without one, and a file clip without
    /// a file, is left out.
    static func make(id: UUID, clips: [SayClip], texts: [UUID: Drill], fileURL: (String) -> URL) -> SayBandPlan {
        var items: [DrillItem] = []
        var pieces: [Piece] = []
        var starts: [Int] = []
        var titles: [String] = []
        for clip in clips {
            let place = starts.count
            switch clip.kind {
            case .text:
                guard let said = texts[clip.id], !said.items.isEmpty else { continue }
                starts.append(items.count)
                titles.append(clip.line)
                for (index, item) in said.items.enumerated() {
                    items.append(item)
                    pieces.append(Piece(clip: place, drillID: said.id, part: index))
                }
            case .recording, .video:
                guard let name = clip.file else { continue }
                starts.append(items.count)
                titles.append(clip.line)
                items.append(DrillItem.textPart(clip.line, part: .para))
                pieces.append(Piece(clip: place, file: fileURL(name), seconds: clip.seconds))
            }
        }
        var drill = Drill.text(title: SayBandText.bandName, summary: DrillSummary(subject: "", grade: "", covers: ""), parts: items)
        drill.id = id
        return SayBandPlan(drill: drill, pieces: pieces, starts: starts, titles: titles)
    }
}
