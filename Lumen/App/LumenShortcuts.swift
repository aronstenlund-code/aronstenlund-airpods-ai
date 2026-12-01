import AppIntents

/// "Fråga Lumen": one hands-free question, then the microphone goes off again.
struct AskLumenIntent: AppIntent {
    static let title: LocalizedStringResource = "Ask EarMind"
    static let supportedModes: IntentModes = .foreground

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        await ListeningRemote.ask?()
        return .result()
    }
}

struct StartProvlageIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Provläge"
    static let supportedModes: IntentModes = .foreground

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        await ListeningRemote.startStudy?()
        return .result()
    }
}

/// Lets go of the audio like the Pause button (D33). Needs no screen.
struct PauseLumenIntent: AppIntent {
    static let title: LocalizedStringResource = "Pause EarMind"
    static let supportedModes: IntentModes = .background

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        await ListeningRemote.pause?()
        return .result()
    }
}

/// Siri phrases (D58). The app opens for everything that switches the microphone on, so consent and the rule that
/// capture starts in the foreground still hold.
struct LumenShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartListeningIntent(),
                    phrases: ["Starta \(.applicationName)", "Start \(.applicationName)"],
                    shortTitle: "Start EarMind", systemImageName: "mic.fill")
        AppShortcut(intent: AskLumenIntent(),
                    phrases: ["Fråga \(.applicationName)", "Ask \(.applicationName)"],
                    shortTitle: "Ask EarMind", systemImageName: "questionmark.bubble")
        AppShortcut(intent: StartProvlageIntent(),
                    // A157 (D251): an English phrase too, so the shortcut can be said on an English phone.
                    phrases: ["Starta provläge med \(.applicationName)", "Start quiz mode with \(.applicationName)"],
                    shortTitle: "Start Provläge", systemImageName: "graduationcap")
        AppShortcut(intent: PauseLumenIntent(),
                    phrases: ["Pausa \(.applicationName)", "Pause \(.applicationName)"],
                    shortTitle: "Pause EarMind", systemImageName: "pause.circle")
        // A181 (D295): what plays in "Säg i AirPods", by Siri and in Genvägar. No microphone in the app: Siri hears
        // the words. Eight shortcuts now; iOS takes at most ten.
        AppShortcut(intent: NextBandClipIntent(),
                    phrases: ["Nästa klipp i \(.applicationName)", "Nästa klipp med \(.applicationName)",
                              "Next clip in \(.applicationName)", "Next clip with \(.applicationName)"],
                    shortTitle: "Nästa klipp", systemImageName: "forward.end")
        AppShortcut(intent: RepeatBandClipIntent(),
                    phrases: ["Spela klippet igen i \(.applicationName)", "Klippet igen i \(.applicationName)",
                              "Play the clip again in \(.applicationName)", "Repeat the clip in \(.applicationName)"],
                    shortTitle: "Klippet igen", systemImageName: "arrow.counterclockwise")
        AppShortcut(intent: StopBandIntent(),
                    phrases: ["Stoppa \(.applicationName)", "Stoppa uppspelningen i \(.applicationName)",
                              "Stop \(.applicationName)", "Stop playing in \(.applicationName)"],
                    shortTitle: "Stoppa", systemImageName: "stop.circle")
        AppShortcut(intent: PlayBandIntent(),
                    phrases: ["Spela mitt band i \(.applicationName)", "Spela bandet i \(.applicationName)",
                              "Play my playlist in \(.applicationName)", "Play the playlist in \(.applicationName)"],
                    shortTitle: "Spela ditt band", systemImageName: "play.circle")
    }
}
