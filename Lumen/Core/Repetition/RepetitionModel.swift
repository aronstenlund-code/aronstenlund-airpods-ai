import AVFAudio
import Foundation
import MediaPlayer
import Observation
import UIKit
import WidgetKit

/// Settings for a new exam (D146): number of questions and the long answers' length.
struct DrillSettings: Equatable, Sendable {
    enum Length: String, CaseIterable, Sendable {
        case shorter, normal, longer
        var label: String {
            switch self {
            case .shorter: String(localized: "Kortare")
            case .normal: String(localized: "Normal")
            case .longer: String(localized: "Längre")
            }
        }
        /// D146: about 90 words by default.
        var words: Int {
            switch self {
            case .shorter: 60
            case .normal: Drill.defaultLongWords
            case .longer: 130
            }
        }
    }

    var questions = Drill.defaultQuestionCount
    var length: Length = .normal

    static let questionRange = 3...60
}

// MARK: - K47: sharing

enum DrillShareError: Error, Equatable {
    /// D143: only when all the sound is ready (K47 answers 409 with the progress).
    case audioNotReady(ready: Int, total: Int)
    case notAvailable
    case server(String)

    var userMessage: String {
        switch self {
        case .audioNotReady(let ready, let total): String(localized: "Delas när ljudet är klart (\(ready) av \(total)).")
        case .notAvailable: String(localized: "Delning går inte just nu.") // Oscar 2026-12-12: sharing is built, nothing is "coming"
        case .server(let message): message
        }
    }
}

/// What the share sheet sends and what opens a shared exam.
struct DrillShareResult: Equatable, Sendable {
    /// The link to send (`https://earmind.ai/p/<code>`, or `earmind://prov/<code>` without it).
    var url: URL
    var code: String
}

/// K47 (`/drill` "share" and "import"): a link to the exam, and a copy in the receiver's account with the same sound
/// (0 new ElevenLabs characters, D143).
@MainActor
protocol DrillSharing: AnyObject, Sendable {
    func link(for drill: Drill) async throws(DrillShareError) -> DrillShareResult
    func importDrill(code: String) async throws(DrillShareError) -> Drill
}

@MainActor
final class DrillShareClient: DrillSharing {
    private let cloud: (any DrillCloudSyncing)?

    /// Without a cloud (the Simulator's mock mode) sharing honestly says it is not available.
    init(cloud: (any DrillCloudSyncing)?) {
        self.cloud = cloud
    }

    static func url(code: String) -> URL? { URL(string: "earmind://prov/\(code)") }

    /// `earmind://prov/<code>`, `https://earmind.ai/p/<code>` or a pasted text with one of them, or a bare code.
    static func code(in url: URL) -> String? {
        if url.scheme == "earmind" {
            guard url.host() == "prov" else { return nil }
            return clean(url.lastPathComponent)
        }
        if url.scheme == "https", url.host()?.hasSuffix("earmind.ai") == true {
            let parts = url.pathComponents
            guard let p = parts.firstIndex(of: "p"), parts.indices.contains(p + 1) else { return nil }
            return clean(parts[p + 1])
        }
        return nil
    }

    /// What the user pasted in "Har du fått ett prov?": a link or the code itself.
    static func code(inText text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for word in trimmed.split(whereSeparator: \.isWhitespace) {
            if let url = URL(string: String(word)), url.scheme != nil, let code = code(in: url) { return code }
        }
        return clean(trimmed)
    }

    /// K47: codes are 8–16 letters and digits, lower case.
    private static func clean(_ raw: String) -> String? {
        let code = raw.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        return (8...16).contains(code.count) ? code : nil
    }

    func link(for drill: Drill) async throws(DrillShareError) -> DrillShareResult {
        guard let cloud else { throw .notAvailable }
        guard let id = drill.serverID else { throw .audioNotReady(ready: 0, total: drill.audioFileCount) }
        do throws(DrillCloudError) {
            let link = try await cloud.share(id: id)
            let url = link.url.flatMap { URL(string: $0) } ?? link.app_url.flatMap { URL(string: $0) } ?? Self.url(code: link.code)
            guard let url else { throw DrillCloudError.offline("bad link") }
            return DrillShareResult(url: url, code: link.code)
        } catch {
            if case .refused(let status, let code, let message) = error {
                if code == "audio_not_ready" { throw .server(message) }
                if status == 404 && code == "not_found" { throw .server(message) }
                if status == 400 { throw .notAvailable } // a server without K47's "share" yet
            }
            throw .server(error.userMessage)
        }
    }

    func importDrill(code: String) async throws(DrillShareError) -> Drill {
        guard let cloud else { throw .notAvailable }
        do throws(DrillCloudError) {
            let view = try await cloud.importShared(code: code)
            var drill = Drill.from(view)
            drill.sharedFrom = code
            return drill
        } catch {
            if case .refused(let status, _, _) = error, status == 400 { throw .notAvailable }
            throw .server(error.userMessage)
        }
    }
}

// MARK: - The mode

/// D142 (A79–A81): the repetition mode for the screens. Exams, making them (K45), their sound and their place on
/// the server (K46), the AirPods check (R11), Starta prov and sharing (K47).
@MainActor
@Observable
final class RepetitionModel {
    let store: DrillStore
    let session: RepetitionSession
    let maker: any DrillMaking
    let audio: any DrillAudioProviding
    let sharing: any DrillSharing
    let remote: RemoteCommandHub
    /// K46: the exams per account. Nil in the mock mode (`-RepetitionMock YES`): only the phone.
    @ObservationIgnored let cloud: (any DrillCloudSyncing)?
    /// Ends a listening mode before the repetition takes the audio and the AirPods buttons.
    @ObservationIgnored var stopListening: (@MainActor () async -> Void)?
    /// A92 (D166, K57): "Fråga om EarMind". Nil: the row and the ? button are not shown.
    @ObservationIgnored var help: (any HelpAnswering)?
    /// A134 (D218): buying credits and the weekly card. Nil in the mock mode and in tests without a shop: the credits
    /// sheet then has no purchase part.
    var shop: CreditShop?

    /// A163 (D259): Komprimera in Säg i AirPods. Nil in tests and scenes without it: the button is not shown then.
    var compressor: SayCompressor?

    /// A173 (D280, K126): "Skriv åt mig" and "Sammanfatta" in Säg i AirPods. Nil in tests and scenes without it: the
    /// buttons are not shown then.
    var writer: SayWriter?

    /// A183 (D299): the yes or no to third-party AI, for the views (the sheet and its line). Nil in tests and
    /// scenes without it. The block itself is in the clients, whatever a view does.
    var aiConsent: AIConsent?

    /// D285: the user's own keyword commands (D37), for "Egna kommandon" under Mer in Säg i AirPods. The store is
    /// the listening's own; nil in tests and scenes without it: the row is not shown then.
    @ObservationIgnored var ownCommands: CommandStore?

    /// A171 (D276): reads the text of photographed notes, on the phone (Apple's text recognition). A pretend reader
    /// in the test builds when asked for (`-NoteScanMock 1`).
    @ObservationIgnored var noteReader: any NoteReading = VisionNoteReader()

    /// A165: the sheet that points to "Spela in själv" when the server says no for credits or its model is down.
    let ownOffer = OwnDeckOffer()

    /// A165: the server said no (402 for credits, or `provider_*`). With "Spela in själv" in the app the sheet says
    /// that there is a free way, once per occasion.
    func serverRefused(_ reason: OwnDeckOffer.Reason) {
        guard ownDecks != nil else { return }
        ownOffer.serverRefused(reason)
    }

    /// A165: what the server said when an exam's sound was asked for (at Starta prov, or after a save).
    private func noteSound(_ drill: Drill, started: Bool) {
        if started {
            ownOffer.serverAnswered(.credits)
        } else if quotaExceeded(drill) {
            serverRefused(.credits)
        } else if audio.problem(for: drill) == ServerTrouble.line {
            serverRefused(.modelDown)
        }
    }

    /// A83 (K49): Publicera prov and Prov från din skola. Nil in the mock mode.
    @ObservationIgnored var publishing: (any DrillPublishingService)?

    /// A88 (D161): the profile, where Nytt prov's "Vilken årskurs?" is kept.
    @ObservationIgnored var profile: StudyProfileStore?

    /// A88: the grade chosen last time (nil = skipped, or never asked).
    var preferredGrade: StudyProfile.Grade? {
        get { profile?.profile.grade }
        set {
            guard let profile, profile.profile.grade != newValue, let newValue else { return }
            profile.profile.grade = newValue // "Hoppa över" keeps what the profile had
        }
    }
    @ObservationIgnored private let defaults: UserDefaults

    /// N6 (D334, Kelly Ke110): where each exam's flashcards stand. On the phone only; no sound and no request.
    let flashcards: FlashcardStore

    /// The playing screen is up.
    var showsPlayer = false
    /// A share link opened in the app: the exam to add.
    var incomingCode: String?
    var importMessage: String?
    /// The exam to open after an import or a new exam (Start shows it).
    var openDrill: UUID?

    init(store: DrillStore, session: RepetitionSession, maker: any DrillMaking, audio: any DrillAudioProviding,
         sharing: any DrillSharing, remote: RemoteCommandHub, cloud: (any DrillCloudSyncing)? = nil,
         defaults: UserDefaults = .standard) {
        self.store = store
        self.session = session
        self.maker = maker
        self.audio = audio
        self.sharing = sharing
        self.remote = remote
        self.cloud = cloud
        self.defaults = defaults
        self.flashcards = FlashcardStore(file: store.flashcardsURL)
        self.practice = PracticeTracker(defaults: defaults)
        watchNetwork(NetworkStatus.shared.changes())
        wirePractice()
    }

    /// A103 (Angela Fable A104): no network now, observed, so the views say it before the user tries and grey only
    /// what needs it (Skapa frågor, Dela, Publicera, Prov från din skola). Downloaded exams play without it.
    private(set) var isOffline = !NetworkStatus.shared.isOnline

    #if DEBUG
    /// Screenshots (A104): the offline rows without turning the network off.
    func stageOffline(_ offline: Bool) { isOffline = offline; isOfflineStaged = offline }
    /// The staged state stays when the Simulator's own network reports in (the pictures showed no offline row).
    private var isOfflineStaged = false
    #endif

    /// One watcher at a time: with two, the older one's "online" could come last and write over the newer "offline".
    @ObservationIgnored private var networkWatch: Task<Void, Never>?

    /// Not private: the tests turn the network off and on with a stream of their own, in place of the phone's.
    func watchNetwork(_ changes: AsyncStream<Bool>) {
        networkWatch?.cancel()
        networkWatch = Task { [weak self] in
            for await online in changes {
                guard let self, !Task.isCancelled else { return }
                #if DEBUG
                if self.isOfflineStaged { continue }
                #endif
                let cameBack = online && self.isOffline
                self.isOffline = !online
                // The sound that was waiting goes on. Not waited for here: a slow answer would hold back the next
                // change, and Dela would look open after the network had gone again.
                if cameBack { Task { await self.refresh() } }
            }
        }
    }

    var drills: [Drill] { store.drills }

    /// A132 (D215, Aron's screenshot 13:48): the exams on Start. A text from "Säg i AirPods" is not one of them.
    var examDrills: [Drill] {
        Self.lastPlayedFirst(store.drills.filter { !$0.isSaid }, progress: session.lastProgress)
    }

    /// A168 (Deangelo 2026-11-27): Start shows what one was doing last at the top ("Fortsätt där du var"): the quiz
    /// played last comes first, unless a quiz was made after it was played (then the new one is first, as before).
    nonisolated static func lastPlayedFirst(_ exams: [Drill], progress: RepetitionProgress?) -> [Drill] {
        guard let progress, let at = exams.firstIndex(where: { $0.id == progress.drillID }), at > 0 else { return exams }
        guard !exams.contains(where: { $0.id != progress.drillID && $0.createdAt > progress.savedAt }) else { return exams }
        var ordered = exams
        ordered.insert(ordered.remove(at: at), at: 0)
        return ordered
    }
    /// A132: the texts from "Säg i AirPods", for "Senaste" under the field.
    var saidDrills: [Drill] { store.drills.filter(\.isSaid) }
    /// A132: the said text that is exactly this text (the same lines), if there is one. The same text is never saved
    /// twice, also when it was put back from "Senaste".
    /// A136 (D220): with the same voice and style; the same words with another sound are another exam.
    func saidDrill(for text: String, sound: SaySound = .plain) -> Drill? {
        // The server cleans the blanks in each line (K90), so the words decide.
        let plain: (String) -> String = { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let parts = SaidText.parts(text).map(plain)
        guard !parts.isEmpty else { return nil }
        return saidDrills.first { drill in
            guard drill.textLines.map(plain) == parts else { return false } // D341: a split line is one line
            // A140 (K99): with a style and no chosen voice the server chose one; that text is this one again.
            if sound.serverPicksVoice, drill.voicePicked == true {
                return Drill.cleanStyle(drill.style) == sound.style && drill.mixVoices != true
            }
            return drill.sound == sound
        }
    }

    // MARK: Making (A79)

    func make(_ material: DrillMaterial, settings: DrillSettings, correction: String? = nil,
              subject: String? = nil, grade: String? = nil, now: Date = Date()) async throws(DrillMakingError) -> DrillDraft {
        do throws(DrillMakingError) {
            let made = try await maker.make(material, subject: subject, grade: grade, correction: correction,
                                            questions: settings.questions, longWords: settings.length.words)
            modelDownAt = nil // A160: the model answers again
            ownOffer.serverAnswered(.modelDown) // A165: the occasion is over
            ownOffer.serverAnswered(.credits)
            return made
        } catch {
            noteModelDown(error, at: now) // A160 (D258)
            if case .tooFewCredits = error { serverRefused(.credits) } // A165 (D263)
            // A154 (K109/K110): the credits do not cover it. What the server said a question costs is kept, so
            // Nytt prov proposes what fits from now on.
            if case .tooFewCredits(let no) = error {
                examRoom = ExamRoom(no, longWords: settings.length.words) ?? examRoom
                if let left = no.left, var known = quota, known.isCredits, known.remaining != left {
                    known.remaining = left
                    quota = known
                }
                Log.repetition.info("Nytt prov: the credits cover \(no.fits, privacy: .public) questions (asked \(settings.questions, privacy: .public))")
            }
            throw error
        }
    }

    /// D371: Skapa frågor. A number the user did not choose is never answered with a no: when the server says that
    /// fewer fit (the credits were spent elsewhere, or were not known yet), the exam is made with that many at once. The
    /// server's no comes before its model is asked, so nothing is paid twice. A chosen number gets the no, as before.
    func makeWhatFits(_ material: DrillMaterial, settings: DrillSettings, isChosen: Bool, correction: String? = nil,
                      subject: String? = nil, grade: String? = nil) async throws(DrillMakingError) -> DrillDraft {
        do throws(DrillMakingError) {
            return try await make(material, settings: settings, correction: correction, subject: subject, grade: grade)
        } catch {
            guard !isChosen, case .tooFewCredits(let no) = error, no.canMakeAnExam, no.fits < settings.questions else { throw error }
            var fitting = settings
            fitting.questions = no.fits
            return try await make(material, settings: fitting, correction: correction, subject: subject, grade: grade)
        }
    }

    // MARK: A154 (D239, D241): what the credits cover for a new exam

    /// What a question of a new exam costs, as the server said it last: in its no to an exam (402 with `fits`) or in
    /// the quota (`exam`). Nil until it has said it.
    private(set) var examRoom: ExamRoom?

    #if DEBUG
    /// The screenshots: what the server would have said a question costs.
    func stageExamRoom(_ room: ExamRoom?) { examRoom = room }
    #endif

    /// The price that is known for the length of the long answers that is set now, on an account that counts
    /// credits and has a limit.
    private var knownExamRoom: ExamRoom? {
        guard let quota, quota.isCredits, !quota.isUnlimited, let room = examRoom,
              room.longWords == longAnswerLength.words else { return nil }
        return room
    }

    /// How many questions the credits cover; nil while the server has not said what a question costs.
    var newDrillFits: Int? {
        guard let quota, let room = knownExamRoom else { return nil }
        return min(DrillSettings.questionRange.upperBound, room.fits(left: quota.left))
    }

    /// D241: the credits cover fewer questions than an exam has. Nytt prov says so with "Fyll på" and proposes
    /// nothing.
    var newDrillHasNoRoom: Bool {
        guard let fits = newDrillFits, let room = knownExamRoom else { return false }
        return fits < room.minQuestions
    }

    /// What Nytt prov says about it: nothing while the standard fits.
    var newDrillRoomLine: String? {
        guard let quota, let fits = newDrillFits, let room = knownExamRoom else { return nil }
        if fits < room.minQuestions {
            return CreditText.examHasNoRoom(cost: room.perQuestion * room.minQuestions, left: quota.left, minQuestions: room.minQuestions)
        }
        return fits < Drill.defaultQuestionCount ? CreditText.examFits(fits) : nil
    }

    /// "Annars kostnaden före sparandet": the server's exact cost of the finished exam, asked just before it is
    /// saved. Nil when it cannot be asked or the account has no limit.
    func examCost(_ drill: Drill) async -> DrillCost? {
        guard let cloud, let quota, quota.isCredits, !quota.isUnlimited else { return nil }
        // Toby's T55 (2,5k for three questions): what is sent, in lengths only, and what the server answers.
        for line in ExamLog.costLines(drill) { Log.repetition.info("\(line, privacy: .public)") }
        let cost = try? await cloud.cost(drill)
        Log.repetition.info("Exam cost: the server says \(cost.map { String($0.cost) } ?? "nothing", privacy: .public) (left \(cost?.remaining ?? quota.left, privacy: .public))")
        return cost
    }

    /// The quota as the server just gave it. K113 (live 2026-11-20): with `long_words` in the question, the answer
    /// has `exam`, what a question of a new exam costs at that length. Nytt prov then knows what fits when it opens;
    /// the app never counts the price itself. A server without the field leaves what was known (from its last no).
    func take(_ fresh: DrillQuota, askedLongWords: Int) {
        quota = fresh
        if let per = fresh.exam?.per_question, per > 0 {
            // D371: with too few credits for the smallest exam at the asked length the server prices the shorter one it
            // would make instead (`fitted`, D239). That is the price for what was asked.
            examRoom = ExamRoom(perQuestion: per, minQuestions: fresh.exam?.min_questions ?? 3,
                                longWords: fresh.exam?.fitted == true ? askedLongWords : fresh.exam?.long_words ?? askedLongWords)
        }
    }

    /// A105 (D185, K70): Läs upp texten: the material cleaned for reading aloud. Nothing is stored or counted until
    /// `save(draft.drill)`.
    func readText(_ material: DrillMaterial, subject: String? = nil, grade: String? = nil,
                  title: String? = nil, now: Date = Date()) async throws(DrillMakingError) -> DrillTextDraft {
        do throws(DrillMakingError) {
            let made = try await maker.readText(material, subject: subject, grade: grade, title: title)
            modelDownAt = nil // A160: the model answers again
            ownOffer.serverAnswered(.modelDown) // A165
            return made
        } catch {
            noteModelDown(error, at: now) // A160 (D258)
            throw error
        }
    }

    // MARK: The model is down (A160, D258)

    /// How long Nytt prov's button says that new quizzes cannot be made after the server said its model is down.
    /// Then the button is itself again, and a press asks the server anew.
    static let modelDownWindow: TimeInterval = 120

    /// When the server last said that the model behind EarMind cannot answer (503 `provider_*`). Saved quizzes do
    /// not need the model: they start and play as before.
    private(set) var modelDownAt: Date?

    func modelIsDown(now: Date = Date()) -> Bool {
        guard let modelDownAt else { return false }
        let since = now.timeIntervalSince(modelDownAt)
        return since >= 0 && since < Self.modelDownWindow
    }

    /// The window has passed (Nytt prov waits for it while it is on the screen).
    func modelDownHasPassed(now: Date = Date()) {
        if !modelIsDown(now: now) { modelDownAt = nil }
    }

    private func noteModelDown(_ error: DrillMakingError, at now: Date) {
        guard error == .modelDown else { return }
        modelDownAt = now
        serverRefused(.modelDown) // A165 (D263): there is a free way that needs no model
        Log.repetition.info("Nytt prov: the server's model is down (provider); nothing was made, saved quizzes play as before")
    }

    /// Saves on the phone at once, then on the server, which starts the sound in the background (D143: when the exam
    /// is saved). Items whose texts changed lose their old sound; the others keep it.
    @discardableResult
    func save(_ drill: Drill) -> Drill {
        var drill = drill
        let before = store.drill(drill.id)
        drill.items = drill.items.map { item in
            var item = item
            if item.part == nil { item.long = DrillItem.long(item.long, startingWith: item.short) } // D145
            if let old = before?.items.first(where: { $0.id == item.id }), !old.sameText(as: item) {
                item.questionAudio = old.question == item.question ? old.questionAudio : nil
                item.longAudio = nil
                item.shortEndMs = nil
                // A105: a changed text part is split and timed again by the server.
                item.sentenceTimesMs = nil
                if item.part != nil { item.sentences = nil }
            }
            return item
        }
        drill.questionCount = drill.items.count
        if cloud != nil { drill.needsUpload = true }
        // Toby (moln) T24, 2026-11-15: an exam that has never been on the server and has no sound has asked for none
        // (every save defers it, K71), also before the server's first answer. Until then the card said
        // "Ljud: 0 av 6 klara" for a moment instead of "Ljudet görs när du startar". The server's answer decides after.
        if cloud != nil, drill.serverID == nil, before?.serverID == nil, drill.audioStarted == nil,
           drill.items.allSatisfy({ $0.questionAudio == nil && $0.longAudio == nil }) {
            drill.audioStarted = false
        }
        store.save(drill)
        prepareAudio(drill)
        return drill
    }

    func delete(_ drill: Drill) {
        if session.drill?.id == drill.id { end() }
        removeLocally(drill.id)
        if let cloud, let id = drill.serverID {
            Task { try? await cloud.delete(id: id) }
        }
    }

    func prepareAudio(_ drill: Drill) {
        let audio = self.audio
        Task {
            let before = (audio as? CloudDrillAudio)?.refunds
            await audio.prepare(drill)
            if self.quotaExceeded(drill) { self.serverRefused(.credits) } // A165 (D263): the save hit the credits
            // A112 (K78, D200): questions counted for sound that was never made came back.
            if let before, (audio as? CloudDrillAudio)?.refunds != before { await refreshQuota() }
        }
    }

    /// A112 (D200): the voice service is out, so this exam is text for now ("Uppläsningen är tillfälligt avstängd.
    /// Texten fungerar som vanligt."). Not an error: nothing is counted and the sound comes when the credits are back.
    func isReadingAloudOff(_ drill: Drill) -> Bool { audio.problem(for: drill) == CloudDrillAudio.unavailableLine }

    /// A171 (Ke98 §4, D270): the voice service is out and the phone's own voice reads this text. Nothing is counted.
    func isReadByPhone(_ drill: Drill) -> Bool { Self.isReadByPhone(problem: audio.problem(for: drill)) }
    nonisolated static func isReadByPhone(problem: String?) -> Bool { problem == CloudDrillAudio.phoneLine }

    /// Aron's phone 2026-11-17: the sound did not come and the player said "Ingen kontakt med EarMind just nu" with
    /// a pause button, as if something played. Whatever the reason the sound is not coming (the voice service is out,
    /// no contact, no network), the player that waits for it is stepped by hand and offers nothing to pause.
    func soundIsNotComing(_ drill: Drill) -> Bool { Self.soundIsNotComing(problem: audio.problem(for: drill)) }
    nonisolated static func soundIsNotComing(problem: String?) -> Bool { !(problem ?? "").isEmpty }

    /// On opening: the exams of this account on the server (R5: another phone), then the sound of every exam that is
    /// not ready.
    func refresh() async {
        (audio as? CloudDrillAudio)?.trimStorage(keeping: session.drill) // A135 (D219.5)
        if let cloud {
            do throws(DrillCloudError) {
                let remote = try await cloud.list()
                // A131 (D213): the list's quota is taken unless it would turn the month back from credits to
                // questions (a reply in the older form); `/drill quota` decides then.
                if let client = cloud as? DrillCloudClient, let latest = client.lastQuota,
                   latest.isCredits || quota?.isCredits != true { quota = latest }
                let ids = Set(remote.map(\.id))
                let account = await cloud.accountID()
                for entry in remote where !store.drills.contains(where: { $0.serverID == entry.id }) {
                    if let view = try? await cloud.status(id: entry.id) {
                        // Toby T27/T31: the save's reply may have come while we waited.
                        guard !store.drills.contains(where: { $0.serverID == entry.id }) else { continue }
                        var drill = Drill.from(view)
                        if var twin = Self.unsavedTwin(of: drill, in: store.drills) {
                            // The phone's own exam, saved on the server before its reply came back (a ChatGPT import
                            // left after ~3 s, or the app closed meanwhile): the same exam, not another phone's.
                            twin.serverID = entry.id
                            twin.ownerID = account
                            twin.needsUpload = true // sent again with the id: an update, never a second exam
                            store.save(twin)
                            continue
                        }
                        drill.ownerID = account
                        store.save(drill)
                    }
                }
                for decision in Self.listDecisions(store.drills, listed: ids, account: account) {
                    switch decision {
                    case .stamp(let id):
                        if var drill = store.drill(id) { drill.ownerID = account; store.save(drill) }
                    case .delete(let id):
                        removeLocally(id) // deleted on another phone of the same account
                    case .keepOtherAccount(let id):
                        Log.repetition.error("Drill \(id.uuidString, privacy: .public) is not in this account's list: another or a new account (T24); kept on the phone")
                    }
                }
            } catch {
                Log.repetition.info("Drill list: \(error.userMessage, privacy: .public)")
            }
        }
        askForMissingSound()
        await reschedulePracticeReminders() // A108: the week ahead, today only if not practised
    }

    /// The sound of every exam that is not ready, and the exams with changes to send. Safe to call again: an exam that
    /// is already being followed is left alone.
    private func askForMissingSound() {
        // A135: an exam whose sound was removed to stay under the storage ceiling is not fetched again here (it would
        // be removed and fetched at every visit to Start); it is fetched when it is started.
        for drill in store.drills where (!audio.hasAllSound(drill) && drill.audioTrimmed != true) || drill.needsUpload == true {
            prepareAudio(drill)
        }
    }

    /// Aron's phone 2026-11-17 (Kevin's K87, point 4): the card said "Ljud: 0 av 30 klara" while the server had had
    /// all 30 files for minutes. The sound was asked for when Start appeared and when the network came back; once
    /// that had ended (the voice service was out, a file failed, 20 minutes had passed) nothing asked again while the
    /// app stayed open, so the counter stood still until a restart. Coming back to the app asks again.
    func appBecameActive() {
        warmServer()
        askForMissingSound()
        lookForShared() // D340 (2): something was shared to EarMind while the app was away
        // A174 (D281): "Om en timme" whose time has come begins now that the app is open.
        if let band { Task { await band.cameBack() } }
    }

    /// A147 (D230): the server is woken when the app opens or comes back, at most once per 2 minutes, without waiting.
    static let warmEvery: TimeInterval = 120
    @ObservationIgnored var clock: () -> Date = { Date() }
    @ObservationIgnored private var lastWarm: Date?

    func warmServer() {
        guard let cloud else { return }
        let now = clock()
        if let lastWarm, now.timeIntervalSince(lastWarm) < Self.warmEvery { return }
        lastWarm = now
        Task { await cloud.warm() }
    }

    /// D340 (2): the app group's inbox for what the share sheet hands over; nil in the tests and without the group.
    @ObservationIgnored var shareInbox: ShareInbox?

    @ObservationIgnored private var foregroundObserver: (any NSObjectProtocol)?

    /// The app's own start (`AppContainer`): from now on, coming back to the app asks for the sound that is missing.
    func watchForeground() {
        guard foregroundObserver == nil else { return }
        warmServer() // A147: the app's own start
        foregroundObserver = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                                                    object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.appBecameActive() }
        }
    }

    /// Toby T27/T31: the phone's exam that the server already has but the phone does not know it has (no server id
    /// yet): the same kind, and the same questions and answers in the same order.
    nonisolated static func unsavedTwin(of remote: Drill, in drills: [Drill]) -> Drill? {
        drills.first { local in
            local.serverID == nil && local.isText == remote.isText && local.items.count == remote.items.count
                && !local.items.isEmpty && zip(local.items, remote.items).allSatisfy { mine, theirs in
                    // The server cleans whitespace; the words decide.
                    plain(mine.question) == plain(theirs.question) && plain(mine.long) == plain(theirs.long)
                }
        }
    }

    nonisolated private static func plain(_ text: String) -> String {
        text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    enum ListDecision: Equatable { case stamp(UUID), delete(UUID), keepOtherAccount(UUID) }

    /// Toby 2 T24 (lost exams after an account change): what the server's list means for each exam here.
    /// - In the list: it is this account's (stamped with the account).
    /// - Not in the list, with this account as its owner and nothing unsent: deleted on another phone, gone here too.
    /// - Not in the list otherwise (another account, a new anonymous user, an exam from before the owner was kept, or
    ///   the account unknown): kept. Never deleted because the account changed.
    nonisolated static func listDecisions(_ drills: [Drill], listed: Set<String>, account: String?) -> [ListDecision] {
        drills.compactMap { drill in
            guard let serverID = drill.serverID else { return nil }
            if listed.contains(serverID) {
                return drill.ownerID == account || account == nil ? nil : .stamp(drill.id)
            }
            guard drill.needsUpload != true else { return nil }
            if let account, drill.ownerID == account { return .delete(drill.id) }
            return .keepOtherAccount(drill.id)
        }
    }

    func prepareAllAudio() {
        Task { await refresh() }
    }

    func progress(_ drill: Drill) -> (ready: Int, total: Int) { audio.progress(for: drill) }

    func isAudioReady(_ drill: Drill) -> Bool {
        let p = progress(drill)
        return p.total > 0 && p.ready == p.total
    }

    // MARK: Streak och påminnelse (A108, D194)

    /// A108: the practised days and the streak ("3 dagar i rad"); observed, so the views follow it.
    let practice: PracticeTracker

    /// A108 (D194): the first exam was played through and iOS has not been asked yet: the moment for the app's own
    /// short question about a reminder (Angela Fable's A109), never at the first start. Answer with
    /// `allowPracticeReminders()` or `declinePracticeReminders()`.
    var asksForReminders = false
    static let reminderAskedKey = "reminders.practice.asked"
    /// A108: iOS's notifications (`LivePracticeReminders`); set by the app, nil in tests and the mock mode.
    @ObservationIgnored var reminders: (any PracticeReminding)?

    private func wirePractice() {
        session.onQuestionPlayed = { [weak self] id in self?.practice.questionPlayed(in: id) }
        session.onReadSeconds = { [weak self] id, seconds in self?.practice.read(seconds: seconds, in: id) }
        session.onFinished = { [weak self] _ in self?.examFinished() }
        practice.onDayDone = { [weak self] in self?.reminders?.cancelToday() } // D194: only on days not practised
    }

    private func examFinished() {
        practice.examFinished()
        guard !defaults.bool(forKey: Self.reminderAskedKey), let reminders, reminders.isOn else { return }
        Task {
            if await reminders.notAskedYet() { asksForReminders = true }
        }
    }

    /// A109's "Ja": iOS's own question now, then the reminders.
    func allowPracticeReminders() async {
        defaults.set(true, forKey: Self.reminderAskedKey)
        asksForReminders = false
        await reschedulePracticeReminders(ask: true)
    }

    /// A109's "Inte nu": not asked again by itself; Inställningar can turn reminders on later.
    func declinePracticeReminders() {
        defaults.set(true, forKey: Self.reminderAskedKey)
        asksForReminders = false
    }

    /// A108: the reminders for the coming week, at the chosen time, for the latest exam. Called at every open, after
    /// a change in Inställningar, and after the app's question. Never asks iOS unless `ask`.
    func reschedulePracticeReminders(ask: Bool = false) async {
        guard let reminders else { return }
        // D215 (A132): a text said in "Säg i AirPods" is no exam, so the reminder never names or opens one. When the
        // last thing practised was such a text, or nothing is practised yet, the reminder is for the newest exam
        // (the list is newest first; before, the fallback took the oldest one).
        let practised = practice.lastDrillID.flatMap { store.drill($0) }.flatMap { $0.isSaid ? nil : $0 }
        let latest = practised ?? examDrills.first
        await reminders.schedule(drillID: latest?.id, examTitle: latest?.title, doneToday: practice.practisedToday, ask: ask)
    }

    // MARK: Ljud vid Starta prov (A107, D190, K71)

    /// A107: the exam's sound is not asked for yet. Starta prov asks for it (`startAudio`), then plays as the sound
    /// comes. Saving and editing until then cost nothing.
    func awaitsAudioStart(_ drill: Drill) -> Bool { (store.drill(drill.id) ?? drill).awaitsAudioStart }

    /// A107: Starta prov is asking the server for the sound now ("Gör ljudet …"); then `progress` counts the files.
    func isStartingAudio(_ drill: Drill) -> Bool { audio.isStarting(drill) }

    /// A107 (D190): asks for the exam's sound (the month's quota is counted now) without playing. False when it could
    /// not start; `audio.problem(for:)` says why (no network, the month used up).
    @discardableResult
    func startAudio(_ drill: Drill) async -> Bool {
        guard awaitsAudioStart(drill) else { return true }
        let started = await audio.startAudio(store.drill(drill.id) ?? drill)
        noteSound(drill, started: started) // A165 (D263)
        await refreshQuota()
        return started
    }

    /// Kelly Ke49: Starta prov works as soon as the first question has its sound; the player waits for the rest.
    /// A107: an exam whose sound is not asked for yet can always be started (Starta prov asks for it).
    func canStart(_ drill: Drill) -> Bool {
        if awaitsAudioStart(drill) { return true }
        // A135: its sound was removed for space; starting it fetches the sound again.
        if (store.drill(drill.id) ?? drill).audioTrimmed == true { return true }
        if drill.isText { return audio.reading(for: drill, part: 0) != nil } // A105
        return audio.track(for: drill, at: 0) != nil
    }

    func newAnswer(for question: String, in drill: Drill) async throws(DrillMakingError) -> DrillItem {
        try await maker.answer(question, summary: drill.summary, notes: drill.summary.covers, longWords: drill.longWords)
    }

    // MARK: Playing (A78, A80)

    func savedIndex(_ drill: Drill) -> Int? { session.savedIndex(for: drill) }

    /// `stillWanted`: asked when the server has answered (A135); false when the one who pressed has stopped waiting.
    func start(_ drill: Drill, at index: Int = 0, stillWanted: (@MainActor () -> Bool)? = nil) async {
        // A135 (D219.5): its sound was removed to stay under the storage ceiling. Starting it fetches the sound again,
        // and the player waits for it as for an exam that has just been started.
        if var trimmed = store.drill(drill.id), trimmed.audioTrimmed == true {
            trimmed.audioTrimmed = nil
            store.save(trimmed)
            if !audio.hasAllSound(trimmed) {
                prepareAudio(trimmed)
                if trimmed.isText { await read(trimmed, at: index, waitingForSound: true) } else { await play(trimmed, at: index) }
                return
            }
        }
        // A135 (D219.2, Aron's phone 2026-11-17 20:24): Spela never waits for the network when the sound is already on
        // the phone. It plays at once, and the server is told in the background (it has the sound, so nothing is
        // counted for it there).
        if awaitsAudioStart(drill), audio.hasAllSound(drill) {
            Log.repetition.info("Start: the sound is on the phone, playing at once; the server is told in the background")
            if drill.isText { await read(drill, at: index) } else { await play(drill, at: index) }
            // D299 (Angela Fable 2026-12-05): telling the server is not something the user asked for just now. So
            // it never puts the question (the sheet would come up over a player that already plays) and never
            // changes what the screen says: without a yes the server is simply not told. The next press that really
            // has to send something asks as usual.
            if Self.tellsServerInBackground(consent: aiConsent) { Task { await startAudio(drill) } }
            return
        }
        // A107 (D190): Starta prov asks for the sound first; the player then waits for each question's sound.
        if awaitsAudioStart(drill) {
            let asked = Date()
            // A172: the phone may be locked right after Spela. The playback session is on (with silence) while the
            // server is asked, so iOS does not suspend the app before the first sound.
            session.holdWhileStarting()
            // D340 (1): a server that takes too long to answer is not waited for in silence. The text begins with
            // the phone's own voice, and the server's sound is used when it comes.
            guard let ok = await startAudioOrGoOn(drill) else {
                guard stillWanted?() != false else { session.releaseHold(); return }
                Log.repetition.info("Start: no answer from the server yet; the phone's own voice begins (D340)")
                await read(store.drill(drill.id) ?? drill, at: index, waitingForSound: true)
                return
            }
            if !ok || stillWanted?() == false { session.releaseHold() }
            Log.repetition.info("Start: the server answered after \(Date().timeIntervalSince(asked), format: .fixed(precision: 1), privacy: .public) s (\(ok ? "started" : "not started", privacy: .public))")
            // A135 (D219.3): the one who asked has stopped waiting (10 s). The sound goes on being made and fetched,
            // but nothing starts to play by itself later.
            if let stillWanted, !stillWanted() { return }
            guard ok else {
                // A112b (D200, Kelly U1): the voice service is out. Starta prov still opens the exam: the questions
                // and answers (or the text) are read on the screen and stepped through by hand. Nothing is counted.
                if let latest = store.drill(drill.id), isReadingAloudOff(latest) {
                    await showAsText(latest, at: index)
                } else if quotaExceeded(drill), (store.drill(drill.id) ?? drill).said != true {
                    // Toby T55 (2026-11-19): the credits did not cover the exam, and Starta prov seemed to do
                    // nothing. The exam's own screen says what it costs and what is left, with Fyll på, so it is
                    // opened. A text from "Säg i AirPods" says it on its own card instead.
                    openDrill = drill.id
                } else if drill.isText, phoneFallback != nil, audio.startGotNoContact(drill) {
                    // D340 (1): no network or no contact with the server. Nothing was asked for or counted; the
                    // phone's own voice reads the text. A no from the server (credits, a limit) is not this.
                    await read(store.drill(drill.id) ?? drill, at: index, waitingForSound: true)
                }
                return
            }
            let started = store.drill(drill.id) ?? drill
            if started.isText { await read(started, at: index, waitingForSound: true) } else {
                await play(started, at: index)
            }
            return
        }
        if isReadingAloudOff(drill), !canStart(drill) { await showAsText(drill, at: index); return } // A112b
        if drill.isText { await read(drill, at: index); return }
        guard !drill.items.isEmpty, canStart(drill) || audio.track(for: drill, at: index) != nil else { return }
        await play(drill, at: index)
    }

    /// A112b (D200): the player without sound. It waits for a sound that is not coming, shows the question with its
    /// answer (or the text), and the screen's buttons step by hand.
    private func showAsText(_ drill: Drill, at index: Int) async {
        if drill.isText { await read(drill, at: index, waitingForSound: true) } else { await play(drill, at: index) }
    }

    /// The questions' player, whether the first question has its sound yet or not (it waits in silence, Ke49).
    private func play(_ drill: Drill, at index: Int) async {
        guard !drill.items.isEmpty else { return }
        await stopListening?()
        let audio = self.audio
        let store = self.store
        let id = drill.id
        // Kelly N1: the first time anyone plays an exam, the first lap explains that the answer comes on a press.
        let firstLap = !defaults.bool(forKey: Self.playedKey)
        defaults.set(true, forKey: Self.playedKey)
        // K49: a play of a copy from a publication is counted there (a number, no identity).
        if let publishing, drill.fromPublication != nil, let id = drill.serverID {
            Task { await publishing.played(drillID: id) }
        }
        session.start(drill, count: drill.items.count, at: index,
                      onePressPausesAnswer: ControlCheck.usesEarbudLayout(defaults),
                      firstLap: firstLap, cue: audio.cue(for: drill), tempo: tempo,
                      pauseMusic: pauseMusicEnabled ? pauseMusic : nil) { i in
            let latest = store.drill(id) ?? drill
            if let track = audio.track(for: latest, at: i) { return track }
            audio.listenerWaits(for: latest) // D335
            return nil
        }
        showsPlayer = true
    }

    // MARK: Spela in själv (A164, D263)

    /// The user's own decks ("Spela in själv – helt gratis"). Nil only in tests that do not need them.
    var ownDecks: OwnDeckModel?

    /// Practises an own deck through the same player and the same screen as a saved exam: the question, the
    /// thinking time, one press for the answer. The sound is the user's own recordings, and the phone's own voice
    /// for what is not recorded (`onlyRecorded`: only cards whose question is recorded, Kelly Ke89). Nothing is asked
    /// of the server and no credits are counted: the deck is not in the exam store, and the player only gets files
    /// that are on the phone.
    func start(own deck: OwnDeck, at index: Int = 0, onlyRecorded: Bool = false) async {
        guard let own = ownDecks else { return }
        let cards = deck.playable(onlyRecorded: onlyRecorded)
        guard !cards.isEmpty else { return }
        own.stopForPractice()
        await stopListening?()
        let deckID = deck.id
        let language = deck.language
        // The phone's voice for what has no recording, made while the first cards play; the player waits for it.
        Task { await own.audio.prepare(cards, language: language) }
        session.start(deck.drill(onlyRecorded: onlyRecorded), count: cards.count, at: min(max(0, index), cards.count - 1),
                      onePressPausesAnswer: ControlCheck.usesEarbudLayout(defaults),
                      firstLap: false, cue: nil, tempo: tempo,
                      pauseMusic: pauseMusicEnabled ? pauseMusic : nil) { i in
            own.track(in: deckID, at: i, onlyRecorded: onlyRecorded)
        }
        showsPlayer = true
    }

    static let playedKey = "repetition.hasPlayed"

    // MARK: Läsläget (A105, D185)

    /// A105 (Ke63 §5): the sentence a text was left at ("Fortsätt"), nil for the start.
    func savedSentence(_ drill: Drill) -> Int? { session.savedSentence(for: drill) }

    /// A105 (D185): reads a text aloud from `sentence` (counted through the whole text). Plays without network once
    /// the sound is downloaded (A103); a part whose sound has not come is waited for. Starts when the sound of the
    /// part it starts in is here.
    func read(_ drill: Drill, at sentence: Int = 0, waitingForSound: Bool = false) async {
        guard drill.isText, !drill.items.isEmpty else { return }
        let startPart = Self.part(of: sentence, in: drill)
        guard waitingForSound || audio.reading(for: drill, part: startPart) != nil || canStart(drill) else { return }
        await stopListening?()
        let audio = self.audio
        let store = self.store
        let id = drill.id
        if let publishing, drill.fromPublication != nil, let serverID = drill.serverID {
            Task { await publishing.played(drillID: serverID) }
        }
        let saying = sayOptions
        sayOptions = nil
        soundWait = nil
        soundCouldNotBeMade = nil
        session.startReading(drill, at: sentence, tempo: tempo, saying: saying) { [weak self] part in
            let latest = store.drill(id) ?? drill
            if let sound = audio.reading(for: latest, part: part) {
                self?.soundCame(for: id)
                return sound
            }
            audio.listenerWaits(for: latest) // D335: the server is asked again soon while the player stands still
            self?.waitsForSound(latest, part: part) // D340 (1): not without end
            return nil
        }
        // A132 (D215.6, Kelly Ke72): a text from "Säg i AirPods" plays on its card on Start ("Spelar i AirPods", the
        // time left, pause and Stoppa); a tap on the text opens the player with the sentences. Without sound (D200)
        // the player opens as before, since the text is then read on the screen.
        showsPlayer = saying == nil || isReadingAloudOff(drill)
    }

    // MARK: When the sound does not come (D340)

    /// D340 (1): says one line with the phone's own voice when no sound can be made at all. Set by the app; with it
    /// the phone's own voice also takes over a text whose sound does not come. Nil (tests, the mock mode): a part
    /// without sound is waited for as before.
    @ObservationIgnored var phoneFallback: (any PhoneLineSpeaking)?
    /// The clock and the network for the wait (tests set them).
    @ObservationIgnored var soundClock: @MainActor () -> Date = { Date() }
    @ObservationIgnored var isOnlineNow: @MainActor () -> Bool = { NetworkStatus.shared.isOnline }
    @ObservationIgnored var startAnswerLimit: Duration = NoSoundText.startAnswer

    /// The text whose sound could not be made, not even by the phone's own voice: the line was said in the ear and
    /// the player is paused. Nil again when a sound of it comes or it is started again.
    private(set) var soundCouldNotBeMade: UUID?

    private struct SoundWait {
        var drill: UUID
        var part: Int
        var since: Date
        var last: Date
        var tried = false
    }

    @ObservationIgnored private var soundWait: SoundWait?
    /// D353: the texts the slow line has been said for (once per text).
    /// D353: the texts that have had the slow line. Once per text for as long as the app runs (Oscar's omtest):
    /// a second wait in the same text, or the same text played again, gets no second line.
    @ObservationIgnored private var slowToldFor: Set<UUID> = []

    private func soundCame(for id: UUID) {
        if soundWait?.drill == id { soundWait = nil }
        if soundCouldNotBeMade == id { soundCouldNotBeMade = nil }
    }

    /// The player looked for part `part`'s sound and it was not here (said a few times a second while it stands
    /// still). When that has gone on for `NoSoundText.wait`, the phone's own voice reads the part and what follows.
    private func waitsForSound(_ drill: Drill, part: Int) {
        guard phoneFallback != nil, drill.isText else { return }
        let at = soundClock()
        if let wait = soundWait, wait.drill == drill.id, wait.part == part,
           at.timeIntervalSince(wait.last) <= NoSoundText.gap {
            soundWait?.last = at
        } else {
            soundWait = SoundWait(drill: drill.id, part: part, since: at, last: at)
        }
        guard let wait = soundWait, !wait.tried else { return }
        let chars = drill.items.indices.contains(part) ? drill.items[part].long.count : 0
        let limit = NoSoundText.wait(asked: !drill.awaitsAudioStart, phoneReads: isReadByPhone(drill),
                                     online: isOnlineNow(), chars: chars)
        // D353 (Oscar's finding 6): a long part can be waited for nearly two minutes before the phone's voice takes
        // over. After 20 s the phone says a short line in the ear, once per text, unless the take-over is near anyway.
        if NoSoundText.saysSlow(waited: at.timeIntervalSince(wait.since), limit: limit), !slowToldFor.contains(drill.id),
           let reader = session.reader, !reader.isPaused {
            slowToldFor.insert(drill.id)
            Log.repetition.info("Reading: still no sound after \(Int(NoSoundText.slowAfter), privacy: .public) s; a line in the ear (D353)")
            phoneFallback?.say(NoSoundText.slowLine, language: NoSoundText.language)
        }
        guard at.timeIntervalSince(wait.since) >= limit else { return }
        soundWait?.tried = true
        Task { [weak self] in await self?.phoneReads(drill, from: part) }
    }

    private func phoneReads(_ drill: Drill, from part: Int) async {
        if await audio.phoneTakesOver(drill, from: part) { return } // the session's next look finds the sound
        // Still the same text, standing at the same part without a sound?
        guard let wait = soundWait, wait.drill == drill.id, wait.part == part, session.drill?.id == drill.id,
              let reader = session.reader, reader.phase == .waitingForAudio, !reader.isPaused,
              audio.reading(for: store.drill(drill.id) ?? drill, part: part) == nil, let phoneFallback else { return }
        Log.repetition.error("Reading: no sound could be made for part \(part + 1, privacy: .public); said in the ear, paused (D340)")
        phoneFallback.say(NoSoundText.line, language: NoSoundText.language)
        soundCouldNotBeMade = drill.id
        session.pauseForNoSound()
    }

    /// The answer to "start the sound": true or false from the server, or nil when it has not answered within
    /// `startAnswerLimit` and the phone's own voice can begin meanwhile (the call goes on; its sound is used when
    /// it comes).
    private func startAudioOrGoOn(_ drill: Drill) async -> Bool? {
        guard drill.isText, phoneFallback != nil else { return await startAudio(drill) }
        let (answers, answer) = AsyncStream<Bool?>.makeStream()
        Task { [weak self] in answer.yield(await self?.startAudio(drill) ?? false) }
        let limit = startAnswerLimit
        Task {
            try? await Task.sleep(for: limit)
            answer.yield(nil)
        }
        for await first in answers { return first }
        return false
    }

    // MARK: Säg i AirPods (A115, D203)

    /// A130: the text that was last given to "Säg i AirPods" and its exam. Kept here, not in the view: the field is
    /// rebuilt when Start changes, and it must not forget what it has already saved.
    private(set) var lastSaid: (text: String, sound: SaySound, drillID: UUID)?

    /// A136 (K96): the voices a text can be given, from the server's catalog. Empty until it has been read (and
    /// while the catalog is empty); the field then shows no voice to choose.
    private(set) var sayVoices: [SayVoice] = []
    /// K99: the name of the voice the server uses when none is chosen ("Astrid"); nil until the server has said it.
    private(set) var sayDefaultVoice: String?
    @ObservationIgnored private var askedForVoices = false

    /// A140: the name of a catalog voice.
    func sayVoiceName(_ id: String?) -> String? {
        guard let id else { return nil }
        return sayVoices.first { $0.voice_id == id }?.name
    }

    /// A140 (D223): the voice that speaks now, while a text from "Säg i AirPods" plays: the part's own voice when
    /// they are mixed, else the text's voice, else the server's own.
    func speakingVoice(_ drill: Drill, part: Int?) -> String? {
        if drill.mixVoices == true, let part, drill.items.indices.contains(part), let name = sayVoiceName(drill.items[part].voiceID) {
            return name
        }
        return sayVoiceName(drill.voiceID) ?? (drill.voiceID == nil && drill.mixVoices != true ? sayDefaultVoice : nil)
    }

    /// Read once per app run, and again after a failure.
    func loadSayVoices() async {
        guard !askedForVoices, let cloud else { return }
        askedForVoices = true
        do throws(DrillCloudError) {
            sayVoices = try await cloud.voices()
            sayDefaultVoice = cloud.defaultVoiceName
        } catch {
            askedForVoices = false
            Log.repetition.info("Voices: \(error.userMessage, privacy: .public)")
        }
    }

    /// A136 (K96): the voice library, to listen to. Nil when the server could not be asked.
    func searchVoices(_ search: String) async -> [SayVoice]? {
        guard let cloud else { return nil }
        return try? await cloud.voiceLibrary(search: search)
    }

    #if DEBUG
    /// The Simulator screenshots: a catalog without the server.
    func stageSayVoices(_ voices: [SayVoice], defaultName: String? = nil) {
        sayVoices = voices
        sayDefaultVoice = defaultName
        askedForVoices = true
    }
    #endif

    /// A130 (D212): a Spela that did not open the player is never silent. The server's own words when it refused
    /// (K64, its line says when new credits come); else the sound's problem, else a plain line (D365: in credits).
    func sayRefusal(_ drill: Drill) -> String? {
        guard !showsPlayer, !isSayingOnCard else { return nil }
        let latest = store.drill(drill.id) ?? drill
        return SaidText.refusalLine(problem: audio.problem(for: latest), quotaExceeded: quotaExceeded(latest))
    }


    /// A135 (D219.1): the same line of text has the same sound on the server (the same voice), so a part whose exact
    /// text another exam on this phone already has the sound for is given that file. When every part has one, Spela
    /// plays at once without the network.
    nonisolated static func withSoundAlreadyHere(_ text: Drill, from drills: [Drill]) -> Drill {
        var text = text
        // A136: and the same catalog voice and style, since both are part of what the sound is.
        let known = drills.filter { $0.isText && $0.voiceModel == text.voiceModel && $0.sound == text.sound }
            .flatMap(\.items).filter { $0.longAudio != nil }
        text.items = text.items.map { item in
            guard item.longAudio == nil, let same = known.first(where: { $0.long == item.long && $0.part == item.part }) else { return item }
            var item = item
            item.longAudio = same.longAudio
            item.sentences = same.sentences
            item.sentenceTimesMs = same.sentenceTimesMs
            item.wordTimesMs = same.wordTimesMs
            return item
        }
        return text
    }

    /// A135 (D219.4): "Senaste" shows every text once. The newest of the copies stands for the text.
    var recentSaid: [Drill] {
        var seen = Set<String>()
        return saidDrills.filter { drill in
            // A136 (Ke75 §7.3): a text is kept with its voice and style, so the same words with another sound are two.
            let words = drill.items.map { $0.long.split(whereSeparator: \.isWhitespace).joined(separator: " ") }.joined(separator: "\n")
            return seen.insert("\(words)\u{1F}\(drill.voiceID ?? "")\u{1F}\(Drill.cleanStyle(drill.style) ?? "")\u{1F}\(drill.mixVoices == true)").inserted
        }
    }

    /// A132 (D215.8, K92): what Spela would cost for this text, asked of the server without saving anything. A text
    /// that is already an exam is asked about as that exam, so sound that exists costs nothing. Nil when the server
    /// cannot be asked; the app then says nothing about the cost, and the server answers at Spela.
    func sayCost(_ text: String, sound: SaySound = .plain) async -> DrillCost? {
        guard let cloud, Self.mayAskCost(for: sound, consent: aiConsent) else { return nil }
        let parts = SaidText.parts(text)
        guard !parts.isEmpty else { return nil }
        var drill = saidDrill(for: text, sound: sound)
            ?? Drill.text(title: SaidText.title(text), summary: DrillSummary(subject: "", grade: "", covers: ""),
                          parts: SaidText.items(text))
        // A136 (K95, K96): the server counts with the style and the voice, so a new sound shows its cost before Spela.
        if drill.serverID == nil { // the voice and the mix are locked on a saved text
            drill.style = sound.style
            drill.voiceID = sound.voiceID
            drill.mixVoices = sound.mix ? true : nil
        }
        return try? await cloud.cost(drill)
    }

    /// D299: work the user did not ask for just now goes to the server only when a yes is already saved.
    static func tellsServerInBackground(consent: AIConsent?) -> Bool {
        consent?.allows != false
    }

    /// D308 (D299; Oscar 2026-12-02): with a style and no chosen voice the server lets the model pick the voice, so
    /// the style's words go to Anthropic already when the cost is asked for. Without a yes that cost is not asked
    /// for (the app then says nothing about the cost, as when the server cannot be asked); nothing is asked of the
    /// user here, the question comes at Spela.
    static func mayAskCost(for sound: SaySound, consent: AIConsent?) -> Bool {
        !sound.serverPicksVoice || consent?.allows != false
    }

    /// A132 (D215.6): a text from "Säg i AirPods" is being read (or waits for its sound) and has not reached its end.
    var isSayingOnCard: Bool {
        guard session.saying != nil, let reader = session.reader else { return false }
        return !reader.isAtEnd
    }

    /// D335 (Kelly Ke111 §5): a text of any kind is read aloud (Säg i AirPods, Läs upp texten, a photo's notes) or
    /// waits for its sound, and has not reached its end. The one player may be hidden while this is true only when
    /// Start then shows what plays (the play card), so it is always seen that something plays and it can be stopped.
    var isReadingAloud: Bool {
        guard let reader = session.reader else { return false }
        return reader.isRunning && !reader.isAtEnd
    }

    /// A132 (D215.1, Ke72): the field on Start has a text that can be played, or plays one. Then Spela is the one
    /// filled button and Starta prov is toned down. Set by the field.
    var sayHoldsTheStage = false

    /// How the next text is read (set by `say`, used once by `read`).
    @ObservationIgnored private var sayOptions: RepetitionSession.SayOptions?

    /// A115 (D203): the free text on Start. Saved as a text read aloud exactly as written (one part per paragraph),
    /// then started like any text: Starta prov asks for the sound, the month's questions are counted per started 800
    /// characters (D185), and repeating the same sound costs nothing. Without credits the text is shown and nothing is
    /// counted (D200). Always with the player on the screen; nothing is scheduled and nothing plays hidden.
    @discardableResult
    /// A171 (Ke98 §3): `fromLine` is the piece (line) to begin at, for a tap on a part in the list.
    /// A176 (D287): `untilStopped`: round and round with no end, until Stoppa.
    func say(_ text: String, repeatMinutes: Int?, sound: SaySound = .plain, inPace: Bool = false,
             picked: (voiceID: String, reason: String?)? = nil, fromLine: Int = 0, untilStopped: Bool = false) async -> Drill? {
        let parts = SaidText.parts(text)
        guard !parts.isEmpty else { return nil }
        unplayedWasPlayed(text) // D353: no longer an unplayed text
        sayAttempt += 1
        let mine = sayAttempt
        // A130 (D212, Aron's phone 2026-11-17 13:48): the server refused the text (402) and every press on Spela made
        // one more unstarted exam. The same text is the same exam: it is started again, never saved again.
        if let same = saidDrill(for: text, sound: sound)
            ?? lastSaid.flatMap({ $0.text == text && $0.sound == sound ? store.drill($0.drillID) : nil }) {
            // A171: the same words divided another way (a blank line moved) are the same sound, with the new parts.
            if var known = store.drill(same.id), known.noteStarts != Self.noteStarts(text), known.textLines.count == parts.count {
                known.noteStarts = Self.noteStarts(text)
                store.save(known)
            }
            await sayAgain(same, repeatMinutes: repeatMinutes, inPace: inPace, attempt: mine, fromLine: fromLine, untilStopped: untilStopped)
            return store.drill(same.id) ?? same
        }
        var made = Drill.text(title: SaidText.title(text), summary: DrillSummary(subject: "", grade: "", covers: ""),
                              parts: SaidText.items(text))
        made.audioStarted = false // nothing is asked for or counted until it is started, just below
        made.said = true // A132 (D215): kept as "Senaste" under the field, never as an exam on Start
        made.noteStarts = Self.noteStarts(text) // A171: where its parts begin
        made.style = sound.style // A136 (D220): how it should sound, and in which voice (locked at this save)
        made.voiceID = sound.voiceID
        made.mixVoices = sound.mix ? true : nil // A140 (K99)
        if sound.serverPicksVoice, let picked {
            // A140 (K99): the voice the server chose for this style, as it was shown before Spela.
            made.voiceID = picked.voiceID
            made.voicePicked = true
            made.voiceReason = picked.reason
        }
        made = Self.withSoundAlreadyHere(made, from: store.drills) // A135 (D219.1)
        let drill = save(made)
        lastSaid = (text, sound, drill.id)
        sayOptions = RepetitionSession.SayOptions(repeatMinutes: repeatMinutes, inPace: inPace, untilStopped: untilStopped)
        await start(drill, at: Self.firstSentence(ofLine: fromLine, in: drill), stillWanted: { [weak self] in self?.sayAttempt == mine })
        sayOptions = nil
        // A131 (D212 point 3, K90): the credits did not cover it, so the server saved nothing. The phone keeps nothing
        // either: no card on Start for a text that was refused. The text is still in the field, and why is said there.
        if !showsPlayer, !isSayingOnCard, quotaExceeded(drill), let refused = store.drill(drill.id), refused.serverID == nil {
            removeLocally(refused.id)
            lastSaid = nil
            return refused
        }
        return store.drill(drill.id) ?? drill
    }

    /// A115: Spela on the same text again: the sound that is already made, from the beginning. Costs nothing.
    /// A172: `sentence`, when given, is where it starts (`sayOn` goes on where it was left); else the line's first.
    func sayAgain(_ drill: Drill, repeatMinutes: Int?, inPace: Bool = false, attempt: Int? = nil, fromLine: Int = 0,
                  at sentence: Int? = nil, untilStopped: Bool = false) async {
        sayOptions = RepetitionSession.SayOptions(repeatMinutes: repeatMinutes, inPace: inPace, untilStopped: untilStopped)
        let mine = attempt ?? sayAttempt
        let latest = store.drill(drill.id) ?? drill
        await start(latest, at: sentence ?? Self.firstSentence(ofLine: fromLine, in: latest),
                    stillWanted: { [weak self] in self?.sayAttempt == mine })
        sayOptions = nil
    }

    /// A171: where the parts of a text begin among its lines; nil for a text of one part.
    nonisolated static func noteStarts(_ text: String) -> [Int]? {
        let parts = NoteParts.split(text)
        return parts.count > 1 ? parts.map(\.lines.lowerBound) : nil
    }

    /// A171: the first sentence of a line (a piece the player reads), as the reader counts sentences. The inverse of
    /// `part(of:in:)`.
    nonisolated static func firstSentence(ofLine line: Int, in drill: Drill) -> Int {
        guard line > 0 else { return 0 }
        return drill.items.prefix(drill.firstPart(ofLine: line)).reduce(0) { $0 + $1.readingSentences.count } // D341
    }

    /// A171 (Ke98 §5): the part that is being read now, among the parts of the text that plays ("Stycke 2 av 6").
    /// Nil when nothing is read or the text is a single part.
    var sayingPart: (part: Int, of: Int)? {
        guard let drill = session.drill, drill.isText, let part = session.reader?.position?.part else { return nil }
        let line = drill.line(ofPart: part) // D341: a split line is one line
        let parts = drill.noteParts
        guard parts.count > 1, let part = NoteParts.part(ofLine: line, in: parts) else { return nil }
        return (part + 1, parts.count)
    }

    // MARK: Going on where one stopped, the speed and the stycken (A172, D276, Kelly Ke98 §5–§7)

    /// Where a said text was left, as the stycke to go on from ("Fortsätt vid stycke 3"); nil from the beginning.
    /// Kept at every sentence, so it is there after the app was closed.
    func resumePoint(_ drill: Drill) -> RepetitionSession.ResumePoint? { session.resumePoint(for: drill) }

    /// The said text listened to last that has a place to go on from ("Fortsätt där du slutade").
    var lastResumable: (drill: Drill, point: RepetitionSession.ResumePoint)? { session.lastResumable(among: recentSaid) }

    /// "Fortsätt": the text again from the stycke it was left in (from the beginning when there is no place).
    func sayOn(_ drill: Drill, repeatMinutes: Int?, inPace: Bool = false, untilStopped: Bool = false) async {
        sayAttempt += 1
        await sayAgain(drill, repeatMinutes: repeatMinutes, inPace: inPace, attempt: sayAttempt,
                       at: resumePoint(drill)?.sentence ?? 0, untilStopped: untilStopped)
    }

    /// The speed, saved and heard at once in what plays.
    func setTempo(_ new: Double) {
        tempo = new
        session.setTempo(tempo)
    }

    // MARK: The band (A174, D280, Kelly Ke99 §6)

    /// The band in "Säg i AirPods": clips played one after the other. Nil only in tests that do not need it.
    var band: SayBandModel?

    /// The said text for these words and this sound: the one there is, else a new one, saved as any said text but
    /// with no sound asked for yet (nothing is counted until it is played).
    func saidText(_ text: String, sound: SaySound = .plain) -> Drill? {
        let parts = SaidText.parts(text)
        guard !parts.isEmpty else { return nil }
        if let same = saidDrill(for: text, sound: sound) { return same }
        var made = Drill.text(title: SaidText.title(text), summary: DrillSummary(subject: "", grade: "", covers: ""),
                              parts: SaidText.items(text))
        made.audioStarted = false
        made.said = true
        made.noteStarts = Self.noteStarts(text)
        made.style = sound.style
        made.voiceID = sound.voiceID
        made.mixVoices = sound.mix ? true : nil
        made = Self.withSoundAlreadyHere(made, from: store.drills)
        return save(made)
    }

    /// The band's texts as said texts, with their sound asked for as at Spela (sound that exists costs nothing).
    /// Recordings and video sound are not touched here: they are files on the phone, played as they are, and never
    /// go to the server or to a voice (D281). `stopped`: why nothing can play (given up, or a text without sound).
    private func bandTexts(_ clips: [SayClip], attempt mine: Int) async -> (texts: [UUID: Drill], stopped: SayBandStart?) {
        var texts: [UUID: Drill] = [:]
        for clip in clips where clip.kind == .text {
            guard let text = clip.text, let drill = saidText(text, sound: clip.sound) else { continue }
            if awaitsAudioStart(drill), audio.hasAllSound(drill) {
                // A135 (D219.2): the sound is on the phone already; the server is told without waiting.
                Task { await startAudio(drill) }
            } else if awaitsAudioStart(drill) {
                // A172: the phone may be locked right after Spela; the playback session is held while the server is asked.
                session.holdWhileStarting()
                let ok = await startAudio(drill)
                // The one who pressed has stopped waiting (`giveUpSay`): nothing begins by itself later.
                guard sayAttempt == mine else { return (texts, .empty) }
                let latest = store.drill(drill.id) ?? drill
                guard ok, !isReadingAloudOff(latest) else {
                    let line = audio.problem(for: latest) ?? SayBandText.soundFailed
                    // A131 (D212 point 3): the credits did not cover it and the server saved nothing; nor does the phone.
                    if quotaExceeded(latest), latest.serverID == nil { removeLocally(latest.id) }
                    return (texts, .refused(line))
                }
            }
            texts[clip.id] = store.drill(drill.id) ?? drill
        }
        return (texts, nil)
    }

    /// D281: "Om en timme" starts when Spela is pressed: the band's texts get their sound now, so that everything is
    /// on the phone when the time comes. `.playing` = ready.
    func prepareBand(_ clips: [SayClip]) async -> SayBandStart {
        sayAttempt += 1
        let made = await bandTexts(clips, attempt: sayAttempt)
        session.releaseHold()
        return made.stopped ?? .playing
    }

    /// Plays the band: its clips in order, through the reading player, so the AirPods presses, the Lock Screen and
    /// the interruptions are a said text's (D279), with the clips as its stycken. A text clip is a said text: its
    /// sound is asked for here as at Spela. A recording and a video's sound are files on the phone and are played
    /// exactly as they are (D281). `repeatMinutes`: the whole band again until the time is out.
    /// A176 (D287): `untilStopped`: the whole band again with no end, until Stoppa.
    func playBand(_ clips: [SayClip], id: UUID, repeatMinutes: Int?, untilStopped: Bool = false,
                  fileURL: (String) -> URL) async -> SayBandStart {
        guard !clips.isEmpty else { return .empty }
        sayAttempt += 1
        let made = await bandTexts(clips, attempt: sayAttempt)
        if let stopped = made.stopped {
            session.releaseHold()
            return stopped
        }
        let plan = SayBandPlan.make(id: id, clips: clips, texts: made.texts, fileURL: fileURL)
        guard !plan.pieces.isEmpty else {
            session.releaseHold()
            return .empty
        }
        await stopListening?()
        let audio = self.audio
        let store = self.store
        let pieces = plan.pieces
        let saying = RepetitionSession.SayOptions(repeatMinutes: repeatMinutes,
                                                  band: .init(starts: plan.starts, titles: plan.titles,
                                                              files: Set(pieces.indices.filter { pieces[$0].file != nil })),
                                                  untilStopped: untilStopped)
        session.startReading(plan.drill, tempo: tempo, saying: saying) { part in
            guard pieces.indices.contains(part) else { return nil }
            let piece = pieces[part]
            // D281: a recording or a video's sound is its own file, played as it is.
            if let file = piece.file { return ReadingAudio(url: file, times: [0...max(piece.seconds, 0.1)]) }
            guard let id = piece.drillID, let said = store.drill(id) else { return nil }
            return audio.reading(for: said, part: piece.part)
        }
        showsPlayer = false
        return .playing
    }

    // MARK: Own commands that steer the band (A179, D289)

    /// Something from "Säg i AirPods" plays (a band or a text) and has not reached its end.
    var steersByCommand: Bool { isSayingOnCard }

    /// Does what an own command asks of what plays in "Säg i AirPods". False when nothing of it plays.
    @discardableResult
    func steer(_ action: BandAction, byClip: Bool = false) -> Bool {
        guard steersByCommand, let reader = session.reader else { return false }
        switch action {
        case .next where byClip:
            session.readNextSection()
        case .next:
            session.remote(.next)
        case .again where byClip:
            session.read(fromSection: reader.sectionIndex)
        case .again:
            // D335 (Kelly Ke111 §11): the sentence that was just read; a recording or a video from its beginning.
            session.readAgain()
        case .stop:
            end()
        }
        Log.repetition.info("Own command: \(action.rawValue, privacy: .public)")
        return true
    }

    /// What was said, taken as an own command for the band (D37's own words and matcher). Returns what was done;
    /// nil when no own steering word was heard, or nothing of "Säg i AirPods" plays (the words then mean what they
    /// mean elsewhere).
    @discardableResult
    func steer(heard text: String) -> BandAction? {
        guard steersByCommand, let commands = ownCommands?.commands,
              let action = BandCommands.action(heard: text, commands: commands) else { return nil }
        return steer(action) ? action : nil
    }

    /// The clip of the band that plays now, and how many there are ("Klipp 2 av 3"). Nil when no band plays.
    var playingBandClip: (clip: Int, of: Int)? {
        guard session.saying?.band != nil, let reader = session.reader, !reader.isAtEnd, !reader.sections.isEmpty else { return nil }
        return (reader.sectionIndex + 1, reader.sections.count)
    }

    /// A135 (D219.3): which press on Spela is being waited for. `giveUpSay` ends the wait: the sound goes on being
    /// made and fetched, but nothing starts to play by itself later.
    private(set) var sayAttempt = 0
    func giveUpSay() { sayAttempt += 1 }

    /// The part sentence number `sentence` is in.
    static func part(of sentence: Int, in drill: Drill) -> Int {
        var left = max(sentence, 0)
        for (i, item) in drill.items.enumerated() {
            let n = item.readingSentences.count
            if left < n { return i }
            left -= n
        }
        return max(drill.items.count - 1, 0)
    }

    // MARK: Voice, tempo and the limit (A84, D151, D152, D155)

    static let tempoKey = "repetition.tempo"
    /// A91 (D164): music during the pause, on by default when there is music in the app.
    static let pauseMusicKey = "repetition.pauseMusic"
    @ObservationIgnored let pauseMusic: any RepetitionPauseMusic = BundledPauseMusic()

    var pauseMusicEnabled: Bool {
        get { defaults.object(forKey: Self.pauseMusicKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Self.pauseMusicKey) }
    }
    /// A89 (D162): "Längd på långa svar" lives in Inställningar › Avancerat; Nytt prov has no choice any more.
    static let longAnswerLengthKey = "repetition.longAnswerLength"

    /// What Nytt prov sends as `long_words` (D162: Normal = about 90 words unless changed in Avancerat).
    var longAnswerLength: DrillSettings.Length {
        get { DrillSettings.Length(rawValue: defaults.string(forKey: Self.longAnswerLengthKey) ?? "") ?? .normal }
        set { defaults.set(newValue.rawValue, forKey: Self.longAnswerLengthKey) }
    }

    /// A89: Nytt prov's settings, the length from Avancerat.
    var newDrillSettings: DrillSettings {
        var settings = DrillSettings()
        settings.length = longAnswerLength
        // A154 (D239, D241): in credits, at most what they cover (the server's `fits`), never more than the standard.
        if let fits = newDrillFits, let room = knownExamRoom {
            if fits >= room.minQuestions { settings.questions = min(Drill.defaultQuestionCount, fits) }
            return settings
        }
        // D175: at most what is left of the month's questions (never more than the standard).
        if let quota, !quota.isUsedUp { settings.questions = max(1, quota.suggestedQuestions) }
        return settings
    }

    /// D175: Antal frågor goes up to what is left this month (the server never makes more).
    var newDrillQuestionRange: ClosedRange<Int> {
        guard let quota, !quota.isUsedUp else { return DrillSettings.questionRange }
        // A154: the credits are not questions. The stepper stops at what they cover, when the server has said it.
        // D365 (D351): there is no count of the month's questions any more.
        guard let fits = newDrillFits, let room = knownExamRoom, fits >= room.minQuestions else { return DrillSettings.questionRange }
        return DrillSettings.questionRange.lowerBound...max(DrillSettings.questionRange.lowerBound, fits)
    }

    /// D175: nothing left this month, shown in Nytt prov before Skapa frågor (the server's words, K61).
    var quotaUsedUp: Bool { quota?.isUsedUp ?? false }

    /// K61: the month's questions now (Nytt prov on opening, and after an exam is saved).
    func refreshQuota() async {
        guard let client = cloud as? DrillCloudClient else { return }
        do throws(DrillCloudError) {
            let words = longAnswerLength.words
            take(try await client.quota(longWords: words), askedLongWords: words)
        } catch {
            Log.repetition.info("Drill quota: \(error.userMessage, privacy: .public)")
        }
    }
    /// D151: the tempos on offer; below 0.70 the voice stays at 0.70 and the rest is silence (D152).
    static let tempos: [Double] = [0.5, 0.65, 0.7, 0.75, 0.85, 0.9, 1.0, 1.5]
    /// D151: the three voices (the blind test's A, B and C, the model names never shown).
    static let voices = ["A", "B", "C"]

    var tempo: Double {
        get {
            let saved = defaults.double(forKey: Self.tempoKey)
            return Self.tempos.contains(saved) ? saved : 1
        }
        set { defaults.set(newValue, forKey: Self.tempoKey) }
    }

    static func tempoLabel(_ tempo: Double) -> String {
        tempo == 1 ? String(localized: "Normal") : AppLanguage.decimal(String(format: "%.2f", tempo)) + "×"
    }

    /// The bundled sample of a voice (the blind test's three sentences, `Resources/VoiceSamples`).
    static func voiceSample(_ voice: String) -> URL? {
        Bundle.main.url(forResource: "rost-\(voice)", withExtension: "mp3")
    }

    /// D155: "x av 15 frågor kvar den här månaden", from the last `list`.
    /// D155, K61: "x av 15 frågor kvar den här månaden", from `/drill quota` (and the last `list`). Observed, so Nytt
    /// prov follows it.
    var quota: DrillQuota?

    /// Toby 2 T24 L4: the month's questions are known (Nytt prov showed 20 and then jumped to 15). Until then the
    /// view shows no number, or a grey one. Always known in the mock mode, which has no limit.
    var quotaIsKnown: Bool { quota != nil || cloud == nil }

    func quotaExceeded(_ drill: Drill) -> Bool {
        #if DEBUG
        if stagedQuotaExceeded.contains(drill.id) { return true }
        #endif
        return (audio as? CloudDrillAudio)?.quotaExceeded.contains(drill.id) ?? false
    }

    #if DEBUG
    /// Screenshots (A104): an exam the month's questions ran out for.
    @ObservationIgnored var stagedQuotaExceeded: Set<UUID> = []
    #endif

    // MARK: Publicera prov (A83, D149, D150, K49)

    static let mySchoolKey = "repetition.mySchool"
    static let schoolListOpenedKey = "repetition.schoolListOpened"
    static let lastDisplayNameKey = "repetition.lastDisplayName"

    /// Ke52 "Din skola": kept only on the phone, sent as `my_school`, never published.
    var mySchool: DrillSchool? {
        get {
            defaults.data(forKey: Self.mySchoolKey).flatMap { try? JSONDecoder().decode(DrillSchool.self, from: $0) }
        }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Self.mySchoolKey)
            } else {
                defaults.removeObject(forKey: Self.mySchoolKey)
            }
            mySchoolAsked = true
        }
    }

    /// "Vilken skola går du på?" was shown (answered or skipped).
    var mySchoolAsked: Bool {
        get { defaults.bool(forKey: Self.mySchoolKey + ".asked") }
        set { defaults.set(newValue, forKey: Self.mySchoolKey + ".asked") }
    }

    /// Ke52: a user name saved as the suggestion next time (the switch is off again).
    var lastDisplayName: String {
        get { defaults.string(forKey: Self.lastDisplayNameKey) ?? "" }
        set { defaults.set(newValue, forKey: Self.lastDisplayNameKey) }
    }

    var canPublish: Bool { publishing != nil }

    func schools(matching query: String) async throws(DrillCloudError) -> [DrillSchool] {
        guard let publishing else { return [] }
        return try await publishing.schools(matching: query)
    }

    /// Publishes (or updates) and keeps the publication on the exam.
    func publish(_ drill: Drill, school: DrillSchool, subject: String, examDate: Date,
                 displayName: String?) async throws(DrillCloudError) {
        guard let publishing, let id = drill.serverID else {
            throw .refused(status: 409, code: "publish_incomplete", message: String(localized: "Publiceras när ljudet är klart."))
        }
        let view: DrillPublicationView
        do throws(DrillCloudError) {
            view = try await publishing.publish(drillID: id, school: school, subject: subject, examDate: examDate,
                                                displayName: displayName)
        } catch {
            // A107 (D191): publishing an exam never started starts its sound on the server; follow it here.
            if case .refused(_, let code, _) = error, code == "audio_not_ready", var latest = store.drill(drill.id),
               latest.awaitsAudioStart {
                latest.audioStarted = nil
                store.save(latest)
                prepareAudio(latest)
            }
            throw error
        }
        guard var latest = store.drill(drill.id) else { return }
        latest.publication = DrillPublication(id: view.id, school: view.school, subject: view.subject,
                                              examDate: view.examDate ?? examDate, displayName: view.display_name)
        store.save(latest)
        if let name = displayName, !name.isEmpty { lastDisplayName = name }
    }

    func unpublish(_ drill: Drill) async throws(DrillCloudError) {
        guard let publishing, let id = drill.serverID else { return }
        try await publishing.unpublish(drillID: id)
        guard var latest = store.drill(drill.id) else { return }
        latest.publication = nil
        store.save(latest)
    }

    /// Prov från din skola: the student's own school first (K49 orders it).
    func searchPublications(school: DrillSchool?, subject: String?) async throws(DrillCloudError) -> [DrillPublicationView] {
        guard let publishing else { return [] }
        defaults.set(Date(), forKey: Self.schoolListOpenedKey)
        return try await publishing.search(school: school, subject: subject, mySchool: mySchool)
    }

    /// "Lägg till i mina prov": the user's own copy with the same sound (0 characters).
    func addPublication(_ publication: DrillPublicationView) async throws(DrillCloudError) -> Drill {
        guard let publishing else { throw .refused(status: 400, code: "unavailable", message: String(localized: "Prov från din skola går inte att öppna än.")) }
        let view = try await publishing.importPublication(id: publication.id)
        var drill = Drill.from(view)
        drill.fromPublication = publication.id
        store.save(drill)
        prepareAudio(drill)
        return drill
    }

    /// The copy of a publication already added, if any.
    func added(_ publication: DrillPublicationView) -> Drill? {
        store.drills.first { $0.fromPublication == publication.id }
    }

    func report(_ publication: DrillPublicationView, reason: DrillReportReason) async throws(DrillCloudError) {
        guard let publishing else { return }
        try await publishing.report(publicationID: publication.id, reason: reason)
    }

    func end() {
        session.stop()
        showsPlayer = false
        updatePracticeWidget() // A170
        practiceSummary = PracticeSummary(session.lastRun, origin: missedRun, inStore: { [store] in store.drill($0) != nil })
        missedRun = nil
    }

    // MARK: After Avsluta (A168)

    /// The summary on Start after a run of a quiz was ended: how much was heard, and the questions whose answer was
    /// asked for, to practise again. Nil when there is nothing worth saying (a text, a said text, an own deck, or
    /// fewer than three questions heard).
    var practiceSummary: PracticeSummary?

    /// While the missed questions play: the quiz they come from and their places in it.
    private var missedRun: (id: UUID, origin: UUID, places: [Int])?

    /// "Öva de 3 igen": only those questions, in the same player and with the same sound (on the phone already, so
    /// nothing is asked of the server and nothing is counted). The quiz's own place ("Fortsätt") is kept.
    func practiseMissed(_ summary: PracticeSummary) async {
        guard let original = store.drill(summary.originID), !summary.places.isEmpty else { return }
        let places = summary.places.filter { original.items.indices.contains($0) }
        guard !places.isEmpty else { return }
        await stopListening?()
        var subset = original
        subset.id = UUID()
        subset.items = places.map { original.items[$0] }
        let audio = self.audio
        let store = self.store
        let originID = original.id
        missedRun = (subset.id, originID, places)
        session.start(subset, count: places.count, at: 0,
                      onePressPausesAnswer: ControlCheck.usesEarbudLayout(defaults),
                      firstLap: false, cue: nil, tempo: tempo,
                      pauseMusic: pauseMusicEnabled ? pauseMusic : nil, remembersPlace: false) { i in
            guard places.indices.contains(i) else { return nil }
            return audio.track(for: store.drill(originID) ?? original, at: places[i])
        }
        showsPlayer = true
    }

    // MARK: Sharing (A81)

    func shareLink(_ drill: Drill) async throws(DrillShareError) -> DrillShareResult {
        // A107 (D191): an exam never started gets its sound first; it is shared when the sound is done.
        if awaitsAudioStart(drill) { await startAudio(drill) }
        let p = progress(drill)
        guard p.total > 0, p.ready == p.total else { throw .audioNotReady(ready: p.ready, total: p.total) }
        return try await sharing.link(for: drill)
    }

    func handle(_ url: URL) -> Bool {
        // A170: the widget "Fortsätt öva". The quiz's own screen (Fortsätt is there), or Start with Säg i AirPods.
        if let id = PracticeWidgetSnapshot.drillID(in: url) {
            if store.drill(id) != nil { openDrill = id } // a quiz deleted since then: the app opens on Start
            return true
        }
        if PracticeWidgetSnapshot.isSayLink(url) { // Start is where the field is
            lookForShared() // D340 (2): the share sheet opens the app with the same link
            return true
        }
        if shop?.handle(url) == true { return true } // A141 (K98): an invitation, `earmind://invite/<code>`
        guard let code = DrillShareClient.code(in: url) else { return false }
        open(code: code)
        return true
    }

    // MARK: Dela till EarMind (D340 point 2)

    /// The share that waits for the Säg field ("Spela i EarMind" in the share sheet), by its id; nil when nothing
    /// waits. The field takes it with `takeShared()` when it is on the screen. Looked for when the app opens or
    /// comes back, and when the share sheet opens the app.
    private(set) var sharedWaits: UUID?

    /// D366 (Fable): a share that came and could not be read (its `item.json` is broken, or the field asked for a
    /// share that waited and got nothing). Said on the Säg card with Klistra in; nil when it is closed or a share is
    /// taken. A missing inbox (no app group) is a build fault, not the pupil's, and only goes to the log.
    private(set) var shareFailed: String?

    func dismissShareFailed() { shareFailed = nil }

    #if DEBUG
    /// D366: picture scenes (Debug only).
    func stageShareFailed() { shareFailed = ShareFailText.line }
    func stageSoundCouldNotBeMade(_ id: UUID?) { soundCouldNotBeMade = id }
    #endif

    func lookForShared() {
        guard let shareInbox else {
            Log.repetition.info("Share: no inbox (the app group is not there)")
            return
        }
        let swept = shareInbox.sweep(now: clock()) // D353: what nobody took goes after 24 h, a half share after an hour
        let waits = shareInbox.waiting(now: clock())?.id
        // Toby's T80 (2026-12-19): one line each time, so a test can tell the reading from the field's taking.
        let look = shareInbox.look(now: clock())
        if let waits {
            Log.repetition.info("Share: waits \(waits.uuidString, privacy: .public) (\(look.folders, privacy: .public) folders, \(swept, privacy: .public) swept)")
        } else {
            Log.repetition.info("Share: nothing waits (\(look.folders, privacy: .public) folders, \(look.finished, privacy: .public) finished, \(look.tooOld, privacy: .public) too old, newest \(look.newestAge.map { "\(Int($0)) s old" } ?? "none", privacy: .public), \(swept, privacy: .public) swept)")
        }
        for problem in look.unreadable {
            Log.repetition.error("Share: item.json could not be read: \(problem, privacy: .public)")
        }
        // D366: said once. The broken folder goes, so the line does not come back each time the app opens (the
        // extension writes item.json atomically, so a folder whose item.json cannot be read never will be).
        if !look.unreadableFolders.isEmpty {
            shareInbox.remove(look.unreadableFolders)
            shareFailed = ShareFailText.line
        }
        if waits != sharedWaits { sharedWaits = waits }
    }

    /// D353 (Oscar's finding 5): Radera konto. The inbox's folder is emptied by the wipe; the model forgets what it
    /// knew in the same step, and the texts kept as unplayed.
    /// Oscar N6 (1): an exam goes from the phone with its flashcards, whichever way it goes (deleted here, deleted on
    /// another phone, refused by the server, over the quota).
    func removeLocally(_ id: UUID) {
        store.delete(id)
        flashcards.forget(id)
    }

    func accountWiped() {
        flashcards.deleteAll() // N6: the files go with the wipe; the copy in memory goes now
        sharedWaits = nil
        shareFailed = nil
        unplayedLoaded = true
        unplayedTexts = []
        saveUnplayed()
    }

    // MARK: Unplayed texts in Senaste (D353, Oscar's finding 4)

    /// A text that was written in the field and never played, and that a share took the place of. It stands under
    /// Senaste marked as unplayed (Fable's view), so the text is not lost when the app is closed before Ångra.
    /// Kept on the phone only: it is not an exam and is never sent anywhere until it is played.
    struct UnplayedText: Codable, Equatable, Identifiable, Sendable {
        var id = UUID()
        var text: String
        var date: Date
    }

    static let unplayedKey = "say.unplayed"
    static let unplayedKept = 5

    private(set) var unplayedTexts: [UnplayedText] = []
    @ObservationIgnored private var unplayedLoaded = false

    /// Read once, the first time it is asked for.
    func loadUnplayed() {
        guard !unplayedLoaded else { return }
        unplayedLoaded = true
        if let data = defaults.data(forKey: Self.unplayedKey),
           let kept = try? JSONDecoder().decode([UnplayedText].self, from: data) {
            unplayedTexts = kept
        }
    }

    /// Keeps a text that a share replaced. Nothing for an empty text, a text already under Senaste, or one already
    /// kept (it moves first). At most `unplayedKept`, the newest first.
    func keepUnplayed(_ text: String) {
        loadUnplayed()
        let words = Self.plainWords(text)
        guard !words.isEmpty else { return }
        guard !recentSaid.contains(where: { Self.plainWords($0.saidText) == words }) else { return }
        unplayedTexts.removeAll { Self.plainWords($0.text) == words }
        unplayedTexts.insert(UnplayedText(text: String(text.prefix(SaidText.maxChars)), date: clock()), at: 0)
        if unplayedTexts.count > Self.unplayedKept { unplayedTexts.removeLast(unplayedTexts.count - Self.unplayedKept) }
        saveUnplayed()
    }

    /// The pupil took it back into the field (Ångra, a tap in Senaste) or removed it.
    func forgetUnplayed(_ id: UUID) {
        loadUnplayed()
        unplayedTexts.removeAll { $0.id == id }
        saveUnplayed()
    }

    /// Played: it is a text under Senaste now, so it is no longer an unplayed one.
    func unplayedWasPlayed(_ text: String) {
        loadUnplayed()
        let words = Self.plainWords(text)
        guard unplayedTexts.contains(where: { Self.plainWords($0.text) == words }) else { return }
        unplayedTexts.removeAll { Self.plainWords($0.text) == words }
        saveUnplayed()
    }

    private func saveUnplayed() {
        if unplayedTexts.isEmpty {
            defaults.removeObject(forKey: Self.unplayedKey)
        } else if let data = try? JSONEncoder().encode(unplayedTexts) {
            defaults.set(data, forKey: Self.unplayedKey)
        }
    }

    nonisolated static func plainWords(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The Säg field takes what was shared: a text, a link, files or pages, the same things its "+" gives it. The
    /// inbox is empty afterwards, so the share is put in the field once.
    func takeShared() -> SharedToSay? {
        let waited = sharedWaits != nil
        defer { sharedWaits = nil }
        guard let taken = shareInbox?.take(now: clock()) else {
            Log.repetition.info("Share: the field asked, nothing to take")
            if waited { shareFailed = ShareFailText.line } // D366: it waited a moment ago and could not be taken
            return nil
        }
        shareFailed = nil
        Log.repetition.info("Share: taken by the field (text \(taken.text?.count ?? 0, privacy: .public) characters, link \(taken.link != nil, privacy: .public), \(taken.files.count, privacy: .public) files, \(taken.pages.count, privacy: .public) pages)")
        return taken
    }

    /// "Har du fått ett prov?": a pasted link or code.
    func open(code: String) {
        incomingCode = code
        Task { await importIncoming() }
    }

    private func importIncoming() async {
        guard let code = incomingCode else { return }
        incomingCode = nil
        do throws(DrillShareError) {
            var drill = try await sharing.importDrill(code: code)
            drill.needsUpload = nil
            store.save(drill)
            prepareAudio(drill)
            openDrill = drill.id
            importMessage = String(localized: "\(drill.title) är tillagt.")
        } catch {
            importMessage = error == .notAvailable ? String(localized: "Delade prov går inte att öppna just nu.") : error.userMessage
        }
    }
}

// MARK: - The AirPods check (A80, A81, R11)

/// "Styr med dina AirPods": asks for 1, 2 and 3 presses and sees which commands really arrive, so no one has to know
/// their model. iOS sends AirPods presses only to the app that plays, so the check plays the exam's first question
/// once (untested on device whether that is enough).
@MainActor
@Observable
final class ControlCheck {
    enum Step: Int, CaseIterable, Sendable {
        case one = 1, two = 2, three = 3

        var prompt: String {
            switch self {
            case .one: String(localized: "Tryck en gång nu")
            case .two: String(localized: "Tryck två gånger nu")
            case .three: String(localized: "Tryck tre gånger nu")
            }
        }

        var hint: String {
            switch self {
            case .one: String(localized: "på skaftet, som när du pausar musik")
            case .two: String(localized: "på skaftet, som när du byter låt")
            case .three: String(localized: "på skaftet, som när du går tillbaka en låt")
            }
        }

        func accepts(_ command: RemoteCommand) -> Bool {
            switch self {
            case .one: command.repetitionEvent == .long
            case .two: command == .next
            case .three: command == .previous
            }
        }
    }

    private(set) var step: Step? = .one
    private(set) var passed: Set<Step> = []
    private(set) var missed: Set<Step> = []
    /// "Hoppa över" (Kelly B4: "Hoppades över", not "Kom inte fram").
    private(set) var skipped: Set<Step> = []
    /// What arrived, for the log ("2 tryck → play").
    private(set) var heard: [String] = []

    private let hub: RemoteCommandHub
    @ObservationIgnored private var timeout: Task<Void, Never>?
    @ObservationIgnored private var player: AVAudioPlayer?
    private let waitSeconds: Double
    @ObservationIgnored private let defaults: UserDefaults

    /// Spec §3, AirPods 1/2: three presses never came, so 1 press (play/pause) pauses during an answer. Saved by
    /// the last check that finished; the player reads it at Starta prov.
    static let earbudLayoutKey = "repetition.earbudLayout"

    static func usesEarbudLayout(_ defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: earbudLayoutKey)
    }
    private let activatesAudio: Bool

    init(hub: RemoteCommandHub, waitSeconds: Double = 8, activatesAudio: Bool = true, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.hub = hub
        self.waitSeconds = waitSeconds
        self.activatesAudio = activatesAudio
    }

    var isDone: Bool { step == nil }
    var allWork: Bool { passed.count == Step.allCases.count }
    /// AirPods 1 and 2: one function per earbud, so two presses or three presses never arrive (spec §3).
    var needsEarbudSettings: Bool { isDone && (missed.contains(.two) || missed.contains(.three)) }

    func begin(sound: URL?) {
        if activatesAudio {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [])
            try? AVAudioSession.sharedInstance().setActive(true)
            if let sound, let player = try? AVAudioPlayer(contentsOf: sound) {
                player.volume = 0.6
                player.play()
                self.player = player
            }
            MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: String(localized: "Styr med dina AirPods"),
                                                               MPNowPlayingInfoPropertyPlaybackRate: 1.0]
        }
        hub.takeOver { [weak self] command in self?.received(command) }
        restart()
    }

    /// "Prova igen".
    func restart() {
        passed = []
        missed = []
        skipped = []
        heard = []
        step = .one
        armTimeout()
    }

    func end() {
        timeout?.cancel()
        player?.stop()
        player = nil
        hub.release()
        if activatesAudio { MPNowPlayingInfoCenter.default().nowPlayingInfo = nil }
    }

    func received(_ command: RemoteCommand) {
        guard let current = step else { return }
        heard.append("\(current.rawValue) tryck → \(command.rawValue)")
        Log.repetition.info("Control check: \(current.rawValue) press(es) asked, \(command.rawValue, privacy: .public) came")
        if current.accepts(command) { passed.insert(current) } else { missed.insert(current) }
        advance()
    }

    /// "Hoppa över": counts as not arrived for the instructions, but is shown as skipped.
    func skip() {
        guard let current = step else { return }
        skipped.insert(current)
        timedOut()
    }

    /// Nothing came in time (or a test says so).
    func timedOut() {
        guard let current = step else { return }
        heard.append("\(current.rawValue) tryck → inget")
        missed.insert(current)
        advance()
    }

    private func advance() {
        guard let current = step else { return }
        step = Step(rawValue: current.rawValue + 1)
        if step == nil {
            timeout?.cancel()
            // Only a real answer from the AirPods counts: "Hoppa över" on all three says nothing about the earbuds.
            if passed.contains(.one) { defaults.set(missed.contains(.three), forKey: Self.earbudLayoutKey) }
            Log.repetition.info("Control check done: \(self.heard.joined(separator: ", "), privacy: .public)")
        } else {
            armTimeout()
        }
    }

    private func armTimeout() {
        timeout?.cancel()
        let wait = waitSeconds
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(Int(wait * 1000)))
            guard !Task.isCancelled else { return }
            self?.timedOut()
        }
    }
}

/// A168 (Deangelo 2026-11-27): what Start says after a run of a quiz has been ended. The player cannot know right or
/// wrong (the AirPods only ask for the answer), so it says what it knows: how many questions were heard, and which
/// answers the user asked for. Those are offered again.
struct PracticeSummary: Identifiable, Equatable, Sendable {
    let id = UUID()
    var title: String
    var heard: Int
    var laps: Int
    /// The questions whose answer was asked for, in the quiz's order.
    var missed: [String]
    /// The quiz they belong to, and their places in it.
    var originID: UUID
    var places: [Int]

    /// The fewest questions heard for a summary to be said.
    static let fewest = 3

    init?(_ run: RepetitionSession.RunSummary?, origin: (id: UUID, origin: UUID, places: [Int])?,
          inStore: (UUID) -> Bool) {
        guard let run, run.heard >= Self.fewest, !run.drill.isText, !run.drill.isSaid else { return nil }
        let asked = run.asked.filter { run.drill.items.indices.contains($0) }
        if let origin, origin.id == run.drill.id {
            // The missed questions were played again: their places are those in the quiz they came from.
            originID = origin.origin
            places = asked.compactMap { origin.places.indices.contains($0) ? origin.places[$0] : nil }
        } else {
            guard inStore(run.drill.id) else { return nil } // an own deck is not a quiz in the store
            originID = run.drill.id
            places = asked
        }
        title = run.drill.title
        heard = run.heard
        laps = run.laps
        missed = asked.map { run.drill.items[$0].question }
    }
}

// MARK: The widget "Fortsätt öva" (A170)

extension RepetitionModel {
    /// What one was doing last: the quiz or text played last (its saved place), or the latest said text, whichever
    /// is newest; without any of them the newest quiz, not started. Nil when there is nothing at all.
    nonisolated static func practiceSnapshot(exams: [Drill], said: Drill?, progress: RepetitionProgress?,
                                             reading: (UUID) -> ReadingProgress?, now: Date) -> PracticeWidgetSnapshot? {
        var best: (date: Date, snapshot: PracticeWidgetSnapshot)?
        func consider(_ date: Date, _ snapshot: PracticeWidgetSnapshot) {
            if best == nil || date > best!.date { best = (date, snapshot) }
        }
        if let progress, let drill = exams.first(where: { $0.id == progress.drillID }), !drill.isText, !drill.items.isEmpty {
            let place = min(max(progress.index, 0), drill.items.count - 1) + 1
            consider(progress.savedAt, PracticeWidgetSnapshot(what: .quiz, title: drill.title, place: place, total: drill.items.count,
                                                              drillID: drill.id, updatedAt: now))
        }
        for drill in exams where drill.isText {
            guard let read = reading(drill.id), drill.sentenceCount > 0 else { continue }
            // D335: the sentence is found by its words, as in the app (a text that was changed above the place).
            let place = (read.place(in: drill.readingTexts) ?? min(max(read.sentence, 0), drill.sentenceCount - 1)) + 1
            consider(read.savedAt, PracticeWidgetSnapshot(what: .text, title: drill.title, place: place, total: drill.sentenceCount,
                                                          drillID: drill.id, updatedAt: now))
        }
        if let said {
            consider(said.createdAt, PracticeWidgetSnapshot(what: .said, title: "", place: nil, total: nil, drillID: nil, updatedAt: now))
        }
        if let best { return best.snapshot }
        guard let newest = exams.first else { return nil }
        return PracticeWidgetSnapshot(what: newest.isText ? .text : .quiz, title: newest.title, place: nil, total: nil,
                                      drillID: newest.id, updatedAt: now)
    }

    /// Writes the snapshot for the widget, and reloads it only when what it shows has changed.
    func updatePracticeWidget(now: Date = Date(), into shared: UserDefaults? = UserDefaults(suiteName: ExamWidgetSnapshot.appGroup)) {
        let exams = store.drills.filter { !$0.isSaid } // the store's order: the newest first
        let snapshot = Self.practiceSnapshot(exams: exams, said: recentSaid.first, progress: session.lastProgress,
                                             reading: { [session] in session.readingProgress($0) }, now: now)
        let old = PracticeWidgetSnapshot.load(shared)
        if let snapshot {
            guard !snapshot.sameContent(as: old) else { return }
            snapshot.save(shared)
        } else {
            guard old != nil else { return }
            PracticeWidgetSnapshot.clear(shared)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: PracticeWidgetSnapshot.kind)
    }
}
