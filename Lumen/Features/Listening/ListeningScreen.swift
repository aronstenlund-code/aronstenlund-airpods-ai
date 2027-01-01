import SwiftUI

/// D86 screen 4: Lyssnar. The squared header with the exam and the mode, "Byt läge" (a sheet with every mode; the
/// listening goes on), the latest question in handwriting and its answer large, the one before dimmed, a thumb down,
/// one spoken command with a "Kommandon" sheet of the five that matter (A18), and Pausa / Avsluta: quiet, the same
/// weight, red only for errors (A18, Kelly Ke9).
struct ListeningScreen: View {
    @Bindable var model: ListeningModel
    let onBack: () -> Void
    @Environment(AppearanceSettings.self) private var appearance
    @State private var isSwitching = false
    @State private var isShowingCommands = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var reportingTurn: AnswerTurn?
    @State private var reportComment = ""

    private var mode: ConversationMode {
        #if DEBUG
        if let shown = model.screenshotShows { return shown } // A30: screenshots of Lyssnar while listening
        #endif
        return model.study.isActive ? model.mode : .standard
    }

    /// Listening and hearing as shown: the model's, or "listening" in a screenshot (the simulator has no microphone).
    private var listening: Bool {
        #if DEBUG
        if model.screenshotShows != nil { return true }
        #endif
        return model.isListening
    }

    private var hearing: Bool {
        #if DEBUG
        if model.screenshotShows != nil { return true }
        #endif
        return model.isHearing
    }

    private var state: SessionState { listening ? .listening : model.state }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let problem = model.problem {
                        ErrorCard(problem: problem) { model.act(on: problem) }
                    }
                    // A162 (D259): the user's own activation words, where answers come (not in Socialt and Rizz).
                    // Kelly Ke93 (2): not before the first answer.
                    if !mode.isLive, model.showsActivationWords { ActivationWordsField(settings: model.activation.settings) }
                    latest
                    previous
                    notices
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)
            }
            footer
        }
        .lumenScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isSwitching) {
            ModeSwitchSheet(model: model, current: mode)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $isShowingCommands) {
            CommandsSheet(mode: mode)
                .presentationDetents([.medium])
        }
        .alert("Fel svar?", isPresented: isReporting, presenting: reportingTurn) { turn in
            TextField("Vad var fel? (valfritt)", text: $reportComment)
            Button("Skicka") { Task { await model.report(turn, comment: reportComment) } }
            Button("Avbryt", role: .cancel) {}
        } message: { _ in
            Text("Din fråga och svaret skickas ordagrant till utvecklarna.")
        }
    }

    // MARK: Header

    /// A18 (SYSTEM.md): back, the title in the middle, "Byt läge" under ⋯; then the status as one round badge in
    /// the middle (dot, word, level meter). No squared paper.
    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                VStack(spacing: 0) {
                    Text(title).font(LumenFont.text(17, .bold, relativeTo: .headline)).lineLimit(1).minimumScaleFactor(0.7)
                    if !typeSize.isAccessibilitySize { // Ke39 S2: at the largest sizes the title says the mode already
                        Text(subtitle).font(LumenFont.text(13, relativeTo: .footnote)).foregroundStyle(LumenColor.muted).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .padding(.horizontal, 56)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                HStack {
                    IconButton(systemName: "chevron.left", label: String(localized: "Tillbaka till start"), background: .clear, action: onBack)
                    Spacer()
                    Menu {
                        Button("Byt läge") { isSwitching = true }
                        Button("Kommandon") { isShowingCommands = true }
                        Button("Historik") { model.isShowingHistory = true } // the flow: earlier answers in one tap
                        if mode == .prov, model.practice == nil, model.examMaterials?.isReady == true {
                            Button("Förhör mig på provet") { Task { await model.startPracticeExam() } } // A16, A83 (Ke52: never "övningsprov")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .foregroundStyle(LumenColor.ink)
                    .accessibilityLabel("Mer")
                }
            }
            StatusBadge(title: model.isRecordingDebugAudio ? String(localized: "Testläge · ljud skickas") : stateTitle,
                        active: listening && hearing && model.speaker.status == .idle,
                        levelDBFS: listening && hearing ? model.controller.level.rmsDBFS : nil,
                        testMode: model.isRecordingDebugAudio) // A76 (Ke46 T1): one indicator, in the test colour
            if !stateDetail.isEmpty {
                Text(stateDetail)
                    .font(LumenFont.text(13, relativeTo: .footnote))
                    .foregroundStyle(LumenColor.muted)
                    .multilineTextAlignment(.center)
            }
            if let condition = model.listeningCondition {
                // Deangelo 2026-11-27: no AirPods, no network, low battery, low power mode: one short line with the
                // way on in it, never a silent stop.
                Label {
                    Text(verbatim: condition.line)
                } icon: {
                    Image(systemName: condition.symbol)
                }
                .font(LumenFont.text(14, relativeTo: .footnote))
                .foregroundStyle(LumenColor.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LumenColor.soft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("listening.condition")
            }
            if let heard = model.heardLine {
                // Kelly (D269 a): what is heard, grey, at most two lines (the end shows), gone when the answer comes.
                Text(verbatim: heard)
                    .font(LumenFont.text(15, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .truncationMode(.head)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(Text(String(localized: "Hör: \(heard)")))
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: model.heardLine == nil)
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .background(LumenColor.background)
    }

    private var plan: ExamPlan? {
        guard mode == .prov else { return nil }
        let subject = model.studyProfile.profile.subject
        return model.examPlans?.upcoming().first { $0.subject.caseInsensitiveCompare(subject) == .orderedSame || ($0.area == .matte && subject == "Matematik") }
    }

    private var title: String { plan?.name ?? mode.shortName.replacingOccurrences(of: " 18+", with: "") }

    private var subtitle: String {
        if let plan { return Self.provLine(ExamPlan.shortDate(plan.date)) }
        return mode.tagline
    }

    /// "Provläge, fre 20 nov". English keeps its capitals: "Quiz mode, Fri, Nov 20".
    static func provLine(_ date: String, language: AppLanguage = .current) -> String {
        let shown = language == .sv ? date.lowercased() : date
        return String(localized: "Provläge, \(shown)", table: nil, bundle: language.bundle, locale: language.locale, comment: nil)
    }

    private var stateTitle: String {
        switch state {
        case .listening: model.speaker.status != .idle ? String(localized: "Svarar") : (hearing ? String(localized: "Lyssnar") : String(localized: "Hör inte, försöker igen")) // A11
        case .paused: String(localized: "Pausad")
        case .idle, .error: model.isStarting ? String(localized: "Startar …") : String(localized: "Pausad") // A26 R4: the badge and "Lyssna igen" agree
        }
    }

    private var stateDetail: String {
        if let run = model.practice {
            return String(localized: "Provfrågor, ") + run.progress.lowercased() + String(localized: ". Svara högt, eller säg nästa.") // A16
        }
        if let quiz = model.silentQuiz {
            return String(localized: "Tyst förhör, fråga \(max(1, quiz.asked)) av \(SilentQuiz.questions). Nicka för ja, skaka för nej.") // A20.2
        }
        return switch state {
        case .paused: String(localized: "Tryck Lyssna igen eller säg ”EarMind, fortsätt”")
        default: mode.isLive ? String(localized: "EarMind ger ett förslag i pausen") : ""
        }
    }

    // MARK: Answers

    @ViewBuilder
    private var latest: some View {
        if let confirm = model.pendingToolConfirm {
            // A48 (D122): Lumen asks before it changes something on the phone; the voice works too ("ja" / "nej").
            VStack(alignment: .leading, spacing: 14) {
                Text(confirm).font(LumenFont.text(20, .semibold, relativeTo: .title3))
                HStack(spacing: 12) {
                    Button("Nej") { model.confirmTool(false) }
                        .buttonStyle(SystemButton(kind: .secondary))
                    Button("Ja") { model.confirmTool(true) }
                        .buttonStyle(SystemButton())
                }
                Text("Eller säg ja eller nej.").font(LumenFont.text(13)).foregroundStyle(LumenColor.muted)
            }
        } else if let run = model.practice {
            PracticeCard(run: run)
        } else if let result = model.practiceResult {
            PracticeResultCard(result: result) { model.dismissPracticeResult() }
        } else if let line = model.rizz?.current {
            VStack(alignment: .leading, spacing: 10) {
                Text("Förslag").font(LumenFont.text(15)).foregroundStyle(LumenColor.muted)
                Text(line).font(LumenFont.text(23, .medium, relativeTo: .title3))
                Button("Nästa förslag") { model.nextSuggestion() }
                    .font(LumenFont.text(16, .semibold))
                    .frame(minHeight: 44)
            }
        } else if let turn = model.conversation.streamingAnswer ?? model.conversation.answers.last {
            VStack(alignment: .leading, spacing: 12) {
                if turn.savedAnswerID != nil {
                    // A53 (Kelly Ke30): the answer is the student's own, said word for word.
                    Text("Ditt svar")
                        .font(LumenFont.text(13, .semibold, relativeTo: .footnote))
                        .foregroundStyle(LumenColor.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(LumenColor.soft, in: Capsule())
                        .accessibilityLabel("Ditt sparade svar")
                }
                if !turn.question.isEmpty {
                    Text(turn.question).font(appearance.questionFont(20)).foregroundStyle(LumenColor.muted)
                        .accessibilityLabel("Fråga: \(turn.question)")
                }
                if turn.answer.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Tänker …").foregroundStyle(LumenColor.muted)
                    }
                } else {
                    Text(turn.answer)
                        .font(LumenFont.text(20, relativeTo: .title3))
                        .lineSpacing(5)
                        .textSelection(.enabled)
                }
                if let link = turn.link {
                    LinkRow(link: link) // A19 (K19)
                }
                if model.conversation.streamingAnswer == nil {
                    HStack {
                        if let savedID = turn.savedAnswerID.flatMap(UUID.init(uuidString:)),
                           let saved = model.myAnswers?.answer(savedID) {
                            Button("Ändra svaret") {
                                model.showingMyAnswers = MyAnswersRoute(examID: saved.examID, editing: saved.id) // A53
                            }
                            .font(LumenFont.text(15, .semibold))
                            .foregroundStyle(LumenColor.blue)
                            .frame(minHeight: 44)
                        }
                        Spacer()
                        Button {
                            reportComment = ""
                            reportingTurn = turn
                        } label: {
                            Image(systemName: "hand.thumbsdown")
                                .font(.system(size: 17, weight: .regular))
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(LumenColor.muted)
                        .accessibilityLabel("Fel svar, skicka till utvecklarna")
                    }
                }
            }
        } else if mode == .prov {
            // A13.3 / A18: something to start from, for whoever does not want to talk first. "Förhör mig" is the
            // screen's one blue button, with the same words as the voice command.
            VStack(alignment: .leading, spacing: 16) {
                Text("Fråga om det du pluggar, eller bli förhörd.")
                    .font(LumenFont.text(18))
                    .foregroundStyle(LumenColor.muted)
                let terms = Array(ExamKeyterms.terms(profile: model.studyProfile.profile).prefix(8))
                if !terms.isEmpty {
                    TermChips(terms: terms)
                }
                Button {
                    model.askForQuiz()
                } label: {
                    Text("Förhör mig")
                }
                .buttonStyle(SystemButton())
                .padding(.top, 4)
                Text("Eller säg ”EarMind, förhör mig”.")
                    .font(LumenFont.text(15))
                    .foregroundStyle(LumenColor.muted)
                // A20.2: for the bus or the library, answered with the head.
                Button("Tyst förhör: svara genom att nicka") { model.startSilentQuiz() }
                    .font(LumenFont.text(16, .semibold))
                    .foregroundStyle(LumenColor.blue)
                    .frame(minHeight: 44)
            }
        } else {
            // Ke35: every start begins empty, with this in the middle.
            VStack(spacing: 6) {
                Text("Fråga vad du vill.").font(LumenFont.text(17, .semibold)).foregroundStyle(LumenColor.muted)
                Text("Svaret kommer i örat och här.").font(LumenFont.text(15)).foregroundStyle(LumenColor.muted)
            }
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)
        }
    }

    /// A13.3: the session's earlier questions and answers, newest first, dimmed (it was only the one before).
    @ViewBuilder
    private var previous: some View {
        let answers = model.conversation.answers
        let skip = model.conversation.streamingAnswer == nil ? 1 : 0
        if model.rizz == nil, answers.count > skip {
            let earlier = Array(answers.dropLast(skip).suffix(30).reversed())
            ForEach(Array(earlier.enumerated()), id: \.offset) { _, turn in
                if let switched = turn.switchedAfter {
                    // Ke35: newest first, so the switch after this turn sits above it.
                    Text("Bytte till \(switched)")
                        .font(LumenFont.text(13, relativeTo: .footnote))
                        .foregroundStyle(LumenColor.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 14)
                }
                VStack(alignment: .leading, spacing: 8) {
                    if !turn.question.isEmpty {
                        Text(turn.question).font(appearance.questionFont(18)).foregroundStyle(LumenColor.muted)
                    }
                    Text(turn.answer).font(LumenFont.text(16)).foregroundStyle(LumenColor.muted)
                }
                .padding(.top, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .top) { Rectangle().fill(LumenColor.line).frame(height: 1) }
                .padding(.top, 8)
            }
        }
    }

    @ViewBuilder
    private var notices: some View {
        ForEach(model.visibleNotices, id: \.self) { notice in
            Text(notice).font(LumenFont.text(15)).foregroundStyle(LumenColor.muted)
        }
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 14) {
            // A46 (Kelly Ke18, SYSTEM.md §4): voice commands are shown once (the first-time tip), not on every screen;
            // the Kommandon link is enough here. The practice run and the silent quiz say what to do under the badge.
            HStack {
                Spacer()
                Button("Kommandon") { isShowingCommands = true }
                    .font(LumenFont.text(15, .semibold))
                    .foregroundStyle(LumenColor.blue)
                    .frame(minHeight: 44)
                    .accessibilityHint("Visar de fem viktigaste röstkommandona")
            }
            if model.isOfferingMore {
                // A15: the window after a short answer.
                Text("Säg ja för mer")
                    .font(LumenFont.text(17, .semibold))
                    .foregroundStyle(LumenColor.blue)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let tip = model.tipNotice {
                Text(tip)
                    .font(LumenFont.text(15))
                    .foregroundStyle(LumenColor.blue)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            // A12: at the accessibility text sizes the two buttons stack, so each gets the whole width.
            let buttonRow = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            buttonRow {
                Button {
                    Task { await model.togglePause(fromScreen: true) } // the flow: Pausa pauses, also in the "Mer?" window
                } label: {
                    Text(listening ? "Pausa" : "Lyssna igen")
                }
                // A18 (Kelly Ke10): while paused, going on is the one thing to do, so it is the blue button.
                .buttonStyle(SystemButton(kind: listening ? .secondary : .primary))
                Button {
                    Task { await model.endSession() }
                } label: {
                    Text("Avsluta") // the voice's word ("EarMind, avsluta"); "klar" means something in Intervjuläge
                }
                .buttonStyle(SystemButton(kind: .secondary))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 16)
        .background(LumenColor.background)
    }


    private var isReporting: Binding<Bool> {
        Binding(get: { reportingTurn != nil }, set: { if !$0 { reportingTurn = nil } })
    }
}

/// A18: the five voice commands a beginner needs in this mode. The rest: Inställningar › Röstkommandon.
struct CommandsSheet: View {
    let mode: ConversationMode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(CommandTips.essentials(for: mode), id: \.self) { action in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("”" + CommandTips.spoken(action, table: CommandBook.shared.table) + "”")
                                .font(LumenFont.text(17, .semibold))
                            Text(action.title)
                                .font(LumenFont.text(15))
                                .foregroundStyle(LumenColor.muted)
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                    }
                } footer: {
                    Text("Fler kommandon och egna fraser finns i Inställningar › Röstkommandon.")
                }
            }
            .lumenForm()
            .navigationTitle("Kommandon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Klar") { dismiss() } }
            }
        }
    }
}

/// "Byt läge": every mode, the current one marked. Listening goes on while switching. A50 (D124): the same sheet
/// behind Start's "Byt", where a tap only chooses the mode the big Start button starts (`onPick`), with "Sov" under it.
struct ModeSwitchSheet: View {
    @Bindable var model: ListeningModel
    let current: ConversationMode
    /// Start: choose without starting. Nil on Lyssnar: switch the running session.
    var onPick: ((ConversationMode) -> Void)?
    /// Start: Sömnläge (A49), not a listening mode, under the modes.
    var onSleep: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    /// A50: Standardläge first on Start (the default); Provläge first on Lyssnar, as before.
    private var order: [ConversationMode] {
        onPick == nil ? [.prov, .standard, .interview, .social, .rizz] : [.standard, .prov, .interview, .social, .rizz]
    }

    private var footnote: String {
        // Ke53 point 11 (Kelly S1): one footnote for the section instead of a badge on every row.
        String(localized: "Alla lägen här lyssnar och är i BETA. ") + (onPick == nil
            ? String(localized: "EarMind lyssnar vidare när du byter. Du kan också säga ”EarMind, byt till socialt”.")
            : String(localized: "Valet gäller Starta EarMind. Starta prov använder aldrig mikrofonen.")) // Kelly N4
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(order) { mode in
                        if onPick != nil, mode == .interview {
                            // Ke29: Standardläge and Provläge first, then FLER LÄGEN with Sov last.
                            SectionLabel(String(localized: "Fler lägen"))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 14)
                                .padding(.leading, 4)
                        }
                        Button {
                            dismiss()
                            if let onPick { onPick(mode) } else { Task { await model.switchMode(to: mode) } }
                        } label: {
                            HStack(spacing: 14) {
                                // SYSTEM.md / Kelly Ke33 G2: grey icons, the chosen mode's blue.
                                Image(systemName: mode.symbol)
                                    .font(.system(size: 18, weight: .regular))
                                    .foregroundStyle(mode == current ? LumenColor.blue : LumenColor.muted)
                                    .frame(width: 44, height: 44)
                                    .background(mode == current ? LumenColor.soft : Color.clear, in: Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    // Kelly S1 / Ke53 point 11: BETA is said once in the footnote, not on every row
                                    // (in the largest text the badge broke the names: "Stan/dardl/äge").
                                    Text(mode.shortName).font(LumenFont.text(17, .semibold))
                                        .lineLimit(1).minimumScaleFactor(typeSize.isAccessibilitySize ? 0.5 : 0.7) // Kelly S1b: never "Standard / läge"; at the largest text never "Standard m…"
                                    Text(mode == .prov ? String(localized: "Förhör med rösten") : mode.tagline) // Kelly N4
                                        .font(LumenFont.text(14)).foregroundStyle(LumenColor.muted)
                                }
                                Spacer()
                                if mode == current {
                                    Image(systemName: "checkmark").font(.system(size: 16, weight: .bold)).foregroundStyle(LumenColor.blue)
                                }
                            }
                            .padding(12)
                            .frame(minHeight: 60)
                            .background(mode == current ? LumenColor.soft : LumenColor.chip, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(mode == current ? .isSelected : [])
                    }
                    if let onSleep {
                        // A49 (D123): the phone on the bedside table all night; it starts at once.
                        Button {
                            dismiss()
                            onSleep()
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "moon.stars")
                                    .font(.system(size: 18, weight: .regular))
                                    .foregroundStyle(LumenColor.muted)
                                    .frame(width: 44, height: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Sov").font(LumenFont.text(17, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                    Text("Prat i sömnen och snarkning, bara på telefonen").font(LumenFont.text(14)).foregroundStyle(LumenColor.muted)
                                }
                                Spacer()
                            }
                            .padding(12)
                            .frame(minHeight: 60)
                            .background(LumenColor.chip, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                    Text(footnote)
                        .font(LumenFont.text(15))
                        .foregroundStyle(LumenColor.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                }
                .padding(20)
            }
            .lumenScreen()
            .navigationTitle(onPick == nil ? "Byt läge" : "Välj läge") // Ke29: Start chooses, Lyssnar switches
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Klar") { dismiss() } }
            }
        }
    }
}


/// A13.2: a small, quiet level meter in the app's blue: five bars that follow the microphone (−60…−15 dBFS).
struct LevelMeter: View {
    let levelDBFS: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func fraction(_ dbfs: Double?) -> Double {
        guard let dbfs else { return 0 }
        return min(1, max(0, (dbfs + 60) / 45))
    }

    var body: some View {
        let fraction = Self.fraction(levelDBFS)
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                let threshold = Double(index) / 5
                let lit = fraction > threshold
                Capsule()
                    .fill(lit ? LumenColor.blue : LumenColor.grid)
                    .frame(width: 4, height: 8 + CGFloat(index) * 4)
            }
        }
        .frame(height: 26)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: fraction)
        .accessibilityHidden(true)
    }
}


/// A13.3: the exam's words as plain chips (not selectable), wrapping with `FlowLayout` from AddExamView.
struct TermChips: View {
    let terms: [String]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(terms, id: \.self) { term in
                Text(term)
                    .font(LumenFont.text(15, .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(LumenColor.chip, in: Capsule())
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Ämnesord: ") + terms.joined(separator: ", "))
    }
}

/// A18 (SYSTEM.md): the listening status as one round badge: a dot with a soft ring, the word ("Lyssnar", "Hör inte,
/// försöker igen", "Pausad", "Svarar") and the level meter. Blue on `soft` while it hears, grey otherwise.
struct StatusBadge: View {
    let title: String
    let active: Bool
    let levelDBFS: Double?
    /// A76 (Ke45/Ke46 T1): the audio is being sent: the badge itself says so, in `test` on `testSoft`, whatever it hears.
    var testMode = false

    private var tint: Color { testMode ? LumenColor.test : (active ? LumenColor.blue : LumenColor.muted) }

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle().stroke(tint.opacity(0.35), lineWidth: 2).frame(width: 16, height: 16)
                Circle().fill(tint).frame(width: 9, height: 9)
            }
            Text(title)
                .font(LumenFont.text(15, .semibold, relativeTo: .subheadline))
                .foregroundStyle(testMode ? LumenColor.test : (active ? LumenColor.blue : LumenColor.ink))
            if active { LevelMeter(levelDBFS: levelDBFS).frame(height: 18) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(testMode ? LumenColor.testSoft : (active ? LumenColor.soft : LumenColor.surface), in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// A16: the practice exam's question on the listening screen: "Fråga 3 av 12", the question, and the last feedback.
struct PracticeCard: View {
    let run: PracticeRun

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(run.progress.uppercased())
                    .font(LumenFont.text(13, .semibold, relativeTo: .footnote))
                    .foregroundStyle(LumenColor.muted)
                Spacer()
                if run.isGrading {
                    ProgressView().controlSize(.small)
                    Text("Rättar …").font(LumenFont.text(13)).foregroundStyle(LumenColor.muted)
                }
            }
            Text(run.task.text)
                .font(LumenFont.text(20, .medium, relativeTo: .title3))
                .lineSpacing(4)
                .textSelection(.enabled)
            if run.task.points.total > 0 {
                Text(PracticeCard.points(run.task.points))
                    .font(LumenFont.text(14))
                    .foregroundStyle(LumenColor.muted)
            }
            ProgressView(value: Double(run.outcomes.count), total: Double(run.count))
                .tint(LumenColor.blue)
                .accessibilityLabel("\(run.outcomes.count) av \(run.count) rättade")
            if let feedback = run.lastFeedback, let no = run.lastFeedbackNo {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Fråga \(no)").font(LumenFont.text(13, .semibold)).foregroundStyle(LumenColor.muted)
                    Text(feedback).font(LumenFont.text(16)).lineSpacing(3)
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .gridPaper()
        .accessibilityElement(children: .contain)
    }

    static func points(_ points: ExamTask.Points) -> String {
        var parts: [String] = []
        if points.E > 0 { parts.append("\(ExamSession.number(points.E)) E") }
        if points.C > 0 { parts.append("\(ExamSession.number(points.C)) C") }
        if points.A > 0 { parts.append("\(ExamSession.number(points.A)) A") }
        return parts.joined(separator: ", ") + String(localized: " poäng")
    }
}

/// A16: the result at the end: right, partly, wrong, and what to practise.
struct PracticeResultCard: View {
    let result: PracticeRun.Summary
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("ÖVNINGSPROVET").font(LumenFont.text(13, .semibold, relativeTo: .footnote)).foregroundStyle(LumenColor.muted)
            Text("\(result.right) rätt av \(result.answered)")
                .font(LumenFont.text(28, .bold, relativeTo: .title))
            HStack(spacing: 16) {
                count(String(localized: "Rätt"), result.right)
                count(String(localized: "Delvis"), result.partly)
                count(String(localized: "Fel"), result.wrong)
                if result.skipped > 0 { count(String(localized: "Hoppade över"), result.skipped) }
            }
            if !result.practise.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Att öva på").font(LumenFont.text(15, .semibold))
                    ForEach(result.practise.prefix(5), id: \.self) { topic in
                        Label(topic, systemImage: "arrow.turn.down.right")
                            .font(LumenFont.text(16))
                    }
                }
            }
            Button("Stäng", action: onClose) // A30 (Kelly Ke20): "klar" is a voice word (D72)
                .buttonStyle(SystemButton(kind: .secondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .gridPaper()
    }

    private func count(_ title: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)").font(LumenFont.text(20, .semibold))
            Text(title).font(LumenFont.text(13)).foregroundStyle(LumenColor.muted)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A19 (K19): a link Lumen sent, opened in Safari.
struct LinkRow: View {
    let link: LearningLink

    var body: some View {
        Link(destination: link.url) {
            HStack(spacing: 12) {
                Image(systemName: "play.rectangle")
                    .font(.system(size: 20))
                    .foregroundStyle(LumenColor.blue)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(link.title).font(LumenFont.text(16, .semibold)).foregroundStyle(LumenColor.ink).multilineTextAlignment(.leading)
                    Text(link.sourceName + (link.loginLikely == true ? String(localized: ", kan kräva skolkonto") : ""))
                        .font(LumenFont.text(13)).foregroundStyle(LumenColor.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").foregroundStyle(LumenColor.muted).accessibilityHidden(true)
            }
            .padding(14)
            .background(LumenColor.surface, in: RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityHint("Öppnas i Safari")
    }
}
