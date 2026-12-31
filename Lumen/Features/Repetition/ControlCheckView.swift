import SwiftUI

/// A80/A81 (D142 §3, R11), rebuilt in A87 (D160, Kelly Ke53 `apple/kontroller.png`): "Styr med dina AirPods" before
/// the first Starta prov, laid out like the system's own introductions (pairing AirPods, Face ID): a picture with the
/// presses to make, one instruction, one line under it and the three steps as a list. The user presses once, twice
/// and three times; the app shows what really arrived. **Starta prov** is fixed at the bottom (grey until the check
/// is done) with Hoppa över as a text button under it. Two or three presses that never arrive mean AirPods 1/2 (one
/// function per earbud): then the earbud settings that give all three. No question about the model.
struct ControlCheckView: View {
    let onStart: () -> Void
    let onLater: () -> Void
    @State private var check: ControlCheck
    @Environment(\.dynamicTypeSize) private var typeSize

    /// False for a check set up by the screenshots (Kelly Ke49 §7): it is shown as it is, not started again.
    private let beginsOnAppear: Bool

    init(hub: RemoteCommandHub, sound: URL?, waitSeconds: Double = 8, forText: Bool = false, help: RepetitionModel? = nil,
         onStart: @escaping () -> Void, onLater: @escaping () -> Void) {
        self.forText = forText
        self.onStart = onStart
        self.onLater = onLater
        self.helpModel = help
        self.beginsOnAppear = true
        _check = State(initialValue: ControlCheck(hub: hub, waitSeconds: waitSeconds))
        self.sound = sound
    }

    private let sound: URL?
    /// A106 (Kelly Ke63 `lasa/kontroller-text.png`): the presses of a text read aloud (pause, next, previous sentence).
    private var forText = false
    /// A92 (D166): the exam mode, for "Fråga om EarMind" in the toolbar. Nil = no ? button.
    private let helpModel: RepetitionModel?
    @State private var showsHelp = false

    #if DEBUG
    /// The screenshots: a check already in the state to show.
    init(staged check: ControlCheck) {
        self.onStart = {}
        self.onLater = {}
        self.helpModel = nil
        self.beginsOnAppear = false
        self.sound = nil
        _check = State(initialValue: check)
    }
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // With the accessibility sizes the instruction itself comes first: the picture only repeats it.
                    if !typeSize.isAccessibilitySize { hero }
                    VStack(spacing: 8) {
                        Text(verbatim: title)
                            .font(.title.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: detail)
                            .foregroundStyle(LumenColor.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    if check.isDone, !check.allWork, check.needsEarbudSettings {
                        Button("Öppna Inställningar") { ErrorCard.openSettings() }
                            .buttonStyle(.bordered)
                    }
                    steps
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .readableColumn() // Ke110 §2: in the column on a wide screen
            .safeAreaInset(edge: .bottom) { actions }
            .navigationTitle("Styr med dina AirPods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { check.end(); onLater() } }
                if helpModel?.help != nil { // A92 (Kelly Ke57)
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
        // The check waits a few seconds per press: after the help it starts again from the first press.
        .sheet(isPresented: $showsHelp, onDismiss: { if beginsOnAppear { check.restart() } }) {
            if let helpModel { HelpChatView(model: helpModel, suggestion: String(localized: "Hur fungerar trycken?")) }
        }
        // SYSTEM §0.6: haptics only when something really happened: a press arrived.
        .sensoryFeedback(.success, trigger: check.passed.count) { old, new in new > old }
        .onAppear { if beginsOnAppear { check.begin(sound: sound) } }
        // A95: the instruction changes by itself when a press arrives; VoiceOver says the new one.
        .onChange(of: title) { _, now in AccessibilityNotification.Announcement(now).post() }
        .onDisappear { check.end() }
    }

    // MARK: The picture, the instruction and the line under it

    /// The presses to make now as dots (Ke49 §4.1: dots, no AirPods pictures), a check mark when all three arrived.
    private var hero: some View {
        ZStack {
            Circle().fill(Color(.secondarySystemBackground))
            if let step = check.step {
                HStack(spacing: 10) {
                    ForEach(0..<step.rawValue, id: \.self) { _ in
                        Circle().fill(.tint).frame(width: 16, height: 16)
                    }
                }
            } else {
                Image(systemName: check.allWork ? "checkmark" : "hand.tap")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(check.allWork ? Color.green : Color.secondary)
            }
        }
        .frame(width: 132, height: 132)
        .accessibilityHidden(true)
    }

    private var title: String {
        if let step = check.step { return step.prompt }
        if check.allWork { return String(localized: "Allt fungerar") }
        return check.needsEarbudSettings ? String(localized: "Dina AirPods har dubbeltryck per lur") : String(localized: "Trycken kom inte fram")
    }

    private var detail: String {
        if let step = check.step {
            // Kelly N2: say why a question starts playing.
            return sound != nil && check.heard.isEmpty
                ? String(localized: "\(step.hint). \(forText ? String(localized: "Början av texten") : String(localized: "Frågan")) spelas en gång så att trycken kommer fram.")
                : "\(step.hint)."
        }
        if check.allWork {
            return forText ? String(localized: "Knapparna på skärmen och på låsskärmen gör samma sak.")
                : String(localized: "Under paus fortsätter vilket tryck som helst. Knapparna på låsskärmen gör samma sak.")
        }
        if check.needsEarbudSettings {
            return String(localized: "Ställ in Vänster på Nästa spår och Höger på Spela/pausa, så fungerar alla tre. ")
                + String(localized: "Inställningar › Bluetooth › ⓘ vid dina AirPods › Dubbeltryck.")
        }
        return String(localized: "Kolla att båda AirPods sitter i öronen och är anslutna. Knapparna på låsskärmen fungerar alltid.")
    }

    // MARK: The three steps

    /// A90 (Aron 23:13): the controls in exactly these words, one sentence per row. D375 (Aron 2026-12-30): "svar på
    /// A-nivå", not "A-svar".
    private var steps: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(forText ? String(localized: "Medan texten läses:") : String(localized: "Medan frågan spelas:"))
                .font(.subheadline)
                .foregroundStyle(LumenColor.secondaryText)
                .padding(.leading, 12)
            VStack(spacing: 0) {
                // Kelly K1: lower case after the colon, as Aron wrote it
                row(.one, forText ? String(localized: "Tryck 1 gång för att pausa eller fortsätta.") : String(localized: "Tryck 1 gång för svaret på A-nivå."))
                Divider().padding(.leading, markWidth + 24)
                row(.two, forText ? String(localized: "Tryck 2 gånger för nästa mening.") : String(localized: "Tryck 2 gånger för ett kort svar på A-nivå, en till två meningar."))
                Divider().padding(.leading, markWidth + 24)
                row(.three, forText ? String(localized: "Tryck 3 gånger för förra meningen.") : String(localized: "Tryck 3 gånger för att pausa. Tryck igen för att fortsätta."))
            }
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var markWidth: CGFloat { typeSize.isAccessibilitySize ? 44 : 28 }

    private func row(_ step: ControlCheck.Step, _ text: String) -> some View {
        HStack(spacing: 12) {
            Group {
                if check.passed.contains(step) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                } else if check.missed.contains(step) {
                    Image(systemName: "minus.circle").foregroundStyle(.secondary)
                } else if check.step == step {
                    ProgressView()
                } else {
                    Image(systemName: "circle").foregroundStyle(.tertiary)
                }
            }
            .font(.title3)
            // Point 83: at the largest text the spinner grew over the words. The mark has a wider place there and stops
            // growing at it; the words have the room.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .frame(width: markWidth)
            .accessibilityHidden(true) // A95: the state is read as words ("Kom fram", "Väntar på ditt tryck")
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: text)
                if let result = outcome(step) {
                    Text(verbatim: result)
                        .font(.subheadline)
                            .foregroundStyle(LumenColor.secondaryText)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        .accessibilityValue(check.step == step ? String(localized: "Väntar på ditt tryck") : "")
    }

    /// Kelly B4: "Kom inte fram" and "Hoppades över" only once the test is done; "Kom fram" as soon as it did.
    private func outcome(_ step: ControlCheck.Step) -> String? {
        if check.passed.contains(step) { return String(localized: "Kom fram") }
        guard check.isDone else { return nil }
        if check.skipped.contains(step) { return String(localized: "Hoppades över") }
        if check.missed.contains(step) { return String(localized: "Kom inte fram") }
        return nil
    }

    // MARK: The buttons, fixed at the bottom

    private var actions: some View {
        VStack(spacing: 4) {
            Button {
                check.end()
                onStart()
            } label: {
                FilledButtonLabel { // A95
                    Text(verbatim: check.isDone && !check.allWork ? String(localized: "Starta ändå") : String(localized: "Starta prov"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!check.isDone)
            if check.step != nil {
                // D313 (the audit of 2026-12-10): the frame stood outside the button, so only the words took the
                // tap. The label is the whole row, a finger high.
                Button { check.skip() } label: {
                    Text("Hoppa över").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
            } else if check.allWork {
                Text(forText ? String(localized: "Avsluta på telefonen.") : String(localized: "Avsluta på telefonen. Annars börjar listan om."))
                    .font(.footnote)
                        .foregroundStyle(LumenColor.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            } else {
                Button { check.restart() } label: {
                    Text("Prova igen").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1) // as `MainActionBar`
        .accessibilityShowsLargeContentViewer() // A95
        .background(.regularMaterial)
        .overlay(alignment: .top) { Divider() } // Kelly S4
    }
}
