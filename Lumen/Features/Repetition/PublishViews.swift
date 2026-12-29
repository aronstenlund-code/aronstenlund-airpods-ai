import AVFoundation
import SwiftUI

// A83 (D149, D150, Kelly Ke52): Publicera prov, Välj skola, Prov från din skola, Rapportera. System components
// (Form, List, .searchable, .sheet). A87 (D160, Kelly Ke53): the one filled button of each screen is fixed at the
// bottom (`MainActionBar`), explanations are section footers, and an empty list is the system's empty state. The word
// "övningsprov" is never used.

/// Ke52 "Publicera prov" (the sheet): what is published and what never is, Skola, Ämne, Provdatum, the user-name
/// switch (off), and what is missing above the button.
struct PublishSheet: View {
    let model: RepetitionModel
    let drill: Drill
    /// The screenshots (A104): the sheet as it is after a failed Publicera.
    var stagedProblem: String? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var school: DrillSchool?
    @State private var subject: String?
    @State private var date: Date?
    @State private var showsName = false
    @State private var name = ""
    @State private var choosingSchool = false
    @State private var isSending = false
    @State private var problem: String?
    @State private var loaded = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isUpdate: Bool { drill.publication != nil }

    @ViewBuilder private var subjectChoices: some View {
        Text("Välj ämne").tag(String?.none)
        ForEach(DrillPublishing.subjects, id: \.self) { Text($0).tag(String?.some($0)) }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button { choosingSchool = true } label: {
                        LabelOverValue {
                            Text("Skola").foregroundStyle(Color.primary)
                        } value: {
                            Text(school?.name ?? String(localized: "Välj skola")).foregroundStyle(LumenColor.secondaryText)
                        }
                    }
                    .foregroundStyle(.primary)
                    if typeSize.isAccessibilitySize {
                        // Punkt 35 (Kelly §32): the label above the menu, so "Choo…bject" is the whole word.
                        // A Menu, not a menu Picker: the Picker keeps its value on one line and cut "Choose subject".
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ämne")
                            Menu {
                                Picker("Ämne", selection: $subject) { subjectChoices }
                            } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    Text(subject ?? String(localized: "Välj ämne")).multilineTextAlignment(.leading)
                                    Image(systemName: "chevron.up.chevron.down").font(.footnote.weight(.semibold))
                                        .accessibilityHidden(true)
                                }
                            }
                            .accessibilityLabel(Text("Ämne"))
                            .accessibilityValue(Text(subject ?? String(localized: "Välj ämne")))
                        }
                    } else {
                        Picker("Ämne", selection: $subject) { subjectChoices }
                    }
                    if let date {
                        let picker = DatePicker("Provdatum", selection: Binding(get: { date }, set: { self.date = $0 }),
                                                in: DrillPublishing.dateRange(), displayedComponents: .date)
                            .environment(\.locale, AppLanguage.current.locale)
                        if typeSize.isAccessibilitySize {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Provdatum")
                                picker.labelsHidden()
                            }
                        } else {
                            picker
                        }
                    } else {
                        Button { date = Calendar.current.date(byAdding: .day, value: 7, to: Date()) } label: {
                            // Kelly Ke64 T3 (Toby V1): what is missing looks like something to tap.
                            LabelOverValue {
                                Text("Provdatum").foregroundStyle(Color.primary)
                            } value: {
                                Text("Välj datum")
                            }
                        }
                    }
                } footer: {
                    Text("Alla som söker på skolan kan lägga till provet och plugga på det. **Frågor, svar och ljud** publiceras. Aldrig foton, dokument eller ditt namn.").foregroundStyle(LumenColor.secondaryText)
                }
                Section {
                    Toggle("Visa ett användarnamn", isOn: $showsName)
                    if showsName {
                        TextField("Användarnamn", text: $name)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                } footer: {
                    Text(showsName ? String(localized: "Syns för alla som hittar provet. Skriv inte ditt riktiga namn.") : String(localized: "Av: provet visas utan namn.")).foregroundStyle(LumenColor.secondaryText)
                }
            }
            .readableColumn() // Ke110 §2: in the column on a wide screen
            .safeAreaInset(edge: .bottom) {
                // Ke52: what is missing, under the button while it is grey. A104: what went wrong stands there too,
                // next to the button that tries again, not in a row further up the form.
                MainActionBar(title: isSending ? String(localized: "Publicerar …") : isUpdate ? String(localized: "Spara ändringarna") : String(localized: "Publicera prov"),
                              note: problem ?? missingLine,
                              isBusy: isSending,
                              isDisabled: missingLine != nil || isSending) {
                    send()
                }
            }
            .navigationTitle("Publicera prov")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } } }
            .sheet(isPresented: $choosingSchool) {
                SchoolPicker(model: model, title: String(localized: "Välj skola"), selected: school) { picked in
                    school = picked
                    choosingSchool = false
                }
            }
            .onAppear {
                load()
                if let stagedProblem, problem == nil { problem = stagedProblem }
            }
        }
    }

    /// Ke52: "Saknas: skola, ämne, provdatum", or the sound that is not ready.
    private var missingLine: String? {
        if let fields = DrillPublishing.missing(school: school, subject: subject, date: date) { return fields }
        let p = model.progress(drill)
        if p.total == 0 || p.ready < p.total { return String(localized: "Publiceras när ljudet är klart (\(p.ready) av \(p.total)).") }
        return nil
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let p = drill.publication {
            school = p.school
            subject = p.subject
            date = p.examDate
            showsName = p.displayName != nil
            name = p.displayName ?? ""
        } else {
            school = model.mySchool
            subject = DrillPublishing.subject(from: drill.summary.subject)
            name = model.lastDisplayName // the suggestion; the switch stays off (Ke52)
        }
    }

    private func send() {
        guard let school, let subject, let date else { return }
        isSending = true
        problem = nil
        let shownName = showsName ? name : nil
        Task {
            do throws(DrillCloudError) {
                try await model.publish(drill, school: school, subject: subject, examDate: date, displayName: shownName)
                // T24 V2: no alert; the row Publicerat on the exam says it. Punkt 57: VoiceOver hears it.
                PublishAnnouncement.say(PublishAnnouncement.published)
                dismiss()
            } catch {
                if case .offline = error {
                    problem = NetworkStatus.noNetworkLine // A104: one wording (A103)
                } else if case .refused(let status, _, let message) = error, status == 409 || status == 400 {
                    problem = message
                } else {
                    problem = String(localized: "Det gick inte att publicera just nu. Försök igen om en stund.")
                }
                if let problem { PublishAnnouncement.say(problem) } // punkt 57
            }
            isSending = false
        }
    }
}

/// Ke52 "Välj skola": search from two letters, the name in bold and the town under it, no free text.
struct SchoolPicker: View {
    let model: RepetitionModel
    let title: String
    var selected: DrillSchool?
    /// "Vilken skola går du på?" the first time: with Hoppa över.
    var onSkip: (() -> Void)?
    /// The screenshots (A104): a search already typed, so the empty and the failed search can be shown.
    var stagedQuery: String? = nil
    let onPick: (DrillSchool) -> Void
    @State private var query = ""
    @State private var results: [DrillSchool] = []
    @State private var problem: String?
    @State private var isOffline = false
    @State private var searching: Task<Void, Never>?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if onSkip != nil {
                    Section {
                        Text("Då visas prov från din skola först. Det sparas bara på telefonen.").foregroundStyle(LumenColor.secondaryText)
                    }
                }
                Section {
                    if query.trimmingCharacters(in: .whitespaces).count < 2 {
                        Text("Skriv minst två bokstäver.").foregroundStyle(LumenColor.secondaryText)
                    } else if let problem {
                        // A104: what went wrong and the way on, in the system's own empty state.
                        ContentUnavailableView {
                            Label(isOffline ? String(localized: "Ingen internetanslutning") : String(localized: "Skolorna går inte att hämta"),
                                  systemImage: isOffline ? "wifi.slash" : "icloud.slash")
                        } description: {
                            Text(verbatim: problem).foregroundStyle(LumenColor.secondaryText)
                        } actions: {
                            Button("Försök igen") { search(query) }
                        }
                    } else if results.isEmpty, searching == nil {
                        ContentUnavailableView("Ingen skola heter så", systemImage: "magnifyingglass",
                                               description: Text("Sök på orten i stället.").foregroundStyle(LumenColor.secondaryText))
                    }
                    ForEach(results) { school in
                        Button { onPick(school) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(school.name).bold().foregroundStyle(Color.primary)
                                    if let locality = school.locality, !locality.isEmpty {
                                        Text(locality).font(.subheadline).foregroundStyle(LumenColor.secondaryText)
                                    }
                                }
                                Spacer()
                                if school == selected { Image(systemName: "checkmark").foregroundStyle(.tint) }
                            }
                        }
                        .accessibilityLabel([school.name, school.locality].compactMap { $0 }.joined(separator: ", "))
                        .accessibilityAddTraits(school == selected ? .isSelected : []) // A95
                    }
                } footer: {
                    // Punkt 52: when nothing matched, the empty state already says "Sök på orten".
                    if !(results.isEmpty && searching == nil && problem == nil && query.trimmingCharacters(in: .whitespaces).count >= 2) {
                        Text("Hittar du inte skolan? Sök på orten.").foregroundStyle(LumenColor.secondaryText)
                    }
                }
            }
            .readableColumn() // Ke110 §2: in the column on a wide screen
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: String(localized: "Sök skola eller ort"))
            .onChange(of: query) { _, q in search(q) }
            .onAppear {
                if let stagedQuery, query.isEmpty { query = stagedQuery }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if let onSkip { Button("Hoppa över", action: onSkip) } else { Button("Avbryt") { dismiss() } }
                }
            }
        }
    }

    private func search(_ q: String) {
        searching?.cancel()
        problem = nil
        guard q.trimmingCharacters(in: .whitespaces).count >= 2 else { results = []; searching = nil; return }
        searching = Task {
            try? await Task.sleep(for: .milliseconds(250)) // while typing
            guard !Task.isCancelled else { return }
            do throws(DrillCloudError) {
                let found = try await model.schools(matching: q)
                guard !Task.isCancelled else { return }
                results = found
                if found.isEmpty { PublishAnnouncement.say(PublishAnnouncement.noSchool) } // punkt 57
            } catch {
                if case .offline = error {
                    isOffline = true
                    problem = String(localized: "Skolorna går att söka när du är uppkopplad.")
                } else {
                    isOffline = false
                    problem = String(localized: "Försök igen om en stund.")
                }
                if let problem { PublishAnnouncement.say(problem) } // punkt 57
            }
            searching = nil
        }
    }
}

/// Ke52 "Prov från din skola": the school with Byt, subjects as filters, Kommande prov and Tidigare, Lägg till.
struct SchoolExamsView: View {
    let model: RepetitionModel
    @State private var school: DrillSchool?
    @State private var subject: String?
    @State private var results: [DrillPublicationView] = []
    @State private var problem: String?
    @State private var isOffline = false
    @State private var loading = false
    @State private var choosingSchool = false
    @State private var askingMySchool = false
    @State private var opened: DrillPublicationView?
    @State private var loaded = false
    @State private var hasColumn = false
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The screenshots (punkt 44): the list scrolled to Kommande prov, so the cards are in the picture.
    var stagedScrolled = false

    var body: some View {
        ScrollViewReader { proxy in
        List {
            if typeSize.isAccessibilitySize || hasColumn { // Ke110 §2 (D335): in the column on a wide screen
                Section { WrappingTitleRow(title: String(localized: "Skolans prov")) }
            }
            Section {
                Button { choosingSchool = true } label: {
                    // Punkt 35: at the largest sizes Byt goes under the school's name, so neither breaks mid-word.
                    LabelOverValue {
                        Text(school?.name ?? String(localized: "Alla skolor")).foregroundStyle(Color.primary)
                    } value: {
                        Text("Byt").foregroundStyle(.tint)
                    }
                }
                if !subjectsInResults.isEmpty {
                    Picker("Ämne", selection: $subject) {
                        Text("Alla").tag(String?.none)
                        ForEach(subjectsInResults, id: \.self) { Text($0).tag(String?.some($0)) }
                    }
                }
            }
            if let problem {
                Section { // A104: the system's empty state with the way on, not a grey line
                    ContentUnavailableView {
                        Label(isOffline ? String(localized: "Ingen internetanslutning") : String(localized: "Proven går inte att hämta"),
                              systemImage: isOffline ? "wifi.slash" : "icloud.slash")
                    } description: {
                        Text(verbatim: problem).foregroundStyle(LumenColor.secondaryText)
                    } actions: {
                        Button("Försök igen") { Task { await load() } }
                    }
                }
                .listRowBackground(Color.clear)
            } else if !loading, shown.isEmpty {
                Section {
                    if let subject {
                        ContentUnavailableView {
                            Label("Inga prov i \(subject.lowercased()) här än", systemImage: "books.vertical")
                        } actions: {
                            Button("Visa alla") { self.subject = nil }
                        }
                    } else {
                        // A169: an empty state says what can be done and has a button: someone may publish soon.
                        ContentUnavailableView {
                            Label("Inga prov här än", systemImage: "books.vertical")
                        } description: {
                            // Punkt 51: say where publishing is, so the text leads somewhere.
                            Text("Öppna ett av dina prov och välj Publicera prov i menyn med tre punkter, så kan klasskompisarna plugga på samma frågor.").foregroundStyle(LumenColor.secondaryText)
                        } actions: {
                            Button(String(localized: "Hämta igen")) { Task { await load() } }
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
            if loading, results.isEmpty, problem == nil {
                // A169: while the school's quizzes come, calm rows in their place instead of a spinner over nothing.
                Section { ForEach(0..<3, id: \.self) { _ in PlaceholderRow() } }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(String(localized: "Hämtar proven"))
            }
            if !upcoming.isEmpty { Section { ForEach(upcoming) { row($0) } } header: { Text("Kommande prov").foregroundStyle(LumenColor.secondaryText) } }
            if !earlier.isEmpty { Section { ForEach(earlier) { row($0) } } header: { Text("Tidigare").foregroundStyle(LumenColor.secondaryText) } }
        }
        .onChange(of: results.count) {
            guard stagedScrolled, let first = upcoming.first else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                proxy.scrollTo(first.id, anchor: .top)
            }
        }
        }
        .readableColumn() // Ke110 §2: in the column on a wide screen
        // Kelly (A169): the big heading is short enough not to be cut ("School quizzes"); the row on Start keeps
        // "Prov från din skola".
        .readsReadableColumn($hasColumn)
        .navigationTitle(DrillText.barTitle(String(localized: "Skolans prov"), inList: typeSize.isAccessibilitySize || hasColumn, largeText: typeSize.isAccessibilitySize))
        .navigationBarTitleDisplayMode(typeSize.isAccessibilitySize || hasColumn ? .inline : .automatic)
        .refreshable { await load() }
        .task {
            guard !loaded else { return }
            loaded = true
            school = model.mySchool
            if !model.mySchoolAsked { askingMySchool = true }
            await load()
        }
        .sheet(isPresented: $choosingSchool) {
            SchoolPicker(model: model, title: String(localized: "Välj skola"), selected: school) { picked in
                school = picked
                choosingSchool = false
                Task { await load() }
            }
        }
        .sheet(isPresented: $askingMySchool) {
            SchoolPicker(model: model, title: String(localized: "Vilken skola går du på?"), onSkip: {
                model.mySchoolAsked = true
                askingMySchool = false
            }) { picked in
                model.mySchool = picked
                school = picked
                askingMySchool = false
                Task { await load() }
            }
        }
        .sheet(item: $opened) { publication in
            PublicationView(model: model, publication: publication)
        }
    }

    private var shown: [DrillPublicationView] { results.filter { subject == nil || $0.subject == subject } }
    private var subjectsInResults: [String] { Array(Set(results.map(\.subject))).sorted() }

    private var upcoming: [DrillPublicationView] {
        let today = Calendar.current.startOfDay(for: Date())
        return shown.filter { ($0.examDate ?? today) >= today }.sorted { ($0.examDate ?? .distantFuture) < ($1.examDate ?? .distantFuture) }
    }

    private var earlier: [DrillPublicationView] {
        let today = Calendar.current.startOfDay(for: Date())
        return shown.filter { ($0.examDate ?? today) < today }
    }

    private func row(_ p: DrillPublicationView) -> some View {
        let added = model.added(p) != nil
        // Punkt 44 (Kelly): with the largest text the title and details take the whole width and Lägg till goes
        // under them ("Biolo-gi" was broken beside the button).
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        return layout {
            Button { opened = p } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.title).fontWeight(.semibold).foregroundStyle(.primary)
                    Text("\(p.subject) · \(p.examDate.map { DrillPublishing.shortDate($0) } ?? p.exam_date)")
                        .font(.subheadline).foregroundStyle(LumenColor.secondaryText)
                    Text(([DrillText.questions(p.items)] + [p.display_name].compactMap { $0 }).joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(LumenColor.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if added {
                Label("Tillagt", systemImage: "checkmark").font(.subheadline).foregroundStyle(LumenColor.secondaryText)
                    .accessibilityElement(children: .ignore) // A95: the word, not the symbol's name
                    .accessibilityLabel("Tillagt")
            } else {
                Button("Lägg till") { opened = p }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                    .accessibilityLabel("Lägg till \(p.title)")
            }
        }
    }

    private func load() async {
        loading = true
        problem = nil
        do throws(DrillCloudError) {
            results = try await model.searchPublications(school: school, subject: nil)
        } catch {
            if case .offline = error {
                isOffline = true
                problem = String(localized: "Proven från din skola hämtas när du är uppkopplad.")
            } else {
                isOffline = false
                problem = String(localized: "Försök igen om en stund.")
            }
        }
        loading = false
    }
}

/// Ke52 "Ett publicerat prov": what is seen before adding, Lägg till i mina prov, and Rapportera.
struct PublicationView: View {
    let model: RepetitionModel
    let publication: DrillPublicationView
    @Environment(\.dismiss) private var dismiss
    @State private var adding = false
    @State private var added: Drill?
    @State private var problem: String?
    @State private var reporting = false
    @State private var reported = false
    @State private var sample: AVPlayer?
    @State private var isPlayingSample = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(publication.title).font(.title2.bold()).accessibilityAddTraits(.isHeader) // A95
                        Text("\(publication.subject) · \(publication.examDate.map { DrillPublishing.shortDate($0) } ?? publication.exam_date) · \(publication.school.name)")
                                .foregroundStyle(LumenColor.secondaryText)
                        Text(([DrillText.questions(publication.items)] + [publication.display_name].compactMap { $0 }).joined(separator: " · "))
                                .foregroundStyle(LumenColor.secondaryText)
                    }
                    .padding(.vertical, 4)
                }
                preview
                Section {
                    if reported {
                        Text("Tack. Vi tittar på det.").foregroundStyle(LumenColor.secondaryText)
                    } else {
                        Button { reporting = true } label: { Label("Rapportera", systemImage: "flag") }
                            .foregroundStyle(LumenColor.secondaryText)
                            .accessibilityLabel("Rapportera provet")
                    }
                }
            }
            .readableColumn() // Ke110 §2: in the column on a wide screen
            .safeAreaInset(edge: .bottom) { actionBar }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Stäng") { dismiss() } } }
            .onDisappear { sample?.pause() }
            .sheet(isPresented: $reporting) {
                ReportSheet(model: model, publication: publication) { reported = true }
                    .presentationDetents([.medium])
            }
        }
    }

    /// Kelly P1 (Ke52 `pub-forhand.png`, K65): what one gets before adding the exam: the first four questions with
    /// their short answers, "och 16 frågor till", and the first question read aloud. Shown when the server sends it.
    @ViewBuilder
    private var preview: some View {
        if let questions = publication.preview, !questions.isEmpty {
            Section {
                ForEach(Array(questions.enumerated()), id: \.offset) { index, item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: item.shownQuestion).fontWeight(.semibold) // A102: numbers as written
                        Text(verbatim: item.shownShort).font(.subheadline).foregroundStyle(LumenColor.secondaryText).lineLimit(2)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Fråga \(index + 1). \(item.question) \(item.short)")
                }
                if publication.moreQuestions > 0 {
                    Text("och \(DrillText.questions(publication.moreQuestions)) till").foregroundStyle(LumenColor.secondaryText)
                }
                if let url = publication.firstAudioURL {
                    Button {
                        toggleSample(url)
                    } label: {
                        Label(isPlayingSample ? String(localized: "Stoppa") : String(localized: "Lyssna på första frågan"),
                              systemImage: isPlayingSample ? "stop.circle" : "play.circle")
                    }
                }
            } header: { Text("Frågor").foregroundStyle(LumenColor.secondaryText) }
        }
    }

    /// The exam's own sound for question 1, as it is on the server (nothing is made by listening).
    private func toggleSample(_ url: URL) {
        if isPlayingSample {
            sample?.pause()
            isPlayingSample = false
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        let player = AVPlayer(url: url)
        sample = player
        player.play()
        isPlayingSample = true
    }

    /// The next step, always in view: Lägg till i mina prov, then Starta prov (Stäng is "Senare"), or Öppna when the
    /// exam was added before.
    @ViewBuilder
    private var actionBar: some View {
        if let added {
            MainActionBar(title: String(localized: "Starta prov"), systemImage: "play.fill",
                          note: String(localized: "\(added.title) är tillagt. Ljudet är redan klart.")) {
                let drill = added
                dismiss()
                Task {
                    try? await Task.sleep(for: .milliseconds(600)) // after the sheet is gone
                    await model.start(drill)
                }
            }
        } else if let existing = model.added(publication) {
            MainActionBar(title: String(localized: "Öppna"), note: String(localized: "Du har redan lagt till provet.")) {
                model.openDrill = existing.id
                dismiss()
            }
        } else {
            MainActionBar(title: adding ? String(localized: "Lägger till …") : String(localized: "Lägg till i mina prov"),
                          note: problem,
                          isBusy: adding,
                          isDisabled: adding) {
                add()
            }
        }
    }

    private func add() {
        adding = true
        problem = nil
        Task {
            do throws(DrillCloudError) {
                added = try await model.addPublication(publication)
            } catch {
                if case .refused(let status, _, let message) = error {
                    problem = status == 404 ? String(localized: "Provet finns inte längre.") : message
                } else {
                    problem = NetworkStatus.noNetworkLine // A104: one wording (A103)
                }
            }
            adding = false
        }
    }
}

/// Ke52 "Rapportera": four reasons, one check mark, Skicka; no free text.
struct ReportSheet: View {
    let model: RepetitionModel
    let publication: DrillPublicationView
    let onDone: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var reason: DrillReportReason?
    @State private var sending = false
    @State private var problem: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(DrillReportReason.allCases, id: \.self) { r in
                        Button { reason = r } label: {
                            HStack {
                                Text(r.label).foregroundStyle(Color.primary)
                                Spacer()
                                if reason == r {
                                    Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                                }
                            }
                        }
                        .accessibilityAddTraits(reason == r ? .isSelected : []) // A95: "vald", not "bock"
                    }
                } header: { Text("Vad är fel?").foregroundStyle(LumenColor.secondaryText) }
                if let problem { Section { Text(problem).foregroundStyle(LumenColor.secondaryText) } }
            }
            .readableColumn() // Ke110 §2: in the column on a wide screen
            .navigationTitle("Rapportera provet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Skicka") { send() }.disabled(reason == nil || sending)
                }
            }
        }
    }

    private func send() {
        guard let reason else { return }
        sending = true
        Task {
            do throws(DrillCloudError) {
                try await model.report(publication, reason: reason)
                onDone()
                dismiss()
            } catch {
                if case .refused(let status, _, _) = error, status == 409 {
                    problem = String(localized: "Du har redan rapporterat provet. Tack.")
                } else {
                    problem = String(localized: "Något gick fel. Försök igen.")
                }
            }
            sending = false
        }
    }
}

/// Ke52 "Publicerat" on the exam, and "Ta bort publiceringen?".
struct PublishedRow: View {
    let model: RepetitionModel
    let drill: Drill
    let publication: DrillPublication
    @Binding var editing: Bool
    @State private var confirming = false
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // A95: green text on white is 2.2:1; the mark is green, the word is the text colour.
            Label {
                Text("Publicerat")
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityHidden(true)
            }
            Text(DrillPublishing.line(publication)).font(.subheadline).foregroundStyle(LumenColor.secondaryText)
            HStack(spacing: 20) {
                Button("Ändra") { editing = true }
                Button("Ta bort publiceringen", role: .destructive) { confirming = true }
            }
            .buttonStyle(.borderless)
            if let problem { Text(problem).font(.subheadline).foregroundStyle(LumenColor.secondaryText) }
        }
        .confirmationDialog("Ta bort publiceringen?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Ta bort publiceringen", role: .destructive) {
                Task {
                    do throws(DrillCloudError) {
                        try await model.unpublish(drill) // T24 V2b: no alert; the row Publicerat goes away
                    } catch {
                        problem = String(localized: "Något gick fel. Försök igen.")
                    }
                }
            }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Provet försvinner från listan för \(publication.school.name). Ditt eget prov finns kvar.")
        }
    }
}

/// Punkt 35 (Kelly §32): a row with a label and its value side by side, as in Settings. At the accessibility text
/// sizes the value goes under the label, so neither is broken in the middle of a word ("Provda-tum", "Chang e").
/// The standard sizes look as before.
struct LabelOverValue<Label: View, Value: View>: View {
    @ViewBuilder var label: Label
    @ViewBuilder var value: Value
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                label
                value
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack {
                label
                Spacer()
                value
            }
        }
    }
}

/// Punkt 57: what VoiceOver hears when a publishing or a school search ends; the screen says the same.
enum PublishAnnouncement {
    static var published: String { String(localized: "Provet är publicerat.") }
    static var noSchool: String { String(localized: "Ingen skola heter så. Sök på orten i stället.") }
    static func say(_ text: String) { AccessibilityNotification.Announcement(text).post() }
}
