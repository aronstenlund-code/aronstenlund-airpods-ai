import AuthenticationServices
import SwiftUI

/// Language, activation, voice and speed (items 2, 3, 5). Presented as a sheet from the Listening screen.
struct SettingsView: View {
    @Bindable var model: ListeningModel
    var diagnostics: DiagnosticsModel?
    @Environment(AppearanceSettings.self) private var appearance
    @AppStorage("debug.latencyOverlay") private var showsLatencyOverlay = false
    /// A13.1: the technical settings are folded away; the choice is remembered.
    @AppStorage("settings.showsAdvanced") private var showsAdvanced = false
    /// Deangelo 2026-11-27: the credits row opens the credits sheet.
    @State private var showsCredits = false
    /// A84 (D151, D152): the repetition's tempo, on the phone, no new calls.
    @AppStorage(RepetitionModel.tempoKey) private var repetitionTempo: Double = 1
    /// A89 (D162): the long answers' length, only here.
    @AppStorage(RepetitionModel.longAnswerLengthKey) private var longAnswerLength = DrillSettings.Length.normal.rawValue
    /// A76 (Ke46 T2): the sheet before the test mode is switched on.
    @State private var isConfirmingTestMode = false
    /// A19 (K17): the study plan's reminders; Aron wants them, and they can be turned off.
    @AppStorage(LumenNotifications.enabledKey) private var studyReminders = true
    /// A38: the reminder's time, minutes after midnight.
    @AppStorage(LumenNotifications.timeKey) private var reminderMinutes = LumenNotifications.planHour * 60
    /// D360 (Kelly 10a): the reading voice, the same choice as the Säg field's "Röst" (one stored value).
    @AppStorage(SayText.voiceKey) private var readingVoice = ""
    @AppStorage(SayText.mixKey) private var readingMixVoices = false
    @State private var showsReadingVoices = false

    /// A13.1: what a student changes first, at the top; the technical parts folded under "Avancerat"; licences and
    /// technical explanations in "Om appen". Nothing is removed.
    /// The time as a date today, for the picker; a change reschedules the reminders.
    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: Date()) ?? Date()
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            reminderMinutes = (parts.hour ?? 16) * 60 + (parts.minute ?? 0)
            Task { await model.refreshStudyPlan() }
        }
    }

    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @Environment(AppLanguageSettings.self) private var appLanguage: AppLanguageSettings?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Kelly §22 (3): the screenshot scene settingsMoreModes opens Inställningar at "Fler lägen (beta)".
    static let moreModesAnchor = "settings.moreModes"
    static let startsAtMoreModesKey = "settings.startsAtMoreModes"
    /// 1.1 nästa, point 40: and settingsAdvanced at Avancerat, folded out.
    static let advancedAnchor = "settings.advancedRow"
    static let startsAtAdvancedKey = "settings.startsAtAdvanced"

    var body: some View {
        ScrollViewReader { proxy in
            form.onAppear {
                let anchor: String
                if UserDefaults.standard.bool(forKey: Self.startsAtMoreModesKey) {
                    anchor = Self.moreModesAnchor
                } else if UserDefaults.standard.bool(forKey: Self.startsAtAdvancedKey) {
                    anchor = Self.advancedAnchor
                } else {
                    return
                }
                Task { @MainActor in proxy.scrollTo(anchor, anchor: .top) }
            }
        }
    }

    private var form: some View {
        Form {
            // D360 (Kelly's genomgang-1-1.md 10a): the reading first – its voice and speed – then credits, reminders,
            // history and what must always be found; the listening modes' rows (activation words, "Läs upp svaren",
            // the answers' voice) under "Fler lägen (beta)" at the very end. Nothing removed, nothing behaves anew.
            appLanguageSection // D253: first, so it is found whatever language the app is showing
            readingSection
            creditsSection
            remindersSection
            Section {
                NavigationLink { HistoryView(store: model.history, listening: model) } label: { SettingsRowLabel(row: .history) }
                    .accessibilityIdentifier("settings.history") // T3 (Toby): a row is found by this, whatever the language
                NavigationLink {
                    ConsentView(mode: .review(grantedAt: model.consent.record?.grantedAt) {
                        model.isShowingSettings = false
                        Task { await model.withdrawConsent() }
                    })
                } label: {
                    SettingsRowLabel(row: .privacy)
                }
                .accessibilityIdentifier("settings.privacy")
            }
            if let deletion = model.accountDeletion {
                AccountSection(model: deletion) // A145 (Ke78, K101)
            }
            Section {
                if let repetition = model.repetition, repetition.help != nil {
                    // A92 (D166): the help AI; "Öppna Inställningar" in an answer is where the user already is.
                    NavigationLink { HelpChatView(model: repetition) } label: { SettingsRowLabel(row: .help) }
                }
                NavigationLink { FeedbackView(model: model) } label: { SettingsRowLabel(row: .feedback) }
                    .accessibilityIdentifier("settings.feedback") // T3 (Toby): a row is found by this, whatever the language
                NavigationLink { AboutView() } label: { SettingsRowLabel(row: .about) }
                    .accessibilityIdentifier("settings.about") // T3 (Toby): a row is found by this, whatever the language
            }
            // Avancerat
            Section {
                Button {
                    withAnimation { showsAdvanced.toggle() }
                } label: {
                    HStack {
                        Text("Avancerat").foregroundStyle(LumenColor.ink)
                        Spacer()
                        Image(systemName: showsAdvanced ? "chevron.up" : "chevron.down").foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("settings.advanced")
                .id(Self.advancedAnchor)
            } footer: {
                Text("Svarslängd, röstkommandon, minne, utseende, mikrofon och taligenkänning.")
            }
            if showsAdvanced {
                answerSection
                Section {
                    NavigationLink {
                        VoiceCommandsView(store: model.phrases, music: model.music, voice: model.speaker.settings, tips: model.tips)
                    } label: {
                        SettingsRowLabel(row: .voiceCommands)
                    }
                    .accessibilityIdentifier("settings.voiceCommands") // T3 (Toby): a row is found by this, whatever the language
                    NavigationLink {
                        MemoryView(store: model.memory, commands: model.commands, preferences: model.preferences, paces: model.paces)
                    } label: {
                        SettingsRowLabel(row: .memory)
                    }
                    .accessibilityIdentifier("settings.memory") // T3 (Toby): a row is found by this, whatever the language
                    if model.canSaveNote {
                        Button("Spara samtalet som anteckning") { model.saveNote() }
                    }
                    NavigationLink { NotesView(store: model.notes) } label: { SettingsRowLabel(row: .notes) }
                        .accessibilityIdentifier("settings.notes") // T3 (Toby): a row is found by this, whatever the language
                    if let cards = model.studyCards {
                        NavigationLink { StudyCardsView(store: cards) } label: { SettingsRowLabel(row: .studyCards) }
                            .accessibilityIdentifier("settings.studyCards") // T3 (Toby): a row is found by this, whatever the language
                    }
                    NavigationLink { PrepView(store: model.prep, goals: model.goals, model: model) } label: { SettingsRowLabel(row: .preparations) }
                        .accessibilityIdentifier("settings.preparations") // T3 (Toby): a row is found by this, whatever the language
                    NavigationLink { CommandsView(store: model.commands) } label: { SettingsRowLabel(row: .customCommands) }
                        .accessibilityIdentifier("settings.customCommands") // T3 (Toby): a row is found by this, whatever the language
                    Button {
                        model.isShowingSettings = false
                        model.isShowingExamSetup = true
                    } label: {
                        SettingsRowLabel(row: .practiceQuestions)
                    }
                    .foregroundStyle(LumenColor.ink)
                }
                appearanceSection
                languageSection
                myAnswersSection
                testModeSection
                #if LUMEN_TESTMODE
                spotifySection // Ke91: a pilot for testers (A59); not in the App Store build
                #endif
                if model.repetition != nil {
                    Section { // A89 (D162)
                        Picker("Längd på långa svar", selection: $longAnswerLength) {
                            ForEach(DrillSettings.Length.allCases, id: \.self) { Text($0.label).tag($0.rawValue) }
                        }
                        .font(.body) // A87
                    } footer: {
                        Text("Gäller nya prov. Varje fråga får alltid ett kort och ett långt svar. Normal är cirka 90 ord.")
                    }
                }
                microphoneSection
                activationSection
                recognitionSection
                studySection
                if let speakers = model.speakers {
                    VoiceProfileSection(model: model, speakers: speakers)
                }
                // A188 (D319 point 1): the raw transcript and the raw errors are for us and our testers (Debug and
                // Beta). The App Store build has only the lines a person can read; ios-build.yml checks its binary.
                #if LUMEN_TESTMODE
                if TestModeBuild.showsTesterRows {
                    Section("Diagnostik") {
                        NavigationLink("Rå transkription och svar") { RawTranscriptView(model: model) }
                            .accessibilityIdentifier("settings.rawTranscript") // T3 (Toby): a row is found by this, whatever the language
                        if let diagnostics {
                            NavigationLink("Diagnostik") { DiagnosticsView(model: diagnostics) }
                                .accessibilityIdentifier("settings.diagnostics") // T3 (Toby): a row is found by this, whatever the language
                        }
                    }
                }
                #endif
            }
            moreModesSections // D360: the listening modes' rows, at the very end
            #if DEBUG
            Section("Debug") {
                Toggle("Mock answers (debug, no network)", isOn: $model.useMockAnswers)
                Toggle("Latency overlay", isOn: $showsLatencyOverlay)
                if let latest = model.latency.latest {
                    Text(verbatim: "Last answer: \(latest.summary)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            #endif
            Section { // A123: which build this is, in small type at the very end
                Text(verbatim: BuildInfo.line)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowBackground(Color.clear)
                    .textSelection(.enabled)
            }
        }
        .lumenForm() // D86: the new look, no capitals over headings
        // Toby D360 (51370095016): on the Section, a section with two rows, the sheet was given to each row and the
        // two fought (Inställningar closed, or the sheet came and went). On the list it is one sheet.
        .sheet(isPresented: $showsReadingVoices) {
            if let repetition = model.repetition {
                SayVoicesSheet(model: repetition, chosen: $readingVoice, mix: $readingMixVoices)
            }
        }
        .task { await model.repetition?.loadSayVoices() }
        .navigationTitle("Inställningar")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.voices.refreshIfNeeded() }
        .task { await model.spotifyConnection?.refresh() } // A59: is Spotify available, is it connected
    }

    /// D360 (Kelly 10a): the reading's voice and speed first. The voice opens the Säg field's own voice sheet (the
    /// same stored choice); the speed is the picker that stood under Avancerat as "Tempo i proven" (the same value
    /// as the field's "Hastighet", A84).
    @ViewBuilder
    private var readingSection: some View {
        if let repetition = model.repetition {
            Section {
                Button {
                    showsReadingVoices = true
                } label: {
                    // Kelly §22 (1): the value and the arrow, as the other rows that open something.
                    LabelOverValue {
                        Text(String(localized: "Röst för uppläsning"))
                    } value: {
                        HStack {
                            Text(verbatim: repetition.sayVoiceName(readingVoice) ?? repetition.sayDefaultVoice
                                 ?? String(localized: "Standard"))
                                .foregroundStyle(.secondary)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .foregroundStyle(LumenColor.ink)
                .accessibilityIdentifier("settings.readingVoice")
                Picker(SayStartText.speedTitle, selection: $repetitionTempo) {
                    ForEach(RepetitionModel.tempos, id: \.self) { Text(RepetitionModel.tempoLabel($0)).tag($0) }
                }
                .font(.body) // A87: the repetition's settings in the system's text style, as its screens
                .accessibilityIdentifier("settings.readingSpeed")
            } footer: { // Kelly 2026-12-09: "Starta prov" read as a button
                Text(repetitionTempo < RepetitionPlayer.lowestVoiceRate
                     ? "Rösten läser så långsamt den kan, och resten blir pauser."
                     : "Hur fort EarMind läser upp. Gäller nästa uppspelning.") // Kelly §22: what plays next reads it
            }
        }
    }

    /// A110 (D198): one section "Påminnelser": the repetition flow's reminder (A109, D194, Angela Fable) and the study
    /// plan's older one after it. D360: out from under Avancerat, after the credits.
    @ViewBuilder
    private var remindersSection: some View {
        if let repetition = model.repetition {
            // Kelly §22 (2): the study plan's reminder belongs to the listening modes, so it is under "Fler lägen (beta)".
            PracticeReminderSection(model: repetition)
        } else {
            Section {
                studyReminderRows(merged: false)
            } header: {
                Text("Påminnelser")
            } footer: {
                Text("En gång om dagen: dagar kvar till provet och 5 snabba frågor. Ingen påminnelse de dagar du redan har övat.")
            }
        }
    }

    /// D360 (Kelly 10a): what only the listening modes use, at the end under one heading.
    @ViewBuilder
    private var moreModesSections: some View {
        activationWordsSection
        voiceSection
        if model.repetition != nil { // without the repetition flow it is still in Påminnelser
            Section {
                studyReminderRows(merged: false)
            } header: {
                Text("Studieplan")
            } footer: {
                Text("En gång om dagen: dagar kvar till provet och 5 snabba frågor. Ingen påminnelse de dagar du redan har övat.")
            }
        }
    }

    /// Deangelo 2026-11-27 (A162, Kelly Ke93's layout): the activation words, with what they do. D360: the first
    /// section under "Fler lägen (beta)", which is its heading.
    private var activationWordsSection: some View {
        Section {
            Text(verbatim: SettingsRow.activationWords.title)
                .id(Self.moreModesAnchor)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ActivationWordsField(settings: model.activation.settings)
        } header: {
            Text("Fler lägen (beta)")
        } footer: {
            Text(verbatim: SettingsRow.activationWords.detail + " " + String(localized: "Ett tomt fält stänger av det."))
        }
    }

    /// Deangelo 2026-11-27: the credits, with what is left; the row opens the same sheet as Start's capsule.
    @ViewBuilder
    private var creditsSection: some View {
        if let repetition = model.repetition {
            Section {
                Button {
                    showsCredits = true
                } label: {
                    SettingsRowLabel(row: .credits, value: repetition.quota.map { CreditsText.capsule($0) })
                }
                .foregroundStyle(LumenColor.ink)
                .accessibilityIdentifier("settings.credits")
            }
            .sheet(isPresented: $showsCredits) { CreditsSheet(model: repetition) }
        }
    }

    /// D86: light, dark or as the iPhone; handwriting for the user's questions.
    /// A19/A38: the study plan's reminder (the listening modes). `merged` (A110): it shares the section with the
    /// repetition flow's reminder, so the rows say which one they are.
    @ViewBuilder
    private func studyReminderRows(merged: Bool) -> some View {
        Toggle(isOn: $studyReminders) {
            if merged {
                VStack(alignment: .leading, spacing: 2) {
                    // Kelly (Ke65 §14, after D198)
                    Text("Studieplan i Fler lägen")
                    Text("Dagar kvar till provet och 5 snabba frågor").font(.subheadline).foregroundStyle(.secondary)
                }
            } else {
                Text("Påminn mig varje dag")
            }
        }
        .onChange(of: studyReminders) { _, on in Task { await model.refreshStudyPlan(askForReminders: on) } }
        if studyReminders {
            DatePicker("Tid", selection: reminderTime, displayedComponents: .hourAndMinute)
        }
    }

    private var appearanceSection: some View {
        @Bindable var appearance = appearance
        return Section {
            Picker("Utseende", selection: $appearance.appearance) {
                ForEach(AppearanceSettings.Appearance.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        } header: {
            Text("Utseende")
        } footer: {
            Text("Som standard följer EarMind iPhonens ljusa eller mörka läge.")
        }
    }

    /// D253 (Aron): the app starts in English; Svenska is one tap here. The names are the languages' own, and the
    /// change shows at once (`AppRoot` builds the screens again). The server gets the same choice as `lang`.
    @ViewBuilder private var appLanguageSection: some View {
        if let appLanguage {
            Section {
                let picker = Picker("Språk", selection: Binding(get: { appLanguage.language }, set: { appLanguage.choose($0) })) {
                    ForEach(AppLanguage.allCases) { Text(verbatim: $0.nativeName).tag($0) }
                }
                .accessibilityIdentifier("settings.appLanguage")
                // Kelly 2026-12-09: the two segments do not grow with the largest text sizes. The menu row did, but its
                // words were cut on the SE (Fable's audit 2026-12-31): the two languages stand as two rows there, the
                // chosen one with a tick, and the section's heading says "Språk".
                if dynamicTypeSize.isAccessibilitySize {
                    picker.pickerStyle(.inline).labelsHidden()
                } else {
                    picker.pickerStyle(.segmented)
                }
            } header: {
                Text(verbatim: SettingsRow.language.title)
            } footer: {
                Text(verbatim: SettingsRow.language.detail)
            }
        }
    }

    /// The language that is listened for (the speech recognition), which can be another than the texts'.
    private var languageSection: some View {
        Section("Språk du pratar") {
            Picker("Språk du pratar", selection: languageBinding) {
                ForEach(TranscriptionLanguage.allCases) { language in
                    Text(language.nativeName).tag(language)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    /// A13.1: Scribe, the local voice detector and the wearer focus (Avancerat).
    private var recognitionSection: some View {
        Section("Taligenkänning") {
            Toggle("Cloud speech recognition (ElevenLabs)", isOn: cloudBinding)
            if model.transcription.cloudFailure != nil {
                // A42 (Deangelo G4). The reason is ours and in the log; the line says what happens.
                Text("Använder iPhonens taligenkänning just nu.")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
            Text("On: audio goes to ElevenLabs for the best recognition. Off: everything stays on this iPhone, with weaker recognition.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if model.transcription.settings?.useCloud == true {
                Toggle("Skicka bara tal, inte tystnad", isOn: vadBinding)
                Text(vadStatusText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Toggle("Bara min röst i Provläge och Standardläge", isOn: focusBinding)
                Text("Andra som pratar i rummet hörs svagare i AirPods. Deras tal skickas inte, så din fråga blir klar när du tystnar.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func pauseBinding(_ target: ConversationMode) -> Binding<Double> {
        Binding(get: { model.modeSettings.pause(for: target) },
                set: { model.setPause($0, for: target) })
    }

    static func modeName(_ mode: ConversationMode) -> String {
        switch mode {
        case .standard: String(localized: "Standardläge") // A37
        case .prov: "Provläge"
        case .interview: String(localized: "Intervju")
        case .social: String(localized: "Socialt")
        case .rizz: String(localized: "Rizz")
        }
    }

    /// A76 (D140): "Testläge: skicka ljud för felsökning". Off unless switched on (or a test account, K43).
    @ViewBuilder
    private var testModeSection: some View {
        if let testMode = model.testMode {
            @Bindable var settings = testMode
            Section {
                // Ke46 T2: on only after the sheet; off at once.
                Toggle("Testläge: skicka ljud för felsökning", isOn: Binding(
                    get: { settings.isEnabled },
                    set: { on in
                        if on { isConfirmingTestMode = true } else {
                            settings.isEnabled = false
                            Task { await model.testModeSwitched() }
                        }
                    }))
                    .tint(LumenColor.test)
                    .sheet(isPresented: $isConfirmingTestMode) {
                        TestModeSheet {
                            isConfirmingTestMode = false
                            settings.isEnabled = true
                            Task { await model.testModeSwitched() }
                        } onCancel: {
                            isConfirmingTestMode = false
                        }
                    }
            } header: {
                Text("Testläge")
            } footer: {
                Text(settings.isEnabled && settings.serverRefused
                     ? String(localized: "Servern tar inte emot testljud från det här kontot ännu. Inget ljud sparas eller skickas.")
                     : settings.isEnabled
                     ? TestModeSettings.soundNote + String(localized: " Brickan visar ”Testläge · ljud skickas” så länge ljud skickas.")
                     : String(localized: "Av. Slå bara på det om du testar EarMind åt oss: då skickas allt ljud medan EarMind lyssnar, så att vi kan höra om frågan urskildes rätt."))
            }
        }
    }

    /// A59 (K36): Spotify control through the server, only when the server has Spotify's keys (or it is connected).
    /// A pilot: Premium, at most 5 accounts Aron adds (docs/AGENT.md).
    @ViewBuilder
    private var spotifySection: some View {
        if let spotify = model.spotifyConnection, spotify.isAvailable || spotify.isConnected {
            Section {
                if spotify.isConnected {
                    HStack {
                        Text("Spotify")
                        Spacer()
                        Text(spotify.hasPremium == false ? "Kräver Premium" : "Kopplat").foregroundStyle(LumenColor.muted)
                    }
                    Button("Koppla bort Spotify", role: .destructive) { Task { await spotify.disconnect() } }
                } else {
                    Button("Koppla Spotify") { Task { await connectSpotify(spotify) } }
                }
                if let notice = spotify.notice {
                    Text(notice).foregroundStyle(LumenColor.muted)
                }
            } header: {
                Text("Spotify (för testare)")
            } footer: {
                Text("Kräver Spotify Premium. Då kan du säga ”EarMind, spela spellistan Plugg”, ”pausa” eller ”nästa”. Spotify måste ha varit öppet på telefonen.")
            }
        }
    }

    private func connectSpotify(_ spotify: SpotifyConnection) async {
        guard let url = await spotify.connectURL() else { return }
        do {
            let callback = try await webAuthenticationSession.authenticate(using: url, callbackURLScheme: "lumen")
            await spotify.finish(callback)
        } catch {
            await spotify.refresh() // cancelled: nothing changed
        }
    }

    /// A53 (D126, Kelly Ke30): "Säg mina svar" on or off, and the list. Off: Lumen answers itself; nothing is deleted.
    @ViewBuilder
    private var myAnswersSection: some View {
        if let myAnswers = model.myAnswers {
            @Bindable var store = myAnswers
            Section {
                Toggle("Säg mina svar", isOn: $store.isEnabled)
                Button {
                    model.isShowingSettings = false
                    // After Inställningar has closed: a sheet cannot open while another is closing.
                    Task {
                        try? await Task.sleep(for: .milliseconds(600))
                        model.showingMyAnswers = MyAnswersRoute(examID: model.examPlans?.nearest()?.id)
                    }
                } label: {
                    HStack {
                        Text("Mina svar").foregroundStyle(LumenColor.ink)
                        Spacer()
                        Text("\(store.answers.count) sparade").foregroundStyle(LumenColor.muted)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(LumenColor.muted)
                    }
                }
            } header: {
                Text("Mina svar")
            } footer: {
                Text("När en fråga du har sparat kommer i Provläget säger EarMind ditt svar, ordagrant. Av betyder att EarMind svarar själv; inget raderas.")
            }
        }
    }

    /// D83: the Provläge profile, the same answers as the first-start questions.
    @ViewBuilder
    private var studyProfileSection: some View {
        @Bindable var store = model.studyProfile
        Section {
            // A42 (Deangelo G2): the exam itself (subject, date, grade) is only on Start's exam card; here the way
            // Lumen quizzes and explains.
            Picker("Kontrollfrågor", selection: $store.profile.checkQuestions) {
                Text("Automatiskt").tag(nil as StudyProfile.CheckQuestions?)
                ForEach(StudyProfile.CheckQuestions.allCases, id: \.self) { Text(StudyProfile.checkName($0)).tag(StudyProfile.CheckQuestions?.some($0)) }
            }
            Picker("Förklaringar", selection: $store.profile.explanations) {
                Text("Automatiskt").tag(nil as StudyProfile.Explanations?)
                ForEach(StudyProfile.Explanations.allCases, id: \.self) { Text(StudyProfile.explanationName($0)).tag(StudyProfile.Explanations?.some($0)) }
            }
            Button("Spara i minnet") { model.studyProfileChanged() }
        } header: {
            Text("Förhör och förklaringar")
        } footer: {
            Text(String(localized: "Provet, datumet och årskursen ändrar du på provkortet på Start. ") + (model.headMotion.isAvailable
                 ? String(localized: "Ja–nej-frågor kan besvaras med en nick eller en skakning med huvudet.")
                 : String(localized: "Dina AirPods stöder inte huvudrörelser just nu: svara på ja–nej-frågor med rösten.")))
        }
    }

    /// A10: the wearer focus in front of Scribe.
    private var focusBinding: Binding<Bool> {
        Binding(get: { model.transcription.settings?.focusOnWearer ?? false },
                set: { newValue in Task { await model.transcription.setFocusOnWearer(newValue) } })
    }

    private var vadBinding: Binding<Bool> {
        Binding(get: { model.transcription.settings?.useLocalVAD ?? false },
                set: { newValue in Task { await model.transcription.setUseLocalVAD(newValue) } })
    }

    /// D78: what the local detector is doing, including the one-time model download.
    private var vadStatusText: String {
        switch model.transcription.vad?.status {
        case .loading: String(localized: "Hämtar röstdetektorn (några MB, en gång)…")
        case .ready: String(localized: "Bara tal skickas till ElevenLabs; tystnad och brus stannar på telefonen.")
        case .unavailable: String(localized: "Röstdetektorn kunde inte laddas. Allt ljud går till ElevenLabs.")
        case .idle, nil: String(localized: "Laddas när du börjar lyssna.")
        }
    }

    private var cloudBinding: Binding<Bool> {
        Binding(get: { model.transcription.settings?.useCloud ?? false },
                set: { newValue in Task { await model.transcription.setUseCloud(newValue) } })
    }

    private var languageBinding: Binding<TranscriptionLanguage> {
        Binding(get: { model.transcription.language.selected },
                set: { newValue in Task { await model.transcription.setLanguage(newValue) } })
    }

    private var microphoneSection: some View {
        Section("Microphone") {
            ForEach(ConversationMode.allCases) { mode in
                Picker(modeTitle(mode), selection: microphoneBinding(for: mode)) {
                    Text("AirPods").tag(MicrophoneSource.airPods)
                    Text("iPhone").tag(MicrophoneSource.iPhone)
                }
            }
            Text("AirPods hear your own voice best, but answers play in call quality. iPhone hears other people better and keeps music quality in the AirPods; put it on the table.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Toggle("Ekoreducering i iPhonens högtalare", isOn: echoBinding)
            Toggle("Pausa när AirPods kopplas bort", isOn: Binding(get: { model.microphone.pauseWhenAirPodsLost },
                                                                  set: { model.microphone.pauseWhenAirPodsLost = $0 }))
            Text("Av: EarMind lyssnar vidare och svaren hörs i telefonens högtalare.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("När ljudet går ut i iPhonens egen högtalare hör mikrofonen annars EarMind. Med AirPods eller hörlurar används den aldrig, så mikrofonen behåller sin kvalitet.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var echoBinding: Binding<Bool> {
        Binding(get: { model.microphone.echoCancellation },
                set: { newValue in
                    model.microphone.echoCancellation = newValue
                    Task { await model.echoCancellationChanged() }
                })
    }

    private func modeTitle(_ mode: ConversationMode) -> LocalizedStringKey {
        switch mode {
        case .standard: "Questions"
        case .prov: "Provläge"
        case .interview: "Intervjuläge"
        case .rizz: "Rizzläge"
        case .social: "Socialt läge"
        }
    }

    private func microphoneBinding(for mode: ConversationMode) -> Binding<MicrophoneSource> {
        Binding(get: { model.microphone.source(for: mode) },
                set: { model.microphone.setSource($0, for: mode) })
    }

    @ViewBuilder
    private var activationSection: some View {
        @Bindable var settings = model.activation.settings
        Section("How easily EarMind answers") { // Kelly 2026-12-09: the heading says what is set
            Picker("Sensitivity", selection: $settings.sensitivity) {
                Text("Low").tag(GateSensitivity.low)
                Text("Medium").tag(GateSensitivity.medium)
                Text("High").tag(GateSensitivity.high)
            }
            Text("Every mode is hands-free: EarMind listens for questions in the room. Higher sensitivity answers more, and more often by mistake. The text field is the fallback.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var answerSection: some View {
        @Bindable var answer = model.answers.settings
        Section("Svarslängd") {
            Picker("Answer length", selection: $answer.length) {
                Text("Short").tag(AnswerLength.short)
                Text("Adaptive").tag(AnswerLength.adaptive)
                Text("Detailed").tag(AnswerLength.long)
            }
            .pickerStyle(.segmented)
            Text("Adaptive: one or two sentences for a fact, a developed spoken answer for a topic to understand.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var studySection: some View {
        @Bindable var study = model.study.settings
        Section {
            ForEach(ConversationMode.allCases) { target in
                SettingsSliderRow(value: String(format: "%.1f s", model.modeSettings.pause(for: target)), valueWidth: 44) {
                    Text(Self.modeName(target))
                } slider: {
                    Slider(value: pauseBinding(target), in: ModeSettings.pauseRange, step: 0.1)
                }
            }
        } header: {
            Text("Paus innan EarMind svarar")
        } footer: {
            Text("Hur länge du ska vara tyst innan svaret läses upp. EarMind börjar arbeta på svaret redan när meningen är hörd, så kortare paus ger snabbare svar men fler avbrutna försök.")
        }
        Section("Provläge") {
            Stepper(value: $study.autoEndMinutes, in: 0...60) {
                if study.autoEndMinutes == 0 {
                    Text("Auto-end after silence: never")
                } else {
                    Text("Auto-end after \(study.autoEndMinutes) min of silence")
                }
            }
            Text("Hands-free: speak, pause, get a tutor-style answer, continue. Talking while it speaks interrupts it.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        studyProfileSection
        @Bindable var modes = model.modeSettings
        Section("Rizzläge and Socialt läge") {
            SettingsSliderRow(value: String(localized: "\(Int(modes.speakerThresholdDBFS)) dB"), valueWidth: 52) {
                Text("Your voice is louder than")
            } slider: {
                Slider(value: $modes.speakerThresholdDBFS, in: -60 ... -10, step: 1)
            }
            Text("EarMind tells you from the other person by input level.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        Section {
            ForEach([ConversationMode.social, .rizz]) { mode in
                VStack(alignment: .leading, spacing: 6) {
                    Text(mode == .rizz ? "Rizzläge" : "Socialt läge")
                        .font(.subheadline.weight(.semibold))
                    if let calibration = modes.calibration(for: mode) {
                        Text(calibration)
                            .font(.footnote)
                            .textSelection(.enabled)
                        Button("Återställ", role: .destructive) {
                            modes.resetCalibration(for: mode)
                        }
                        .font(.footnote)
                    } else {
                        Text("Inget ännu")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text("Kalibrering")
        } footer: {
            Text("Under en session: säg \"\(WakeWord.shown), lite mindre kaxig\" eller \"\(WakeWord.shown), mer skämt\". EarMind kommer ihåg det här på telefonen och skickar det med varje förslag. \"\(WakeWord.shown), ge mig tre\" ger fler förslag en gång.")
        }
    }

    @ViewBuilder
    private var voiceSection: some View {
        @Bindable var voice = model.speaker.settings
        Section {
            Toggle("Läs upp svaren", isOn: $voice.speakAnswers)
            if !voice.speakAnswers {
                Text("Tyst läge: svaren visas men läses inte upp.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            // A26 R5 (Kelly): the voice page describes the voices, with ▶ on each row and the speed in three steps.
            NavigationLink {
                VoicePageView(model: model)
            } label: {
                LabeledContent("Röst", value: VoiceDescription.words(for: voice.voice,
                                                                      described: model.voices.descriptions[voice.voice.voiceID]).title)
            }
            if let notice = model.speaker.notice {
                Text(notice).font(.footnote).foregroundStyle(.orange)
            }
        } header: {
            Text("Röst för svaren") // D360: the answers' voice, under Fler lägen (beta); the reading's has its own row
        } footer: {
            Text(verbatim: SettingsRow.voice.detail)
        }
    }
}

/// A23 (Deangelo): the voice speed in words. The stored rate stays a number (0.5…2.0); A20's learned pace multiplies it.
enum SpeedChoice: CaseIterable, Hashable {
    case slow, normal, fast

    var title: String {
        switch self {
        case .slow: String(localized: "Lugn")
        case .normal: String(localized: "Normal")
        case .fast: String(localized: "Snabb")
        }
    }

    var rate: Float {
        switch self {
        case .slow: 0.85
        case .normal: 1.0
        case .fast: 1.2
        }
    }

    static func nearest(to rate: Float) -> SpeedChoice {
        allCases.min { abs($0.rate - rate) < abs($1.rate - rate) } ?? .normal
    }
}
