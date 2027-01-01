import Foundation
import NaturalLanguage
import Observation

// MARK: - K46/K47: `POST /drill`

/// What `/drill` answers for "save", "get", "status" and "import" (K46, `backend/supabase/functions/drill/handler.ts`).
struct DrillCloudView: Decodable, Sendable, Equatable {
    struct Info: Decodable, Sendable, Equatable {
        var id: String
        var title: String?
        var subject: String?
        var grade: String?
        var covers: String?
        var long_words: Int?
        var shared_from: String?
        var voice_model: String? = nil
        /// K70 (D185): "questions" or "text" (Läsläget); nil from a server before K70.
        var kind: String? = nil
        /// K71 (D190, D191): false until `start`; nil from a server before K71 (always started then).
        var audio_started: Bool? = nil
        /// A136 (K95, K96): "Hur ska det låta?" and the catalog voice of this exam.
        var style: String? = nil
        var voice_id: String? = nil
        /// A140 (K99): the voices are mixed (one per part, in `items[].voice_id`).
        var mix_voices: Bool? = nil
        /// Kevin 2026-11-18: a text from "Säg i AirPods". Only `true` is trusted: until the server's column exists it
        /// answers false for every text, and the phone's own mark (or its guess) stands then.
        var said: Bool? = nil
    }

    struct File: Decodable, Sendable, Equatable {
        /// "pending", "working", "done", "failed" or "missing".
        var status: String
        /// Signed for one hour; only for done files.
        var url: String?
        var duration_ms: Int?
        /// D145: the long file up to here is the short answer.
        var short_end_ms: Int?
        /// K62: why a file failed (the voice service's credits ran out: `audio_unavailable`).
        var error: String? = nil
        /// K70 (D185): a text part's file: [start_ms, end_ms] per sentence, in the order of the item's `sentences`.
        var sentences: [[Int]]? = nil
        /// A136 (D220.1): [start_ms, end_ms] per spoken word, in order; null for a file made before they were kept.
        var words: [[Int]]? = nil

        var isDone: Bool { status == "done" && url != nil }
        var isFailed: Bool { status == "failed" }
        /// The cache name: the last part of the storage path, `<hash>.mp3`.
        var fileName: String? {
            guard let url, let parsed = URL(string: url) else { return nil }
            let name = parsed.lastPathComponent
            return name.hasSuffix(".mp3") ? name : nil
        }
    }

    struct Item: Decodable, Sendable, Equatable {
        struct Audio: Decodable, Sendable, Equatable {
            var question: File
            var long: File
            /// K70 (D185): a text part has one file, `text`, and no question or long file.
            var text: File? = nil
        }

        var id: String
        var position: Int
        var question: String
        var short: String
        var long: String
        var audio: Audio
        /// K61 (D176): the question and the long answer, in characters to ElevenLabs, and its class.
        var voice_chars: Int?
        var length_class: String?
        /// K66 point 4 (A102): the shown text, as it was saved.
        var screen: DrillScreenText?
        /// K70 (D185): a text's part ("heading" or "para"), its text (also in `long`) and its displayed sentences.
        var part: String? = nil
        var sentences: [String]? = nil
        /// A140 (K99): this part's voice when the voices are mixed.
        var voice_id: String? = nil
        /// D341 (K142): the rest of the paragraph before it, in a file of its own.
        var continues: Bool? = nil

        enum CodingKeys: String, CodingKey {
            case id, position, question, short, long, audio, voice_chars, length_class, screen, part, text, sentences, voice_id, continues
        }
    }

    struct Totals: Decodable, Sendable, Equatable {
        var done: Int
        var total: Int
        var failed: Int?
        /// K90 (D213): what Starta prov costs now, in credits (1 credit = 1 shown character that gets new sound).
        var cost: Int? = nil
    }

    struct Cue: Decodable, Sendable, Equatable {
        var press_for_answer: File?
    }

    var drill: Info
    var items: [Item]
    var audio: Totals
    /// K51: fixed lines in the exam's voice, free and outside the progress.
    var cue: Cue? = nil
    /// K78 (D200): the voice service's credits are out. The questions and answers are here as text, nothing was queued
    /// or counted, and the sound is made the next time it is asked for with credits back. Not an error (HTTP 200).
    var audio_unavailable: Bool? = nil
    /// K78: questions that had been counted for sound that was never made, given back once.
    var refunded_questions: Int? = nil
    /// K90 (D213): what this call took, or for a save that defers the sound what the start will take, in credits.
    var cost: Int? = nil
    /// K90: credits given back (the same thing as `refunded_questions`, in credits).
    var refunded_credits: Int? = nil

    /// K90: what starting this exam costs now, as the server says it (never counted in the app).
    var startCost: Int? { audio.cost ?? cost }
}

extension DrillCloudView.Item {
    /// K70 (D185): a text part has `part`, `text` and `sentences` instead of a question and answers; its text is kept
    /// in `long`, where the server keeps it too.
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        position = try c.decode(Int.self, forKey: .position)
        part = try c.decodeIfPresent(String.self, forKey: .part)
        let text = try c.decodeIfPresent(String.self, forKey: .text)
        question = try c.decodeIfPresent(String.self, forKey: .question) ?? ""
        short = try c.decodeIfPresent(String.self, forKey: .short) ?? ""
        long = try c.decodeIfPresent(String.self, forKey: .long) ?? text ?? ""
        audio = try c.decode(Audio.self, forKey: .audio)
        voice_chars = try c.decodeIfPresent(Int.self, forKey: .voice_chars)
        length_class = try c.decodeIfPresent(String.self, forKey: .length_class)
        screen = try c.decodeIfPresent(DrillScreenText.self, forKey: .screen)
        sentences = try c.decodeIfPresent([String].self, forKey: .sentences)
        voice_id = try? c.decodeIfPresent(String.self, forKey: .voice_id)
        continues = (try? c.decodeIfPresent(Bool.self, forKey: .continues)) ?? nil // D341 (K142)
    }

    var isTextPart: Bool { part != nil }
}

extension DrillCloudView.Item.Audio {
    enum CodingKeys: String, CodingKey { case question, long, text }

    /// K70: a text part's audio is only `{"text": {…}}`; its question and long file read as missing.
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let missing = DrillCloudView.File(status: "missing", url: nil, duration_ms: nil, short_end_ms: nil)
        text = try c.decodeIfPresent(DrillCloudView.File.self, forKey: .text)
        question = try c.decodeIfPresent(DrillCloudView.File.self, forKey: .question) ?? missing
        long = try c.decodeIfPresent(DrillCloudView.File.self, forKey: .long) ?? missing
    }

    /// The files the item has: the question and the long answer, or a text part's one file.
    var files: [DrillCloudView.File] { text.map { [$0] } ?? [question, long] }
}

/// D155: generated questions this calendar month (`list` → `quota`).
struct DrillQuota: Decodable, Sendable, Equatable {
    var used: Int
    var limit: Int
    var per: String?
    var resets: String?
    /// K61 (D175): what is left, and what Nytt prov should propose (min(left, 20)), from `/drill quota`.
    var serverLeft: Int?
    var suggest: Int?
    /// K82 (D205): what costs what, from the server's table (never hard-coded in the app).
    var prices: DrillPrices? = nil
    /// K90 (D213): "chars" when the month is counted in credits (1 credit = 1 character of new sound); nil from a
    /// server that still counts questions.
    var unit: String? = nil
    /// K90: credits left this month.
    var remaining: Int? = nil
    /// K90: "1 december", the day the credits are new.
    var resets_day: String? = nil
    /// K93 (D216): this account has no limit (the owner's). The capsule says "Obegränsat" and nothing is refused.
    var unlimited: Bool? = nil
    var isUnlimited: Bool { unlimited == true }
    /// K94 (D218): the weekly card. `remaining` already counts the week's characters, the month's free ones and the
    /// bought ones together.
    struct Subscription: Decodable, Sendable, Equatable {
        var active: Bool? = nil
        var until: String? = nil
        var week_used: Int? = nil
        var week_limit: Int? = nil
    }
    var subscription: Subscription? = nil
    /// K98/K99 (D224): the part of the bought credits that was given (welcome and invitations); used first.
    struct Gift: Decodable, Sendable, Equatable {
        var left: Int? = nil
        var welcome: Int? = nil
        var invite: Int? = nil
    }
    var gift: Gift? = nil
    /// A154 (D241; Kevin's K113, live 2026-11-20): what a question of a new exam costs at the length of the long
    /// answers the app asked about (`quota` with `long_words`: 642 at 90 words, 894 at 130). With it Nytt prov says
    /// how many questions fit when it opens; from a server without it, the server says it at Skapa frågor (402 with
    /// `fits`).
    struct Exam: Decodable, Sendable, Equatable {
        var per_question: Int? = nil
        var min_questions: Int? = nil
        var long_words: Int? = nil
        /// The answers are priced shorter than asked, so that the smallest exam fits (D239).
        var fitted: Bool? = nil
    }
    var exam: Exam? = nil
    /// Ke77 §1b: everything that is left is welcome credits (the sheet then says "välkomstkrediter").
    var isOnlyWelcome: Bool {
        guard let gift, let giftLeft = gift.left, giftLeft > 0, (gift.welcome ?? 0) > 0, (gift.invite ?? 0) == 0 else { return false }
        return left <= giftLeft
    }
    /// A139 (D222): the capsule says "Veckokort" while the weekly card is active.
    var hasWeeklyCard: Bool { subscription?.active == true }

    enum CodingKeys: String, CodingKey {
        case used, limit, per, resets, suggest, prices, unit, remaining, resets_day, unlimited, subscription, gift, exam
        case serverLeft = "left"
    }

    /// A131 (D213): the month is counted in credits.
    var isCredits: Bool { unit == "chars" }

    /// "1 december": the server's `resets_day`, or the same read from `resets` (the list's quota has only that, K90).
    var resetsDay: String? {
        resetsDay(in: .current)
    }

    /// A157 (D251): in English the day is written here from `resets` ("December 1"), because the server's
    /// `resets_day` is Swedish words until K114 sends it in the app's language; in Swedish nothing changes.
    func resetsDay(in language: AppLanguage) -> String? {
        let parts = (resets ?? "").split(separator: "-").compactMap { Int($0) }
        let read = parts.count == 3 && (1...12).contains(parts[1]) && (1...31).contains(parts[2])
        if language == .sv || !read, let resets_day, !resets_day.isEmpty { return resets_day }
        guard read else { return nil }
        return language.dayAndMonth(month: parts[1], day: parts[2])
    }

    /// A131: the price table changed shape with the credits (K90), and it may again. A table this app cannot read is
    /// left out; it must never take the month's number with it (the capsule would vanish).
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        limit = try c.decode(Int.self, forKey: .limit)
        remaining = try c.decodeIfPresent(Int.self, forKey: .remaining)
        serverLeft = try c.decodeIfPresent(Int.self, forKey: .serverLeft)
        used = try c.decodeIfPresent(Int.self, forKey: .used) ?? max(0, limit - (remaining ?? serverLeft ?? limit))
        per = try? c.decodeIfPresent(String.self, forKey: .per)
        resets = try? c.decodeIfPresent(String.self, forKey: .resets)
        suggest = try? c.decodeIfPresent(Int.self, forKey: .suggest)
        prices = try? c.decodeIfPresent(DrillPrices.self, forKey: .prices)
        unit = try? c.decodeIfPresent(String.self, forKey: .unit)
        resets_day = try? c.decodeIfPresent(String.self, forKey: .resets_day)
        unlimited = try? c.decodeIfPresent(Bool.self, forKey: .unlimited)
        subscription = try? c.decodeIfPresent(Subscription.self, forKey: .subscription)
        gift = try? c.decodeIfPresent(Gift.self, forKey: .gift)
        exam = try? c.decodeIfPresent(Exam.self, forKey: .exam)
    }

    init(used: Int, limit: Int, per: String? = nil, resets: String? = nil, serverLeft: Int? = nil, suggest: Int? = nil) {
        self.used = used
        self.limit = limit
        self.per = per
        self.resets = resets
        self.serverLeft = serverLeft
        self.suggest = suggest
    }

    var left: Int { isUnlimited ? Int.max / 2 : max(0, remaining ?? serverLeft ?? (limit - used)) }

    /// D175: Nytt prov proposes at most what is left, never more than 20 (D146); at least 1 while any is left.
    var suggestedQuestions: Int {
        min(Drill.defaultQuestionCount, max(0, suggest ?? left))
    }

    /// D175: nothing left this month, said before the exam is made (not as a 402 afterwards).
    var isUsedUp: Bool { left == 0 }
    /// "1 236 av 1 500 krediter kvar den här månaden". D365: always in credits (D351); the month's questions are gone.
    var line: String {
        // A154: with bought or given credits there is more left than the month's own (seen in the picture of Nytt
        // prov: "3 300 av 1 500 krediter kvar"); then only what is left is said.
        left > limit ? String(localized: "\(CreditText.credits(left)) kvar")
            : String(localized: "\(CreditText.number(left)) av \(CreditText.number(limit)) krediter kvar den här månaden")
    }
}

/// K82 (D205): the price table in `/drill quota`. Today every question with new sound counts as 1 (`questions`);
/// `tokens` is what D176 charges once payment is built.
struct DrillPrices: Decodable, Sendable, Equatable {
    struct Class: Decodable, Sendable, Equatable {
        var name: String
        var min_chars: Int?
        var max_chars: Int?
        var questions: Double
        var tokens: Int?

        enum CodingKeys: String, CodingKey {
            case name = "class"
            case min_chars, max_chars, questions, tokens
        }
    }

    struct Read: Decodable, Sendable, Equatable { var chars_per_question: Int }

    var classes: [Class]
    var read: Read?
    var free: [String]?
}

struct DrillCloudListEntry: Decodable, Sendable, Equatable {
    var id: String
    var title: String?
    var items: Int?
    var updated_at: String?
}

struct DrillShareLink: Decodable, Sendable, Equatable {
    var code: String
    /// `https://earmind.ai/p/<code>` (universal links are not set up yet).
    var url: String?
    /// `earmind://prov/<code>`.
    var app_url: String?
}

enum DrillCloudError: Error, Equatable {
    /// The server said no with a message for the user (rate limit, not found, too many exams, audio not ready).
    case refused(status: Int, code: String, message: String)
    case offline(String)

    /// The server's code ("rate_limited", "share_not_found" …), for the log.
    var errorCode: String {
        switch self {
        case .refused(_, let code, _): code
        case .offline: "offline"
        }
    }

    var userMessage: String {
        switch self {
        case .refused(_, _, let message): message
        case .offline:
            // A103: without a network, say so plainly (and that downloaded exams still play).
            NetworkStatus.shared.isOnline ? String(localized: "Ingen kontakt med EarMind just nu. Försök igen om en stund.")
                : NetworkStatus.noNetworkLine
        }
    }
}

@MainActor
protocol DrillCloudSyncing: AnyObject, Sendable {
    func save(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView
    func status(id: String) async throws(DrillCloudError) -> DrillCloudView
    /// D335 (Kevin, `wait_ms`): `status` that the server holds until one more file is done or failed, at most this
    /// long. A server (or a mock) without it answers at once, as `status(id:)`.
    func status(id: String, waitMs: Int) async throws(DrillCloudError) -> DrillCloudView
    func list() async throws(DrillCloudError) -> [DrillCloudListEntry]
    func delete(id: String) async throws(DrillCloudError)
    func share(id: String) async throws(DrillCloudError) -> DrillShareLink
    func importShared(code: String) async throws(DrillCloudError) -> DrillCloudView
    func download(_ url: URL) async throws(DrillCloudError) -> Data
    /// Toby 2 T24: the account the list belongs to (nil when unknown).
    func accountID() async -> String?
    /// K71 (D190): Starta prov: the server makes every missing file in play order and counts the month's quota now.
    func start(id: String) async throws(DrillCloudError) -> DrillCloudView
    /// K92 (D215.8): what saving and starting this exam would cost, counted by the server exactly as `save` would.
    /// Nothing is saved, queued or counted.
    func cost(_ drill: Drill) async throws(DrillCloudError) -> DrillCost
    /// A136 (K96): the voices a text can be given (`GET /voices` → `catalog`), and a search in the voice library.
    func voices() async throws(DrillCloudError) -> [SayVoice]
    func voiceLibrary(search: String) async throws(DrillCloudError) -> [SayVoice]
    /// K99: the name of the voice the server uses when none is chosen, known after `voices()`.
    var defaultVoiceName: String? { get }
    /// K100 (D225): saves a new exam and starts its sound in one call (`save` with `start: true`). Nil from a
    /// server (or a mock) without it; the exam is then saved and started in two calls as before.
    func saveStarting(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView?
    /// A147 (D230, K102): wakes the server so the first Spela does not wait for its cold start. No account, no answer.
    func warm() async
}

/// A136 (K96): a voice from the server's catalog (or from the voice library, then not selectable).
struct SayVoice: Decodable, Sendable, Equatable, Identifiable {
    struct Listing: Decodable {
        var catalog: [SayVoice]? = nil
        var library: [SayVoice]? = nil
        var selectable: Bool? = nil
        /// K99: `{voice_id, name, in_catalog}`: the voice used when none is chosen.
        var default_voice: Default? = nil
    }

    struct Default: Decodable, Sendable, Equatable {
        var voice_id: String? = nil
        var name: String? = nil
    }

    var voice_id: String
    var name: String
    var gender: String? = nil
    var age: String? = nil
    var accent: String? = nil
    var language: String? = nil
    /// The voice service's own sample file; listening to it costs nothing.
    var preview_url: String? = nil
    var description: String? = nil
    /// Only for the library: false until the voice is in the catalog. Nil in the catalog (always selectable).
    var selectable: Bool? = nil
    /// K99 (D223): under review. The server gives these to the owner's account only ("Att provlyssna").
    var review: Bool? = nil

    var id: String { voice_id }
    var isUnderReview: Bool { review == true }
    var canBeChosen: Bool { selectable ?? true }
    var previewURL: URL? { preview_url.flatMap(URL.init(string:)).flatMap { $0.scheme == "https" ? $0 : nil } }
    /// The line under the name: the server's description, else what it knows ("Skånska").
    var line: String { line(in: AppLanguage.current) }

    /// D367 (point 11, Kelly): the server's catalog has Swedish words only ("Lugn, rikssvenska"), so in another
    /// language there is no line under the name; the name is enough. No server change.
    func line(in language: AppLanguage) -> String {
        guard language == .sv else { return "" }
        let said = (description ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !said.isEmpty { return said }
        return (accent ?? "").trimmingCharacters(in: .whitespacesAndNewlines).capitalized
    }
}

/// K92: `{cost, remaining, limit, unit, enough}`.
struct DrillCost: Decodable, Sendable, Equatable {
    var cost: Int
    var remaining: Int? = nil
    var limit: Int? = nil
    var enough: Bool? = nil
    /// A140 (K99): with a style and no chosen voice, the voice the server chose and why (a short Swedish sentence),
    /// before any sound is made.
    var voice_id: String? = nil
    var voice_reason: String? = nil
}

extension DrillCloudSyncing {
    /// A server (or a mock) without K92 has no answer; the app then says nothing about the cost before Spela.
    func cost(_ drill: Drill) async throws(DrillCloudError) -> DrillCost { throw .offline("no cost preview") }
    /// A136 (K96): a server (or a mock) without a voice catalog has no voices to choose.
    func voices() async throws(DrillCloudError) -> [SayVoice] { [] }
    func voiceLibrary(search: String) async throws(DrillCloudError) -> [SayVoice] { [] }
    var defaultVoiceName: String? { nil }
    func saveStarting(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView? { nil }
    func warm() async {}
    func accountID() async -> String? { nil }
    func status(id: String, waitMs: Int) async throws(DrillCloudError) -> DrillCloudView { try await status(id: id) }
    /// Mocks written before K71: a started exam is what `status` says.
    func start(id: String) async throws(DrillCloudError) -> DrillCloudView { try await status(id: id) }
}

@MainActor
final class DrillCloudClient: DrillCloudSyncing {
    private let config: BackendConfig
    private let auth: SupabaseAuth
    private let http: any HTTPStreaming

    func accountID() async -> String? { auth.userID }

    /// K113 (D247): whether the user has turned on "Dela historik" (D57). Read at every save. Only then does the save
    /// say `share_history: true`, which is what lets the server write the new questions and answers to the question
    /// log (14 days, no account id). False, the default and what a new install has, sends nothing and logs nothing.
    var sharesHistory: @MainActor () -> Bool = { false }

    /// The save's body with the sharing choice: the field is there only when it is true.
    static func sharing(_ body: [String: Any], on: Bool) -> [String: Any] {
        guard on else { return body }
        var body = body
        body["share_history"] = true
        return body
    }

    init(config: BackendConfig, auth: SupabaseAuth, http: any HTTPStreaming) {
        self.config = config
        self.auth = auth
        self.http = http
    }

    /// The body "save" sends: order = play order, server ids kept so rows stay (K46).
    static func saveBody(_ drill: Drill) -> [String: Any] {
        var info: [String: Any] = ["title": drill.title, "subject": drill.summary.subject, "grade": drill.summary.grade,
                                   "covers": String(drill.summary.covers.prefix(400)), "long_words": drill.longWords]
        if let id = drill.serverID { info["id"] = id }
        // A129 (D211, K88): the exam's own id on the first save. The same id again from this account, also two saves
        // at once, gives the exam that is already there, so one exam can never become two on the server.
        if drill.serverID == nil { info["client_id"] = drill.id.uuidString.lowercased() }
        if drill.serverID == nil, let voice = drill.voiceModel { info["voice_model"] = voice } // K50: locked after
        // A136 (K95, K96): the style goes with every save and cost (the same text and style costs 0 again); the
        // catalog voice only at the first save, where it is locked.
        if let style = Drill.cleanStyle(drill.style) { info["style"] = style }
        if drill.serverID == nil, let voice = drill.voiceID { info["voice_id"] = voice }
        // A140 (K99): mixed voices are chosen at the first save and locked there.
        if drill.serverID == nil, drill.mixVoices == true { info["mix_voices"] = true }
        // The mark of a text from "Säg i AirPods" is kept on the server (never removed there), so a text fetched to
        // another phone is not guessed at by its title (Angela Schrute's finding, T28).
        if drill.said == true { info["said"] = true }
        // A107 (D190, K71): saving never makes sound; Starta prov does. After the start the server makes only the
        // changed files (D144), with or without the flag.
        if drill.isText {
            // K70 (D185): a text is saved as its parts in order; the kind is locked at the first save.
            info["kind"] = DrillKind.text.rawValue
            let parts: [[String: Any]] = drill.items.map { item in
                var row: [String: Any] = ["kind": (item.part ?? .para).rawValue, "text": item.long]
                if let id = item.serverID { row["id"] = id }
                if item.continues == true { row["continues"] = true } // D341: sent back as it came, the same files
                return row
            }
            var body: [String: Any] = ["action": "save", "drill": info, "items": parts, "defer_audio": true]
            // D341 (K142): the server may make the first sentences of a long first paragraph a short file of their
            // own, so the first sound comes sooner. Only with its flag on (`DRILL_SPLIT_FIRST`); otherwise ignored.
            if DrillSplit.asks { body["split_first"] = true }
            return body
        }
        let items: [[String: Any]] = drill.items.map { item in
            var row: [String: Any] = ["question": item.question, "short": item.short, "long": item.long]
            if let id = item.serverID { row["id"] = id }
            // A102 (K66 point 4): only the fields that differ; a field the user changed has none (`DrillItem.edited`).
            if let screen = item.screen, !screen.isEmpty {
                var shown: [String: String] = [:]
                if let q = screen.question { shown["question"] = q }
                if let s = screen.short { shown["short"] = s }
                if let l = screen.long { shown["long"] = l }
                row["screen"] = shown
            }
            return row
        }
        return ["action": "save", "drill": info, "items": items, "defer_audio": true]
    }

    func save(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView {
        try await call(Self.sharing(Self.saveBody(drill), on: sharesHistory()), timeout: 30)
    }

    func status(id: String) async throws(DrillCloudError) -> DrillCloudView {
        try await call(["action": "status", "id": id], timeout: 20)
    }

    /// D335: `wait_ms` (0–8000 on the server): the answer comes when one more file is done. An older server does
    /// not know the field and answers at once.
    func status(id: String, waitMs: Int) async throws(DrillCloudError) -> DrillCloudView {
        try await call(Self.statusBody(id: id, waitMs: waitMs), timeout: 20)
    }

    static func statusBody(id: String, waitMs: Int) -> [String: Any] {
        ["action": "status", "id": id, "wait_ms": max(0, min(waitMs, 8000))]
    }

    /// K71: `{"action":"start","id"}` → the drill as `get` gives it (402 `quota_exceeded` as for save).
    func start(id: String) async throws(DrillCloudError) -> DrillCloudView {
        try await call(["action": "start", "id": id], timeout: 30)
    }

    func list() async throws(DrillCloudError) -> [DrillCloudListEntry] {
        struct Reply: Decodable { var drills: [DrillCloudListEntry]; var quota: DrillQuota? }
        let reply: Reply = try await call(["action": "list"], timeout: 20)
        lastQuota = reply.quota
        return reply.drills
    }

    /// K100 (D225): the body of `save` with `start: true` and without `defer_audio`: one call instead of two.
    static func saveStartingBody(_ drill: Drill) -> [String: Any] {
        var body = saveBody(drill)
        body["defer_audio"] = nil
        body["start"] = true
        return body
    }

    func saveStarting(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView? {
        try await call(Self.sharing(Self.saveStartingBody(drill), on: sharesHistory()), timeout: 60) as DrillCloudView
    }

    /// A147 (D230, K102): `{"action":"warm"}` without a token; the server answers 204 and reads nothing of any account.
    /// Nothing waits for it and nothing is said when it fails (it only saves the first Spela some seconds).
    func warm() async {
        var request = URLRequest(url: config.projectURL.appending(path: "functions/v1/drill"))
        request.httpMethod = "POST"
        request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.markTestTraffic()
        request.markLanguage()
        request.timeoutInterval = 15
        request.httpBody = Data(#"{"action":"warm"}"#.utf8)
        _ = try? await http.data(for: request)
    }

    /// K92 (D215.8): the same body as `save`, with the action `cost`.
    func cost(_ drill: Drill) async throws(DrillCloudError) -> DrillCost {
        var body = Self.saveBody(drill)
        body["action"] = "cost"
        return try await call(body, timeout: 15)
    }

    private(set) var defaultVoiceName: String?

    /// A136 (K96): `GET /voices` → `catalog`, the voices a text can be given. Costs nothing.
    func voices() async throws(DrillCloudError) -> [SayVoice] {
        let listing: SayVoice.Listing = try await get(config.voicesURL)
        defaultVoiceName = listing.default_voice?.name
        return listing.catalog ?? []
    }

    /// A136 (K96): `GET /voices?library=1&search=…` → the voice library (Swedish). They can be listened to; one is
    /// selectable only when it is in the catalog.
    func voiceLibrary(search: String) async throws(DrillCloudError) -> [SayVoice] {
        // K99: `lang=any` searches every language ("Sök bland alla röster").
        let url = config.voicesURL.appending(queryItems: [URLQueryItem(name: "library", value: "1"),
                                                           URLQueryItem(name: "lang", value: "any"),
                                                           URLQueryItem(name: "search", value: search)])
        let listing: SayVoice.Listing = try await get(url)
        return (listing.library ?? []).map { voice in
            var voice = voice
            voice.selectable = voice.selectable ?? listing.selectable ?? false
            return voice
        }
    }

    private func get<Reply: Decodable>(_ url: URL) async throws(DrillCloudError) -> Reply {
        let response: HTTPURLResponse
        let data: Data
        do {
            let token = try await auth.accessToken()
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
            request.markTestTraffic()
            request.markLanguage()
            request.timeoutInterval = 15
            (response, data) = try await http.data(for: request)
        } catch {
            throw .offline(error.localizedDescription)
        }
        guard response.statusCode == 200 else { throw Self.refusal(status: response.statusCode, data: data) }
        do {
            return try JSONDecoder().decode(Reply.self, from: data)
        } catch {
            Log.repetition.error("voices: bad reply \(error.localizedDescription, privacy: .public)")
            throw .offline("bad reply")
        }
    }

    /// K61 (D175): `/drill quota` → used, limit, left, suggest.
    @discardableResult
    func quota(longWords: Int? = nil) async throws(DrillCloudError) -> DrillQuota {
        // A154: with the length of the long answers, so the server can say what a question of a new exam costs.
        var body: [String: Any] = ["action": "quota"]
        if let longWords { body["long_words"] = longWords }
        let quota: DrillQuota = try await call(body, timeout: 15)
        lastQuota = quota
        return quota
    }

    /// A84 (D155): the month's limit from the last `list`.
    private(set) var lastQuota: DrillQuota?

    func delete(id: String) async throws(DrillCloudError) {
        struct Reply: Decodable { var deleted: Bool? }
        let _: Reply = try await call(["action": "delete", "id": id], timeout: 20)
    }

    func share(id: String) async throws(DrillCloudError) -> DrillShareLink {
        try await call(["action": "share", "id": id], timeout: 20)
    }

    func importShared(code: String) async throws(DrillCloudError) -> DrillCloudView {
        try await call(["action": "import", "code": code], timeout: 30)
    }

    func download(_ url: URL) async throws(DrillCloudError) -> Data {
        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 60
            let (response, data) = try await http.data(for: request)
            guard response.statusCode == 200, !data.isEmpty else {
                throw DrillCloudError.refused(status: response.statusCode, code: "download", message: String(localized: "Ljudet gick inte att hämta."))
            }
            return data
        } catch let error as DrillCloudError {
            throw error
        } catch {
            throw .offline(error.localizedDescription)
        }
    }

    func call<Reply: Decodable>(_ body: [String: Any], timeout: TimeInterval) async throws(DrillCloudError) -> Reply {
        let action = body["action"] as? String ?? ""
        let response: HTTPURLResponse
        let data: Data
        do {
            let token = try await auth.accessToken()
            var request = URLRequest(url: config.projectURL.appending(path: "functions/v1/drill"))
            request.httpMethod = "POST"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
            request.markTestTraffic() // T24: x-earmind-test in Debug UI tests
            request.markLanguage()
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = timeout
            request.httpBody = try JSONSerialization.data(withJSONObject: AppLanguage.stamped(body)) // A157 (K114): lang
            (response, data) = try await http.data(for: request)
        } catch {
            Log.repetition.error("drill \(action, privacy: .public): \(error.localizedDescription, privacy: .public)")
            throw .offline(error.localizedDescription)
        }
        guard response.statusCode == 200 else {
            let refusal = Self.refusal(status: response.statusCode, data: data)
            Log.repetition.error("drill \(action, privacy: .public): HTTP \(response.statusCode, privacy: .public) \(refusal.errorCode, privacy: .public)")
            throw refusal
        }
        do {
            return try JSONDecoder().decode(Reply.self, from: data)
        } catch {
            Log.repetition.error("drill \(action, privacy: .public): bad reply \(error.localizedDescription, privacy: .public)")
            throw .offline("bad reply")
        }
    }

    /// `{"error": {"code", "message"}}` (backend `errorBody`); the message is Swedish and meant for the user.
    static func refusal(status: Int, data: Data) -> DrillCloudError {
        struct Body: Decodable {
            struct Inner: Decodable { var code: String?; var message: String? }
            var error: Inner?
        }
        let inner = (try? JSONDecoder().decode(Body.self, from: data))?.error
        let fallback = status == 404 ? String(localized: "Provet finns inte.") : String(localized: "EarMind kunde inte spara just nu. Försök igen om en stund.")
        // O97: the model is out of credits, busy or down. The app's own line, never the server's message.
        if ServerTrouble.isProvider(inner?.code) {
            return .refused(status: status, code: inner?.code ?? "http_\(status)", message: ServerTrouble.line)
        }
        return .refused(status: status, code: inner?.code ?? "http_\(status)", message: inner?.message ?? fallback)
    }
}

// MARK: - The view → the phone's exam

extension Drill {
    /// An exam from the server (another phone, a shared link), or the server's answer merged into the phone's copy.
    /// Items whose texts are unchanged keep their downloaded sound.
    static func from(_ view: DrillCloudView, merging local: Drill? = nil) -> Drill {
        // D341: when the server split a paragraph, the parts after it moved one place; a part is found by its server
        // id first, by its place only when it has none yet (the first save).
        var taken = Set<Int>()
        var line = -1
        let items = view.items.sorted { $0.position < $1.position }.map { remote in
            if remote.continues != true { line += 1 }
            var item = DrillItem(question: remote.question, short: remote.short, long: remote.long, serverID: remote.id)
            item.continues = remote.continues == true ? true : nil
            item.part = remote.part.flatMap(DrillPart.init(rawValue:)) ?? (remote.isTextPart ? .para : nil) // K70
            item.sentences = remote.sentences
            item.voiceID = remote.voice_id // A140 (K99): this part's voice when they are mixed
            item.lengthClass = remote.length_class.flatMap(DrillLengthClass.init(rawValue:)) // K61 (D176)
            item.screen = remote.screen.flatMap { $0.isEmpty ? nil : $0 } // A102
            let byID = local?.items.firstIndex { $0.serverID != nil && $0.serverID == remote.id }
            // Before the first save the phone's parts are the lines; a continuation has no part of its own there.
            let byPlace = local.flatMap { $0.items.indices.contains(line) && $0.items[line].serverID == nil && remote.continues != true ? line : nil }
            // Saved as new under another account (404, D183): every part has a new id there, and the phone's parts
            // still have the old ones. The same text is the same part, so the sound on the phone stays with it.
            // (Before, the exam lost its sound: Dela went away and Starta prov asked for it all again.)
            let byText = local.flatMap { mine in
                mine.serverID == nil ? mine.items.indices.first { !taken.contains($0) && mine.items[$0].sameText(as: item) } : nil
            }
            if let local, let index = byID ?? byPlace ?? byText, !taken.contains(index) {
                taken.insert(index)
                let mine = local.items[index]
                item.id = mine.id
                if mine.sameText(as: item) {
                    item.questionAudio = mine.questionAudio
                    item.longAudio = mine.longAudio
                    item.shortEndMs = mine.shortEndMs
                    item.sentenceTimesMs = mine.sentenceTimesMs
                    item.wordTimesMs = mine.wordTimesMs
                }
            }
            return item
        }
        var drill = local ?? Drill(title: "", summary: DrillSummary(subject: "", grade: "", covers: ""), items: [])
        drill.serverID = view.drill.id
        if let title = view.drill.title, !title.isEmpty { drill.title = title }
        if drill.title.isEmpty { drill.title = String(localized: "Prov") }
        drill.summary = DrillSummary(subject: view.drill.subject ?? drill.summary.subject,
                                     grade: view.drill.grade ?? drill.summary.grade,
                                     covers: view.drill.covers ?? drill.summary.covers)
        if let words = view.drill.long_words { drill.longWords = words }
        if let voice = view.drill.voice_model { drill.voiceModel = voice }
        if let style = Drill.cleanStyle(view.drill.style) { drill.style = style } // A136 (K95)
        if let voice = view.drill.voice_id { drill.voiceID = voice } // A136 (K96): locked on the server
        if view.drill.mix_voices == true { drill.mixVoices = true } // A140 (K99)
        if view.drill.said == true { drill.said = true } // the server's mark; false is not trusted yet (see `Info.said`)
        if let started = view.drill.audio_started { drill.audioStarted = started ? nil : false } // A107 (K71)
        if let cost = view.startCost { drill.startCost = cost } // A131 (K90): the server's number, kept for the card
        if let kind = view.drill.kind.flatMap(DrillKind.init(rawValue:)) {
            drill.kind = kind == .text ? .text : nil // K70; nil stays "questions" for old copies
        } else if items.contains(where: { $0.part != nil }) {
            drill.kind = .text
        }
        drill.items = items
        drill.questionCount = items.count
        return drill
    }
}

// MARK: - K46: the sound from the server

/// D341 (K142): the app asks for the first sentences of a long first paragraph as a file of their own. The server
/// decides (its flag `DRILL_SPLIT_FIRST` is off until Aron has listened to the seam); with it off nothing changes.
/// One switch here, so the app can stop asking without a server change.
enum DrillSplit {
    static let asks = true
}

/// K46 (D143, D145): the server makes every file with ElevenLabs when the exam is saved, in play order; the phone
/// downloads them as they are done and keeps them (`Application Support/drill_audio/<hash>.mp3`). A repetition and a
/// shared copy cost 0 characters. The short answer is the long file up to `short_end_ms`.
@MainActor
@Observable
final class CloudDrillAudio: DrillAudioProviding {
    /// Bumped as files arrive, so the views that show the progress follow it.
    private(set) var made = 0
    private(set) var preparing: Set<UUID> = []
    /// The last thing that went wrong per exam, for the exam's screen ("Du har gjort mycket ljud i dag …").
    private(set) var problems: [UUID: String] = [:]
    private(set) var failedFiles: [UUID: Int] = [:]
    /// A84 (D155): exams whose save hit the month's limit (402 `quota_exceeded`).
    private(set) var quotaExceeded: Set<UUID> = []

    @ObservationIgnored private let cloud: any DrillCloudSyncing
    @ObservationIgnored private let store: DrillStore
    @ObservationIgnored private let folder: URL
    @ObservationIgnored private let pollInterval: Duration
    @ObservationIgnored private let maxPolls: Int
    /// D335 (a fast start): while someone waits for a sound that is not on the phone yet (Spela was just pressed, or
    /// the player stands still at a part), the server is asked this often instead of every `pollInterval`, at most
    /// `eagerPolls` times per follow. Up to 3 s of the wait for the first sound was the phone's own.
    @ObservationIgnored private let eagerPollInterval: Duration
    @ObservationIgnored private let eagerPolls: Int
    /// When a listener last waited for each exam's sound (`listenerWaits`).
    @ObservationIgnored private var waitedFor: [UUID: Date] = [:]
    /// The clock (tests set it).
    @ObservationIgnored var now: @MainActor () -> Date = { Date() }
    /// D335 (Oscar): a text's arrived files are kept at most this often (`keepArrived`).
    @ObservationIgnored var keepEvery: Duration = .milliseconds(500)
    @ObservationIgnored private var toKeep: [UUID: Drill] = [:]
    @ObservationIgnored private var keeping: Task<Void, Never>?
    /// A wait counts for this long after it was last said.
    static let waitCounts: TimeInterval = 3
    /// D335 (Kevin, `wait_ms`): while someone waits, the server is asked to hold its answer this long, until one more
    /// file is done. The sound is then known within a moment of being made, with fewer questions.
    static let serverHoldsMs = 8000
    /// An answer that took at least this long was held by the server: that was the wait, so the next question is
    /// asked at once. (An older server answers at once, and the next question waits `eagerPollInterval`.)
    static let heldAnswer: TimeInterval = 1

    /// D335: the player waits for this exam's sound right now (said at every look for a part that is not here).
    func listenerWaits(for drill: Drill) { waitedFor[drill.id] = now() }

    private func isWaitedFor(_ id: UUID) -> Bool {
        guard let at = waitedFor[id] else { return false }
        return now().timeIntervalSince(at) <= Self.waitCounts
    }

    /// K124 (D270): the phone's own voice for an exam while the voice service is out (the server said
    /// `audio_unavailable`, or 503 `tts_quota`). Given a spoken language ("sv-SE" or "en-US"). Nil: the exam stays
    /// text, as in A112. What the server already made is played as it is; only what is missing is read by the phone.
    @ObservationIgnored var phoneVoice: (@MainActor (_ language: String) -> DeviceVoiceDrillAudio)?
    @ObservationIgnored private var phoneVoices: [String: DeviceVoiceDrillAudio] = [:]

    /// A183 (D299): may a text go to the voice service (ElevenLabs)? `asks`: the user pressed Spela or Starta prov
    /// just now, so the question may be put; work in the background passes false. Nil: always. Without a yes the
    /// text is not sent, and the phone's own voice reads it, as when the voice service is out.
    @ObservationIgnored var mayUseVoiceService: (@MainActor (_ asks: Bool) async -> Bool)?

    /// True when the text stays on the phone (no yes): nothing is sent, and the phone's voice is next.
    private func staysOnPhone(_ drill: Drill, asks: Bool) async -> Bool {
        guard let mayUseVoiceService, !(await mayUseVoiceService(asks)) else { return false }
        problems[drill.id] = Self.unavailableLine
        Log.repetition.info("Drill audio: not sent, no yes to third-party AI (D299); the phone's own voice reads")
        return true
    }

    /// K124: said on the exam's screen while the phone reads (Kevin's words).
    nonisolated static var phoneLine: String { String(localized: "Telefonens röst läser just nu.") }

    /// D340 (1): texts whose sound did not come, so the phone's own voice reads what is missing (`phoneTakesOver`).
    /// What the server has made is played as it is, also what comes later. It ends when all the server's sound is here.
    private(set) var phoneTookOver: Set<UUID> = []
    /// D340 (1): exams whose last Starta prov or Spela got no answer from the server (`startGotNoContact`).
    @ObservationIgnored private var noContactAtStart: Set<UUID> = []

    func startGotNoContact(_ drill: Drill) -> Bool { noContactAtStart.contains(drill.id) }

    /// D340 (1): the sound of part `part` did not come: the phone's own voice makes what is missing, that part
    /// first, so the text goes on from the sentence where it stood. No call to anyone, no credits.
    func phoneTakesOver(_ drill: Drill, from part: Int) async -> Bool {
        let latest = store.drill(drill.id) ?? drill
        guard latest.isText, latest.items.indices.contains(part), phoneVoice != nil else { return false }
        if reading(for: latest, part: part) != nil { return true }
        let wasOurs = phoneTookOver.contains(drill.id)
        phoneTookOver.insert(drill.id)
        guard let phone = phone(for: latest) else { return false }
        let missing = latest.items.indices.filter { !exists(latest.items[$0].longAudio) }
        let order = missing.filter { $0 >= part } + missing.filter { $0 < part }
        Log.repetition.info("Drill audio: the sound did not come; the phone's own voice reads from part \(part + 1, privacy: .public) (D340)")
        await phone.prepare(latest, parts: [part])
        guard phone.has(text: latest.items[part].long) else {
            if !wasOurs { phoneTookOver.remove(drill.id) }
            Log.repetition.error("Drill audio: the phone's own voice could not make part \(part + 1, privacy: .public)")
            return false
        }
        made += 1
        let id = drill.id
        Task { [weak self] in // the rest, in reading order; a part whose sound has come from the server is left
            await phone.prepare(latest, parts: Array(order.dropFirst(order.first == part ? 1 : 0))) { index in
                guard let self, let now = self.store.drill(id), now.items.indices.contains(index) else { return true }
                return self.exists(now.items[index].longAudio)
            }
            self?.made += 1
        }
        return true
    }

    /// True when every part of the text has the server's own sound on the phone.
    private func hasAllServerSound(_ drill: Drill) -> Bool {
        !drill.items.isEmpty && drill.items.allSatisfy { exists($0.longAudio) }
    }

    /// K124: the phone's voice for this exam, when the voice service is out for it and the phone may read.
    /// D340 (1): also when its sound did not come and the phone took over.
    func phone(for drill: Drill) -> DeviceVoiceDrillAudio? {
        guard problems[drill.id] == Self.unavailableLine || phoneTookOver.contains(drill.id), let phoneVoice else { return nil }
        let language = Self.spokenLanguage(drill)
        if let made = phoneVoices[language] { return made }
        let made = phoneVoice(language)
        phoneVoices[language] = made
        return made
    }

    /// K124: the language the exam is written in, for the phone's voice: Swedish or English.
    nonisolated static func spokenLanguage(_ drill: Drill) -> String {
        let text = drill.items.prefix(6).map { "\($0.question) \($0.long)" }.joined(separator: " ")
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.swedish, .english]
        recognizer.processString(text)
        return recognizer.dominantLanguage == .english ? "en-US" : "sv-SE"
    }

    /// K124: the phone makes the exam's missing sound (the questions in play order).
    private func readWithPhone(_ drill: Drill) async {
        let latest = store.drill(drill.id) ?? drill
        guard let phone = phone(for: latest) else { return }
        Log.repetition.info("Drill audio: the voice service is out; the phone's own voice reads (K124)")
        await phone.prepare(latest)
    }

    init(cloud: any DrillCloudSyncing, store: DrillStore, folder: URL? = nil,
         pollInterval: Duration = .seconds(3), maxPolls: Int = 400,
         eagerPollInterval: Duration = .seconds(1), eagerPolls: Int = 30) {
        self.cloud = cloud
        self.store = store
        let base = folder ?? (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                          appropriateFor: nil, create: true))?
            .appendingPathComponent("drill_audio", isDirectory: true) ?? FileManager.default.temporaryDirectory
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        // A103 (D186): Application Support, never Caches, so iOS does not empty it and an exam plays on the underground
        // after a restart. Kept out of the iCloud backup: the server can always send the files again.
        var folderURL = base
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folderURL.setResourceValues(values)
        self.folder = base
        self.pollInterval = pollInterval
        self.maxPolls = maxPolls
        self.eagerPollInterval = min(eagerPollInterval, pollInterval)
        self.eagerPolls = eagerPolls
        // Deangelo 2026-11-27 (a fast start): the clean-up of unused files is not done here, before the first screen,
        // but after it (`AppContainer.startAfterFirstFrame`).
    }

    /// A103 (D186): the limit is the exams themselves. Files no saved exam uses (a deleted exam, a changed text) are
    /// removed at launch; every file an exam here uses stays, however long since it was played. `olderThan`: only
    /// files from before then (the launch), so a file a download has just written, before its exam is saved with its
    /// name, is never taken.
    @discardableResult
    func removeUnused(olderThan cutoff: Date? = nil) -> Int {
        // Only sound files, and never in the temporary folder (the fallback when Application Support is missing).
        guard folder.standardizedFileURL != FileManager.default.temporaryDirectory.standardizedFileURL,
              let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return 0 }
        let used = Self.usedFiles(store.drills)
        let sound: Set<String> = ["mp3", "m4a", "aac", "wav", "caf"]
        var removed = 0
        for name in names where !used.contains(name) && sound.contains((name as NSString).pathExtension.lowercased()) {
            if let cutoff {
                let modified = (try? FileManager.default.attributesOfItem(atPath: fileURL(name).path))?[.modificationDate] as? Date
                guard let modified, modified < cutoff else { continue }
            }
            if (try? FileManager.default.removeItem(at: fileURL(name))) != nil { removed += 1 }
        }
        if removed > 0 { Log.repetition.info("Drill audio: \(removed, privacy: .public) unused files removed") }
        return removed
    }

    nonisolated static func usedFiles(_ drills: [Drill]) -> Set<String> {
        var used = Set<String>()
        for drill in drills {
            if let cue = drill.cueAudio { used.insert(cue) }
            for item in drill.items {
                if let q = item.questionAudio { used.insert(q) }
                if let l = item.longAudio { used.insert(l) }
            }
        }
        return used
    }

    /// A103: a file could not be written (the phone is full).
    nonisolated static var noSpaceLine: String { String(localized: "Telefonen har inte plats för ljudet. Frigör lite lagring, så laddas resten ner.") }
    /// Toby 2 T24 L6: the server has made nothing for a while (`slowAfter`) and the first question has no sound yet.
    nonisolated static var slowLine: String { String(localized: "Ljudet dröjer. Provet kan starta när första frågan är klar.") }
    /// T24 L6: how long without a new file before `slowLine` is said (shorter in the tests).
    @ObservationIgnored var slowAfter: Duration = .seconds(20)
    /// A103: no network while the sound is fetched; it goes on by itself when the phone is online again.
    nonisolated static var waitingForNetworkLine: String { String(localized: "Ingen internetanslutning. Resten av ljudet laddas ner när du är uppkopplad igen.") }
    /// How long `prepare` waits for the network to come back (A103), checked every `networkCheck`.
    private let networkWait: Duration = .seconds(30 * 60)
    private let networkCheck: Duration = .seconds(10)
    @ObservationIgnored private var noSpace: Set<UUID> = []

    func fileURL(_ name: String) -> URL { folder.appendingPathComponent(name) }

    /// A135 (D219.5): the sound kept on the phone has a ceiling. Over it, the files that were fetched longest ago go
    /// first, never those of the exam that is playing. What is removed is still on the server and is fetched again
    /// when it is asked for (a file that is gone is simply not "here": `exists`).
    static let storageLimit: Int64 = 500 * 1024 * 1024

    @discardableResult
    func trimStorage(limit: Int64 = CloudDrillAudio.storageLimit, keeping playing: Drill? = nil) -> Int {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .contentModificationDateKey]
        guard let urls = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys)) else { return 0 }
        var files: [(url: URL, size: Int64, date: Date)] = urls.compactMap { url in
            guard url.pathExtension == "mp3" else { return nil } // only the sound, whatever else is in the folder
            guard let values = try? url.resourceValues(forKeys: keys), let size = values.fileSize else { return nil }
            return (url, Int64(size), values.contentModificationDate ?? .distantPast)
        }
        var total = files.reduce(Int64(0)) { $0 + $1.size }
        guard total > limit else { return 0 }
        let kept = Set((playing?.items ?? []).flatMap { [$0.questionAudio, $0.longAudio].compactMap { $0 } } + [playing?.cueAudio].compactMap { $0 })
        files.sort { $0.date < $1.date }
        var removed = 0
        var gone = Set<String>()
        for file in files where total > limit && !kept.contains(file.url.lastPathComponent) {
            guard (try? FileManager.default.removeItem(at: file.url)) != nil else { continue }
            total -= file.size
            removed += 1
            gone.insert(file.url.lastPathComponent)
        }
        // The exams that lost sound are marked, so they are not fetched again until someone opens or starts them.
        for var drill in store.drills where drill.audioTrimmed != true {
            let names = drill.items.flatMap { [$0.questionAudio, $0.longAudio].compactMap { $0 } }
            guard names.contains(where: gone.contains) else { continue }
            drill.audioTrimmed = true
            store.save(drill)
        }
        if removed > 0 {
            made += 1 // the views count the files again
            Log.repetition.info("Drill audio: \(removed, privacy: .public) files removed to stay under the storage limit")
        }
        return removed
    }

    private func exists(_ name: String?) -> Bool {
        guard let name else { return false }
        return FileManager.default.fileExists(atPath: fileURL(name).path)
    }

    func progress(for drill: Drill) -> (ready: Int, total: Int) {
        _ = made
        if let phone = phone(for: drill) { // K124
            // D340 (1): after a take-over a part is ready with the server's sound or with the phone's.
            guard drill.isText, phoneTookOver.contains(drill.id) else { return phone.progress(for: drill) }
            return (drill.items.filter { exists($0.longAudio) || phone.has(text: $0.long) }.count, drill.audioFileCount)
        }
        let ready = drill.items.reduce(0) { $0 + (exists($1.questionAudio) ? 1 : 0) + (exists($1.longAudio) ? 1 : 0) }
        return (ready, drill.audioFileCount)
    }

    func track(for drill: Drill, at index: Int) -> RepetitionTrack? {
        _ = made
        guard drill.items.indices.contains(index) else { return nil }
        let item = drill.items[index]
        guard let q = item.questionAudio, let l = item.longAudio, exists(q), exists(l) else {
            return phone(for: drill)?.track(for: drill, at: index) // K124: the phone reads what the server could not
        }
        let short: RepetitionTrack.Short = item.shortEndMs.map { .prefix(ofLongUntil: Double($0) / 1000) }
            ?? .prefix(ofLongUntil: .infinity)
        return RepetitionTrack(question: fileURL(q), long: fileURL(l), short: short)
    }

    func tracks(for drill: Drill) -> [RepetitionTrack]? {
        let all = drill.items.indices.compactMap { track(for: drill, at: $0) }
        return all.count == drill.items.count && !all.isEmpty ? all : nil
    }

    func problem(for drill: Drill) -> String? { phone(for: drill) != nil ? Self.phoneLine : problems[drill.id] }

    /// K62 (Kelly): the voice service cannot make sound now (its credits ran out), said instead of a counter that
    /// never moves.
    /// A112 (D200): the calm line. The text works as usual, nothing is counted, and nothing is an error.
    nonisolated static var unavailableLine: String { String(localized: "Uppläsningen är tillfälligt avstängd. Texten fungerar som vanligt.") }

    /// A112 (K78): how many times the server gave questions back; the model reads the month's quota again then.
    private(set) var refunds = 0

    /// A112 (D200): reading aloud is off for this exam for now (the views show the text and the calm line).
    func isReadingAloudOff(_ drill: Drill) -> Bool { problems[drill.id] == Self.unavailableLine }
    /// The codes that mean the sound cannot be made now (K62; the app accepts these until Kevin's code is final).
    static let unavailableCodes: Set<String> = ["audio_unavailable", "tts_unavailable", "voice_unavailable",
                                                "tts_quota_exceeded", "voice_quota_exceeded", "tts_quota"] // K124

    /// What the exam's card says when the server said no to saving or starting it.
    static func problemLine(for error: DrillCloudError) -> String {
        // O97: a 503 because the model is down is not "reading aloud is paused" (that one is about the voice).
        if case .refused(_, let code, _) = error, ServerTrouble.isProvider(code) { return ServerTrouble.line }
        // A136 (K96): a 400 `voice_unavailable` is about the chosen catalog voice (not offered any more), not about
        // reading aloud being off; the server's own words are said then.
        if case .refused(let status, let code, _) = error, (isUnavailable(code) && status != 400) || status == 503 {
            return unavailableLine // K62
        }
        if case .refused(_, let code, _) = error, code == "rate_limited" {
            // Ke50 §13: K46's daily limit for new sound.
            return String(localized: "Dagens gräns för nytt ljud är nådd. Resten görs i morgon. Frågorna som har ljud kan du plugga på redan nu.")
        }
        return error.userMessage
    }

    static func isUnavailable(_ code: String?) -> Bool {
        guard let code else { return false }
        return unavailableCodes.contains(code)
    }

    /// Sends what changed, then follows the server's queue and downloads every done file. Safe to call again.
    func prepare(_ drill: Drill) async {
        await prepareFromServer(drill)
        await readWithPhone(drill) // K124: only when the voice service is out and the phone may read
    }

    /// `first`: the server's answer to Starta prov or Spela, when there is one (D335): what it says is already done
    /// is fetched at once, without asking the server again first.
    private func prepareFromServer(_ drill: Drill, first: DrillCloudView? = nil) async {
        guard !preparing.contains(drill.id) else { return }
        preparing.insert(drill.id)
        defer { preparing.remove(drill.id) }
        problems[drill.id] = nil
        var first = first
        var polls = 0
        // T24 L6: how long the server has brought no new file (the waits between the polls, added up).
        var still: Duration = .zero
        var lastReady = -1
        var lastWait = pollInterval
        var eagerLeft = eagerPolls
        while polls < maxPolls, !Task.isCancelled {
            guard let current = store.drill(drill.id) else { return } // deleted meanwhile
            let view: DrillCloudView
            // How long the server held its answer (`wait_ms`), by the clock.
            var held: TimeInterval = 0
            do throws(DrillCloudError) {
                if current.serverID == nil || current.needsUpload == true {
                    // A183 (D299): what is new is only sent with the user's yes. Sound that is already with the
                    // server is followed and fetched below as before: nothing is sent for that.
                    if await staysOnPhone(current, asks: false) { return }
                    view = try await cloud.save(current)
                    Log.repetition.info("Drill saved: \(view.items.count, privacy: .public) items, audio \(view.audio.done, privacy: .public)/\(view.audio.total, privacy: .public)")
                } else if let given = first {
                    view = given
                } else if let id = current.serverID {
                    if eagerLeft > 0, isWaitedFor(drill.id) {
                        // D335: someone waits for a sound right now: the server holds its answer until one more
                        // file is done (`wait_ms`).
                        let asked = now()
                        view = try await cloud.status(id: id, waitMs: Self.serverHoldsMs)
                        held = max(0, now().timeIntervalSince(asked))
                    } else {
                        view = try await cloud.status(id: id)
                    }
                } else {
                    return
                }
            } catch {
                // Kevin K87 (2): a request that was cancelled is not "Ingen kontakt"; nothing is said for it.
                if Task.isCancelled { return }
                // Toby T36 (2026-11-17, Kevin's log): a text was removed while its sound was still followed. The
                // question that was on its way came back 404, and "not on the server: keep the phone's copy" (T24 L5)
                // put the removed exam back and saved it as a new one. What the user has removed stays removed.
                guard store.drill(drill.id) != nil else {
                    problems[drill.id] = nil
                    return
                }
                if case .offline = error, !NetworkStatus.shared.isOnline {
                    // A103: on the underground. Say it, then go on by itself when the network is back.
                    problems[drill.id] = Self.waitingForNetworkLine
                    var waited: Duration = .zero
                    while !NetworkStatus.shared.isOnline, waited < networkWait, !Task.isCancelled {
                        try? await Task.sleep(for: networkCheck)
                        waited += networkCheck
                    }
                    guard NetworkStatus.shared.isOnline, !Task.isCancelled else { return }
                    problems[drill.id] = nil
                    polls += 1
                    continue
                }
                if case .refused(_, let code, _) = error, code == "quota_exceeded" {
                    quotaExceeded.insert(drill.id) // A84: the way to others' exams is shown
                }
                // A136 (K96): a 400 `voice_unavailable` is about the chosen catalog voice (not offered any more), not
                // about reading aloud being off; the server's own words are said then.
                problems[drill.id] = Self.problemLine(for: error)
                if case .refused(let status, _, _) = error, status == 404, current.serverID != nil {
                    // Not this account's on the server (a relaunch as a new anonymous account, D183, or deleted on
                    // another phone): keep the phone's copy and save it as new at once (Toby T24 L5). Until then the
                    // card on Start said "Provet finns inte" though the exam is here; now it says the sound's state.
                    var copy = current
                    copy.serverID = nil
                    copy.needsUpload = true
                    store.save(copy)
                    problems[drill.id] = nil
                    polls += 1
                    continue
                }
                return
            }
            // The answer to the start says what was done when it was written; that nothing more will come is only
            // taken from a later answer.
            let wasGiven = first != nil
            first = nil
            // The phone may have changed while we waited: merge only into the latest copy, and only when the texts match.
            guard var latest = store.drill(drill.id) else { return }
            let edited = latest.items.map(\.question) != current.items.map(\.question)
                || zip(latest.items, current.items).contains { !$0.sameText(as: $1) }
            if edited {
                latest.needsUpload = true
                store.save(latest)
                polls += 1
                continue
            }
            latest = Drill.from(view, merging: latest)
            latest.needsUpload = nil
            latest = await download(view, into: latest)
            store.save(latest)
            // D340 (1): all the server's sound is here, so the phone's voice has nothing left to read.
            if phoneTookOver.contains(drill.id), hasAllServerSound(latest) { phoneTookOver.remove(drill.id) }
            if (view.refunded_questions ?? view.refunded_credits ?? 0) > 0 { refunds += 1 } // A112 (K78): the quota went back up
            if latest.awaitsAudioStart {
                // A107 (D190): saved, and no sound is asked for until Starta prov. Nothing to wait for.
                // A112 (K78): unless the server says the voice service is out: then the calm line, already now.
                problems[drill.id] = view.audio_unavailable == true ? Self.unavailableLine : nil
                return
            }
            if noSpace.remove(drill.id) != nil {
                problems[drill.id] = Self.noSpaceLine // A103: said, not a counter that never moves
                return
            }
            failedFiles[drill.id] = view.audio.failed ?? 0
            let p = progress(for: latest)
            if p.total > 0, p.ready == p.total { problems[drill.id] = nil; return }
            if view.audio_unavailable == true {
                // A112 (K78, D200): the credits are out. The text is here; no counter that never moves, no error.
                problems[drill.id] = Self.unavailableLine
                return
            }
            if view.items.flatMap(\.audio.files).contains(where: { $0.isFailed && Self.isUnavailable($0.error) }) {
                // T24 L5 (K62): the voice service cannot make sound now; said at the first such file, not after
                // every file has failed. The files that are done stay; the next open asks again.
                problems[drill.id] = Self.unavailableLine
                return
            }
            if p.ready == lastReady { still += lastWait + .milliseconds(Int(held * 1000)) } else { still = .zero; lastReady = p.ready }
            let firstMissing = latest.isText ? reading(for: latest, part: 0) == nil : track(for: latest, at: 0) == nil
            // T24 L6: "Ljud: 0 av 6 klara" that never moves says why.
            problems[drill.id] = still >= slowAfter && firstMissing ? Self.slowLine : nil
            if !wasGiven, view.audio.done + (view.audio.failed ?? 0) >= view.audio.total, view.audio.done == p.ready {
                // Nothing more will come: some files failed on the server; the next open asks again.
                let failed = max(1, (p.total - p.ready + 1) / 2)
                let files = view.items.flatMap(\.audio.files)
                problems[drill.id] = files.contains { $0.isFailed && Self.isUnavailable($0.error) }
                    ? Self.unavailableLine // K62: the voice service is out, not this exam
                    : String(localized: "Ljudet för \(DrillText.questions(failed)) kunde inte göras. EarMind försöker igen av sig själv.")
                return
            }
            polls += 1
            // D335: someone is waiting for a sound right now, so the server is asked again soon.
            let eager = eagerLeft > 0 && isWaitedFor(drill.id)
            if eager { eagerLeft -= 1 }
            // The answer to Spela had not all the sound: the server is asked at once, and holds its answer until the
            // first file is done. The same after an answer it has held: that was the wait.
            if eager, wasGiven || held >= Self.heldAnswer {
                lastWait = .zero
                continue
            }
            lastWait = eager ? eagerPollInterval : pollInterval
            try? await Task.sleep(for: lastWait)
        }
    }

    /// Downloads the done files the phone does not have yet (names = the server's hashes, so a file shared by two
    /// exams is downloaded once).
    private func download(_ view: DrillCloudView, into drill: Drill) async -> Drill {
        var drill = drill
        let remote = view.items.sorted { $0.position < $1.position }
        for (i, item) in remote.enumerated() where drill.items.indices.contains(i) {
            if let file = item.audio.text {
                // K70 (D185): a text part's one file, kept as the long file, and its sentence times.
                guard file.isDone, let name = file.fileName, let link = file.url, let url = URL(string: link) else { continue }
                var fetched = false
                if !exists(name) {
                    do throws(DrillCloudError) {
                        let data = try await cloud.download(url)
                        guard write(data, to: name, for: drill.id) else { continue }
                        made += 1
                        fetched = true
                    } catch {
                        Log.repetition.error("Drill text audio download: \(error.userMessage, privacy: .public)")
                        continue
                    }
                }
                drill.items[i].longAudio = name
                drill.items[i].sentenceTimesMs = file.sentences
                if let words = file.words { drill.items[i].wordTimesMs = words } // A136: for "Skriv i takt"
                if fetched { keepArrived(drill) }
                continue
            }
            var arrived = false
            for kind in [0, 1] {
                let file = kind == 0 ? item.audio.question : item.audio.long
                guard file.isDone, let name = file.fileName, let link = file.url, let url = URL(string: link) else { continue }
                if !exists(name) {
                    do throws(DrillCloudError) {
                        let data = try await cloud.download(url)
                        guard write(data, to: name, for: drill.id) else { continue }
                        made += 1
                        arrived = true
                    } catch {
                        Log.repetition.error("Drill audio download: \(error.userMessage, privacy: .public)")
                        continue
                    }
                }
                if kind == 0 {
                    drill.items[i].questionAudio = name
                } else {
                    drill.items[i].longAudio = name
                    drill.items[i].shortEndMs = file.short_end_ms
                }
            }
            if arrived { keepArrived(drill) } // D335: the question can be played now, whatever is still to fetch
        }
        // Kelly N1: the cue "Tryck en gång för svaret." in the same voice.
        if let file = view.cue?.press_for_answer, file.isDone, let name = file.fileName, let link = file.url,
           let url = URL(string: link) {
            if !exists(name) {
                do throws(DrillCloudError) {
                    let data = try await cloud.download(url)
                    write(data, to: name, for: drill.id)
                } catch {
                    Log.repetition.error("Drill cue download: \(error.userMessage, privacy: .public)")
                }
            }
            if exists(name) { drill.cueAudio = name }
        }
        toKeep[drill.id] = nil // the one who asked saves all of it now; an older copy must not be saved after that
        return drill
    }

    /// D335 (a fast start): a file that has just been fetched is kept with its exam at once, so the player can begin
    /// with the first part while the rest is still being fetched (before, a text of ten parts was silent until all
    /// ten were here). Not when the exam was removed or its text changed meanwhile: the follow's own save decides then.
    ///
    /// Oscar (13 dec): at most one save per `keepEvery`. Every save writes all exams, and a long text has up to 150
    /// files. The first file is saved at once (the fast start); what comes within the half second is saved when it
    /// is over, also while the next file is still on its way.
    private func keepArrived(_ drill: Drill) {
        guard keeping == nil else {
            toKeep[drill.id] = drill
            return
        }
        keep(drill)
        keeping = Task { [weak self, keepEvery] in
            try? await Task.sleep(for: keepEvery)
            guard let self, !Task.isCancelled else { return }
            self.keeping = nil
            let waiting = self.toKeep.values
            self.toKeep = [:]
            for drill in waiting { self.keepArrived(drill) }
        }
    }

    private func keep(_ drill: Drill) {
        guard let stored = store.drill(drill.id), stored.items.count == drill.items.count,
              zip(stored.items, drill.items).allSatisfy({ $0.question == $1.question && $0.sameText(as: $1) }) else { return }
        store.save(drill)
    }

    /// A103: a failed write (a full phone) is logged and said, never taken for a downloaded file.
    @discardableResult
    private func write(_ data: Data, to name: String, for drillID: UUID) -> Bool {
        do {
            try data.write(to: fileURL(name), options: .atomic)
            return true
        } catch {
            Log.repetition.error("Drill audio write: \(error.localizedDescription, privacy: .public)")
            noSpace.insert(drillID)
            return false
        }
    }

    func cue(for drill: Drill) -> URL? {
        guard let name = drill.cueAudio, exists(name) else { return nil }
        return fileURL(name)
    }

    /// A107: exams whose Starta prov is asking the server for the sound right now ("Gör ljudet …").
    private(set) var starting: Set<UUID> = []

    func isStarting(_ drill: Drill) -> Bool { starting.contains(drill.id) }

    /// A107 (D190, K71): Starta prov. Saves what the server has not seen, asks it to make every missing file (the
    /// month's quota is counted now), then follows and downloads the sound as `prepare` does. True when the sound is
    /// on its way (or already here); false when it could not start (no network, the month used up), said in
    /// `problem(for:)`. Calling it again costs nothing.
    @discardableResult
    func startAudio(_ drill: Drill) async -> Bool {
        guard store.drill(drill.id)?.awaitsAudioStart == true else { return true }
        if starting.contains(drill.id) {
            // Toby T50: an earlier press is still asking the server (a slow save, more than Spela's 10 s). This press
            // waits for that answer instead of going on as if the exam were started: before the save has answered
            // the text has no sentences to read, and Spela then said "Det gick inte att spela just nu".
            for _ in 0..<1200 where starting.contains(drill.id) { try? await Task.sleep(for: .milliseconds(100)) }
            return store.drill(drill.id).map { !$0.awaitsAudioStart } ?? false
        }
        starting.insert(drill.id)
        defer { starting.remove(drill.id) }
        problems[drill.id] = nil
        listenerWaits(for: drill) // D335: someone pressed just now
        // A save that is still on its way first (it brings the server id).
        for _ in 0..<100 where preparing.contains(drill.id) { try? await Task.sleep(for: .milliseconds(100)) }
        // Aron's phone 2026-11-17 (Kevin K87): "Säg i AirPods" saved the same text twice, 2 s apart, one copy started
        // and one not. Saving a new exam spawns `prepare`, and Spela came here before that task had run; both saw an
        // exam without a server id and both saved it. Whichever answer was stored last decided which copy the phone
        // followed, and with the unstarted one the sound never came. From here to the end, this exam is this
        // function's: a `prepare` that begins meanwhile leaves at once, and the one started at the end follows it.
        let holds = preparing.insert(drill.id).inserted
        defer { if holds { preparing.remove(drill.id) } }
        guard var current = store.drill(drill.id) else { return false }
        // A183 (D299): Spela and Starta prov send the text to the voice service. Without a yes it is not sent; the
        // phone's own voice reads, and nothing is counted.
        if await staysOnPhone(current, asks: true) {
            if phone(for: current) != nil {
                Task { await self.readWithPhone(current) }
                return true
            }
            return false
        }
        var answer: DrillCloudView?
        #if LUMEN_TESTMODE
        // Toby (T64): `-SayServerDelay 22` makes the answer to save and start wait that many seconds, so the race
        // between Spela giving up and the phone's own voice taking over (K124) can be tried every time.
        let testDelay = SayServerDelay.seconds()
        if testDelay > 0 { try? await Task.sleep(for: .seconds(testDelay)) }
        #endif
        do throws(DrillCloudError) {
            // K100 (D225): a new text from "Säg i AirPods" is saved and started in one call (about 1,5 s instead of
            // two calls of 4–6 s each, which is what made Spela give up after ten seconds).
            var startedView: DrillCloudView?
            if current.serverID == nil || current.needsUpload == true {
                if current.serverID == nil, current.said == true, let both = try await cloud.saveStarting(current) {
                    startedView = both
                    current = Drill.from(both, merging: current)
                } else {
                    current = Drill.from(try await cloud.save(current), merging: current)
                }
                current.needsUpload = nil
                store.save(current)
            }
            guard let id = current.serverID else { return false }
            let view: DrillCloudView
            // Kevin: when the same client_id was saved before (sent again after a timeout) the server answers with the
            // saved exam and starts nothing (`audio_started: false`); it is started here then.
            if let startedView, startedView.drill.audio_started != false || startedView.audio_unavailable == true {
                view = startedView
            } else {
                view = try await cloud.start(id: id)
            }
            guard var latest = store.drill(drill.id) else { return false }
            if view.audio_unavailable == true, view.drill.audio_started == false {
                // A112 (K78, D200): the voice service's credits are out. Nothing was queued or counted; the exam stays
                // text, and the next Starta prov makes the sound when the credits are back.
                latest = Drill.from(view, merging: latest)
                latest.audioStarted = false
                store.save(latest)
                problems[drill.id] = Self.unavailableLine
                Log.repetition.info("Drill audio not started: the voice service is out (audio_unavailable)")
                if phone(for: latest) != nil { // K124: the phone reads instead; nothing was counted
                    Task { await self.readWithPhone(latest) }
                    return true
                }
                return false
            }
            latest = Drill.from(view, merging: latest)
            latest.audioStarted = nil // started, whatever an older server says
            store.save(latest)
            answer = view
            quotaExceeded.remove(drill.id) // T55: the credits cover it now (a top-up, a new month)
            noContactAtStart.remove(drill.id)
            Log.repetition.info("Drill audio started: \(view.audio.done, privacy: .public)/\(view.audio.total, privacy: .public)")
        } catch {
            if case .refused(_, let code, _) = error, code == "quota_exceeded" { quotaExceeded.insert(drill.id) }
            problems[drill.id] = error.userMessage
            // D340 (1): no answer at all (no network, no contact, a server that is down). Nothing was asked for, so
            // the phone's own voice may read. A no from the server (credits, a limit, the text) is not this.
            switch error {
            case .offline: noContactAtStart.insert(drill.id)
            case .refused(let status, _, _): if status >= 500 { noContactAtStart.insert(drill.id) } else { noContactAtStart.remove(drill.id) }
            }
            // K124 (Kevin, D267): 503 `tts_quota` is the voice service's quota, the same as `audio_unavailable`.
            if case .refused(_, let code, _) = error, code == "tts_quota" { problems[drill.id] = Self.unavailableLine }
            if let latest = store.drill(drill.id), phone(for: latest) != nil {
                Task { await self.readWithPhone(latest) }
                return true
            }
            return false
        }
        let started = store.drill(drill.id) ?? drill
        listenerWaits(for: started) // the answer may have taken a while; the press still waits
        let given = answer
        Task { // follows "Gör ljudet …" and downloads
            await self.prepareFromServer(started, first: given)
            await self.readWithPhone(started) // K124, as `prepare`
        }
        return true
    }

    /// A105 (D185, K70): a text part's downloaded file and its sentence times. Without times (an older download, a
    /// test account's sound) every sentence starts at 0, so pause and the presses replay the part, never skip.
    func reading(for drill: Drill, part index: Int) -> ReadingAudio? {
        _ = made
        guard drill.items.indices.contains(index) else { return nil }
        let item = drill.items[index]
        guard let name = item.longAudio, exists(name) else {
            return phone(for: drill)?.reading(for: drill, part: index) // K124
        }
        return ReadingAudio(url: fileURL(name), times: item.sentenceTimes ?? [], words: item.wordTimes ?? [])
    }
}

#if LUMEN_TESTMODE
/// Toby (T64): a slow server on demand, for the tests of what Spela does while it waits. `-SayServerDelay 22` at
/// launch: the app waits that many seconds before it asks the server to save and start a text's sound. Only in the
/// test builds (Debug and Beta), never in Release.
enum SayServerDelay {
    static let argument = "SayServerDelay"
    /// At most two minutes; 0 without the argument.
    static func seconds(_ defaults: UserDefaults = .standard) -> Double {
        min(max(defaults.double(forKey: argument), 0), 120)
    }
}
#endif
