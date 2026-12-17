import AVFoundation
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// A79 (D142, Kelly Ke49), rebuilt in A87 (D160, Kelly Ke53 `apple/nytt.png`): "Nytt prov" as an ordinary form in a
/// sheet. The material as four rows with a symbol (several pages in a row with the camera, several from the photo
/// library, pasted text, PDF/Word/text), the number of questions with the system's stepper, then **Skapa frågor**
/// fixed at the bottom (with the reason while it is grey) → "Läser ditt material" (steps, not an endless spinner) →
/// "Stämmer det här?" (the summary, correctable with one line, **Ser rätt ut** fixed at the bottom) → saved. K45 runs
/// in two steps: the questions first (Haiku), the answers while the user reads the summary (Sonnet). The material is
/// sent once and never kept (B4); a correction is made from K45's notes, never from the photos again.
struct NewDrillView: View {
    let model: RepetitionModel
    let onSaved: (Drill) -> Void
    /// The screenshots (Kelly: repMakeError): the material form showing this problem.
    var stagedProblem: String? = nil
    /// A94 (Kelly Ke55 `docs/design/forsta-starten.md`): set in the first start, where Nytt prov is the screen after
    /// Välkommen. Then a line at the top says what to do, **Fota sidor** is the one bold row in the accent colour,
    /// and "Senare" (not Avbryt) calls this instead of closing a sheet.
    var onLater: (() -> Void)? = nil
    /// The screenshots (A106): Läs upp texten chosen, or its "Stämmer det här?" with this text.
    var stagedReading: StagedReading? = nil
    /// A154: the server's no to the asked number, with this many that fit, for the screenshots.
    var stagedFits: Int? = nil
    enum StagedReading { case choice, confirm(DrillTextDraft) }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    init(model: RepetitionModel, onSaved: @escaping (Drill) -> Void, stagedProblem: String? = nil, stagedFits: Int? = nil) {
        self.model = model
        self.onSaved = onSaved
        self.stagedProblem = stagedProblem
        self.stagedFits = stagedFits
    }

    /// The first start (A94): `NewDrillView(model: model, onLater: { … }) { drill in … }`.
    init(model: RepetitionModel, onLater: @escaping () -> Void, onSaved: @escaping (Drill) -> Void) {
        self.model = model
        self.onSaved = onSaved
        self.onLater = onLater
    }

    private enum Stage: Equatable { case material, making, confirm }
    /// A106 (D185, Kelly Ke63): what is made of the material: questions, or the text read aloud as it is.
    private enum Make: Hashable { case questions, text }

    @State private var stage: Stage = .material
    @State private var title = ""
    @State private var pages: [Data] = []
    @State private var thumbnailImages = PageThumbnails()
    @State private var pasted = ""
    @State private var documents: [(name: String, text: String)] = []
    @State private var scannedPDFPages: [Data] = []
    /// A89 (D162): the long answers' length comes from Inställningar › Avancerat (`model.newDrillSettings`).
    @State private var settings = DrillSettings()
    /// A88 (D161): "Vilken årskurs?", the profile's grade chosen again.
    @State private var grade: StudyProfile.Grade?
    @State private var gradeLoaded = false
    /// A84 (D151): the exam's voice, chosen on "Stämmer det här?" before the sound is made.
    @State private var voice = "A"
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var isTakingPhotos = false
    @State private var isImporting = false
    @State private var isAddingText = false
    @State private var draft: DrillDraft?
    @State private var make: Make = .questions
    @State private var textDraft: DrillTextDraft?
    @State private var correction = ""
    @State private var problem: String?
    @State private var making: Task<Void, Never>?
    @State private var answering: Task<Void, Never>?
    @State private var isAnswering = false
    @State private var stepsDone = 0
    @State private var readingDocument = false
    /// A154 (D241): "Fyll på" opens the credits sheet; the server's no to the asked number of questions, when some
    /// fit (the number is then lowered to what fits); and the credits not covering the finished exam.
    @State private var showsCredits = false
    @State private var fitsAfterNo: Int?
    @State private var costStopsSave = false
    @State private var isSaving = false
    /// A116 (D204): "Klistra in länk".
    @State private var askingLink = false
    @State private var link = ""
    /// A92 (D166): "Fråga om EarMind" from the toolbar.
    @State private var showsHelp = false
    /// Ke50 §2: iOS has said no to the camera, so Fota sidor says what to do instead of opening a black camera.
    @State private var cameraDenied = false
    @FocusState private var textFocused: Bool
    /// A93 (D169): "Gör med ChatGPT", from its row (the three steps) or from an answer pasted under Skriv text.
    @State private var chatGPT: ChatGPTStart?

    private struct ChatGPTStart: Identifiable {
        let id = UUID()
        let stage: ChatGPTImportView.Stage
    }

    private var isFirstStart: Bool { onLater != nil }

    private var material: DrillMaterial {
        let text = ([pasted] + documents.map(\.text)).filter { !$0.isEmpty }.joined(separator: "\n\n")
        return DrillMaterial(pages: pages + scannedPDFPages, text: text)
    }

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .material: materialForm
                case .making: makingView
                case .confirm:
                    if make == .text { textConfirmView } else { confirmView }
                }
            }
            .navigationTitle(stage == .confirm ? String(localized: "Stämmer det här?") : String(localized: "Nytt prov"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isFirstStart ? String(localized: "Senare") : String(localized: "Avbryt")) {
                        making?.cancel()
                        answering?.cancel()
                        if let onLater { onLater() } else { dismiss() }
                    }
                }
                if model.help != nil { // A92 (Kelly Ke57)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showsHelp = true
                        } label: {
                            Label("Fråga om EarMind", systemImage: "questionmark.circle")
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showsHelp) { HelpChatView(model: model, suggestion: String(localized: "Vad kan jag fota?")) }
        // A154 (D241): the packs, from "Fyll på". When the sheet closes the credits are read again, and Nytt prov
        // proposes what they cover now.
        .sheet(isPresented: $showsCredits, onDismiss: creditsClosed) { CreditsSheet(model: model) }
        .sheet(isPresented: $isTakingPhotos) { camera.ignoresSafeArea() }
        .sheet(isPresented: $isAddingText, onDismiss: offerImport) { textSheet }
        .sheet(item: $chatGPT) { start in
            ChatGPTImportView(model: model, title: title, grade: grade, questions: settings.questions,
                              start: start.stage) { drill in
                onSaved(drill)
                dismiss()
            }
        }
        .fileImporter(isPresented: $isImporting,
                      allowedContentTypes: [.pdf, .plainText, .text, UTType("org.openxmlformats.wordprocessingml.document") ?? .data],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { Task { await addDocuments(urls) } }
        }
        .onChange(of: photoItems) { _, items in
            Task { await addPhotos(items) }
        }
        .alert("Klistra in länk", isPresented: $askingLink) {
            TextField("https://", text: $link)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            Button("Lägg till") {
                let pasted = link
                Task { await addLink(pasted) }
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("EarMind läser sidans text. Den skickas en gång och sparas inte.")
        }
        // A95: the screen changes by itself (Läser ditt material → Stämmer det här?), and a problem appears at the
        // top of the form: VoiceOver is told.
        .onChange(of: stage) { AccessibilityNotification.ScreenChanged().post() }
        // A99 (D175): the month's questions now, from the server (no sound is made by asking).
        .task {
            #if DEBUG
            if pasted.isEmpty, let test = TestMaterial.text() { pasted = test } // Toby T28: LUMEN_TEST_MATERIAL
            #endif
            await model.refreshQuota()
            capQuestions()
        }
        .onChange(of: model.quota) { capQuestions() }
        .onChange(of: problem) { _, now in
            if let now { AccessibilityNotification.Announcement(now).post() }
        }
    }

    @ViewBuilder
    private var camera: some View {
        if PageScanner.isAvailable {
            PageScanner { images in
                pages += images.compactMap { ExamMaterials.jpeg($0) }
                isTakingPhotos = false
            } onCancel: {
                isTakingPhotos = false
            }
        } else {
            PagePhotoPicker { image in
                if let data = ExamMaterials.jpeg(image) { pages.append(data) }
                isTakingPhotos = false
            } onCancel: {
                isTakingPhotos = false
            }
        }
    }

    // MARK: Material

    private var materialForm: some View {
        Form {
            if let problem { // first, so it is seen without scrolling
                Section {
                    Text(verbatim: problem)
                    if !material.isEmpty { Button("Försök igen") { create(correction: nil) } } // A85
                }
            }

            if make == .questions, !model.quotaUsedUp {
                if model.newDrillHasNoRoom, let line = model.newDrillRoomLine {
                    // A154 (D241): the credits cover fewer than three questions. Said here, with Fyll på, instead of
                    // proposing an exam that cannot be saved.
                    Section {
                        Text(verbatim: line)
                        if model.shop != nil { Button(ShopText.refill) { showsCredits = true } }
                    }
                } else if let fitsAfterNo {
                    // A154 (K109/K110): the server said no to the asked number before making anything; this many fit.
                    // Kelly (kop.md §7): one button that makes the exam, the one at the bottom; it then says how many.
                    Section {
                        Text(verbatim: CreditText.examFits(fitsAfterNo))
                        if model.shop != nil { Button(ShopText.refill) { showsCredits = true } }
                    }
                }
            }

            if model.quotaUsedUp { // A99 (D175, Kelly): said before anything is sent, not as an error afterwards
                // Kelly Ke64 T2: with the largest text the long line filled the screen.
                Section {
                    Text(verbatim: typeSize.isAccessibilitySize
                         ? CreditText.usedUpShort(credits: model.quota?.isCredits == true)
                         : CreditText.usedUp(credits: model.quota?.isCredits == true))
                }
            } else if model.isOffline { // A104 (A103): said before the user has taken photos and waited
                Section {
                    Label("Ingen internetanslutning. Du kan lägga till material nu och skapa frågorna när du är uppkopplad.",
                          systemImage: "wifi.slash")
                }
            }

            if cameraDenied {
                Section {
                    Text("EarMind får inte använda kameran. Tillåt den i Inställningar, eller välj bilder ur bildbiblioteket.")
                    Button("Öppna Inställningar") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            }

            if !isFirstStart {
                Section {
                    // Kelly (2026-12-09): the name is optional here too, and the English already said so.
                    TextField("Provets namn (valfritt)", text: $title)
                        .accessibilityLabel("Provets namn, valfritt") // A95: a name of its own, not only the placeholder
                }
            }

            if !isFirstStart { // A106 (Ke63 §4.4; Kelly Ke64 L1: under the name, so the choice shows without scrolling): a new user makes questions; the choice shows from the second exam
                Section {
                    Picker("Gör", selection: $make) {
                        Text("Frågor").tag(Make.questions)
                        Text("Läs upp texten").tag(Make.text)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } header: {
                    Text("Gör").foregroundStyle(LumenColor.secondaryText)
                } footer: {
                    Group {
                        if make == .text {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("EarMind läser upp materialet som en löpande text, utan frågor. Du pausar och hoppar mellan meningar med AirPods.")
                                if model.quota?.isCredits != true { // Ke91: an account with credits sees only credits
                                    Text("Texten räknas som en fråga per påbörjade 800 tecken, ungefär en tredjedel av en boksida.")
                                }
                            }
                        }
                    }
                    .foregroundStyle(LumenColor.secondaryText)
                }
            }

            // A178 (Aron 2026-12-01: "Trycker jag New quiz så kommer det bara Create questions eller Read aloud, men
            // inte ett val som gör att jag bara kan spela in"): the free way with one's own voice (D263) is a choice
            // here too, beside the two. It closes Nytt prov and opens a new deck of one's own, as the row on Start.
            if !isFirstStart, model.ownDecks != nil {
                Section {
                    OwnDeckEntryRow(identifier: "newDrill.ownDecks") {
                        model.ownOffer.opensDecks = true
                        dismiss()
                    }
                }
            }

            Section {
                // A94: in the first start Fota sidor is the only row in the accent colour, and bold.
                let strong: Bool? = isFirstStart ? true : nil
                let plain: Bool? = isFirstStart ? false : nil
                Button { takePhotos() } label: { Self.materialRow(String(localized: "Fota sidor"), "camera.fill", Color.blue, strong) }
                PhotosPicker(selection: $photoItems, maxSelectionCount: 20, matching: .images) {
                    Self.materialRow(String(localized: "Välj bilder"), "photo.fill", Color.green, plain)
                }
                Button { isAddingText = true } label: { Self.materialRow(String(localized: "Skriv text"), "text.alignleft", Color.orange, plain) }
                Button { isImporting = true } label: { Self.materialRow(String(localized: "Lägg till dokument"), "doc.fill", Color.gray, plain) }
                if !isFirstStart { // A116 (D204, K81): a web page's text, read by the server
                    Button {
                        link = ""
                        askingLink = true
                    } label: {
                        Self.materialRow(String(localized: "Klistra in länk"), "link", Color.teal, plain)
                    }
                    .disabled(readingDocument)
                }
                if !isFirstStart { // A93 (Kelly Ke58): last, after the app's own ways; not in the first start (A94)
                    Button { chatGPT = ChatGPTStart(stage: .steps) } label: {
                        HStack(spacing: 12) {
                            Self.materialIcon("doc.on.clipboard", Color.indigo)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Gör med ChatGPT")
                                Text("Låt ChatGPT göra frågorna av dina filer")
                                    .font(.subheadline)
                                        .foregroundStyle(LumenColor.secondaryText)
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color(.tertiaryLabel))
                                .accessibilityHidden(true)
                        }
                    }
                }
                if !pages.isEmpty { thumbnails }
                if !pasted.isEmpty {
                    added(String(localized: "Text"), String(localized: "\(pasted.split(whereSeparator: \.isWhitespace).count) ord")) { pasted = "" }
                }
                ForEach(documents.indices, id: \.self) { i in
                    added(documents[i].name, String(localized: "Dokument")) { documents.remove(at: i) }
                }
                if !scannedPDFPages.isEmpty {
                    added(String(localized: "Skannad PDF"), String(localized: "\(scannedPDFPages.count) sidor")) { scannedPDFPages = [] }
                }
                if readingDocument {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Läser dokumentet …").foregroundStyle(LumenColor.secondaryText)
                    }
                }
            } header: {
                Group {
                    if isFirstStart {
                        // A94: one line of what to do, in the first section's header so it sits right under the
                        // navigation bar (Kelly 10:51: a row of its own left a gap above it).
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Börja med materialet till ditt nästa prov.")
                                .font(.body)
                                .fontWeight(.regular)
                                .textCase(nil)
                            Text("Material")
                        }
                    } else {
                        Text("Material")
                    }
                }
                .foregroundStyle(LumenColor.secondaryText)
            } footer: {
                Text(isFirstStart ? String(localized: "iOS frågar om kameran första gången. Fotona sparas inte.")
                                  : String(localized: "Foton, dokument och text skickas en gång för att göra frågorna och sparas inte."))
                    .foregroundStyle(LumenColor.secondaryText)
            }

            if isFirstStart {
                // A94 (Kelly `fs-2-nytt.png`): the name, the grade and the number of questions in one section under
                // the material, so the material is the first thing on the screen.
                Section {
                    TextField("Provets namn (valfritt)", text: $title)
                        .accessibilityLabel("Provets namn, valfritt") // A95
                    Picker("Vilken årskurs?", selection: $grade) { // A88, as `GradeChoice`
                        Text("Hoppa över").tag(StudyProfile.Grade?.none)
                        ForEach(GradeChoice.choices, id: \.self) { choice in
                            Text(GradeChoice.label(choice)).tag(StudyProfile.Grade?.some(choice))
                        }
                    }
                    questionStepper
                } header: {
                    Text("Prov").foregroundStyle(LumenColor.secondaryText)
                } footer: {
                    questionsFooter
                }
            } else if make == .questions {
                Section {
                    questionStepper
                } footer: {
                    questionsFooter // D162: both answers are always made
                }

                GradeChoice(grade: $grade) // A88
            }
        }
        .readableColumn() // Ke110 §2: in the column on a wide screen
        .safeAreaInset(edge: .bottom) {
            // Kelly N3: the reason while the button is grey. A84 (D155): else what is left of the month's questions.
            // A160 (D258): while the server's model is down the button says so, with what still works, for two
            // minutes after the server's no; then it is itself again and a press asks anew.
            MainActionBar(title: NewQuizText.title(down: model.modelIsDown(), base: make == .text ? String(localized: "Skapa uppläsning")
                              : fitsAfterNo != nil ? String(localized: "Skapa \(DrillText.questions(settings.questions))") : String(localized: "Skapa frågor")),
                          note: model.modelIsDown() ? NewQuizText.downNote
                              : model.quotaUsedUp ? CreditText.usedUpShort(credits: model.quota?.isCredits == true) // Kelly: the long line is at the top
                              : hasNoRoom ? String(localized: "Krediterna räcker inte till ett prov.") // A154 (D241): the long line is at the top
                              : model.isOffline ? (make == .text ? String(localized: "Skapa uppläsning kräver internet.") : String(localized: "Skapa frågor kräver internet."))
                              : material.isEmpty ? String(localized: "Lägg till minst en sida, bild eller text.") : model.quota.map { $0.line + "." },
                          isDisabled: material.isEmpty || readingDocument || model.quotaUsedUp || model.isOffline || hasNoRoom
                              || model.modelIsDown()) {
                if make == .text { createText() } else { create(correction: nil) }
            }
            // A165 (D263): the server said no for credits or its model is down: the free way is said here, where the
            // user is, and its button closes Nytt prov (Start then opens "Spela in själv").
            .modifier(OwnDeckOfferPresenter(model: model))
            .onChange(of: model.ownOffer.opensDecks) { _, opens in if opens { dismiss() } }
            .task(id: model.modelDownAt) {
                guard let since = model.modelDownAt else { return }
                let left = RepetitionModel.modelDownWindow - Date().timeIntervalSince(since)
                if left > 0 { try? await Task.sleep(for: .seconds(left)) }
                if !Task.isCancelled { model.modelDownHasPassed() }
            }
        }
        .onAppear {
            if !gradeLoaded {
                grade = model.preferredGrade // A88
                settings = model.newDrillSettings // A89
                gradeLoaded = true
            }
            if let stagedReading, make == .questions {
                make = .text
                if title.isEmpty { title = String(localized: "Biologiprovet") }
                if pasted.isEmpty { pasted = String(localized: "Fotosyntesen. Växter tillverkar sin egen näring genom fotosyntes.") }
                if case .confirm(let draft) = stagedReading {
                    textDraft = draft
                    stage = .confirm
                }
            }
            if let stagedFits, fitsAfterNo == nil {
                fitsAfterNo = stagedFits
                settings.questions = stagedFits
                if pasted.isEmpty { pasted = String(localized: "Fotosyntes. Växter gör socker av koldioxid och vatten med ljusets energi.") }
            }
            if let stagedProblem, problem == nil {
                problem = stagedProblem
                if pasted.isEmpty { pasted = String(localized: "Fotosyntes. Växter gör socker av koldioxid och vatten med ljusets energi.") }
            }
        }
    }


    /// A154 (D241): the credits cover no exam (questions only; a text read aloud is counted on its own length).
    private var hasNoRoom: Bool { make == .questions && model.newDrillHasNoRoom }

    /// Under Antal frågor: when the credits cover fewer questions than the standard, that is said too.
    @ViewBuilder
    private var questionsFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            // (Not twice: after the server's no the same words stand at the top, with the button.)
            if !model.newDrillHasNoRoom, fitsAfterNo == nil, let line = model.newDrillRoomLine { Text(verbatim: line) }
            Text("Varje fråga får ett kort och ett långt svar.")
        }
        .foregroundStyle(LumenColor.secondaryText) // 1.1 (D334): a footnote in the grey that passes AA
    }

    /// A154: after "Fyll på" the credits are read again, and the number of questions is what they cover now (never
    /// more than the standard).
    private func creditsClosed() {
        Task {
            await model.refreshQuota()
            fitsAfterNo = nil
            if costStopsSave { problem = nil; costStopsSave = false }
            settings.questions = model.newDrillSettings.questions
            capQuestions()
        }
    }

    /// The stepper never stands above what is left (the quota may arrive after the form is shown).
    private func capQuestions() {
        let range = model.newDrillQuestionRange
        settings.questions = min(max(settings.questions, range.lowerBound), range.upperBound)
    }

    private var questionStepper: some View {
        // A99 (D175): never more questions than are left of the month's.
        Stepper(value: $settings.questions, in: model.newDrillQuestionRange) {
            // T24 L4: no number until the month's quota has come, so 20 is not shown and then lowered.
            LabeledContent("Antal frågor") { Text(verbatim: model.quotaIsKnown ? "\(settings.questions)" : "").foregroundStyle(LumenColor.secondaryText) }.monospacedDigit()
        }
    }

    /// Fota sidor. iOS asks about the camera the first time by itself; after a no the document camera would open
    /// black, so the form says what to do (Kelly Ke50 §2).
    private func takePhotos() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        cameraDenied = status == .denied || status == .restricted
        if !cameraDenied { isTakingPhotos = true }
    }

    /// Ke50 §3: "{6 foton, 1 PDF och 1 text}."
    private var materialLine: String {
        var parts: [String] = []
        let photos = pages.count + scannedPDFPages.count
        if photos > 0 { parts.append(photos == 1 ? String(localized: "1 foto") : String(localized: "\(photos) foton")) }
        if !documents.isEmpty { parts.append(documents.count == 1 ? String(localized: "1 dokument") : String(localized: "\(documents.count) dokument")) }
        if !pasted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { parts.append(String(localized: "1 text")) }
        guard let last = parts.popLast() else { return "" }
        return (parts.isEmpty ? last : parts.joined(separator: ", ") + String(localized: " och ") + last) + "."
    }

    /// A row of the material list: the symbol on a coloured square, as in Inställningar (SYSTEM §0.4).
    /// nonisolated: PhotosPicker builds its label outside the main actor (CI 43493961075).
    /// `strong`: nil = as the system's button rows (accent colour); true = bold in the accent colour; false = in the
    /// text colour (A94: in the first start only Fota sidor stands out).
    nonisolated private static func materialRow(_ title: String, _ symbol: String, _ color: Color,
                                                _ strong: Bool? = nil) -> some View {
        HStack(spacing: 12) {
            materialIcon(symbol, color)
            if strong == false {
                Text(title).foregroundStyle(Color.primary)
            } else {
                Text(title).fontWeight(strong == true ? .semibold : .regular)
            }
        }
    }

    nonisolated private static func materialIcon(_ symbol: String, _ color: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.white)
            .frame(width: 30, height: 30)
            .background(color, in: RoundedRectangle(cornerRadius: 7))
            .accessibilityHidden(true)
    }

    /// A93 point 2: an answer from ChatGPT pasted under Skriv text is shown as "Hittade n frågor med svar" and saved
    /// as it is, instead of being sent as material. The prompt itself (its example lines) is not an answer.
    private func offerImport() {
        guard !pasted.contains("<frågan>"), let found = ChatGPTImport.read(pasted) else { return }
        chatGPT = ChatGPTStart(stage: .found(found))
    }

    private var thumbnails: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(pages.indices, id: \.self) { i in
                    ZStack(alignment: .topTrailing) {
                        // D313: made small once and kept (`PageThumbnails`), not read from the whole page at
                        // every letter written in the form.
                        if let image = thumbnailImages.image(for: pages[i]) {
                            Image(uiImage: image).resizable().scaledToFill()
                                .frame(width: 64, height: 84).clipShape(RoundedRectangle(cornerRadius: 8))
                                .accessibilityLabel("Sida \(i + 1)") // A95
                        }
                        Button {
                            thumbnailImages.forget(pages[i])
                            pages.remove(at: i)
                        } label: {
                            Image(systemName: "xmark.circle.fill").font(.title3)
                                .foregroundStyle(Color.white, Color.black.opacity(0.6))
                                // D313: a finger's size to hit (it was the symbol's own 22 points); the symbol
                                // stands where it stood, in the page's upper corner.
                                .frame(width: 44, height: 44, alignment: .topTrailing)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Ta bort sida \(i + 1)")
                    }
                }
            }
        }
    }

    private func added(_ title: String, _ detail: String, remove: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).lineLimit(1)
                Text(verbatim: detail).font(.subheadline).foregroundStyle(LumenColor.secondaryText)
            }
            Spacer()
            Button(action: remove) { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                .buttonStyle(.plain)
                .accessibilityLabel("Ta bort \(title)")
        }
    }

    private var textSheet: some View {
        NavigationStack {
            // Toby T21: the sheet was a blank page with no cursor. Now the keyboard comes up by itself and an
            // empty editor says what it is for.
            ZStack(alignment: .topLeading) {
                TextEditor(text: $pasted)
                    .focused($textFocused)
                    .accessibilityLabel("Text") // A95: the editor had no name
                if pasted.isEmpty {
                    Text("Skriv eller klistra in text ur ditt material.")
                        .foregroundStyle(Color(.placeholderText))
                        .padding(.horizontal, 5)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 12)
            .task { textFocused = true }
                .navigationTitle("Skriv text")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Klar") { isAddingText = false } }
                }
        }
    }

    private func addPhotos(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data),
               let jpeg = ExamMaterials.jpeg(image) {
                pages.append(jpeg)
            }
        }
        photoItems = []
    }

    /// A116 (D204, Kevin's K81): the page's readable text becomes material like a document's text. What it costs is
    /// counted on the text, as for everything else.
    private func addLink(_ pasted: String) async {
        guard let address = FetchedPage.address(pasted) else {
            problem = String(localized: "Det ser inte ut som en länk.")
            return
        }
        readingDocument = true
        defer { readingDocument = false }
        do throws(DrillMakingError) {
            let page = try await model.maker.fetchPage(address)
            guard !page.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                problem = FetchedPage.unreadableLine
                return
            }
            let name = page.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            documents.append((name?.isEmpty == false ? name! : (URL(string: page.url ?? address)?.host ?? String(localized: "Länk")), page.text))
            if title.trimmingCharacters(in: .whitespaces).isEmpty, let name, !name.isEmpty { title = String(name.prefix(60)) }
        } catch {
            switch error {
            case .refused(let message): problem = message
            case .offline: problem = NetworkStatus.noNetworkLine
            case .tooFewCredits(let no): problem = no.message
            case .noMaterial, .server: problem = FetchedPage.unreadableLine
            case .modelDown: problem = ServerTrouble.line
            }
        }
    }

    private func addDocuments(_ urls: [URL]) async {
        readingDocument = true
        defer { readingDocument = false }
        for url in urls {
            let name = url.lastPathComponent
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if url.pathExtension.lowercased() == "docx" {
                // iOS cannot read Word: the server does (K45 doc_text, no model, no cost).
                guard let data = try? Data(contentsOf: url) else { problem = String(localized: "\(name) gick inte att öppna."); continue }
                do {
                    let text = try await model.maker.documentText(docx: data)
                    documents.append((name, text))
                } catch {
                    problem = String(localized: "\(name) gick inte att läsa. Spara det som PDF och lägg till det i stället.")
                }
                continue
            }
            do {
                let text = try DocumentText.read(url)
                documents.append((name, text))
            } catch {
                if url.pathExtension.lowercased() == "pdf" {
                    // A scanned PDF has no text: its pages go as photos.
                    let scanned = await ExamMaterials.pages(from: url)
                    if scanned.isEmpty { problem = String(localized: "\(name) har ingen text som går att läsa. Fota sidorna i stället.") } else { scannedPDFPages += scanned }
                } else {
                    problem = String(localized: "\(name) har ingen text som går att läsa. Fota sidorna i stället.")
                }
            }
        }
    }

    // MARK: Läser materialet

    private nonisolated static var questionSteps: [String] { [String(localized: "Läser sidorna"), String(localized: "Tar reda på ämne och årskurs"), String(localized: "Gör frågor"), String(localized: "Skriver svar")] }
    /// A106 (Ke63 §5).
    private nonisolated static var textSteps: [String] { [String(localized: "Läser sidorna"), String(localized: "Tar reda på ämne och årskurs"), String(localized: "Gör texten klar för uppläsning")] }
    private var steps: [String] { make == .text ? Self.textSteps : Self.questionSteps }

    private var makingView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
                Text("Läser ditt material").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                if !materialLine.isEmpty { Text(verbatim: materialLine).foregroundStyle(LumenColor.secondaryText) }
            }
            VStack(alignment: .leading, spacing: 14) {
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 12) {
                        Group {
                            if i < stepsDone {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            } else if i == stepsDone {
                                ProgressView()
                            } else {
                                Image(systemName: "circle").foregroundStyle(.tertiary)
                            }
                        }
                        .font(.title3)
                        .frame(width: 28)
                        .accessibilityHidden(true) // A95: "klart" and "pågår" are the row's value
                        Text(verbatim: steps[i])
                            .foregroundStyle(i <= stepsDone ? Color.primary : LumenColor.secondaryText)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(i < stepsDone ? String(localized: "klart") : i == stepsDone ? String(localized: "pågår") : "")
                }
            }
            Text("Det tar ungefär en minut. Du kan lämna appen.").font(.subheadline).foregroundStyle(LumenColor.secondaryText)
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func create(correction: String?) {
        problem = nil
        fitsAfterNo = nil
        costStopsSave = false
        stage = .making
        stepsDone = 0
        answering?.cancel()
        isAnswering = false
        // A correction is made again from K45's notes, never from the photos (B4: they are not kept anyway).
        let material = correction != nil && draft != nil ? DrillMaterial(text: draft?.notes ?? "") : self.material
        let settings = self.settings
        let summary = draft?.summary
        model.preferredGrade = grade // A88: chosen again next time
        let gradeCode = grade?.rawValue ?? summary?.grade // K52: the profile's code, or what the summary found
        making = Task {
            // K45 step 1 is one call: the first two marks follow the clock, "Gör frågor" ends with the answer.
            let ticks = Task {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
                stepsDone = max(stepsDone, 1)
                try? await Task.sleep(for: .seconds(4))
                if Task.isCancelled { return }
                stepsDone = max(stepsDone, 2)
            }
            defer { ticks.cancel() }
            do throws(DrillMakingError) {
                let made = try await model.make(material, settings: settings, correction: correction,
                                                subject: summary?.subject, grade: gradeCode)
                guard !Task.isCancelled else { return }
                stepsDone = 3
                draft = made
                self.correction = ""
                stage = .confirm
                writeAnswers()
            } catch {
                guard !Task.isCancelled else { return }
                if case .tooFewCredits(let no) = error, draft == nil {
                    // A154 (D239, D241): nothing was made. The model has kept what the server said fits: the number
                    // is lowered to that, or, when no exam fits, the form says so with Fyll på.
                    stage = .material
                    capQuestions()
                    fitsAfterNo = no.canMakeAnExam ? settings.questions : nil
                    let line = no.canMakeAnExam ? CreditText.examFits(settings.questions) : (model.newDrillRoomLine ?? no.message)
                    AccessibilityNotification.Announcement(line).post()
                    return
                }
                if error == .modelDown, draft == nil { // A160 (D258): the button says it, not an error
                    stage = .material
                    AccessibilityNotification.Announcement(NewQuizText.title(down: true, base: "") + ". " + NewQuizText.downNote).post()
                    return
                }
                problem = error.userMessage
                if case .tooFewCredits = error { costStopsSave = true } // the answers' no: Fyll på under the words
                stage = draft == nil ? .material : .confirm
            }
        }
    }

    /// A106 (D185, K70 `/exam read`): the material cleaned for reading aloud. Nothing is saved or counted until
    /// "Ser rätt ut".
    private func createText() {
        problem = nil
        stage = .making
        stepsDone = 0
        let material = self.material
        let name = title.trimmingCharacters(in: .whitespaces)
        let gradeCode = grade?.rawValue
        making = Task {
            let ticks = Task {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
                stepsDone = max(stepsDone, 1)
                try? await Task.sleep(for: .seconds(4))
                if Task.isCancelled { return }
                stepsDone = max(stepsDone, 2)
            }
            defer { ticks.cancel() }
            do throws(DrillMakingError) {
                let made = try await model.readText(material, grade: gradeCode, title: name.isEmpty ? nil : name)
                guard !Task.isCancelled else { return }
                textDraft = made
                stage = .confirm
            } catch {
                guard !Task.isCancelled else { return }
                stage = .material
                if error == .modelDown { // A160 (D258): the button says it, not an error
                    AccessibilityNotification.Announcement(NewQuizText.title(down: true, base: "") + ". " + NewQuizText.downNote).post()
                    return
                }
                problem = error.userMessage
            }
        }
    }

    /// Ke63 `lasa/las-stammer.png`: the headings with what is under each, how long the text is, and what it counts as
    /// before the sound is made.
    private var textConfirmView: some View {
        Form {
            if let draft = textDraft {
                Section {
                    if !draft.summary.subject.isEmpty { LabeledContent("Ämne") { Text(verbatim: draft.summary.subject).foregroundStyle(LumenColor.secondaryText) } }
                    if !draft.summary.grade.isEmpty { LabeledContent("Årskurs") { Text(verbatim: draft.summary.grade).foregroundStyle(LumenColor.secondaryText) } }
                }

                let headings = Self.headings(draft.parts)
                Section {
                    ForEach(Array(headings.enumerated()), id: \.offset) { _, heading in
                        LabeledContent(heading.title) { Text(verbatim: heading.paragraphs == 1 ? String(localized: "1 stycke") : String(localized: "\(heading.paragraphs) stycken")).foregroundStyle(LumenColor.secondaryText) }
                    }
                    if headings.isEmpty, let first = draft.parts.first {
                        Text(verbatim: first.long).lineLimit(3)
                    }
                } header: {
                    Text(headings.isEmpty ? String(localized: "Texten börjar") : String(localized: "Rubriker")).foregroundStyle(LumenColor.secondaryText)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cirka \(ReadingText.minutes(draft.drill)) min. Sidnummer och sidhuvuden är borttagna.")
                        if draft.truncated {
                            Text("Materialet var för långt. EarMind läser upp de första cirka \(max(1, draft.chars / 2400)) sidorna. Gör ett prov till av resten.")
                                .foregroundStyle(Color.primary)
                        }
                        if let warning = draft.warning { Text(verbatim: warning) }
                    }
                    .foregroundStyle(LumenColor.secondaryText)
                }

                DrillVoiceChoice(voice: $voice) // A84 (D151): before the sound is made
            }
        }
        .readableColumn() // Ke110 §2: in the column on a wide screen
        .safeAreaInset(edge: .bottom) {
            MainActionBar(title: String(localized: "Ser rätt ut"), note: textDraft.map(countsLine), isDisabled: textDraft.map(tooLong) ?? true) {
                if let textDraft { saveText(textDraft) }
            }
        }
    }

    private static func headings(_ parts: [DrillItem]) -> [(title: String, paragraphs: Int)] {
        var found: [(title: String, paragraphs: Int)] = []
        for part in parts {
            if part.part == .heading {
                found.append((part.long, 0))
            } else if !found.isEmpty {
                found[found.count - 1].paragraphs += 1
            }
        }
        return found
    }

    /// The month's questions do not cover the text (K70 `counts_as`).
    private func tooLong(_ draft: DrillTextDraft) -> Bool {
        guard let quota = model.quota else { return false }
        if quota.isCredits { return (draft.cost ?? 0) > quota.left } // A131 (D213, K90): the server's cost
        return draft.countsAs > quota.left
    }

    /// What saving the text costs, or why it cannot be saved. Ke111 §7: one currency, credits (D213). While the
    /// account's credits are not known nothing is said: "Texten räknas som 1 fråga." stood here then, in a
    /// currency the app no longer has. (The lines in questions below are only for a server that answers in them.)
    private func countsLine(_ draft: DrillTextDraft) -> String {
        guard let quota = model.quota else { return "" }
        if quota.isCredits { // A131 (D213, Ke71): in credits, with the server's number; nothing is counted here
            guard let cost = draft.cost else { return "" }
            return cost > quota.left ? CreditText.notEnough(cost: cost, left: quota.left, resetsDay: quota.resetsDay)
                : CreditText.sayLine(cost: cost)
        }
        if draft.countsAs > quota.left {
            return String(localized: "Texten räknas som \(DrillText.questions(draft.countsAs)), och du har \(quota.left) kvar den här månaden. ")
                + String(localized: "Ta bort några sidor, eller vänta till den 1 \(ChatGPTImportView.nextMonth()).")
        }
        return String(localized: "\(ReadingText.countsAs(draft.countsAs)) \(quota.left - draft.countsAs) kvar sedan.")
    }

    private func saveText(_ draft: DrillTextDraft) {
        let name = title.trimmingCharacters(in: .whitespaces)
        var made = draft.drill
        if !name.isEmpty { made.title = name }
        made.voiceModel = voice
        let drill = model.save(made)
        onSaved(drill)
        dismiss()
    }

    /// Step 2 of K45 while the summary is read (R1: answers within 90 s).
    private func writeAnswers() {
        guard let draft, draft.items.contains(where: { $0.short.isEmpty }) else { return }
        isAnswering = true
        let settings = self.settings
        answering = Task {
            do throws(DrillMakingError) {
                let items = try await model.maker.answers(for: draft.items, summary: draft.summary, notes: draft.notes,
                                                          longWords: settings.length.words)
                guard !Task.isCancelled, self.draft?.items.map(\.id) == draft.items.map(\.id) else { return }
                self.draft?.items = items
            } catch {
                guard !Task.isCancelled else { return }
                if case .tooFewCredits(let no) = error {
                    // A154: the answers are counted on the questions as they came out, and the credits fell short.
                    problem = no.message
                    costStopsSave = true
                } else {
                    problem = String(localized: "EarMind kunde inte skriva svaren just nu. Försök igen om en stund.")
                }
            }
            isAnswering = false
        }
    }

    // MARK: Stämmer det här?

    private var missingAnswers: Int { draft?.items.filter { $0.short.isEmpty }.count ?? 0 }
    /// "Ser rätt ut" waits for the answers; once they are written, the questions without one are left out.
    private var answersMissing: Bool {
        guard let draft else { return true }
        return isAnswering || !draft.items.contains { !$0.short.isEmpty }
    }

    private var confirmView: some View {
        ScrollViewReader { scroll in
        Form {
            if let draft {
                // A154 (Toby's T55 run 44708423048, the real server): the credits did not cover the finished exam,
                // the save was stopped, and the words stood at the end of the form, below the screen: "Ser rätt
                // ut" looked as if it did nothing. They stand first now, and the form goes there.
                if costStopsSave, let problem {
                    Section {
                        Text(verbatim: problem)
                        if model.shop != nil { Button(ShopText.refill) { showsCredits = true } }
                    }
                    .id(Self.costStopID)
                }

                Section {
                    LabeledContent("Ämne") { Text(verbatim: draft.summary.subject).foregroundStyle(LumenColor.secondaryText) }
                    if !draft.summary.grade.isEmpty { LabeledContent("Årskurs") { Text(verbatim: draft.summary.grade).foregroundStyle(LumenColor.secondaryText) } }
                }

                Section {
                    Text(verbatim: draft.summary.covers)
                } header: { Text("Provet handlar om").foregroundStyle(LumenColor.secondaryText) }

                Section {
                    TextField("Till exempel ”Det är åk 8” eller ”Ta inte med cellandning”", text: $correction, axis: .vertical)
                        .accessibilityLabel("Rättelse") // A95
                    Button("Gör om med rättelsen") { create(correction: correction) }
                        .disabled(correction.trimmingCharacters(in: .whitespaces).isEmpty)
                } header: {
                    Text("Något fel? Skriv det").foregroundStyle(LumenColor.secondaryText)
                }

                Section {
                    ForEach(draft.items.prefix(5)) { item in
                        Text(verbatim: item.shownQuestion) // A102
                    }
                    if draft.items.count > 5 { Text("och \(draft.items.count - 5) till").foregroundStyle(LumenColor.secondaryText) }
                } header: {
                    Text("Frågor").foregroundStyle(LumenColor.secondaryText)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if let note = draft.note { Text(verbatim: note) } // K51 (D159)
                        Text("\(DrillText.questions(draft.items.count)). Du kan ändra, ta bort och lägga till efteråt.")
                    }
                    .foregroundStyle(LumenColor.secondaryText)
                }

                // K51: a question whose answer could not be written ("Gör om"); the others can be saved.
                if !isAnswering, missingAnswers > 0, missingAnswers < draft.items.count, problem == nil {
                    Section {
                        Text("\(DrillText.questions(missingAnswers)) fick inget svar.")
                        Button("Gör om") { writeAnswers() }
                    }
                }

                if let problem, !costStopsSave { // (the credits' no stands first in the form)
                    Section {
                        Text(verbatim: problem)
                        if answersMissing && !isAnswering { Button("Försök igen") { self.problem = nil; writeAnswers() } }
                    }
                }

                DrillVoiceChoice(voice: $voice) // A84 (D151): before the sound is made, it cannot be changed afterwards
            }
        }
        .readableColumn() // Ke110 §2: in the column on a wide screen
        .safeAreaInset(edge: .bottom) {
            // A154: by the button too, where the eye is when it has just been pressed.
            MainActionBar(title: isAnswering ? String(localized: "Skriver svar …") : String(localized: "Ser rätt ut"),
                          note: costStopsSave ? String(localized: "Krediterna räcker inte till provet.") : nil,
                          isBusy: isAnswering || isSaving,
                          isDisabled: answersMissing || isSaving) {
                if let draft { save(draft) }
            }
        }
        .onChange(of: costStopsSave) { _, stopped in
            // D313: with Reduce Motion the form is simply at the line; it does not roll there.
            if stopped { withAnimation(SayMotion.scroll(SayMotion.reduces(systemReduceMotion))) { scroll.scrollTo(Self.costStopID, anchor: .top) } }
        }
        }
    }

    private static let costStopID = "cost-stop"

    private func save(_ draft: DrillDraft) {
        let name = title.trimmingCharacters(in: .whitespaces)
        let subject = draft.summary.subject.trimmingCharacters(in: .whitespaces)
        var made = Drill(title: name.isEmpty ? (subject.isEmpty ? String(localized: "Nytt prov") : String(localized: "\(subject)provet")) : name,
                         summary: draft.summary, items: draft.items.filter { !$0.short.isEmpty },
                         questionCount: settings.questions, longWords: settings.length.words)
        made.voiceModel = voice // A84: sent with the first save
        isSaving = true
        let exam = made
        Task {
            defer { isSaving = false }
            // A154 (D239, "annars kostnaden före sparandet"): the server's exact cost of the finished exam, asked
            // before it is saved. An exam the credits do not cover is not saved and then refused: it stays here,
            // with what it costs and Fyll på. No answer (no network) is not a no; the save goes on as before.
            if let quota = model.quota, let cost = await model.examCost(exam), !ExamRoom.covers(cost: cost, left: quota.left) {
                problem = CreditText.notEnough(cost: cost.cost, left: cost.remaining ?? quota.left, resetsDay: quota.resetsDay)
                costStopsSave = true
                return
            }
            costStopsSave = false
            let drill = model.save(exam)
            onSaved(drill)
            dismiss()
        }
    }
}
