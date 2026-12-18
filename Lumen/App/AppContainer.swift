import Foundation

/// Composition root. Concrete services are wired here; everything else sees protocols.
@MainActor
final class AppContainer {
    let graph: AudioGraph
    let session: AudioSessionManager
    /// The microphone, or (Debug, `LUMEN_AUDIO_FILES`) WAV files for Toby's Simulator tests.
    let capture: any CaptureServicing
    let playback: PlaybackService
    let consent: ConsentStore
    /// A183 (D299): the yes or no to third-party AI outside the listening modes. The sheet and the switch in
    /// Inställningar read and set it (A184).
    let aiConsent: AIConsent
    let language: LanguageSettings
    let activationSettings: ActivationSettings
    let voiceSettings: VoiceSettings
    let sessionController: SessionController
    let transcription: TranscriptionCoordinator
    let activation: ActivationController
    let auth: SupabaseAuth
    let answers: AnswerEngine
    let speaker: Speaker
    let voices: VoiceCatalog
    let share: ShareSettings
    let notes: NotesStore
    let prep: PrepStore
    let listening: ListeningModel
    let diagnostics: DiagnosticsModel
    /// The exams' downloaded sound, for the clean-up after the first screen (nil in the mock mode).
    private var cloudDrillAudio: CloudDrillAudio?
    /// `startAfterFirstFrame` has run.
    private(set) var startedAfterFirstFrame = false
    /// D86: light/dark/follow the iPhone, handwriting for questions.
    let appearance = AppearanceSettings()
    /// D142 (A78): the shared AirPods buttons; the repetition takes them over while it plays.
    let remote: RemoteCommandHub
    /// D142 (A78): the repetition mode (no microphone).
    let repetition: RepetitionSession
    #if DEBUG
    /// Toby T27/T28: AirPods presses from a UI test (`LUMEN_TEST_PRESSES=1`), Debug only.
    var testPresses: TestPresses?
    #endif
    /// A145: the account was deleted; the app makes a new container (`AppHolder`). The text is K101's notice, if any.
    var onRestart: (@MainActor (String?) -> Void)?

    /// The mock mode of the repetition flow (`-RepetitionMock YES` and the screenshots): Debug only, never in the builds
    /// for testers or the App Store. A142: a property, not a constant in `init`. With `let mock = false` the first
    /// Release build ever (44264496532) stopped on "will never be executed" for every `mock ? … : …`.
    private static var isMockMode: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "RepetitionMock") || ScreenshotStage.requested != nil
        #else
        false
        #endif
    }

    /// A145: this container is being replaced after the account was deleted. Its sign-in never runs again.
    func retire() {
        auth.retire()
    }

    init() {
        let graph = AudioGraph()
        let session = AudioSessionManager()
        #if DEBUG
        let capture: any CaptureServicing = FileCaptureService.fromEnvironment() ?? CaptureService(graph: graph)
        #else
        let capture: any CaptureServicing = CaptureService(graph: graph)
        #endif
        let playback = PlaybackService(graph: graph)
        let consent = ConsentStore()
        let aiConsent = AIConsent()
        let language = LanguageSettings()
        let activationSettings = ActivationSettings()
        let voiceSettings = VoiceSettings()
        let controller = SessionController(session: session, capture: capture, playback: playback, graph: graph)
        let activation = ActivationController(settings: activationSettings)
        let http = URLSessionHTTP()
        let auth = SupabaseAuth(config: .lumen, store: KeychainSessionStore(), http: http)
        let transcription = TranscriptionCoordinator(controller: controller, language: language, settings: STTSettings(),
                                                     vad: VoiceActivityLoader(),
                                                     makeProvider: { locale, engine in
            switch engine {
            case .scribe:
                ScribeProvider(locale: locale, language: language.selected, config: .lumen, auth: auth, http: http)
            case .legacyOnDevice:
                LegacySpeechProvider(locale: locale)
            case .speechTranscriber, .dictationTranscriber:
                AppleSpeechProvider(locale: locale, engine: engine)
            }
        })
        let cloud = CloudAnswerProvider(config: .lumen, auth: auth, http: http)
        let answers = AnswerEngine(provider: cloud)
        // A40, A159: the phone's own model, only on iPhones with Apple Intelligence. T57: the test builds can be
        // started with a pretend one (`-OnDeviceMock sv,en` | `none`), since the Simulator has none.
        #if LUMEN_TESTMODE
        answers.offline = OnDeviceAnswerProvider(model: PretendOnDeviceModel.requested() ?? SystemOnDeviceModel())
        #else
        answers.offline = OnDeviceAnswerProvider()
        #endif
        let speaker = Speaker(settings: voiceSettings,
                              apple: AppleTTSProvider(playback: playback),
                              premium: ElevenLabsTTSProvider(config: .lumen, auth: auth, http: http, playback: playback),
                              playback: playback, clips: .live())
        let voices = VoiceCatalog(config: .lumen, auth: auth, http: http)
        let share = ShareSettings()
        let notes = NotesStore()
        let prep = PrepStore()
        let remote = RemoteCommandHub()
        let listening = ListeningModel(controller: controller, consent: consent,
                                       transcription: transcription, activation: activation,
                                       answers: answers, speaker: speaker, voices: voices,
                                       notes: notes, prep: prep,
                                       warmer: BackendWarmer(config: .lumen, http: http),
                                       activity: ListeningActivityPresenter(),
                                       history: HistoryStore(), memory: MemoryStore(),
                                       feedback: FeedbackClient(config: .lumen, auth: auth, http: http, settings: share),
                                       remote: remote,
                                       memoryExtractor: MemoryExtractor(config: .lumen, auth: auth, http: http),
                                       speakers: SpeakerIdentifier(), studyCards: StudyCardStore(),
                                       studyCardsClient: StudyCardsClient(config: .lumen, auth: auth, http: http),
                                       studyProfileClient: StudyProfileClient(config: .lumen, auth: auth, http: http),
                                       examMaterials: ExamMaterials(), examClient: ExamClient(config: .lumen, auth: auth, http: http, grader: OnDeviceGrader.forThisLaunch()), // A160 (D258)
                                       examPlans: ExamPlanStore(), phrases: CommandPhraseStore(), music: MusicRemote.live(),
                                       tips: CommandTipStore(), preferences: PreferenceStore(),
                                       studyPlanClient: StudyPlanClient(config: .lumen, auth: auth, http: http))
        listening.deviceConditions = SystemDeviceConditions() // Deangelo 2026-11-27: no network, low battery, low power
        ListeningRemote.toggle = { [weak listening] in await listening?.togglePause() }
        ListeningRemote.nextSuggestion = { [weak listening] in listening?.nextSuggestion() }
        ListeningRemote.start = { [weak listening] in await listening?.startFromShortcut() }
        ListeningRemote.ask = { [weak listening] in await listening?.askFromShortcut() }
        ListeningRemote.startStudy = { [weak listening] in await listening?.startStudyFromShortcut() }
        ListeningRemote.quiz = { [weak listening] in await listening?.quizFromShortcut() } // A44
        // A48 (D122): calendar, reminders, timers, alarms and notes for the agent.
        listening.myAnswers = MyAnswerStore() // A53 (D126)
        let myAnswersClient = MyAnswersClient(config: .lumen, auth: auth, http: http)
        myAnswersClient.consent = aiConsent // D308 (D299)
        listening.myAnswersClient = myAnswersClient
        listening.logoVoteClient = LogoVoteClient(config: .lumen, auth: auth, http: http) // A54 (D127)
        #if LUMEN_TESTMODE
        listening.testMode = TestModeSettings() // A76 (D140): off unless switched on
        listening.debugAudioClient = DebugAudioClient(config: .lumen, auth: auth, http: http) // A76 (K43)
        #else
        TestModeBuild.removeLeftovers() // A142: the App Store build has no test mode and keeps none of its audio
        #endif
        listening.spotifyConnection = SpotifyConnection(client: ConnectClient(config: .lumen, auth: auth, http: http)) // A59
        listening.phoneTools = LivePhoneTools { [weak listening] text in listening?.notes.add(text: text) }
        ListeningRemote.pause = { [weak listening] in await listening?.pauseFromShortcut() }
        ListeningRemote.stop = { [weak listening] in await listening?.endSession() }
        transcription.sink = listening
        self.graph = graph
        self.session = session
        self.capture = capture
        self.playback = playback
        self.consent = consent
        self.aiConsent = aiConsent
        self.language = language
        self.activationSettings = activationSettings
        self.voiceSettings = voiceSettings
        self.sessionController = controller
        self.transcription = transcription
        self.activation = activation
        self.auth = auth
        self.answers = answers
        self.speaker = speaker
        self.voices = voices
        self.share = share
        self.notes = notes
        self.prep = prep
        self.listening = listening
        self.remote = remote
        let repetitionSession = RepetitionSession(inputs: [AirPodsRepetitionInput(hub: remote)])
        self.repetition = repetitionSession
        // A79–A81 (D142): K45 for questions and answers, K46 for the exams per account and their ElevenLabs sound,
        // K47 for sharing. The mock mode (-RepetitionMock YES, Debug only: the Simulator tests and screenshots) uses
        // fixed questions, the phone only and the iPhone's own voice: 0 model calls and 0 ElevenLabs characters.
        let drillStore = DrillStore()
        let mock = Self.isMockMode
        // A143 (D225 point 4): the sign-in starts when the app opens, and the token is renewed when the app comes back,
        // so Spela never waits for it. Not in the mock mode (no network there) and not in the unit tests' host app.
        if !mock, ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            auth.prepare()
            auth.watchForeground()
        }
        let drillClient: DrillCloudClient? = mock ? nil : DrillCloudClient(config: .lumen, auth: auth, http: http)
        // K113 (D247): the repetition mode's question log is written only for the one who has turned on "Dela historik".
        drillClient?.sharesHistory = { share.isSharing }
        let drillCloud: (any DrillCloudSyncing)? = drillClient
        let maker: any DrillMaking = mock ? MockDrillMaker() as any DrillMaking
            : DrillClient(config: .lumen, auth: auth, http: http) as any DrillMaking
        // A183 (D299): the block before material goes to the model that makes the questions.
        (maker as? DrillClient)?.consent = aiConsent
        let drillAudio: any DrillAudioProviding
        if let drillCloud {
            let cloudAudio = CloudDrillAudio(cloud: drillCloud, store: drillStore)
            // K124 (D270): while the voice service is out, the phone's own voice reads the exam (no credits, no call).
            let phoneFolder = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                            appropriateFor: nil, create: true))?
                .appendingPathComponent("drill_audio_phone", isDirectory: true)
            cloudAudio.phoneVoice = { language in DeviceVoiceDrillAudio(folder: phoneFolder, language: language) }
            // A183 (D299): the block before a text goes to the voice service; without a yes the phone's voice reads.
            cloudAudio.mayUseVoiceService = { asks in await aiConsent.permits(.voice, asks: asks) }
            drillAudio = cloudAudio
            cloudDrillAudio = cloudAudio
        } else {
            #if DEBUG
            let makesSound = ScreenshotStage.requested == nil // the screenshots write their own silent files
            #else
            let makesSound = true
            #endif
            drillAudio = DeviceVoiceDrillAudio(makesSound: makesSound)
        }
        let repetitionModel = RepetitionModel(store: drillStore, session: repetitionSession, maker: maker,
                                              audio: drillAudio, sharing: DrillShareClient(cloud: drillCloud),
                                              remote: remote, cloud: drillCloud)
        repetitionModel.profile = listening.studyProfile // A88
        // A164 (D263): "Spela in själv". The user's own decks, on the phone only: no server, no model, no credits.
        let ownStore = OwnDeckStore()
        #if LUMEN_TESTMODE
        // T58: `-SeedOwnDeck 1` gives one deck and a silent phone voice, for the Simulator and the screenshots.
        let seedsOwnDeck = OwnDeckSeed.isRequested()
        if seedsOwnDeck { OwnDeckSeed.seed(into: ownStore) }
        let ownVoice: any PhoneVoicing = seedsOwnDeck ? SilentPhoneVoice() as any PhoneVoicing : PhoneVoice() as any PhoneVoicing
        // T58: `-FakeOwnRecorder 1` records two seconds of silence without a microphone (the Simulator has none in CI).
        let ownRecorder: (any OwnRecording)? = PretendOwnRecorder.isRequested() ? PretendOwnRecorder() : nil
        #else
        let ownVoice: any PhoneVoicing = PhoneVoice()
        let ownRecorder: (any OwnRecording)? = nil
        #endif
        let ownDecks = OwnDeckModel(store: ownStore, audio: OwnDeckAudio(store: ownStore, voice: ownVoice), recorder: ownRecorder)
        ownDecks.onWillRecord = { [weak repetitionModel] in repetitionModel?.end() } // one thing at a time
        repetitionModel.ownDecks = ownDecks
        // A174 (D280): the band in "Säg i AirPods". Recordings and video sound are made and kept on the phone.
        #if LUMEN_TESTMODE
        // `-FakeVideoSound 1`: a pretend video (three seconds of silence) for the Simulator and Toby's tests.
        let bandVideo: any VideoSoundExtracting = PretendVideoSound.isRequested() ? PretendVideoSound() : AVVideoSoundExtractor()
        let bandRecorder: (any OwnRecording)? = PretendOwnRecorder.isRequested() ? PretendOwnRecorder() : nil
        #else
        let bandVideo: any VideoSoundExtracting = AVVideoSoundExtractor()
        let bandRecorder: (any OwnRecording)? = nil
        #endif
        let bandStore = SayBandStore()
        let band = SayBandModel(store: bandStore, recorder: bandRecorder, video: bandVideo)
        band.player = { [weak repetitionModel, weak bandStore] clips, howLong in
            guard let repetitionModel, let bandStore else { return .empty }
            return await repetitionModel.playBand(clips, id: bandStore.bandID, repeatMinutes: howLong.repeatMinutes,
                                                  untilStopped: howLong.isUntilStopped) { bandStore.url($0) }
        }
        band.playingPlace = { [weak repetitionModel] in repetitionModel?.playingBandClip }
        // A181 (D295): Siri and Genvägar steer what plays, the same way as the presses.
        BandRemote.current = .make(model: repetitionModel, band: band)
        band.endPlayback = { [weak repetitionModel] in repetitionModel?.end() } // one thing at a time
        band.costOf = { [weak repetitionModel] text, sound in await repetitionModel?.sayCost(text, sound: sound)?.cost }
        // D281: "Om en timme" waits in the player's own audio session, with silence playing and the countdown on
        // the Lock Screen, and begins by itself when the time comes.
        band.prepare = { [weak repetitionModel] clips in await repetitionModel?.prepareBand(clips) ?? .empty }
        band.startWait = { [weak repetitionSession] date, name, showsClock, over in
            repetitionSession?.waitToBegin(until: date, name: name, showsClock: showsClock, then: over)
        }
        band.cancelWait = { [weak repetitionSession] in repetitionSession?.cancelWait() }
        band.resumeWait = { [weak repetitionSession] in repetitionSession?.resumeWait() }
        band.isWaiting = { [weak repetitionSession] in repetitionSession?.isWaiting ?? false }
        band.isBusy = { [weak repetitionSession] in repetitionSession?.isActive ?? false }
        #if LUMEN_TESTMODE
        // D281: the hidden "om 2 minuter", for trying the wait on a phone; only with the test mode switched on.
        band.testMode = { [weak listening] in listening?.testMode?.isEnabled ?? false }
        #endif
        repetitionModel.band = band
        // The reminder a little after the time is the way back if iOS put the app to rest all the same.
        LumenNotifications.playSayLater = { [weak band] tapped in
            Task { await band?.reminderCame(tapped: tapped) }
        }
        if LumenNotifications.sayLaterTapped {
            LumenNotifications.sayLaterTapped = false
            Task { await band.reminderCame(tapped: true) }
        }
        // A plan from before the app was closed: its wait is taken up again, or it begins if its time has just come.
        Task { await band.cameBack() }
        #if LUMEN_TESTMODE
        // A171: a page that is always read the same, for the Simulator (no camera there) and Toby's tests.
        if PretendNoteReader.isRequested() { repetitionModel.noteReader = PretendNoteReader() }
        #endif
        // D340 (2): what "Spela i EarMind" in the share sheet handed over waits in the app group for the Säg field.
        repetitionModel.shareInbox = ShareInbox.shared()
        #if LUMEN_TESTMODE
        // The Simulator has no share sheet to test with: `-SharedText "…"` or `-SharedLink <address>` is a share
        // that waits when the app starts (Toby's tests, the pictures).
        if let pretend = PretendShare.inbox() { repetitionModel.shareInbox = pretend }
        #endif
        repetitionModel.lookForShared()
        repetitionModel.publishing = drillCloud as? DrillCloudClient // A83 (K49)
        // D340 (1): a text whose sound does not come is read by the phone's own voice, and when not even that can
        // be done one line is said in the ear. Only with the server's sound; the mock mode makes its own on the phone.
        if drillCloud != nil { repetitionModel.phoneFallback = SystemPhoneLine() }
        repetitionModel.help = mock ? MockHelp() as any HelpAnswering
            : HelpClient(config: .lumen, auth: auth, http: http) as any HelpAnswering // A92 (K57)
        (repetitionModel.help as? HelpClient)?.consent = aiConsent // D308 (D299)
        // A163 (D259): Komprimera; the phone's own model when the server cannot (D258). The mock mode has a pretend
        // shortener (no server, no model).
        let shortener: any TextShortening = mock ? MockTextShortener() : TextShortenClient(config: .lumen, auth: auth, http: http)
        (shortener as? TextShortenClient)?.consent = aiConsent // A183 (D299)
        repetitionModel.compressor = SayCompressor(server: shortener, phone: OnDeviceGrader.forThisLaunch().model)
        // A173 (D280, K126): "Skriv åt mig" and "Sammanfatta". The same server call as Komprimera; a pretend writer in
        // the mock mode.
        let texts: any TextWriting = mock ? MockTextWriter() : TextShortenClient(config: .lumen, auth: auth, http: http)
        (texts as? TextShortenClient)?.consent = aiConsent // A183 (D299)
        repetitionModel.aiConsent = aiConsent
        repetitionModel.writer = SayWriter(server: texts, phone: OnDeviceGrader.forThisLaunch().model)
        repetitionModel.ownCommands = listening.commands // D285: "Egna kommandon" under Mer is the same setting (D37)
        if let drillCloud { // A134 (D218, K94), A141 (K98): purchases, welcome credits and invitations
            let shop = CreditShop(front: AppStoreFront(), server: PurchaseClient(config: .lumen, auth: auth, http: http))
            shop.accountID = { await drillCloud.accountID() }
            shop.onWalletChanged = { [weak repetitionModel] in await repetitionModel?.refreshQuota() }
            repetitionModel.shop = shop
        }
        repetitionModel.stopListening = { [weak listening] in
            if listening?.isActiveSession == true { await listening?.endSession() }
        }
        listening.repetition = repetitionModel
        // A145 (Ke78, K101): Radera konto. The server first; then everything stops, the phone forgets the account,
        // and the app starts as new.
        let deletion = AccountDeletionModel(client: AccountClient(config: .lumen, auth: auth, http: http),
                                            wipe: { _ = LocalWipe.live().run() },
                                            stopEverything: { [weak listening, weak repetitionModel] in
            if listening?.isActiveSession == true { await listening?.endSession() }
            repetitionModel?.end()
            repetitionModel?.accountWiped() // D353: the share that waited and the unplayed texts, in the same step
        })
        listening.accountDeletion = deletion
        repetitionModel.watchForeground() // K87: back in the app, the sound that is missing is asked for again
        // A108 (D194): a tap on the practice reminder opens the latest exam on Start.
        LumenNotifications.openDrill = { [weak repetitionModel] id in repetitionModel?.openDrill = id }
        repetitionModel.reminders = LivePracticeReminders() // also in the mock mode, for Toby's T30
        // T24-M1 (D189): one list of exams. Provläge and Mina svar see every repetition exam, also after a restart.
        if let plans = listening.examPlans {
            plans.sync(with: drillStore.drills)
            drillStore.onChange = { [weak plans] drills in plans?.sync(with: drills) }
        }
        self.diagnostics = DiagnosticsModel(controller: controller)
        diagnostics.micComparison = MicComparisonModel(listening: listening)
        diagnostics.speechRecording = SpeechRecordingModel(listening: listening)
        diagnostics.studyRecording = StudyRecordingModel(listening: listening)
        listening.accountDeletion?.onDeleted = { [weak self] notice in self?.onRestart?(notice) }
        #if DEBUG
        if let shot = ScreenshotStage.requested { ScreenshotStage.seed(self, for: shot) } // A2: demo data, Simulator only
        testPresses = TestPresses(session: repetitionSession)
        #endif
    }

    /// Deangelo 2026-11-27 (a fast start): what can wait until the first screen is shown runs here, once: the clean-up
    /// of exam sound no exam uses (A103; only files from before the launch), the removal of old nights (A49), and the
    /// launch's time to the first screen in Diagnostik.
    func startAfterFirstFrame() {
        guard !startedAfterFirstFrame else { return }
        startedAfterFirstFrame = true
        if LaunchTiming.firstScreenShown(), let ms = LaunchTiming.firstScreenMs {
            sessionController.log(LaunchTiming.line(ms))
        }
        cloudDrillAudio?.removeUnused(olderThan: LaunchTiming.processStart)
        listening.sleep.store.removeOld()
    }
}
