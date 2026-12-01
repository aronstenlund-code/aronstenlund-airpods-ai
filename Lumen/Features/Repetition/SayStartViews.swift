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
                Text(verbatim: draft ?? SayStartText.line(choice))
                    .font(.subheadline)
                    .foregroundStyle(LumenColor.secondaryText)
                    .lineLimit(draft == nil ? nil : 1)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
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
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// A small question with a few answers ("Hur länge?": En gång · I en kvart · I en timme): buttons side by side, the
/// chosen one filled; under each other when they do not fit (the largest text, a small screen). Nothing is cut.
/// On the dark card of the field.
struct SaySegments<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    @Binding var selection: Option
    let identifier: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { buttons }
            VStack(spacing: 6) { buttons }
        }
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private var buttons: some View {
        ForEach(options, id: \.self) { option in
            let chosen = option == selection
            Button {
                selection = option
            } label: {
                Text(verbatim: title(option))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(chosen ? Color.black : SayText.ink)
                    // A178: solid surfaces with an edge, so each answer is seen to be a button (not a see-through
                    // shade on the card).
                    .background(chosen ? SayText.accent : SayText.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        if !chosen { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(SayText.edge, lineWidth: 1) }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.pressFeedback)
            .accessibilityAddTraits(chosen ? .isSelected : [])
        }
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
