import SwiftUI

/// A184 (D299; Kelly's words, `docs/design/upplysning-ai-och-mikrofon.md` §1): the short sheet before the first time
/// something is sent to ElevenLabs or Anthropic outside the listening modes. What is sent and to whom, what stays on
/// the phone, and two answers: one filled button and one plain. Solid surfaces only; a finger-high target for both.
struct AIDisclosureSheet: View {
    /// A low screen (iPhone SE): the sheet takes the whole height from the start.
    var compact = false
    var onYes: () -> Void
    var onNotNow: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // At the largest text sizes the symbol is left out: the words need the room (and the symbol, which
                // grew with the text, did not fit its square – pictures of 2026-12-02).
                if !typeSize.isAccessibilitySize {
                    Image(systemName: "sparkles")
                        .font(.system(size: 24, weight: .semibold)) // a fixed size: it stands in a square of its own
                        .foregroundStyle(Color(.systemBackground)) // white on the blue in light mode, black on the light blue in dark
                        .frame(width: 52, height: 52)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityHidden(true)
                }
                Text(verbatim: AIDisclosureText.title)
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("ai.title")
                // Kelly 1.1 nästa, punkt 17 (D369): one sentence before the first sound instead of the long text; both
                // companies and what is sent still stand here, and the yes below (5.1.1). The long text is in
                // Inställningar.
                Text(AIDisclosureText.attributed(AIDisclosureText.sheetLine))
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("ai.body")
                AIDisclosureFacts()
                if AIDisclosure.showsPrivacyLink, let url = AIDisclosure.privacyURL {
                    Button {
                        openURL(url)
                    } label: {
                        Text(verbatim: AIDisclosureText.readMore)
                            .font(.body)
                            .frame(minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("ai.privacy")
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) { answers }
        .background(Color(.systemGroupedBackground))
        .presentationDetents(compact || typeSize.isAccessibilitySize ? [.large] : [.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("ai.sheet")
    }

    /// The two answers, always in sight under the words: the one filled button, and "Inte nu" as plain text.
    private var answers: some View {
        VStack(spacing: 4) {
            Button(action: onYes) {
                // A95: in dark mode the accent is light, so the label is dark on it (the system's white is 2.6:1).
                FilledButtonLabel {
                    Text(verbatim: AIDisclosureText.yes)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .accessibilityIdentifier("ai.yes")
            Button(action: onNotNow) {
                Text(verbatim: AIDisclosureText.notNow)
                    .font(.body.weight(.medium))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("ai.notNow")
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2) // the answers stay in sight at the largest text
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color(.systemGroupedBackground))
    }
}

/// Kelly's two lines under the words: what is kept (rad 2), and what never leaves the phone (rad 3). One solid card,
/// a row each with its symbol.
struct AIDisclosureFacts: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row("externaldrive", AIDisclosureText.saved, identifier: "ai.saved") // punkt 61: a store, not a person (read as an account)
            Divider().padding(.leading, 54)
            row("iphone", AIDisclosureText.stays, identifier: "ai.stays")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func row(_ symbol: String, _ words: String, identifier: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            Text(verbatim: words)
                .font(.subheadline)
                .foregroundStyle(Color.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

/// What still works without the yes. Under the switch in Inställningar (Kelly 2026-12-02 11:11: the line belongs
/// only in the sheet and under the switch; elsewhere nobody knows what "det här" is).
struct AIDisclosureNote: View {
    var color: Color = LumenColor.secondaryText

    var body: some View {
        Text(verbatim: AIDisclosureText.afterNotNow)
            .font(.footnote)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("ai.notNow.line")
    }
}

/// Inställningar › Integritet och samtycke (Kelly: "Samma text står i Inställningar … där det går att ta tillbaka"):
/// the same words in a card of its own, with a switch for the saved yes.
struct AIDisclosureSettingsCard: View {
    let isGranted: Bool
    var onChange: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: AIDisclosureText.title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(AIDisclosureText.attributed(AIDisclosureText.body))
                .font(.subheadline)
                .foregroundStyle(LumenColor.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: AIDisclosureText.saved + " " + AIDisclosureText.stays)
                .font(.subheadline)
                .foregroundStyle(LumenColor.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            // D353 (Kelly §5): what happens with what is shared to EarMind. In this card only, not in the D299 sheet.
            Text(AIDisclosureText.attributed(AIDisclosureText.sharedToEarMind))
                .font(.subheadline)
                .foregroundStyle(LumenColor.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            Toggle(isOn: Binding(get: { isGranted }, set: { onChange($0) })) {
                Text(verbatim: AIDisclosureText.settingsSwitch)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("settings.ai.switch")
            if !isGranted { AIDisclosureNote() }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        // As the cards of the screen it stands on (Integritet och samtycke): raised, with a hairline.
        .background(LumenColor.raised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(LumenColor.line, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.ai")
    }
}

/// The card with the app's saved yes or no behind it. Nothing where there is none (a scene without the core's part).
struct AIDisclosureSettings: View {
    @Environment(AIDisclosureDesk.self) private var desk: AIDisclosureDesk?

    var body: some View {
        if let consent = desk?.consent {
            AIDisclosureSettingsCard(isGranted: consent.isGranted) { on in
                if on { consent.grant() } else { consent.revoke() }
            }
        }
    }
}

extension AIDisclosureText {
    /// Kelly 1.1 nästa, punkt 17 och 20 (D369, D370): the sheet's sentences. Who gets the text, for what, and only for that.
    static var sheetLine: String {
        String(localized: "Din text skickas till **ElevenLabs** för rösten. Text, foton och dokument skickas till **Claude från Anthropic**. Bara för att göra ljudet och texten.")
    }
}
