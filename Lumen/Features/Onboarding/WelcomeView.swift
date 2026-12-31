import SwiftUI

/// A94 (D160, Kelly Ke55 `docs/design/forsta-starten.md`, `bilder/apple/fs-1-valkommen.png`): the first screen of the
/// first start, built as Apple's own welcome screens: the app icon, "Välkommen till EarMind", three rows with a symbol,
/// one bold line each, and **Fortsätt** fixed at the bottom. A footnote above the button, with "Läs mer" for all of it.
/// D354 (Kelly Ke111 §1): Välkommen → Start. Nothing here is about listening: the modes that listen ask for their own
/// consent (`ConsentView`) the first time one is started. The view stores nothing; Fortsätt calls `onContinue`.
struct WelcomeView: View {
    let onContinue: () -> Void
    @State private var isReadingMore = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isLarge: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // With the largest text the icon gives way to the words, so the first row starts above the bar
                // with Fortsätt on an iPhone SE (Kelly G2, 10:51).
                if !isLarge {
                    AppMark(size: 92) // the app icon (D139); 92 × 92 (Ke111 §1)
                        .padding(.top, 56)
                }
                Text("Välkommen till EarMind")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, isLarge ? 8 : 20)
                VStack(alignment: .leading, spacing: isLarge ? 20 : 26) {
                    // D354 (Kelly Ke111 §1): three rows, one bold line each, no sentence under.
                    row("doc.on.clipboard", String(localized: "Klistra in eller fota dina anteckningar"))
                    row("waveform", String(localized: "Lyssna på dem i dina AirPods"))
                    row("checkmark.circle", String(localized: "Gör ett prov av dem och bli förhörd"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, isLarge ? 16 : 36)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, isLarge ? 20 : 36)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(Color.primary)
        .background(Color(.systemBackground).ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { bottom }
        .sheet(isPresented: $isReadingMore) { DataPrivacySheet() }
    }

    /// A symbol in the accent colour (30 pt) and one bold line. With the largest text the symbol stands above the
    /// text, so the words get the whole width.
    private func row(_ symbol: String, _ title: String) -> some View {
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                             : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
        return layout {
            Image(systemName: symbol)
                .font(.system(size: 30))
                .foregroundStyle(.tint)
                .frame(width: isLarge ? nil : 44)
                .accessibilityHidden(true)
            Text(verbatim: title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    /// What Fortsätt agrees to stands at the button (as Apple's line about data above Fortsätt), then the one button.
    private var bottom: some View {
        VStack(spacing: 0) {
            // Kelly (A95): this line is what Fortsätt agrees to, so it has the text colour, not the grey.
            // D354 (Kelly Ke111 §1): true for Spela in and for the exams; the modes that listen ask first.
            Text("Foton sparas inte. Mikrofonen används bara när du spelar in.")
                .font(.footnote)
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button { isReadingMore = true } label: { // "Läs mer": the words Toby's screen tour looks for
                // A95 (audit: hit area 48 × 15): the whole 44 pt row is the button.
                Text("Läs mer")
                    .font(.footnote)
                    .padding(.horizontal, 24)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            Button(action: onContinue) {
                FilledButtonLabel { // A95: dark label on the light accent in dark mode
                    Text("Fortsätt")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityShowsLargeContentViewer() // A95: the bar is capped at the first accessibility size
            .accessibilityHint("Godkänner att materialet skickas för att göra frågorna.")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        // As `MainActionBar`: the bar stops growing at the first accessibility size, so the three rows stay readable
        // above it on an iPhone SE with the largest text.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(Color(.systemBackground))
    }
}

/// "Läs mer" on Välkommen (Kelly Ke55, `fs-1b-lasmer.png`): a sheet with what is sent, what is saved and the
/// microphone, as a plain list with Klar. The line about ChatGPT is Kelly's from Ke58 (D169).
struct DataPrivacySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Det här skickas") {
                    Text("Foton, dokument och text du lägger till skickas en gång till vår server och Claude från Anthropic för att göra frågorna. De sparas inte.")
                    Text("Frågorna och svaren skickas till ElevenLabs för att bli ljud.")
                    // 1.1 nästa, point 38: the user's own text goes the same two ways (docs/legal/integritet.md).
                    Text("Text du spelar med Säg i AirPods skickas till vår server och ElevenLabs för att bli ljud.")
                    Text("Skriv åt mig, Sammanfatta och Komprimera skickar ämnet eller texten till Claude från Anthropic, som skriver eller kortar den.")
                    // Point 82 (D377 L2, Kelly's words): the two are named, and so are the help chat and Mina svar.
                    Text("Hjälpchatten och Mina svar skickar det du skriver till Claude från Anthropic. Säger du något till Mina svar skriver telefonen ut det, och bara texten skickas.")
                    Text("Använder du Gör med ChatGPT skickar du filerna till ChatGPT själv.")
                }
                Section("Det här sparas") {
                    Text("Dina prov, med frågor, svar och ljud, sparas hos EarMind tills du tar bort dem.")
                    Text("Texter du har spelat sparas också, med ljudet, så att du kan spela dem igen.")
                }
                Section {
                    Text("Starta prov använder aldrig mikrofonen. Lägena som lyssnar finns under Fler lägen och frågar först.")
                } header: {
                    Text("Mikrofonen")
                } footer: {
                    Text("Du behöver inte skapa något konto. Du kan ta bort allt under Inställningar.")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Data och integritet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Klar") { dismiss() } }
            }
        }
    }
}
