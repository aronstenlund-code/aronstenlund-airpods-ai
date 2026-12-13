import AppIntents

/// A181 (D295): how Siri and Genvägar reach what plays in "Säg i AirPods". Set by `AppContainer`. The app's
/// microphone is not used for any of it: Siri hears the words, the app only gets the intent.
@MainActor
struct BandRemote {
    /// Next clip, the clip again, Stoppa: the same calls as the presses on the AirPods. False when nothing plays.
    var steer: @MainActor (BandAction) -> Bool
    /// What it would cost to play the band now; nil when it is free.
    var cost: @MainActor () async -> Int?
    /// The Spela button with the app's own choices: now, and once.
    var play: @MainActor () async -> SayBandStart

    static var current: BandRemote?

    /// The remote of the running app; an error Siri can say when the app has not come that far.
    static func ready() throws -> BandRemote {
        guard let current else { throw BandIntentError.notReady }
        return current
    }

    /// As the app wires it.
    static func make(model: RepetitionModel, band: SayBandModel) -> BandRemote {
        // D335: Siri's shortcuts are named after the clip ("Nästa klipp", "Spela klippet igen"), so they step by clip
        // also in a text clip, where the presses and the own commands step by sentence.
        BandRemote(steer: { [weak model] in model?.steer($0, byClip: true) ?? false },
                   cost: { [weak band] in await band?.cost() },
                   play: { [weak band] in await band?.play(.once) ?? .empty })
    }

    func run(_ action: BandAction) throws {
        guard steer(action) else { throw BandIntentError.nothingPlays }
    }

    /// Plays the band unless it would cost credits. In the app the cost stands on the screen before Spela; Siri
    /// shows nothing, so nothing is spent unseen: Siri says the cost and where to start it.
    func playBand() async throws {
        if let credits = await cost() { throw BandIntentError.costs(credits) }
        switch await play() {
        case .playing: return
        case .empty: throw BandIntentError.empty
        case .refused(let line): throw BandIntentError.refused(line)
        }
    }
}

/// What Siri says when an intent for the band cannot be done.
enum BandIntentError: Error, Equatable, CustomLocalizedStringResourceConvertible {
    case nothingPlays
    case empty
    case costs(Int)
    /// The app's own line (no credits, no network).
    case refused(String)
    case notReady

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .nothingPlays:
            return LocalizedStringResource("Inget spelas i EarMind just nu.")
        case .empty:
            return LocalizedStringResource("Ditt band är tomt. Lägg till något i EarMind först.")
        case .costs(let credits):
            return LocalizedStringResource("Det kostar \(credits) krediter att spela bandet. Öppna EarMind och tryck på Spela nu.")
        case .refused(let line):
            return LocalizedStringResource(String.LocalizationValue(line)) // already in the user's language
        case .notReady:
            return LocalizedStringResource("EarMind är inte redo än. Öppna appen och försök igen.")
        }
    }
}

// `AudioPlaybackIntent`: the intent changes what plays, so the system runs it without opening the app and without
// talking over the sound. The four run in the app's own process, where the band is.

/// "Hej Siri, nästa klipp i EarMind": two presses on the AirPods.
struct NextBandClipIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Nästa klipp"

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        try BandRemote.ready().run(.next)
        return .result()
    }
}

/// The clip that plays, from its beginning.
struct RepeatBandClipIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Spela klippet igen"

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        try BandRemote.ready().run(.again)
        return .result()
    }
}

/// Stoppa, as the button.
struct StopBandIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Stoppa uppspelningen"

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        try BandRemote.ready().run(.stop)
        return .result()
    }
}

/// The band, now and once.
struct PlayBandIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Spela ditt band"

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        try await BandRemote.ready().playBand()
        return .result()
    }
}
