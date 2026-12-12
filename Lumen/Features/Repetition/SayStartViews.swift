import SwiftUI

// A173 (D280, Kelly Ke99 `docs/design/sag-enkelt.md`): the pieces of the simple "Säg i AirPods": the card of a choice,
// the small questions as buttons side by side, and the sheet of "Skriv åt mig".

/// One of the three big choices: the symbol to the left, the title, and one line under it. The whole width.
struct SayChoiceCard: View {
    let choice: SayChoice
    /// The beginning of a text that is already in the field, said in the place of the line (nothing is lost by
    /// going back to the choices).
    var draft: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 14) {
            // A178: the symbol in a filled square, so each choice is seen to be a big button.
            Image(systemName: choice.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color(.systemBackground)) // white on the blue in light mode, black on the light blue in dark
                .frame(width: 48, height: 48)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: SayStartText.title(choice))
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                // At the largest text sizes the line is left out, so the three choices are in sight together; it is
                // still read out (the label below). A draft is always shown: it says the text is still there.
                if SayStart.showsChoiceLine(largeText: typeSize.isAccessibilitySize, hasDraft: draft != nil) {
                    Text(verbatim: draft ?? SayStartText.line(choice))
                        .font(.subheadline)
                        .foregroundStyle(LumenColor.secondaryText)
                        .lineLimit(draft == nil ? nil : 1)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: SayStartText.title(choice) + ", " + (draft ?? SayStartText.line(choice))))
            Spacer(minLength: 4)
            if !typeSize.isAccessibilitySize {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(.secondaryLabel))
                    .accessibilityHidden(true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// A178 (Aron 2026-12-01: "lite flummigt, man ser inte så tydligt"): a secondary button on the dark card. A solid
/// raised capsule with an edge and full-strength text, a finger high. No see-through tint on the card.
struct SayCapsuleStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isEnabled ? SayText.ink : SayText.dim)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(SayText.raised, in: Capsule())
            .overlay { Capsule().strokeBorder(SayText.edge, lineWidth: 1) }
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
            // D313: with Reduce Motion the capsule only dims (it shrank a little whatever the setting was).
            .scaleEffect(SayMotion.pressed(0.97, isPressed: configuration.isPressed, reduceMotion: SayMotion.reduces(systemReduceMotion)))
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// Kelly Ke104 (6): a capsule under "Senaste" on Start's own ground: white with an edge in light mode (it was grey
/// on grey), the system's raised surface in dark mode.
struct SayRecentCapsuleStyle: ButtonStyle {
    var accent = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(accent ? Color.accentColor : Color.primary)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(Color(.secondarySystemGroupedBackground), in: Capsule())
            .overlay { Capsule().strokeBorder(Color(.systemGray4), lineWidth: 1) }
            .contentShape(Capsule())
            .opacity(configuration.isPressed || !isEnabled ? 0.6 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// A small question with a few answers ("Hur länge?": En gång · I en kvart · I en timme): buttons side by side, the
/// chosen one filled; under each other when they do not fit (the largest text, a small screen). Nothing is cut.
/// On the dark card of the field.
///
/// A177 (D287, Kelly Ke103): one more answer can be chosen freely ("Välj tid…", "Välj längd…"). It stands last as a
/// button that opens the wheel; when a free answer is chosen, the button is filled and says it ("07:00",
/// "1 tim 30 min"), and a press opens the wheel again. With the free answer the row may take two rows on a narrow
/// screen: the fixed answers on the first, the rest on the second.
struct SaySegments<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    @Binding var selection: Option
    let identifier: String
    /// How many of `options` stand on the first row when two rows are needed (nil: all of them).
    var firstRow: Int?
    /// "Välj tid…": the words while no free answer is chosen, and what a press does.
    var choose: (title: String, action: () -> Void)?
    /// A low screen: the answers are a little lower (still a finger high), so Spela is in sight.
    var compact = false

    /// The chosen answer is not one of the fixed ones.
    private var isFree: Bool { !options.contains(selection) }

    var body: some View {
        Group {
            // (An absent middle choice must not stand among the candidates: an empty view always "fits".)
            if let firstRow, firstRow > 0, options.count > firstRow || choose != nil {
                ViewThatFits(in: .horizontal) {
                    oneRow
                    VStack(spacing: 6) {
                        HStack(spacing: 6) { buttons(Array(options.prefix(firstRow))) }
                        HStack(spacing: 6) {
                            buttons(Array(options.dropFirst(firstRow)))
                            chooser
                        }
                    }
                    column
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    oneRow
                    column
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private var oneRow: some View {
        HStack(spacing: 6) {
            buttons(options)
            chooser
        }
    }

    private var column: some View {
        VStack(spacing: 6) {
            buttons(options)
            chooser
        }
    }

    private func buttons(_ shown: [Option]) -> some View {
        ForEach(shown, id: \.self) { option in
            Button {
                selection = option
            } label: {
                label(title(option), chosen: option == selection)
            }
            .buttonStyle(.pressFeedback)
            .accessibilityAddTraits(option == selection ? .isSelected : [])
        }
    }

    @ViewBuilder
    private var chooser: some View {
        if let choose {
            Button(action: choose.action) {
                label(isFree ? title(selection) : choose.title, chosen: isFree)
            }
            .buttonStyle(.pressFeedback)
            .accessibilityAddTraits(isFree ? .isSelected : [])
            .accessibilityIdentifier("\(identifier).choose")
        }
    }

    private func label(_ words: String, chosen: Bool) -> some View {
        Text(verbatim: words)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: compact ? 44 : 48)
            .foregroundStyle(SayText.ink)
            // A178: solid surfaces with an edge, so each answer is seen to be a button (not a see-through shade on
            // the card). Kelly Ke104 (1): the chosen answer is toned with a 2 pt edge in the accent colour, not
            // filled: the one filled thing on the card is Spela, so the eye knows where to press.
            .background(chosen ? SayText.chosen : SayText.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(chosen ? SayText.accent : SayText.edge, lineWidth: chosen ? 2 : 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Kelly (A177/Ke104, 2026-12-01 19:32): "När?" and "Hur länge?" as one row on a low screen: what is chosen ("Nu · En
/// gång") and "Ändra", which unfolds the two rows. So Spela is in sight without scrolling on an iPhone SE.
struct SayAnswersRow: View {
    let words: String
    var onChange: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(verbatim: words)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true) // never cut: at the largest text it is three rows
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("say.answers.words")
            Button(action: onChange) {
                Text(verbatim: SayStartText.change).lineLimit(1).fixedSize()
            }
            .buttonStyle(SayCapsuleStyle())
            .accessibilityIdentifier("say.answers.change")
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("say.answers")
    }
}

/// A177: the two wheels, for a card that has "När?" and "Hur länge?". (Outside the card's dark colour scheme, so the
/// sheets look as the system's.)
struct SayWheels: ViewModifier {
    @Binding var askingTime: Bool
    @Binding var askingLength: Bool
    @Binding var when: SayWhen
    @Binding var storedHowLong: Int

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $askingTime) {
                SayTimeSheet(start: when.date(from: Date()) ?? Date()) { hour, minute in
                    when = SayWhen.time(hour: hour, minute: minute, after: Date())
                }
            }
            .sheet(isPresented: $askingLength) {
                SayLengthSheet(start: SayHowLong.chosen(stored: storedHowLong).repeatMinutes ?? 30, longest: SayHowLong.longest) { minutes in
                    storedHowLong = SayHowLong.minutes(minutes).rawValue
                }
            }
    }
}

/// A177 (D287, Ke103 §11): "Välj tid…". A wheel as in the Clock's alarm; "Klar" gives the hour and the minute. A time
/// that has already been today is tomorrow's (the one who asked says so in the answer: "I morgon 07:00").
struct SayTimeSheet: View {
    var onDone: (_ hour: Int, _ minute: Int) -> Void

    @State private var time: Date
    @Environment(\.dismiss) private var dismiss

    /// `start`: where the wheel stands when it opens (the time that is chosen, else now). Given to the wheel from
    /// the beginning: set when the sheet had appeared, the wheel stayed at "now" (seen in the pictures 2026-12-01).
    init(start: Date = Date(), onDone: @escaping (_ hour: Int, _ minute: Int) -> Void) {
        self.onDone = onDone
        _time = State(initialValue: start)
    }

    var body: some View {
        NavigationStack {
            DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .accessibilityLabel(SayStartText.whenStart)
                .accessibilityIdentifier("say.when.wheel")
                .navigationTitle(SayStartText.whenStart)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    // On an iPhone SE at the largest text the bar cut the question ("När ska det bö…"); it shrinks to fit.
                    ToolbarItem(placement: .principal) {
                        Text(verbatim: SayStartText.whenStart).font(.headline).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    ToolbarItem(placement: .cancellationAction) { Button(String(localized: "Avbryt")) { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "Klar")) {
                            let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
                            onDone(parts.hour ?? 0, parts.minute ?? 0)
                            dismiss()
                        }
                        .accessibilityIdentifier("say.when.done")
                    }
                }
        }
        .presentationDetents([.height(320), .medium])
        .accessibilityIdentifier("say.when.sheet")
    }
}

/// A177 (D287, Ke103 §11): "Välj längd…". Two wheels, hours and minutes; "Klar" gives the minutes (at least one, at
/// most a day).
struct SayLengthSheet: View {
    var longest: Int
    var onDone: (_ minutes: Int) -> Void

    @State private var hours: Int
    @State private var minutes: Int
    @Environment(\.dismiss) private var dismiss

    /// `start`: the length the wheels stand at when they open (the chosen one, else half an hour), from the beginning.
    init(start: Int = 30, longest: Int = 24 * 60, onDone: @escaping (_ minutes: Int) -> Void) {
        self.longest = longest
        self.onDone = onDone
        let from = min(max(start, 1), longest)
        _hours = State(initialValue: from / 60)
        _minutes = State(initialValue: from % 60)
    }

    /// The wheels' answer as minutes: never nothing, never more than the longest.
    static func total(hours: Int, minutes: Int, longest: Int = 24 * 60) -> Int {
        min(max(hours * 60 + minutes, 1), longest)
    }

    var body: some View {
        NavigationStack {
            HStack(spacing: 0) {
                Picker(SayStartText.hoursUnit, selection: $hours) {
                    ForEach(0...(longest / 60), id: \.self) { Text(verbatim: "\($0) \(SayStartText.hoursUnit)").tag($0) }
                }
                .pickerStyle(.wheel)
                .accessibilityIdentifier("say.howLong.hours")
                Picker(SayStartText.minutesUnit, selection: $minutes) {
                    ForEach(0..<60, id: \.self) { Text(verbatim: "\($0) \(SayStartText.minutesUnit)").tag($0) }
                }
                .pickerStyle(.wheel)
                .accessibilityIdentifier("say.howLong.minutes")
            }
            .navigationTitle(SayStartText.howLong)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(String(localized: "Avbryt")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Klar")) {
                        onDone(Self.total(hours: hours, minutes: minutes, longest: longest))
                        dismiss()
                    }
                    .accessibilityIdentifier("say.howLong.done")
                }
            }
        }
        .presentationDetents([.height(320), .medium])
        .accessibilityIdentifier("say.howLong.sheet")
    }
}

/// D285 (Deangelo): "Egna kommandon" under Mer. The same screen as in Inställningar (D37, `CommandsView`), as a
/// sheet with Klar.
struct OwnCommandsSheet: View {
    let store: CommandStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CommandsView(store: store)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button(String(localized: "Klar")) { dismiss() } }
                }
        }
        .accessibilityIdentifier("say.commands.sheet")
    }
}

/// "Skriv åt mig" (Ke99 §2a, Kevin's K126): a small sheet asks what it should be about, and "Skriv" has the text
/// written. It is put in the field, where it is read and changed; nothing plays until Spela.
struct WriteForMeSheet: View {
    let writer: SayWriter
    var onWritten: (String) -> Void

    @State private var topic = ""
    @State private var isWriting = false
    @State private var note: String?
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    private var canWrite: Bool { !topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isWriting }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("", text: $topic, prompt: Text(verbatim: SayStartText.example), axis: .vertical)
                        .lineLimit(2...5)
                        .focused($focused)
                        .submitLabel(.done)
                        .padding(14)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .accessibilityLabel(SayStartText.about)
                        .accessibilityIdentifier("say.topic")
                        .onChange(of: topic) { _, new in
                            note = nil
                            if new.count > SayWriter.maxTopic { topic = String(new.prefix(SayWriter.maxTopic)) }
                        }
                    if let note {
                        Text(verbatim: note)
                            .font(.footnote)
                            .foregroundStyle(LumenColor.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 4)
                            .accessibilityIdentifier("say.topic.note")
                    }
                    Button {
                        write()
                    } label: {
                        HStack(spacing: 8) {
                            if isWriting { ProgressView().controlSize(.small).accessibilityHidden(true) }
                            Text(verbatim: isWriting ? SayStartText.writing : SayStartText.write)
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 34)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .disabled(!canWrite)
                    .accessibilityIdentifier("say.topic.write")
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(SayStartText.about)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(String(localized: "Avbryt")) { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            #if DEBUG
            if let staged = SayText.stagedTopic, topic.isEmpty { topic = staged }
            #endif
            focused = true
        }
        .accessibilityIdentifier("say.topic.sheet")
    }

    private func write() {
        guard canWrite else { return }
        let asked = topic
        isWriting = true
        note = nil
        Task {
            let result = await writer.write(about: asked)
            isWriting = false
            switch result {
            case .wrote(let text):
                onWritten(text)
                dismiss()
            case .failed(let line):
                note = line
                AccessibilityNotification.Announcement(line).post()
            }
        }
    }
}
