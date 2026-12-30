import SwiftUI
import UIKit

/// A79–A81 (D142), rebuilt in A87 (D160, Kelly Ke53 `apple/fragor.png`): one exam as the system's list. The title is
/// the navigation title, the questions are rows in playing order (tap to edit), Dela and a "…" menu sit in the
/// toolbar (Börja om, Publicera prov, Ändra ordning, Ta bort provet), and **Starta prov** is fixed at the bottom so
/// the next step shows with 20 questions too. No dialog asks where to start: the button says "Fortsätt" when there is
/// a place to go on from.
struct DrillView: View {
    let model: RepetitionModel
    let drillID: UUID
    /// For the pictures (repShare, repShareReady): the list opens at the line about Dela, under the questions, which is
    /// below the edge otherwise (1.1 nästa, point 60).
    var showsShare = false
    @State private var editing: EditTarget?
    @State private var checkingControls = false
    @State private var showsCredits = false // T55
    @State private var pendingIndex = 0
    @State private var share: DrillShareResult?
    @State private var showsShareSheet = false
    @State private var shareProblem: String?
    @State private var isSharing = false
    @State private var confirmDelete = false
    @State private var publishing = false // A83
    @State private var showsChatGPT = false // A93
    @State private var editMode: EditMode = .inactive
    /// Ke110 §2 (D335): on a wide screen the list lies in the column, and so does the title, as the list's first row.
    @State private var hasColumn = false
    /// N6 (D362, Kelly vandkort-ipad.md §1.2): the cards open as a full-screen cover.
    @State private var showsFlashcards = false
    @AppStorage("repetition.controlsChecked") private var controlsChecked = false
    /// A106 (Ke63 §4.1): a text's presses mean other things, so the check is shown the first time a text is started.
    @AppStorage("repetition.textControlsChecked") private var textControlsChecked = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    struct EditTarget: Identifiable, Equatable {
        let id: UUID
        let isNew: Bool
    }

    private var drill: Drill? { model.store.drill(drillID) }

    /// The title is the list's first row: with the largest text (SYSTEM §10) and on a wide screen (Ke110 §2).
    private var titleIsInList: Bool { typeSize.isAccessibilitySize || hasColumn }

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn
    /// Punkt 55: the first question's (or the text's) sound, to say when it is ready.
    private var firstSoundReady: Bool {
        guard let drill else { return false }
        return drill.isText ? model.audio.reading(for: drill, part: 0) != nil : model.audio.track(for: drill, at: 0) != nil
    }

    var body: some View {
        Group {
            if let drill {
                if drill.isText { textContent(drill) } else { content(drill) } // A106 (D185)
            } else {
                ContentUnavailableView("Provet finns inte längre", systemImage: "doc")
            }
        }
        .readsReadableColumn($hasColumn)
        .onChange(of: firstSoundReady) { was, now in // punkt 55: VoiceOver hears it, the button changes silently
            if !was, now, let drill { AccessibilityNotification.Announcement(ReadingStarts.soundReady(isText: drill.isText)).post() }
        }
        // On a wide screen the bar's big title would stand at the window's edge, beside the column: the title is
        // the list's first row there, and the bar is empty.
        .navigationTitle(DrillText.barTitle(drill?.title ?? String(localized: "Prov"), inList: titleIsInList, largeText: typeSize.isAccessibilitySize))
        .navigationBarTitleDisplayMode(titleIsInList ? .inline : .large)
        .toolbar {
            if let drill { barItems(drill) }
        }
        .fullScreenCover(isPresented: $showsFlashcards) {
            // N6: the round under way or a new one with the "Inte än" cards first, kept on the phone after each card.
            if let drill { FlashcardsView(drill: drill, store: model.flashcards) { showsFlashcards = false } }
        }
        .sheet(item: $editing) { target in
            if let drill {
                DrillItemEditor(model: model, drill: drill, itemID: target.isNew ? nil : target.id)
            }
        }
        .sheet(isPresented: $checkingControls) {
            if let drill {
                ControlCheckView(hub: model.remote, sound: firstQuestionSound(drill), forText: drill.isText, help: model) {
                    if drill.isText { textControlsChecked = true } else { controlsChecked = true }
                    checkingControls = false
                    let index = pendingIndex
                    Task { await model.start(drill, at: index) }
                } onLater: {
                    checkingControls = false
                }
            }
        }
        .sheet(isPresented: $publishing) { if let drill { PublishSheet(model: model, drill: drill) } } // A83
        .sheet(isPresented: $showsCredits) { CreditsSheet(model: model) } // T55
        .sheet(isPresented: $showsChatGPT) { // A93 (D169): the exam's questions go into the prompt, new ones are added
            if let drill {
                ChatGPTImportView(model: model, title: drill.title,
                                  questions: max(model.newDrillSettings.questions, drill.items.count + 5),
                                  drill: drill) { _ in }
            }
        }
        .sheet(isPresented: $showsShareSheet) {
            if let share, let drill {
                ActivityView(text: String(localized: "Plugga \(drill.title) med mig i EarMind"), url: share.url)
                    .presentationDetents([.medium, .large])
            }
        }
        .alert("Det gick inte att dela", isPresented: Binding(get: { shareProblem != nil },
                                                              set: { if !$0 { shareProblem = nil } })) {
            Button("Okej") { shareProblem = nil }
        } message: {
            Text(verbatim: shareProblem ?? "")
        }
        .confirmationDialog("Ta bort \(drill?.title ?? String(localized: "provet"))?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Ta bort provet", role: .destructive) {
                if let drill { model.delete(drill) }
                dismiss()
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text(drill?.isText == true
                 ? String(localized: "Texten och ljudet försvinner från alla dina enheter. Kopior som du har delat finns kvar hos de andra.")
                 : String(localized: "Frågorna, svaren och ljudet försvinner från alla dina enheter. Kopior som du har delat finns kvar hos de andra."))
        }
        .task { if let drill, !model.isAudioReady(drill) || drill.needsUpload == true { model.prepareAudio(drill) } }
    }

    @ToolbarContentBuilder
    private func barItems(_ drill: Drill) -> some ToolbarContent {
        if editMode.isEditing {
            ToolbarItem(placement: .confirmationAction) {
                Button("Klar") { withAnimation { editMode = .inactive } }
            }
        } else {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !DrillShareGate.isOffered(model.store.drill(drill.id) ?? drill) {
                    // A110 (D198): hidden, not grey, until the exam has been started; the line under the list says why.
                } else if isSharing {
                    ProgressView().accessibilityLabel("Gör en länk")
                } else {
                    Button {
                        shareTapped(drill)
                    } label: {
                        Label("Dela", systemImage: "square.and.arrow.up")
                    }
                    // D143: otherwise the receiver would make the same sound again. A104: a link needs the network.
                    .disabled(!model.isAudioReady(drill) || model.isOffline)
                    // Punkt 67: a grey Dela says why to VoiceOver.
                    .accessibilityHint(ShareHint.hint(audioReady: model.isAudioReady(drill), offline: model.isOffline) ?? "")
                }
                Menu {
                    if drill.isText {
                        if model.savedSentence(drill) != nil {
                            Button("Börja om från början", systemImage: "arrow.counterclockwise") { begin(drill, at: 0) }
                        }
                    } else if model.savedIndex(drill) != nil {
                        Button("Börja om från fråga 1", systemImage: "arrow.counterclockwise") { begin(drill, at: 0) }
                    }
                    if model.canPublish, drill.publication == nil, // A83 (Ke52)
                       DrillShareGate.isOffered(model.store.drill(drill.id) ?? drill) { // A110 (D198)
                        Button("Publicera prov", systemImage: "building.columns") { publishing = true }
                            .disabled(!model.isAudioReady(drill) || model.isOffline) // A104
                    }
                    if !drill.isText { // Ke63: a text has no order to change and no questions to add
                        Button("Ändra ordning", systemImage: "arrow.up.arrow.down") {
                            withAnimation { editMode = .active }
                        }
                        Button("Gör med ChatGPT", systemImage: "doc.on.clipboard") { showsChatGPT = true } // A93
                    }
                    Divider()
                    Button("Ta bort provet", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Label("Mer", systemImage: "ellipsis.circle")
                }
            }
        }
    }

    private func content(_ drill: Drill) -> some View {
        let saved = model.savedIndex(drill)
        let canStart = model.canStart(drill)
        return List {
            Section {
                if titleIsInList { WrappingTitleRow(title: drill.title) }
                statusLine(drill)
                    .listRowBackground(Color.clear)
                    // Punkt 53: room above, so the figures of "3 frågor" are not cut at the top under the title.
                    .listRowInsets(EdgeInsets(top: 6, leading: 4, bottom: 0, trailing: 4))
                    .listRowSeparator(.hidden)
            }

            if model.isOffline { // A104 (A103): said once, quietly; playing works, Dela and Publicera wait
                Section {
                    Label("Ingen internetanslutning. Dela och Publicera fungerar när du är uppkopplad.",
                          systemImage: "wifi.slash")
                        .font(.subheadline)
                        .foregroundStyle(LumenColor.secondaryText)
                }
            }

            if model.quotaExceeded(drill) { // A84 (D155): the month's questions are used up
                Section { // A104: say what happened, then the way on
                    Text(verbatim: usedUp(drill))
                    refillButton
                    if model.canPublish {
                        NavigationLink("Hämta andras prov") { SchoolExamsView(model: model) }
                    }
                }
            }

            // N6 (Kelly §1.2): the first row above the questions, also when the sound is not ready; none without questions
            if let entry = model.flashcards.entry(for: drill) {
                Section {
                    FlashcardsRow(entry: entry) { showsFlashcards = true }
                }
            }

            Section {
                ForEach(Array(drill.items.enumerated()), id: \.element.id) { number, item in
                    Button {
                        editing = EditTarget(id: item.id, isNew: false)
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            // In a button's label `.primary` is the tint: the rows are the label colour.
                            Text(verbatim: "\(number + 1)").monospacedDigit().foregroundStyle(LumenColor.secondaryText)
                                .accessibilityLabel("Fråga \(number + 1)") // A95: not a bare number
                            VStack(alignment: .leading, spacing: 2) {
                                // A102 (K66): the screen shows numbers and formulas as written; the voice reads the
                                // spoken text. An exam without the field shows what it always did.
                                Text(verbatim: item.shownQuestion).fontWeight(.semibold).foregroundStyle(Color.primary)
                                if model.isReadingAloudOff(drill) {
                                    // A112 (D200): no sound for now, so the answer is here to read, all of it.
                                    Text(verbatim: item.shownLong).font(.subheadline).foregroundStyle(Color.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                } else {
                                    Text(verbatim: item.shownShort).font(.subheadline).foregroundStyle(LumenColor.secondaryText).lineLimit(1)
                                }
                                // A99 (D176, Kelly): quiet, and nothing on a question of normal length.
                                if let length = item.lengthClass?.label {
                                    Text(verbatim: length).font(.footnote).foregroundStyle(LumenColor.secondaryText)
                                }
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color(.tertiaryLabel))
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityHint("Ändrar frågan")
                }
                .onMove { from, to in
                    var changed = drill
                    changed.items.move(fromOffsets: from, toOffset: to)
                    model.save(changed)
                }
                .onDelete { offsets in
                    var changed = drill
                    changed.items.remove(atOffsets: offsets)
                    guard !changed.items.isEmpty else { return }
                    model.save(changed)
                }
                Button {
                    editing = EditTarget(id: UUID(), isNew: true)
                } label: {
                    Label("Lägg till fråga", systemImage: "plus.circle.fill")
                }
                .id(ShowsShareLine.row)
            } header: {
                Text("Frågor").foregroundStyle(LumenColor.secondaryText)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: footnote(drill))
                    if !DrillShareGate.isOffered(drill) { Text(verbatim: DrillShareGate.startFirstLine) } // A110 (D198)
                }
                .foregroundStyle(LumenColor.secondaryText)
            }

            if !drill.summary.covers.isEmpty {
                Section {
                    Text(verbatim: drill.summary.covers)
                } header: { Text("Sammanfattning").foregroundStyle(LumenColor.secondaryText) }
            }

            if model.canPublish, let publication = drill.publication { // A83 (Ke52 "Publicerat")
                Section {
                    PublishedRow(model: model, drill: drill, publication: publication, editing: $publishing)
                }
            }
        }
        .readableColumn() // Ke110 §2: in the column on a wide screen
        .listStyle(.insetGrouped)
        .environment(\.editMode, $editMode)
        .modifier(ShowsShareLine(isOn: showsShare))
        .safeAreaInset(edge: .bottom) {
            // A100 (K62): when the sound cannot be made the button is grey with the reason under it, no spinner.
            // A112 (D200): while reading aloud is off the calm line stands under the button, also for an exam that is not
            // started (Starta prov then asks again and costs nothing, K78).
            let soundProblem = canStart && !model.isReadingAloudOff(drill) ? nil : model.audio.problem(for: drill)
            MainActionBar(title: canStart ? (saved == nil ? String(localized: "Starta prov") : String(localized: "Fortsätt"))
                              : (soundProblem == nil ? String(localized: "Gör ljudet …") : String(localized: "Starta prov")),
                          systemImage: "play.fill",
                          // A104: while the sound is being made, the line says why the button is grey.
                          note: soundProblem ?? (canStart ? nil : String(localized: "Ljudet görs. Du kan starta när första frågan är klar.") as String?)
                              ?? startCost(drill)?.line
                              ?? saved.map { String(localized: "Du var på fråga \($0 + 1) av \(drill.items.count).") }
                              ?? String(localized: "Spelas i dina AirPods. Mikrofonen används inte."),
                          isBusy: (!canStart && soundProblem == nil) || model.isStartingAudio(drill),
                          // A112b (Kelly U1): blue for questions and for a text while reading aloud is off; the player
                          // then shows the text and is stepped by hand.
                          isDisabled: !model.isReadingAloudOff(drill)
                              && (!canStart || model.isStartingAudio(drill) || startCost(drill)?.tooMany == true),
                          // Kelly 1.1 nästa, punkt 13: the grey button with "Det här kostar … Du har … kvar" gets its
                          // next step, the same packs as under Spela on Start.
                          noteLink: soundProblem == nil && startCost(drill)?.tooMany == true && model.shop != nil
                              ? (ShopText.refill, { showsCredits = true }) : nil) {
                begin(drill, at: saved ?? 0)
            }
        }
    }

    /// A106 (D185, Kelly Ke63 `lasa/text.png`): a text read aloud. The whole text in one card, the headings bold; a
    /// tap on a sentence starts the player there. Starta prov is fixed at the bottom, as for questions.
    private func textContent(_ drill: Drill) -> some View {
        let saved = model.savedSentence(drill)
        let canStart = model.canStart(drill)
        return List {
            Section {
                if titleIsInList { WrappingTitleRow(title: drill.title) }
                statusLine(drill)
                    .listRowBackground(Color.clear)
                    // Punkt 53: room above, so the figures of "3 frågor" are not cut at the top under the title.
                    .listRowInsets(EdgeInsets(top: 6, leading: 4, bottom: 0, trailing: 4))
                    .listRowSeparator(.hidden)
            }

            if model.isOffline { // A104
                Section {
                    Label("Ingen internetanslutning. Dela och Publicera fungerar när du är uppkopplad.",
                          systemImage: "wifi.slash")
                        .font(.subheadline)
                        .foregroundStyle(LumenColor.secondaryText)
                }
            }

            if model.quotaExceeded(drill) {
                Section {
                    Text(verbatim: usedUp(drill))
                    refillButton
                    if model.canPublish {
                        NavigationLink("Hämta andras prov") { SchoolExamsView(model: model) }
                    }
                }
            }

            Section {
                SentenceText(parts: drill.readingParts) { sentence in begin(drill, at: sentence) }
                    .padding(.vertical, 6)
                    .accessibilityLabel(drill.readingParts.map { $0.sentences.joined(separator: " ") }.joined(separator: "\n"))
                    .accessibilityHint("Starta prov läser upp texten.")
                    // Punkt 59: VoiceOver reads the text as one; an action per paragraph starts the reading there.
                    .accessibilityActions {
                        ForEach(ReadingStarts.starts(drill.readingParts), id: \.sentence) { start in
                            Button(start.name) { begin(drill, at: start.sentence) }
                        }
                    }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if !voiceOverOn { Text("Tryck på en mening för att börja där.") } // punkt 59: VoiceOver has the actions
                    if !DrillShareGate.isOffered(drill) { Text(verbatim: DrillShareGate.startFirstLine) } // A110 (D198)
                }
                .foregroundStyle(LumenColor.secondaryText)
            }

            if model.canPublish, let publication = drill.publication {
                Section {
                    PublishedRow(model: model, drill: drill, publication: publication, editing: $publishing)
                }
            }
        }
        .readableColumn() // Ke110 §2: in the column on a wide screen
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            // A112 (D200): while reading aloud is off the calm line stands under the button, also for an exam that is not
            // started (Starta prov then asks again and costs nothing, K78).
            let soundProblem = canStart && !model.isReadingAloudOff(drill) ? nil : model.audio.problem(for: drill)
            MainActionBar(title: canStart ? (saved == nil ? String(localized: "Starta prov") : String(localized: "Fortsätt"))
                              : (soundProblem == nil ? String(localized: "Gör ljudet …") : String(localized: "Starta prov")),
                          systemImage: "play.fill",
                          note: soundProblem ?? (canStart ? nil : String(localized: "Ljudet görs. Du kan starta när början är klar.") as String?)
                              ?? startCost(drill)?.line
                              ?? saved.map { String(localized: "Du var på mening \($0 + 1) av \(drill.sentenceCount).") }
                              ?? String(localized: "Spelas i dina AirPods. Mikrofonen används inte."),
                          isBusy: (!canStart && soundProblem == nil) || model.isStartingAudio(drill),
                          // A112 (Kelly U1): a text can always be opened while reading aloud is off: the player shows
                          // it and the sentence is moved by hand.
                          isDisabled: !model.isReadingAloudOff(drill)
                              && (!canStart || model.isStartingAudio(drill) || startCost(drill)?.tooMany == true)) {
                begin(drill, at: saved ?? 0)
            }
        }
    }

    /// A107 (D191, Kelly Ke64b N1): the month's questions are counted at Starta prov, so an exam that is not started
    /// says what it counts as before the button is pressed, and the button is grey when the month does not cover it.
    /// Nil for a started exam and while the quota is not known.
    private func startCost(_ drill: Drill) -> (line: String, tooMany: Bool)? {
        guard model.awaitsAudioStart(drill), !model.isReadingAloudOff(drill), let quota = model.quota else { return nil }
        if quota.isUnlimited { return nil } // A133 (D216): no cost is said to an account without a limit
        if quota.isCredits { // A131 (D213, K90): the server's number, in credits; nothing is counted here
            guard let cost = drill.startCost else { return nil }
            if cost > quota.left {
                return (CreditText.notEnough(cost: cost, left: quota.left, resetsDay: quota.resetsDay), true)
            }
            return (CreditText.cardLine(cost: cost) + ".", false)
        }
        // D351: the server no longer counts in questions. A quota without credits says nothing here.
        return nil
    }

    /// T55: the server's own words: what the exam costs, what is left and when new credits come (D213). D351: the
    /// line about the month's questions is gone; the server no longer counts in questions.
    private func usedUp(_ drill: Drill) -> String {
        model.audio.problem(for: drill) ?? String(localized: "Krediterna räcker inte till det här provet.")
    }

    /// T55: the packs are one tap away, as on the "Säg i AirPods" card (A134).
    @ViewBuilder
    private var refillButton: some View {
        if model.shop != nil, model.quota?.isCredits == true {
            Button(ShopText.refill) { showsCredits = true }
        }
    }

    /// "5 frågor · åk 9 · ljud klart" under the title, or the sound's progress while it is made.
    private func statusLine(_ drill: Drill) -> some View {
        let p = model.progress(drill)
        let ready = p.total > 0 && p.ready == p.total
        // A106 (Ke63): "Text · 9 meningar · cirka 1 min · ljud klart".
        let facts = drill.isText
            ? String(localized: "Text · \(ReadingText.sentences(drill.sentenceCount)) · cirka \(ReadingText.minutes(drill)) min")
            : DrillText.questions(drill.items.count) + (drill.summary.grade.isEmpty ? "" : " · \(drill.summary.grade)")
        return VStack(alignment: .leading, spacing: 6) {
            if ready {
                Text(verbatim: String(localized: "\(facts) · ljud klart"))
            } else if model.isReadingAloudOff(drill) {
                // A112 (D200): the calm line under the facts (below); no counter, no bar.
                Text(verbatim: facts)
            } else if model.awaitsAudioStart(drill) {
                // A107 (D190): the sound is made at Starta prov; no "Ljud: 0 av N" that looks stuck.
                Text(verbatim: facts)
                Text(verbatim: model.isStartingAudio(drill) ? String(localized: "Gör ljudet …") : String(localized: "Ljudet görs när du startar provet."))
            } else if drill.audioTrimmed == true {
                // A135 (Angela Schrute): the sound was removed from the phone for space and is fetched again at Starta
                // prov. No counter that stands still.
                Text(verbatim: facts)
                Text(verbatim: String(localized: "Ljudet hämtas när du startar provet."))
            } else if model.quotaExceeded(drill) {
                // Kelly Ke64 T1: nothing more is made this month, so no counter and no bar that seem to move.
                Text(verbatim: facts)
                Text(verbatim: String(localized: "Ljud: \(p.ready) av \(p.total) klara. Krediterna räcker inte till resten.")) // D351
                    .monospacedDigit()
            } else if model.audio.problem(for: drill) != nil {
                Text(verbatim: facts) // A100 (K62): no counter that stands still; the problem is the next line
            } else {
                Text(verbatim: facts)
                Text(verbatim: String(localized: "Ljud: \(p.ready) av \(p.total) klara") + (drill.isText ? "" : String(localized: " · Görs i spelordning"))).monospacedDigit()
                // Kelly R1: the line under the text, with room (it was drawn across the text between the two lines).
                ProgressView(value: Double(p.ready), total: Double(max(p.total, 1)))
                    .padding(.top, 6)
            }
            // A112 (D200): the calm line stands once, under the button (not here too); another problem is said here.
            if let problem = model.audio.problem(for: drill), !model.isReadingAloudOff(drill) {
                Text(verbatim: problem).foregroundStyle(Color.primary) // the label colour itself: `.primary` would be the grey around it
            }
        }
        .font(.footnote)
        .foregroundStyle(LumenColor.secondaryText)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    /// One line under the questions: how to reorder while reordering, else what Dela gives (or why it is off).
    private func footnote(_ drill: Drill) -> String {
        if editMode.isEditing { return String(localized: "Dra för att ändra ordning. Ordningen är den du hör.") }
        // A107 (D190): until Starta prov nothing costs anything, so say that the answers can be changed.
        if model.isReadingAloudOff(drill) { return String(localized: "Tryck på en fråga för att ändra frågan eller svaret.") } // A112
        if model.awaitsAudioStart(drill) { return String(localized: "Tryck på en fråga för att ändra frågan eller svaret.") } // Kelly N2
        let p = model.progress(drill)
        if p.total == 0 || p.ready < p.total {
            // A100 (K62): no counter that stands still when the sound cannot be made.
            if model.audio.problem(for: drill) != nil { return String(localized: "Delas när ljudet är klart.") }
            return String(localized: "Delas när ljudet är klart (\(p.ready) av \(p.total)).")
        }
        if model.isOffline { return ShareHint.offlineLine } // punkt 67: without a network Dela waits, and the line says so
        return String(localized: "Delar du provet får kompisarna samma frågor, svar och ljud. De behöver bara ladda ner EarMind, och det är gratis.")
    }

    private func shareTapped(_ drill: Drill) {
        if share != nil {
            showsShareSheet = true
            return
        }
        isSharing = true
        shareProblem = nil
        Task {
            do throws(DrillShareError) {
                share = try await model.shareLink(drill)
                showsShareSheet = true
            } catch {
                shareProblem = error.userMessage
            }
            isSharing = false
        }
    }

    /// Through "Styr med dina AirPods" the first time, else straight to the question.
    private func begin(_ drill: Drill, at index: Int) {
        if model.isReadingAloudOff(drill) {
            // A112b (D200, Kelly U1): no sound for now, so no check of the AirPods' presses either. Starta prov asks
            // once more (it costs nothing, K78); if the sound still cannot be made the player opens with the text.
            Task { await model.start(drill, at: index) }
            return
        }
        // Ke111 §10b: a text starts without the check (the player says what one press does).
        if !PlayerLook.checksControlsFirst(isText: drill.isText, checked: controlsChecked) {
            if drill.isText { textControlsChecked = true } // a first text has been started (Start shows "Fler lägen")
            Task { await model.start(drill, at: index) }
        } else {
            pendingIndex = index
            checkingControls = true
        }
    }

    private func firstQuestionSound(_ drill: Drill) -> URL? {
        if drill.isText { return model.audio.reading(for: drill, part: 0)?.url } // A106: the first paragraph
        return model.audio.track(for: drill, at: 0)?.question
    }
}

/// A110 (D198): Dela and Publicera are offered only once the exam has been started: the user has seen the answers and
/// the sound exists (D190). Before that the buttons are not shown at all, and one line says what to do.
enum DrillShareGate {
    static var startFirstLine: String { String(localized: "Starta provet först så kan du dela det.") }

    static func isOffered(_ drill: Drill) -> Bool { !drill.awaitsAudioStart }
}

extension DrillText {
    /// What the navigation bar says. With the title as the list's first row on a wide screen (Ke110 §2) the bar is
    /// empty, so the name does not stand twice. With the largest text the bar keeps it, small (SYSTEM §10 rule 4).
    static func barTitle(_ title: String, inList: Bool, largeText: Bool) -> String {
        inList && !largeText ? "" : title
    }
}

/// Kelly (SYSTEM §10 rule 4): a big title is never cut off. With the accessibility sizes the navigation title goes
/// inline and the title is the list's first row, where it wraps ("Prov från di…", "Biologiprov…" with the largest text).
struct WrappingTitleRow: View {
    let title: String

    var body: some View {
        Text(verbatim: title)
            .font(.largeTitle.bold())
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
            .listRowSeparator(.hidden)
    }
}

/// A87 (D160, SYSTEM §0.1): the screen's one filled button, fixed at the bottom (`.safeAreaInset(edge: .bottom)`) so
/// the next step shows without scrolling, with at most one line under it.
/// A95: the label of a filled (`.borderedProminent`) button. In light mode the accent is dark and the label white
/// (7.6:1). In dark mode the accent is light (#7F9BFF) and the system's white label on it is 2.6:1, so the label is
/// `LumenColor.onBlue` (dark, 6.9:1). A disabled button keeps the system's grey label.
/// D313 (the audit of 2026-12-09, "Contrast failed" for a disabled Skapa frågor): a colour of our own on the disabled
/// label was tried and did not help. The system tones the whole label of a disabled filled button down whatever its
/// colour is, so ours only made it paler (audit 48361324722). The bar's note says in full text colour why the
/// button cannot be pressed (A95), and the look is the system's own for a button that is off.
struct FilledButtonLabel<Content: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @ViewBuilder var content: Content

    var body: some View {
        if isEnabled {
            content.foregroundStyle(LumenColor.onBlue)
        } else {
            content
        }
    }
}

struct MainActionBar: View {
    let title: String
    var systemImage: String?
    var note: String?
    var isBusy = false
    var isDisabled = false
    /// Kelly 1.1 nästa, punkt 13: the next step under the note when the note is a stop ("Fyll på" when the credits
    /// do not cover the exam, D366). Nil: the bar as before.
    var noteLink: (title: String, action: () -> Void)?
    let action: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Button(action: action) {
                FilledButtonLabel {
                    HStack(spacing: 8) {
                        // A95: the symbol and the spinner only repeat the title; VoiceOver reads the title alone.
                        if isBusy {
                            ProgressView().accessibilityHidden(true)
                        } else if let systemImage {
                            Image(systemName: systemImage).accessibilityHidden(true)
                        }
                        Text(verbatim: title)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                            .multilineTextAlignment(.center)
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isDisabled)
            .mainButtonWidth() // Ke110 §2: at most 440 points wide on a wide screen
            // A95: the bar stops growing at the first accessibility size, so a long press shows the title large
            // (the system's large content viewer, as for tab bars).
            .accessibilityShowsLargeContentViewer()
            if let note {
                // A95 (audit 43590746967): secondary text on the bar's material failed the contrast check; the
                // note says why the button is grey or that the microphone is off, so it has the text colour.
                Text(verbatim: note)
                    .font(.footnote)
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let noteLink {
                Button(noteLink.title, action: noteLink.action)
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44) // a whole target, as the system's
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        // Like the system's bars, the bar stops growing at the first accessibility size: with the largest text it
        // took half the screen and the list above it could not be read (CI 43521643151, iPhone SE).
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(.regularMaterial)
        .overlay(alignment: .top) { Divider() } // Kelly S4/S5
    }
}

/// The system's share sheet for a link that is made when Dela is tapped (a `ShareLink` needs the link beforehand).
struct ActivityView: UIViewControllerRepresentable {
    let text: String
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let items: [Any] = [text, url]
        return UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// A79 (Kelly Ke49 "Redigera en fråga"), A87: a form with two fields, the question and the answer. D145: the answer's
/// first sentence is the short answer (shown in the footnote), so the short and the long answer can never disagree.
/// A saved change makes new sound for this question only.
struct DrillItemEditor: View {
    let model: RepetitionModel
    let drill: Drill
    let itemID: UUID?
    @Environment(\.dismiss) private var dismiss
    @State private var question = ""
    @State private var answer = ""
    @State private var isWriting = false
    @State private var problem: String?

    private static func words(_ s: String) -> Int { s.split(whereSeparator: \.isWhitespace).count }

    private var short: String { DrillItem.firstSentence(answer) }

    /// The saved question's length class from the server; gone once the text is changed (it is not known again
    /// until the server has seen the new text).
    private var lengthNote: String? {
        guard let itemID, let item = drill.items.first(where: { $0.id == itemID }),
              item.shownQuestion == question, item.shownAnswer == answer else { return nil }
        return item.lengthClass?.editorNote
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Fråga", text: $question, axis: .vertical)
                } header: {
                    Text("Fråga · \(Self.words(question)) ord").foregroundStyle(LumenColor.secondaryText)
                } // A99 (D176): no five-word rule any more
                Section {
                    TextField("Svar", text: $answer, axis: .vertical).lineLimit(4...16)
                } header: {
                    Text("Svar · \(Self.words(answer)) ord").foregroundStyle(LumenColor.secondaryText)
                } footer: {
                    Group {
                        if short.isEmpty {
                            Text("Första meningen blir det korta svaret (2 tryck). Hela svaret är det långa (1 tryck).")
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: String(localized: "Kort svar (2 tryck): \(DrillItem.shownShort(short))")) // Kelly Ke61 F1: no full stop after a formula
                                // A99 (D176, Kelly): the server's length class for this question, as it was saved.
                                if let note = lengthNote { Text(verbatim: note) }
                            }
                        }
                    }
                    .foregroundStyle(LumenColor.secondaryText)
                }
                Section {
                    Button(isWriting ? String(localized: "Skriver svaret …") : (answer.isEmpty ? String(localized: "Låt EarMind skriva svaret") : String(localized: "Nytt förslag"))) {
                        writeAnswers()
                    }
                    .disabled(question.trimmingCharacters(in: .whitespaces).isEmpty || isWriting)
                } footer: {
                    // A107 (D190): before Starta prov there is no sound yet, so a change costs nothing.
                    Text(model.awaitsAudioStart(drill) ? String(localized: "Ljudet görs när du startar provet. Ändra så mycket du vill först.")
                                                       : String(localized: "Sparar du en ändring görs nytt ljud bara för den här frågan."))
                        .foregroundStyle(LumenColor.secondaryText)
                }
                if let problem { Section { Text(verbatim: problem) } }
            }
            .readableColumn() // Ke110 §2: in the column on a wide screen
            .navigationTitle(itemID.flatMap { id in drill.items.firstIndex { $0.id == id } }.map { String(localized: "Fråga \($0 + 1)") } ?? String(localized: "Ny fråga"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Spara") { save() }
                        .disabled(question.trimmingCharacters(in: .whitespaces).isEmpty || short.isEmpty)
                }
            }
            .onAppear {
                if let itemID, let item = drill.items.first(where: { $0.id == itemID }) {
                    question = item.shownQuestion // A102: the editor shows and edits what the screen shows
                    answer = item.shownAnswer
                }
            }
        }
    }

    private func writeAnswers() {
        isWriting = true
        problem = nil
        Task {
            do throws(DrillMakingError) {
                let item = try await model.newAnswer(for: question, in: drill)
                answer = item.shownAnswer // A102
            } catch {
                problem = String(localized: "EarMind kunde inte skriva svaret just nu. Skriv det själv eller försök igen.")
            }
            isWriting = false
        }
    }

    private func save() {
        guard var changed = model.store.drill(drill.id) else { dismiss(); return }
        let text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        if let itemID, let i = changed.items.firstIndex(where: { $0.id == itemID }) {
            // A102: `edited` keeps both texts of a field that was not changed, the server id and the sound; a
            // changed field is spoken and shown as written.
            let old = changed.items[i]
            let item = old.edited(question: question, answer: text)
            if old.sameText(as: item) && old.screen == item.screen { dismiss(); return }
            changed.items[i] = item
        } else {
            changed.items.append(DrillItem(id: UUID(), question: question.trimmingCharacters(in: .whitespacesAndNewlines),
                                           short: DrillItem.firstSentence(text), long: text))
        }
        model.save(changed) // clears the sound whose text changed (only this question's)
        dismiss()
    }
}

/// Punkt 55 and 59 (VoiceOver): what is said when the first sound is ready, and the actions that start a text at a
/// paragraph.
enum ReadingStarts {
    static func soundReady(isText: Bool) -> String {
        isText ? String(localized: "Ljudet för texten är klart. Du kan starta.") : String(localized: "Första frågan är klar. Du kan starta provet.")
    }

    /// One action per paragraph with words, named by its number; `sentence` is the first sentence's place in the text.
    static func starts(_ parts: [ReadingParagraph]) -> [(name: String, sentence: Int)] {
        var result: [(name: String, sentence: Int)] = []
        var sentence = 0
        for part in parts {
            if !part.sentences.isEmpty {
                let n = result.count + 1
                result.append((String(localized: "Börja vid del \(n)"), sentence))
            }
            sentence += part.sentences.count
        }
        return result
    }
}

/// 1.1 nästa, point 60: brings the row over the line about Dela to the middle of the screen, for the pictures. The line
/// itself is a footer, which a list cannot be asked to scroll to.
private struct ShowsShareLine: ViewModifier {
    static let row = "drill.addQuestion"
    let isOn: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isOn {
            ScrollViewReader { scroll in
                content.task {
                    try? await Task.sleep(for: .milliseconds(400)) // the list has its rows
                    scroll.scrollTo(Self.row, anchor: .center)
                }
            }
        } else {
            content
        }
    }
}

/// Punkt 67: why Dela is grey, for VoiceOver, and the line under the questions without a network.
enum ShareHint {
    static var offlineLine: String { String(localized: "Delas när du är uppkopplad.") }

    /// Nil when Dela can be pressed.
    static func hint(audioReady: Bool, offline: Bool) -> String? {
        if !audioReady { return String(localized: "Går att dela när ljudet är klart.") }
        if offline { return String(localized: "Går att dela när du är uppkopplad.") }
        return nil
    }
}
