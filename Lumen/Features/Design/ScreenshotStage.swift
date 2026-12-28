#if DEBUG
import SwiftUI

/// A2: one screen with demo data, for the Simulator screenshots (`.github/workflows/screenshots.yml`). Debug builds
/// only, never in Release. Started with the launch argument `-LumenScreenshot <name>`; no microphone, no network.
struct ScreenshotStage: View {
    let name: String
    let container: AppContainer

    /// A148: Radera konto without a server (nothing is deleted in a screenshot).
    static func stagedDeletion(_ name: String) -> AccountDeletionModel {
        let model = AccountDeletionModel(client: StagedDeleter(), wipe: {}, stopEverything: {})
        switch name {
        case "accountDeleting": model.stage(.deleting)
        case "accountDeleteFailed": model.stage(.failed(AccountDeletionModel.line(.offline)))
        default: break
        }
        return model
    }

    private final class StagedDeleter: AccountDeleting {
        func deleteAccount() async -> Result<AccountDeletionReply, AccountDeletionFailure> { .failure(.offline) }
    }

    static var requested: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-LumenScreenshot"), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    /// Demo exams, a profile, a practice item and two answered questions. Called once, before the first frame.
    static func seed(_ container: AppContainer, for name: String) {
        let model = container.listening
        if name == "empty" {
            for plan in model.examPlans?.plans ?? [] { model.examPlans?.delete(plan.id) } // left by an earlier screen
            return
        }
        guard name != "intro" else { return }
        // A79–A81 (Kelly Ke49 §7): the repetition mode's scenes (the mock mode, see AppContainer).
        if RepetitionDemo.scenes.contains(name), let repetition = model.repetition { RepetitionDemo.seed(repetition, for: name) }
        // A166 (Kelly, bild 8 "Say your words"): the activation words stay in the settings, so every other scene
        // starts without the picture's words.
        let pictureWords = [ActivationDemo.words(.sv), ActivationDemo.words(.en)]
        if name != "listeningActivation", pictureWords.contains(model.activation.settings.phrase) {
            model.activation.settings.setPhrase("")
        }
        // Historik (Deangelo 2026-11-27): a day of answers and one from yesterday, in the app's language.
        if name.hasPrefix("history") {
            model.history.deleteAll()
            for entry in HistoryDemo.entries(AppLanguage.current) { model.history.record(entry) }
            return
        }
        // Deangelo 2026-11-27 04:10: Inställningar as it opens, and with Avancerat open.
        if name == "settings" || name == "settingsAdvanced" || name == "settingsMoreModes" {
            UserDefaults.standard.set(name == "settingsAdvanced", forKey: "settings.showsAdvanced")
            UserDefaults.standard.set(name == "settingsMoreModes", forKey: SettingsView.startsAtMoreModesKey) // Kelly §22
            UserDefaults.standard.set(name == "settingsAdvanced", forKey: SettingsView.startsAtAdvancedKey) // point 40
        }
        // Deangelo 2026-11-27: Lyssnar when something is not as it should be, one line each, and the AirPods card.
        if let condition = ConditionDemo.scenes[name] {
            model.screenshotShows = .standard
            model.screenshotCondition = condition
            return
        }
        if name == "airPodsLostPaused" { return } // the card is set when the screen appears
        // A166: Lyssnar as a new user meets it, right after the consent and the microphone: listening, nothing asked.
        if name == "firstListening" {
            model.screenshotShows = .standard
            return
        }
        // A30: Lyssnar while listening in Provläge, before the first frame (the stage is not observed).
        switch name {
        case "listeningActivation":
            // Lyssnar in Standardläget, the words filled in, and a question with its answer in the app's language.
            let language = AppLanguage.current
            model.screenshotShows = .standard
            model.activation.settings.setPhrase(ActivationDemo.words(language))
            let turn = ActivationDemo.turn(language)
            model.receiveAnswer(question: turn.question, answer: turn.answer, source: "cloud")
        case "listeningProv": model.screenshotShows = .prov
        case "addExamFirst": model.screenshotShows = .standard // A46: "Säg till exempel", not "Startar …"
        case "practice": model.stagePracticeForScreenshot(PracticeDemo.run, result: nil)
        case "practiceResult": model.stagePracticeForScreenshot(nil, result: PracticeDemo.result)
        case "listeningTest", "homeTest":
            // A76 (Kelly Ke48): the test mode on the picture, in its own defaults so no later screen has it.
            let settings = TestModeSettings(defaults: UserDefaults(suiteName: "screenshot-testmode") ?? .standard)
            settings.isEnabled = true
            model.testMode = settings
            model.stageTestModeForScreenshot()
        default: break
        }
        let today = Calendar.current.startOfDay(for: Date())
        func day(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: today) ?? today }
        // Kelly Ke93 (5): the demo in the app's language, as in `listeningActivation`.
        let english = AppLanguage.current == .en
        // The simulator keeps the plans between launches: the language of this launch decides them.
        if model.examPlans?.plans.contains(where: { $0.subject == (english ? "Biology" : "Biologi") }) != true {
            for plan in model.examPlans?.plans ?? [] { model.examPlans?.delete(plan.id) }
            model.examPlans?.save(ExamPlan(grade: .y9, area: .no, subject: english ? "Biology" : "Biologi", date: day(5),
                                           topics: english ? "photosynthesis, respiration" : "fotosyntes, cellandning"))
            model.examPlans?.save(ExamPlan(grade: .y9, area: .sprak, subject: english ? "English" : "Engelska", date: day(10)))
            model.examPlans?.save(ExamPlan(grade: .y9, area: .so, subject: english ? "History" : "Historia", date: day(16)))
        }
        var profile = model.studyProfile.profile
        profile.subject = english ? "Biology" : "Biologi"
        profile.grade = .y9
        profile.examDate = day(5)
        profile.onboarded = true
        model.studyProfile.profile = profile
        if !model.memory.facts.contains(where: { $0.text.hasPrefix("Provträning") }) {
            model.memory.add("Provträning: öva på uppgifter som \"Cellandning och klorofyll\"", kind: .fact, source: .automatic)
        }
        // A38/A43: a streak of three days and the readiness ring on the nearest exam.
        if let nearest = model.examPlans?.upcoming().first {
            model.stageStudyPlanForScreenshot(nearest, reply: ReadinessDemo.reply(for: nearest), quizDays: ReadinessDemo.quizDays)
        }
        // A46: study cards, so Start shows "Öva med 3 vändkort".
        if model.studyCards?.current().isEmpty == true {
            for card in FlipDemo.cards { model.studyCards?.add(question: card.question, answer: card.answer, profile: profile) }
        }
        if model.conversation.answers.isEmpty {
            if english {
                model.receiveAnswer(question: "What is chlorophyll?", answer: "Chlorophyll is the green substance in leaves that captures light.", source: "cloud")
                model.receiveAnswer(question: "What is photosynthesis?",
                                    answer: "Photosynthesis is how plants use light energy to make sugar from carbon dioxide and water. Oxygen is left over.",
                                    source: "cloud")
            } else {
                model.receiveAnswer(question: "Vad är klorofyll?", answer: "Klorofyll är det gröna ämnet i bladen som fångar ljuset.", source: "cloud")
                model.receiveAnswer(question: "Vad är fotosyntes?",
                                    answer: "Fotosyntesen är när växter använder ljusenergi för att göra socker av koldioxid och vatten. Syre bildas som en restprodukt.",
                                    source: "cloud")
            }
        }
        // A53: three of the student's own answers for the nearest exam (one recorded); none for "myAnswersEmpty".
        if let store = model.myAnswers, let nearest = model.examPlans?.upcoming().first {
            for item in store.answers { store.delete(item.id) } // left by an earlier screen
            if name == "myAnswers" || name == "myAnswerEdit" || name == "home" {
                store.save(examID: nearest.id, question: "Vad är fotosyntes?",
                           answer: "Växter tar upp koldioxid och vatten och gör glukos med hjälp av solljus. Klorofyllet fångar ljuset. Syre bildas som en restprodukt.",
                           author: .mine, suggestion: "Fotosyntes är när växter gör socker av koldioxid och vatten med ljusenergi. Syre blir över.")
                store.save(examID: nearest.id, question: "Vad är skillnaden mellan fotosyntes och cellandning?",
                           answer: "Fotosyntesen bygger upp glukos och lagrar energi. Cellandningen bryter ner glukos och frigör energin. De är varandras motsats.",
                           author: .lumen)
                store.save(examID: nearest.id, question: "Varför behöver cellen mitokondrier?",
                           answer: "Mitokondrierna är cellens kraftverk. Där sker cellandningen som ger energi i form av ATP.",
                           author: .recording, recorded: true)
            }
        }
    }

    var body: some View {
        let model = container.listening
        Group {
            switch name {
            case "intro": IntroView {}.lumenScreen() // A26 R3: as in the app (FirstStartView applies it)
            case "first": FirstQuestionView(model: model, microphoneDenied: false) {}.lumenScreen()
            case "home", "empty": NavigationStack { HomeView(model: model) }
            case "addExam": AddExamView(model: model) {}
            case "listening", "listeningActivation", "firstListening": ListeningScreen(model: model) {} // set up in `seed`
            case _ where ConditionDemo.scenes[name] != nil: ListeningScreen(model: model) {}
            case "airPodsLostPaused": ListeningScreen(model: model) {}.onAppear { model.showProblemForScreenshot(.airPodsLostPaused) }
            // Historik: the days, a search, and an answer with "Spela upp i AirPods".
            case "history": NavigationStack { HistoryView(store: model.history, listening: model) }
            case "historySearch":
                NavigationStack { HistoryView(store: model.history, listening: model, search: HistoryDemo.search(AppLanguage.current)) }
            case "historyDetail":
                NavigationStack {
                    if let entry = model.history.entries.first {
                        HistoryDetailView(store: model.history, entry: entry, listening: model)
                    }
                }
            // A166: the first start's second screen, the listening consent with "Senare".
            case "firstConsent": FirstListeningConsentView(onAccept: {}, onLater: {})
            case "cannotAnswer": ListeningScreen(model: model) {}.onAppear { model.showProblemForScreenshot(.overloaded) }
            case "switch": ModeSwitchSheet(model: model, current: .prov)
            // A53 (Ke30): Mina svar, the list, the first time, and the editor with Lumen's suggestion.
            case "myAnswers", "myAnswersEmpty":
                MyAnswersView(model: model, route: MyAnswersRoute(examID: model.examPlans?.upcoming().first?.id))
            case "myAnswerEdit":
                NavigationStack {
                    MyAnswerEditor(model: model, examID: model.examPlans?.upcoming().first?.id,
                                   existing: model.myAnswers?.answers.first { $0.question == "Vad är fotosyntes?" }, draft: nil) {}
                }
            // A98 (D173): Spela in in two steps, the question first.
            case "myRecordEmpty", "myRecordQuestion", "myRecording", "myRecorded":
                NavigationStack { MyAnswerRecordView(model: model, staged: Self.stagedRecording(name)) }
            // A52 (Ke29): "Vad kan Lumen?" and the sheet after the first answer.
            case "canDo": NavigationStack { CapabilitiesView() }
            case "canDoIntro": CapabilitiesIntroSheet()
            // A148: Inställningar › Konto › Radera konto (A145), as it stands, while it deletes, and after a failure.
            case "accountDelete", "accountDeleting", "accountDeleteFailed":
                NavigationStack {
                    List { AccountSection(model: Self.stagedDeletion(name)) }
                        .lumenForm()
                        .navigationTitle("Inställningar")
                        .navigationBarTitleDisplayMode(.inline)
                }
            case "testModeSheet": TestModeSheet {} onCancel: {} // A76 (Ke45 ke45-bekrafta.png)
            case "listeningTest": ListeningScreen(model: model) {} // A76: the badge itself says "Testläge · ljud skickas"
            case "homeTest": NavigationStack { HomeView(model: model) } // A76: "Testläge" next to the gear
            // A54 (Ke31): the logo vote, and the thanks with the percent (demo numbers, no network).
            case "logoVote": LogoVoteSheet(order: [.e, .b, .d, .a, .f, .c], vote: { _ in nil }, onVoted: {}, onLater: {})
            case "logoVoteDone":
                LogoVoteSheet(order: [.e, .b, .d, .a, .f, .c], vote: { _ in nil }, onVoted: {}, onLater: {},
                              demoReply: .init(choice: "A", results: .init(total: 24, percent: ["A": 12.5, "B": 8.3, "C": 4.2, "D": 41.7, "E": 20.8, "F": 12.5])))
            case "pickMode": ModeSwitchSheet(model: model, current: .standard, onPick: { _ in }, onSleep: {}) // A50: Start's "Byt"
            case "errors":
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach([LumenProblem.overloaded, .offline, .voiceUnavailable, .microphoneDenied, .cannotStart, .airPodsDisconnected, .airPodsLostPaused], id: \.self) { problem in
                            ErrorCard(problem: problem) {}
                        }
                    }
                    .padding(20)
                }
                .lumenScreen()
            case "settings", "settingsAdvanced", "settingsMoreModes": NavigationStack { SettingsView(model: model, diagnostics: container.diagnostics) }
            case "voice": NavigationStack { VoicePageView(model: model) } // A26 R5
            // A30 (Kelly Ke20): Lyssnar in Provläge while listening, the practice exam on Lyssnar (with its badge), its
            // result, and the first start's exam step.
            case "listeningProv", "practice", "practiceResult": ListeningScreen(model: model) {} // set up in `seed`
            case "addExamFirst": AddExamView(model: model, isFirstStart: true) {}.lumenScreen()
            // A46 (N6): the flip cards, the question, the answer with Kunde / Kunde inte, and the end.
            // N6 for 1.1 (D334, Kelly Ke110): an exam's questions as flashcards.
            case "flashFront", "flashBack", "flashNoAnswer", "flashDone", "flashDoneAll", "flashEmpty":
                FlashcardsView(title: FlashDemo.title, deck: FlashDemo.deck(name), onKeep: { _ in }, onClose: {})
            case "flipCards", "flipCardsBack", "flipCardsDone":
                FlipCardsView(plan: FlipDemo.plan, deck: FlipDemo.deck(name), onMark: { _, _ in }, onClose: {})
            // A43: "Så redo är du".
            case "readiness":
                if let plan = model.examPlans?.upcoming().first, let readiness = model.readiness(for: plan) {
                    ReadinessView(plan: plan, readiness: readiness, known: ["fotosyntes", "klorofyll"],
                                  today: model.todayLine(for: plan), onQuiz: {}, onClose: {})
                }
            // A49 (D123): the night and the morning report (Kelly draws them properly in Ke27).
            case "sleep": SleepView(sleep: SleepController(store: SleepStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent("sleep-demo"))))
            case "sleepReport": SleepReportView(night: SleepDemo.night, clipURL: { _ in FileManager.default.temporaryDirectory }, onDelete: {}, onClose: {})
            case "about": NavigationStack { AboutView() } // A13.1
            case "interview": NavigationStack { InterviewSetupView(model: model, settings: model.modeSettings) }
            case "live": NavigationStack { LiveStartView(model: model, settings: model.modeSettings, mode: .social) }
            case _ where RepetitionDemo.scenes.contains(name): RepetitionDemo.view(name, listening: model)
            default: Text(verbatim: String(localized: "Okänd skärm: \(name)"))
            }
        }
    }
}
/// The lines on Lyssnar when something is not as it should be (Deangelo 2026-11-27).
enum ConditionDemo {
    static let scenes: [String: ListeningCondition] = [
        "listeningNoAirPods": .noAirPods,
        "listeningOffline": .offline(phoneModel: true),
        "listeningOfflineNoModel": .offline(phoneModel: false),
        "listeningLowBattery": .lowBattery(percent: 8),
        "listeningLowPower": .lowPowerMode,
    ]
}

/// Historik's pictures: three answers today and one yesterday (the answers saved without the question, D56, and one
/// asked with "Lumen" that has it).
enum HistoryDemo {
    static func search(_ language: AppLanguage) -> String { language == .sv ? "fotosyntes" : "photosynthesis" }

    static func entries(_ language: AppLanguage, now: Date = Date()) -> [HistoryEntry] {
        let sv = language == .sv
        let rows: [(TimeInterval, String?, String)] = sv ? [
            (-86_400 - 3_600, nil, "Mitokondrierna är cellens kraftverk. Där sker cellandningen som ger energi."),
            (-5_400, nil, "Fotosyntesen är när växter gör socker av koldioxid och vatten med ljusenergi. Syre blir över."),
            (-2_400, "Vad är skillnaden mellan fotosyntes och cellandning?", "Fotosyntesen bygger upp socker och lagrar energi. Cellandningen bryter ner sockret och frigör energin."),
            (-600, nil, "Klorofyll är det gröna ämnet i bladen som fångar ljuset."),
        ] : [
            (-86_400 - 3_600, nil, "Mitochondria are the cell's power stations. Cellular respiration happens there and gives energy."),
            (-5_400, nil, "Photosynthesis is how plants make sugar from carbon dioxide and water using light. Oxygen is left over."),
            (-2_400, "What is the difference between photosynthesis and respiration?", "Photosynthesis builds sugar and stores energy. Respiration breaks the sugar down and releases the energy."),
            (-600, nil, "Chlorophyll is the green substance in leaves that captures light."),
        ]
        return rows.map { HistoryEntry(createdAt: now.addingTimeInterval($0.0), question: $0.1, answer: $0.2, summary: nil) }
    }
}

/// A166 (Kelly, bild 8): the words in the field, and one question with its answer, in the app's language.
enum ActivationDemo {
    static func words(_ language: AppLanguage) -> String { language == .sv ? "Hjälp mig" : "Help me" }

    static func turn(_ language: AppLanguage) -> (question: String, answer: String) {
        language == .sv
            ? ("Vad är fotosyntes?", "Fotosyntesen är när växter gör socker av koldioxid och vatten med ljusenergi. Syre blir över.")
            : ("What is photosynthesis?", "Photosynthesis is how plants make sugar from carbon dioxide and water using light. Oxygen is left over.")
    }
}

/// A49: a demo night, 23:10–06:40, two times talking, a little snoring, one restless half hour.
private enum SleepDemo {
    static var night: SleepNight {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .minute, value: -50, to: today) ?? today // 23:10
        var night = SleepNight(start: start, end: start.addingTimeInterval(7.5 * 3600))
        night.talks = [SleepTalk(at: start.addingTimeInterval(2.2 * 3600), seconds: 4, text: "nej, det är min tur att svara", clip: "a.caf"),
                       SleepTalk(at: start.addingTimeInterval(5.1 * 3600), seconds: 3, text: nil, clip: "b.caf")]
        night.snores = (0..<40).map { start.addingTimeInterval(3.0 * 3600 + Double($0) * 5) }
        night.snoreSeconds = 12 * 60
        night.noises = (0..<14).map { start.addingTimeInterval(4.0 * 3600 + Double($0) * 120) }
        night.batteryUsed = 9
        return night
    }
}

/// A38/A43: the plan's reply as K31/K33 send it, and three quiz days ending today.
private enum ReadinessDemo {
    static var quizDays: [String] {
        (0..<3).compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: Date()) }.map { StudyHistory.day($0) }
    }

    static func reply(for plan: ExamPlan) -> StudyPlanAPI.ExamPlanReply {
        let today = StudyHistory.day(Date())
        return StudyPlanAPI.ExamPlanReply(
            name: plan.name, date: StudyHistory.day(plan.date), daysLeft: plan.daysLeft(), prompt: nil,
            plan: [StudyPlanAPI.Day(date: today, minutes: 10, concepts: ["cellandning", "mitokondrier"], note: nil)],
            readiness: StudyPlanAPI.Readiness(
                readyPct: 68, practiced: 7, total: 12,
                weakest: [.init(concept: "cellandning", score: 0, why: "fel senast"),
                          .init(concept: "kolets kretslopp", score: 0, why: "inte övat än"),
                          .init(concept: "mitokondrier", score: 0.4, why: "dags att repetera")],
                explain: "Räknat på 12 begrepp, 7 övade. Ett begrepp räknas fullt när du har haft rätt tre gånger i rad."))
    }
}

/// N6 (D334): demo flashcards, twenty questions like Kelly's sketches (`docs/design/bilder/vandkort/`).
private enum FlashDemo {
    static let title = "Biologi åk 8"
    static let cards: [Flashcard] = {
        var cards = [
            Flashcard(question: "Vad behöver en växt för fotosyntesen?",
                      answer: "Ljus, koldioxid och vatten. Klorofyllet i bladen fångar ljusets energi, och av koldioxiden och vattnet bygger växten socker. Syret som blir över släpps ut genom klyvöppningarna."),
            Flashcard(question: "Var i cellen sker cellandningen?",
                      answer: "I mitokondrierna. Där blir socker och syre till energi, koldioxid och vatten."),
            Flashcard(question: "Vad är klorofyll?", answer: "Det gröna ämnet i bladen. Det fångar ljusets energi."),
            Flashcard(question: "Vad gör klyvöppningarna?", answer: ""),
        ]
        for number in 5...20 {
            cards.append(Flashcard(question: "Fråga \(number) om fotosyntesen?", answer: "Ett kort svar. Och en mening till om saken."))
        }
        return cards
    }()

    static func deck(_ name: String) -> FlashcardDeck {
        if name == "flashEmpty" { return FlashcardDeck(cards: []) }
        var deck = FlashcardDeck(cards: cards)
        func answer(_ answers: [Bool]) {
            for known in answers {
                deck.turn()
                deck.mark(known: known)
            }
        }
        switch name {
        case "flashBack":
            deck.turn()
        case "flashNoAnswer":
            answer([true, true, true])
            deck.turn()
        case "flashDone":
            answer((1...20).map { $0 % 3 != 0 || $0 > 18 }) // six did not sit
        case "flashDoneAll":
            answer(Array(repeating: true, count: 20))
        default:
            break
        }
        return deck
    }
}

/// A46: demo flip cards, biology like the demo exam.
private enum FlipDemo {
    static let plan = ExamPlan(grade: .y9, area: .no, subject: "Biologi", date: Date().addingTimeInterval(5 * 86_400),
                               topics: "fotosyntes, cellandning")
    static let cards = [
        StudyCard(question: "Vad behöver en växt för fotosyntesen?",
                  answer: "Ljus, koldioxid och vatten. Klorofyllet i bladen fångar ljuset.", subject: "Biologi", examDate: nil),
        StudyCard(question: "Var i cellen sker cellandningen?",
                  answer: "I mitokondrierna. Där blir socker och syre till energi, koldioxid och vatten.", subject: "Biologi", examDate: nil),
        StudyCard(question: "Vad är klorofyll?",
                  answer: "Det gröna ämnet i bladen som fångar ljusets energi.", subject: "Biologi", examDate: nil),
    ]

    static func deck(_ name: String) -> FlipDeck {
        var deck = FlipDeck(cards: cards)
        if name == "flipCardsBack" {
            deck.flip(); deck.mark(knew: true)
            deck.flip()
        } else if name == "flipCardsDone" {
            for knew in [true, false, true] { deck.flip(); deck.mark(knew: knew) }
        }
        return deck
    }
}

/// A16: demo questions for the practice exam's screenshots.
private enum PracticeDemo {
    static var tasks: [ExamTask] {
        // A46 (Kelly Ke18): biology, like the demo exam ("Biologiprovet").
        [ExamTask(no: "1", text: "Vad behöver en växt för att fotosyntesen ska fungera?", points: .init(E: 1, C: 0, A: 0),
                  answer: "Ljus, koldioxid och vatten", assessment: "", topic: "fotosyntes"),
         ExamTask(no: "2", text: "Var i cellen sker cellandningen, och vad bildas?", points: .init(E: 1, C: 1, A: 0),
                  answer: "I mitokondrierna; koldioxid, vatten och energi", assessment: "", topic: "cellandning"),
         ExamTask(no: "3", text: "Förklara hur fotosyntes och cellandning hänger ihop. Använd begreppen glukos och syre.",
                  points: .init(E: 1, C: 1, A: 1), answer: "", assessment: "", topic: "kolets kretslopp", answerSource: "eget svar")]
    }

    static var run: PracticeRun? {
        guard var run = PracticeRun(paper: ExamPaper(tasks: tasks, name: "Provfrågor")) else { return nil }
        run.graded(points: 1, max: 1)
        run.move(to: 1)
        run.graded(points: 1, max: 2)
        run.lastFeedback = "Delvis rätt. Cellandningen sker i mitokondrierna. Det som bildas är koldioxid, vatten och energi."
        run.lastFeedbackNo = "2"
        run.move(to: 2)
        return run
    }

    static var result: PracticeRun.Summary? {
        guard var done = run else { return nil }
        done.graded(points: 0, max: 3)
        return done.summary
    }
}
extension ScreenshotStage {
    /// A98 scenes: no question, the question set, recording the answer, and the answer recorded.
    @MainActor
    static func stagedRecording(_ name: String) -> MyAnswerRecording {
        let recording = MyAnswerRecording(choices: ["Vad är fotosyntes?", "Vad gör klorofyllet?", "Varför behöver växter ljus?",
                                                    "Vad är cellandning?"])
        guard name != "myRecordEmpty" else { return recording }
        recording.question = "Vad är fotosyntes?"
        if name == "myRecording" { recording.answerRecorder.stageForScreenshot(.recording, elapsed: 12, level: -18) }
        if name == "myRecorded" { recording.answerRecorder.stageForScreenshot(.recorded, elapsed: 34) }
        return recording
    }
}
#endif
