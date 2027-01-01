import SwiftUI
import UIKit

// Ke111 (D335, Kelly's review `docs/design/genomgang-1-1.md` §2–§4): the pieces of the open field on Start. The
// three toned buttons under the field (Klistra in is the system's paste control), the rows Spela in and Bifoga en
// video, and the sheet "Uppspelning" with everything that is not the text and the one button.

/// Ke111 §2: a toned capsule under the field (Fota, Skriv åt mig, Sammanfatta, Ångra). 36 points to the eye, a
/// finger's height to the touch. The ground is solid, so the system's paste control beside it can have the same.
struct SayToolStyle: ButtonStyle {
    static let height: CGFloat = 36

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.sayToolsAreTight) private var tight
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(isEnabled ? SayText.accent : SayText.dim)
            .padding(.horizontal, tight ? 10 : 14)
            .frame(minHeight: Self.height)
            .background(SayText.toned, in: Capsule())
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(SayMotion.pressed(0.97, isPressed: configuration.isPressed, reduceMotion: SayMotion.reduces(systemReduceMotion)))
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

extension EnvironmentValues {
    /// Ke111 §12 (Kelly, 17 Dec): the three capsules under the field stand on one row on an iPhone 17 Pro when they
    /// are a little tighter (10 points of air at the sides, not 14, and less between the symbol and the word). They
    /// are only that when it is what makes them fit; the height is the same.
    @Entry var sayToolsAreTight = false
}

/// The symbol and the word of a capsule under the field. (Not a `Label`: with its ideal size asked for it gave only
/// the symbol. Seen on an iPhone SE, 2026-12-01.)
struct SayToolWords: View {
    let symbol: String
    let title: String
    /// A small spinner where the symbol is, while the helper works.
    var busy = false
    @Environment(\.sayToolsAreTight) private var tight

    var body: some View {
        HStack(spacing: tight ? 4 : 6) {
            if busy {
                ProgressView().controlSize(.small).accessibilityHidden(true)
            } else {
                Image(systemName: symbol).accessibilityHidden(true)
            }
            Text(verbatim: title)
        }
        .fixedSize()
    }
}

/// Ke111 §2: "Klistra in" is the system's paste control. The press on it is the user's own yes, so the system does
/// not ask "Tillåt inklistring?" as it does when an app reads the clipboard by itself; one press is enough. The
/// system writes its word and greys it out when there is no text to paste.
struct SayPasteButton: UIViewRepresentable {
    var onPaste: (String) -> Void

    func makeCoordinator() -> Target { Target() }

    func makeUIView(context: Context) -> UIPasteControl {
        let configuration = UIPasteControl.Configuration()
        configuration.displayMode = .iconAndLabel
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = SayText.tonedUI
        configuration.baseForegroundColor = SayText.accentUI
        let control = UIPasteControl(configuration: configuration)
        context.coordinator.onPaste = onPaste
        control.target = context.coordinator
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentHuggingPriority(.required, for: .vertical)
        return control
    }

    func updateUIView(_ control: UIPasteControl, context: Context) {
        context.coordinator.onPaste = onPaste
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIPasteControl, context: Context) -> CGSize? {
        let fitted = uiView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        // Ke111 §15 (Kelly): a control that is new has no size yet (the system draws its words). It then got no
        // room at all, the row was laid out as if it were not there, and Klistra in was gone (seen with the largest
        // text when a share came). Until the control knows its size it has the room its words need.
        guard fitted.width > 0, fitted.height > 0 else { return Self.roomBeforeDrawn(uiView.traitCollection) }
        return CGSize(width: fitted.width, height: max(fitted.height, SayToolStyle.height))
    }

    /// The room for the symbol and "Klistra in" in the row's font at this text size, with the capsule's edges.
    static func roomBeforeDrawn(_ traits: UITraitCollection) -> CGSize {
        let font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traits)
        let words = (SayStartText.paste as NSString).size(withAttributes: [.font: font]).width
        let width = words * 1.08 + font.pointSize * 1.4 + 6 + 28 // semibold words, the symbol, the gap, the edges
        return CGSize(width: width.rounded(.up), height: max(SayToolStyle.height, (font.lineHeight + 14).rounded(.up)))
    }

    /// What the control pastes into: it takes text only.
    @MainActor
    final class Target: NSObject, UIPasteConfigurationSupporting {
        var onPaste: ((String) -> Void)?
        var pasteConfiguration: UIPasteConfiguration? = UIPasteConfiguration(forAccepting: NSString.self)

        func canPaste(_ itemProviders: [NSItemProvider]) -> Bool {
            itemProviders.contains { $0.canLoadObject(ofClass: NSString.self) }
        }

        func paste(itemProviders: [NSItemProvider]) {
            guard let provider = itemProviders.first(where: { $0.canLoadObject(ofClass: NSString.self) }) else { return }
            _ = provider.loadObject(ofClass: NSString.self) { [weak self] read, _ in
                guard let read = read as? NSString else { return }
                let text = read as String
                Task { @MainActor [weak self] in self?.onPaste?(text) }
            }
        }
    }
}

/// D357 (Kelly §19.1): one row under the empty field, "Fler sätt", in a card of its own: a plus (Kelly §20: three dots
/// looked like the ⋯ button) in a square of the accent colour, the title and one line under it. A tap opens the system's menu with Lägg till fil, Klistra in
/// länk, Välj bilder, Spela in and Bifoga en video. (Before: Spela in, Bifoga en video and Fil eller länk as three
/// rows, Ke111 §2 and §16; six ways in on an empty Start.) The flows behind the choices are as they were.
struct SayChoiceRows: View {
    /// Spela in and Bifoga en video, when the phone can play clips (A174).
    let choices: [SayChoice]
    /// Lägg till fil, Klistra in länk and Välj bilder. Nil: they are not in the menu.
    var onMaterial: ((SayAfterSheet) -> Void)?
    var onChoose: (SayChoice) -> Void

    var body: some View {
        Menu {
            if let onMaterial {
                Button(SayStartText.addFile, systemImage: "doc") { onMaterial(.file) }
                Button(String(localized: "Klistra in länk"), systemImage: "link") { onMaterial(.link) }
                Button(String(localized: "Välj bilder"), systemImage: "photo") { onMaterial(.photos) }
            }
            ForEach(choices, id: \.self) { kind in
                Button(SayStartText.title(kind), systemImage: kind.symbol) { onChoose(kind) }
                    .accessibilityIdentifier("say.choice.\(kind.rawValue)")
            }
        } label: {
            row(symbol: "plus", title: SayStartText.moreWays, line: SayStartText.moreWaysLine(clips: !choices.isEmpty),
                opensMenu: true)
        }
        .accessibilityIdentifier("say.choice.material")
        .background(SayText.field, in: RoundedRectangle(cornerRadius: SayText.radius, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: SayText.radius, style: .continuous))
        // The largest text (seen in a picture 2026-12-17): the row grew without end. It stops at AX2, as the rest of
        // the card does.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func row(symbol: String, title: String, line: String, opensMenu: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                // A set size: the symbol stands in a square of 30 points, and grew out of it with the text.
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LumenColor.onBlue)
                .frame(width: 30, height: 30)
                .background(SayText.accent, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(.body)
                    .foregroundStyle(SayText.ink)
                Text(verbatim: line)
                    .font(.subheadline)
                    .foregroundStyle(SayText.dim)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Image(systemName: opensMenu ? "chevron.up.chevron.down" : "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color(.tertiaryLabel))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// What a row of the sheet's "Mer" asks Start to do once the sheet is down (two sheets cannot change places at once).
enum SayAfterSheet: Equatable {
    case photos
    case file
    case link
    case commands
    /// The test mode's wait of two minutes (D281).
    case later(TimeInterval)
}

/// What a row with a menu shows: the chosen words and the system's two small arrows.
struct SayMenuLabel: View {
    let words: String

    var body: some View {
        HStack(spacing: 4) {
            Text(verbatim: words).monospacedDigit()
            Image(systemName: "chevron.up.chevron.down").font(.footnote.weight(.semibold)).accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// Ke111 §4: "När?" in the sheet Uppspelning, for a text and for a band. Nu · Om en timme · a time of one's own. The
/// third choice takes the next whole hour and opens the wheel; the row under it says the time and opens the wheel
/// again.
struct SayWhenSection: View {
    @Binding var when: SayWhen
    @Binding var askingTime: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let segment = Binding<Int>(get: { SayStart.whenSegment(when) }, set: { new in
            switch new {
            case 0: when = .now
            case 1: when = .inAnHour
            default:
                if SayStart.whenSegment(when) != 2 { when = Self.nextHour(after: Date()) }
                askingTime = true
            }
        })
        let third = SayStart.whenSegment(when) == 2 ? SayStartText.title(when) : SayStartText.pickTime
        let isARow = SayStart.whenIsARow(largeText: typeSize.isAccessibilitySize)
        return Section {
            if isARow {
                // Ke111 §12 (Kelly): the system's segments do not grow with the text. From the first of the
                // largest sizes När? is a row with a menu, as Hur länge? is.
                LabeledContent(SayStartText.when) {
                    Menu {
                        Picker(SayStartText.when, selection: segment) {
                            Text(verbatim: SayStartText.title(.now)).tag(0)
                            Text(verbatim: SayStartText.title(.inAnHour)).tag(1)
                            Text(verbatim: third).tag(2)
                        }
                    } label: {
                        SayMenuLabel(words: SayStartText.title(when))
                    }
                    .accessibilityLabel(Text(verbatim: "\(SayStartText.when) \(SayStartText.title(when))"))
                    .accessibilityIdentifier("say.when")
                }
            } else {
                Picker(SayStartText.when, selection: segment) {
                    Text(verbatim: SayStartText.title(.now)).tag(0)
                    Text(verbatim: SayStartText.title(.inAnHour)).tag(1)
                    Text(verbatim: third).tag(2)
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .accessibilityIdentifier("say.when")
            }
            if SayStart.whenSegment(when) == 2 {
                Button {
                    askingTime = true
                } label: {
                    LabeledContent(SayStartText.time) {
                        HStack(spacing: 4) {
                            Text(verbatim: SayStartText.title(when)).monospacedDigit()
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color(.tertiaryLabel))
                                .accessibilityHidden(true)
                        }
                    }
                }
                .foregroundStyle(Color.primary)
                .accessibilityIdentifier("say.when.choose")
            }
        } header: {
            if !isARow { // the row says "När?" itself
                Text(verbatim: SayStartText.when).foregroundStyle(LumenColor.secondaryText)
            }
        } footer: {
            if let line = SayBandText.laterLine(when, now: Date()) {
                Text(verbatim: line).foregroundStyle(LumenColor.secondaryText)
            }
        }
    }

    /// The next whole hour, as the place the wheel starts from.
    static func nextHour(after now: Date, calendar: Calendar = .current) -> SayWhen {
        let hour = (calendar.component(.hour, from: now) + 1) % 24
        return SayWhen.time(hour: hour, minute: 0, after: now, calendar: calendar)
    }
}

/// Ke111 §4: "Hur länge?" as a row with a menu: En gång, I en kvart, I en timme, Tills jag stoppar, and a length of
/// one's own (the wheel).
struct SayHowLongRow: View {
    @Binding var storedHowLong: Int
    @Binding var askingLength: Bool

    private var howLong: SayHowLong { SayHowLong.chosen(stored: storedHowLong) }

    var body: some View {
        let chosen = Binding<Int>(get: { howLong.rawValue }, set: { storedHowLong = $0 })
        return LabeledContent(SayStartText.howLong) {
            Menu {
                Picker(SayStartText.howLong, selection: chosen) {
                    ForEach(SayHowLong.offered, id: \.self) { option in
                        Text(verbatim: SayStartText.title(option)).tag(option.rawValue)
                    }
                    if !SayHowLong.offered.contains(howLong) { // a length of one's own, as its choice says it
                        Text(verbatim: SayStartText.title(howLong)).tag(howLong.rawValue)
                    }
                }
                Button(SayStartText.pickLength) { askingLength = true }
                    .accessibilityIdentifier("say.howLong.choose")
            } label: {
                SayMenuLabel(words: SayStartText.title(howLong))
            }
            .accessibilityLabel(Text(verbatim: "\(SayStartText.howLong) \(SayStartText.title(howLong))"))
            .accessibilityIdentifier("say.howLong")
        }
    }
}

/// Ke111 §12 (Kelly, 17 Dec, her no to my choice 9): a band has the same sheet as a text, with what is the band's to
/// choose: when it plays and for how long. (Who reads a text clip was chosen when the clip was made, and one's own
/// sound has no speed to choose.)
struct SayBandPlaybackSheet: View {
    @Binding var when: SayWhen
    @Binding var storedHowLong: Int
    /// D281: in the test mode only, a wait of two minutes, to try on a phone what an hour does.
    var testDelay: TimeInterval?
    var onTestDelay: (TimeInterval) -> Void = { _ in }

    @State private var askingTime = false
    @State private var askingLength = false
    @Environment(\.dismiss) private var dismiss

    private var howLong: SayHowLong { SayHowLong.chosen(stored: storedHowLong) }

    var body: some View {
        NavigationStack {
            Form {
                SayWhenSection(when: $when, askingTime: $askingTime)
                Section {
                    SayHowLongRow(storedHowLong: $storedHowLong, askingLength: $askingLength)
                } footer: {
                    if let line = SayStartText.underLine(when, howLong) {
                        Text(verbatim: line).foregroundStyle(LumenColor.secondaryText).accessibilityIdentifier("say.battery")
                    }
                }
                if let testDelay {
                    Section {
                        Button(SayStartText.inTwoMinutes, systemImage: "clock") {
                            onTestDelay(testDelay)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(SayStartText.playback)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Klar")) { dismiss() }.accessibilityIdentifier("say.playback.done")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(.systemGroupedBackground))
        .modifier(SayWheels(askingTime: $askingTime, askingLength: $askingLength, when: $when, storedHowLong: $storedHowLong))
        .accessibilityIdentifier("say.playback")
    }
}

/// Ke111 §4: "Uppspelning", everything that is not the text and the one button, in the system's own parts. "När?"
/// as segments, "Hur länge?" and "Hastighet" as rows with a menu, "Röst" as a row that opens the voices, and under
/// "Mer" how it is to sound, the parts of the text and the other ways to add text.
struct SayPlaybackSheet<Parts: View>: View {
    let model: RepetitionModel
    /// "När?" is asked only where the phone can wait for its time (the band, A174).
    let asksWhen: Bool
    @Binding var when: SayWhen
    @Binding var storedHowLong: Int
    @Binding var storedVoice: String
    @Binding var mixVoices: Bool
    @Binding var style: String
    @Binding var tempo: Double
    @Binding var inPace: Bool
    /// Who reads, as the row says it; nil when there are no voices to choose.
    let voiceLabel: String?
    /// "Vald efter stilen · Lugn och tydlig." when the server chose the voice.
    let pickedLine: String?
    let hasText: Bool
    /// "3 stycken · cirka 2 min per varv" for a text of several parts; nil else.
    let roundLine: String?
    var onPick: (SayAfterSheet) -> Void
    @ViewBuilder var parts: Parts

    @State private var askingTime = false
    @State private var askingLength = false
    @State private var showsVoices = false
    /// Kelly §19.6: "Mer" is one row with an arrow until it is tapped. A style already written opens it, so what
    /// changes the sound is never folded away unseen.
    @State private var showsMore: Bool?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    private var howLong: SayHowLong { SayHowLong.chosen(stored: storedHowLong) }
    private static var paceTag: Double { -1 }

    var body: some View {
        NavigationStack {
            Form {
                if asksWhen { whenSection }
                Section {
                    howLongRow
                    if let voiceLabel { voiceRow(voiceLabel) }
                    speedRow
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: SayStartText.repeatsAreFree)
                        if let line = SayStartText.underLine(when, howLong) {
                            Text(verbatim: line).accessibilityIdentifier("say.battery")
                        }
                        if let pickedLine { Text(verbatim: pickedLine) }
                    }
                    .foregroundStyle(LumenColor.secondaryText)
                }
                moreSection
            }
            .navigationTitle(SayStartText.playback)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Klar")) { dismiss() }.accessibilityIdentifier("say.playback.done")
                }
            }
        }
        // D367 (Kelly 1.1 nästa, punkt 3): at the accessibility sizes half a screen held only När? and Hur länge?,
        // and Röst and Hastighet lay hidden under; the sheet then opens at full height. Otherwise as before.
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        // Ke111 §12 (Kelly): a solid ground. Through the system's glass at half height the blue button showed
        // behind the title and the exam's heading behind Hastighet.
        .presentationBackground(Color(.systemGroupedBackground))
        .modifier(SayWheels(askingTime: $askingTime, askingLength: $askingLength, when: $when, storedHowLong: $storedHowLong))
        .sheet(isPresented: $showsVoices) { SayVoicesSheet(model: model, chosen: $storedVoice, mix: $mixVoices) }
        #if DEBUG
        .task {
            // The screenshots: one of the wheels open over the sheet.
            guard let wheel = SayText.stagedWheel else { return }
            try? await Task.sleep(for: .seconds(0.8))
            if wheel == "time" { askingTime = true } else { askingLength = true }
        }
        #endif
        .accessibilityIdentifier("say.playback")
    }

    // MARK: När?

    private var whenSection: some View { SayWhenSection(when: $when, askingTime: $askingTime) }

    // MARK: Hur länge?, Röst, Hastighet

    private var howLongRow: some View { SayHowLongRow(storedHowLong: $storedHowLong, askingLength: $askingLength) }

    private func voiceRow(_ name: String) -> some View {
        Button {
            showsVoices = true
        } label: {
            LabeledContent(SayStartText.voice) {
                HStack(spacing: 4) {
                    Text(verbatim: name)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color(.tertiaryLabel))
                        .accessibilityHidden(true)
                }
            }
        }
        .foregroundStyle(Color.primary)
        .accessibilityIdentifier("say.voice")
    }

    private var speedRow: some View {
        // A136 (D220.1, Ke75 §3): "Skriv i takt" stands first; it is a tempo of its own (0,85× and pauses).
        let choice = Binding<Double>(get: { inPace ? Self.paceTag : tempo },
                                     set: { new in
                                         inPace = new == Self.paceTag
                                         if new != Self.paceTag { tempo = new }
                                     })
        return LabeledContent(SayStartText.speedTitle) {
            Menu {
                Picker(SayStartText.speedTitle, selection: choice) {
                    Text(verbatim: SayText.paceTitle).tag(Self.paceTag)
                    ForEach(SayText.tempos, id: \.self) { Text(verbatim: SayText.tempo($0)).tag($0) }
                }
            } label: {
                menuLabel(inPace ? SayText.paceCapsule : SayText.tempo(tempo))
            }
            .accessibilityLabel(inPace ? String(localized: "Tempo, \(SayText.paceTitle)") : SayText.spokenTempo(tempo)) // Ke79
            .accessibilityIdentifier("say.speed")
        }
    }

    private func menuLabel(_ words: String) -> some View { SayMenuLabel(words: words) }

    // MARK: Mer

    private var moreIsOpen: Bool { showsMore ?? SayStart.moreStartsOpen(style: style) }

    @ViewBuilder
    private var moreSection: some View {
        Section {
            DisclosureGroup(isExpanded: Binding(get: { moreIsOpen }, set: { showsMore = $0 })) {
                moreRows
            } label: {
                // The id is on the row's own words. On the whole group it was put on every row under it too, and
                // wrote over theirs (`say.parts`, `say.round`, Toby T64 2026-12-31).
                Text(verbatim: SayStartText.more)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .accessibilityIdentifier("say.more")
            }
        }
    }

    @ViewBuilder
    private var moreRows: some View {
        if hasText {
            // A136 (D220, Ke75): how it is to sound, as a free line; a tap on a suggestion writes the word.
            TextField(SayText.stylePrompt, text: $style)
                .submitLabel(.done)
                .onChange(of: style) { _, new in
                    if new.count > SaidText.maxStyleChars { style = String(new.prefix(SaidText.maxStyleChars)) }
                }
                .accessibilityIdentifier("say.style")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SaySound.suggestions, id: \.self) { word in
                        Button(word) { style = SaySound.adding(word, to: style) }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.capsule)
                            .controlSize(.small)
                    }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        if let roundLine {
            NavigationLink {
                ScrollView { parts.padding(16) }
                    .background(Color(.systemGroupedBackground))
                    .navigationTitle(NoteText.partsTitle)
                    .navigationBarTitleDisplayMode(.inline)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: NoteText.partsTitle)
                    Text(verbatim: roundLine)
                        .font(.footnote)
                        .foregroundStyle(LumenColor.secondaryText)
                        .monospacedDigit()
                        .accessibilityIdentifier("say.round")
                }
            }
            .accessibilityIdentifier("say.parts")
        }
        Button(String(localized: "Välj bilder"), systemImage: "photo") { onPick(.photos) }
        Button(SayStartText.addFile, systemImage: "doc") { onPick(.file) }
        Button(String(localized: "Klistra in länk"), systemImage: "link") { onPick(.link) }
        if SayStart.showsOwnCommands, model.ownCommands != nil {
            // D285 (Deangelo): the same setting as in Inställningar (D37). D289: hidden until one's own words
            // steer the band (A179); see `showsOwnCommands`.
            Button(SettingsRow.customCommands.title, systemImage: "text.bubble") { onPick(.commands) }
                .accessibilityIdentifier("say.commands")
        }
        if asksWhen, let delay = model.band?.testDelay {
            // D281: in the test mode only, a wait of two minutes, to try on a phone what an hour does.
            Button(SayStartText.inTwoMinutes, systemImage: "clock") { onPick(.later(delay)) }
        }
    }
}
