import SwiftUI

/// N6 for 1.1 (D334; Kelly Ke110, `docs/design/vandkort-ipad.md` part 1): an exam's questions as cards to tap
/// through, without sound. The front has the question and "Visa svar"; the back has the answer, its first sentence
/// semibold, and "Inte än" / "Kan". The cross closes at once and the place is kept. At the end: how many, the ones
/// that did not sit, and a round with only those. No haptics, no sound, and the player is not touched.
struct FlashcardsView: View {
    /// The exam's name, under the heading.
    let title: String
    /// The round as it stands, after each card and when a round begins.
    let onKeep: (FlashcardDeck) -> Void
    let onClose: () -> Void

    @State private var deck: FlashcardDeck
    /// The card's turn in degrees, 0 flat; the face changes at 90.
    @State private var turn: Double = 0
    @State private var isTurning = false
    /// D367 punkt 4: the Inte än list goes on under the buttons.
    @State private var summaryMoreBelow = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var cardFocused: Bool

    init(title: String, deck: FlashcardDeck, onKeep: @escaping (FlashcardDeck) -> Void, onClose: @escaping () -> Void) {
        self.title = title
        self.onKeep = onKeep
        self.onClose = onClose
        _deck = State(initialValue: deck)
    }

    /// The exam's flashcards as they stand in `store`; every card answered is kept there.
    init(drill: Drill, store: FlashcardStore, onClose: @escaping () -> Void) {
        let id = drill.id
        self.init(title: drill.title, deck: store.deck(for: drill), onKeep: { deck in store.keep(deck, for: id) }, onClose: onClose)
    }

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(action: onClose) { Image(systemName: "xmark") }
                            .accessibilityLabel("Stäng")
                            .accessibilityIdentifier("flashcards.close")
                    }
                    ToolbarItem(placement: .principal) { heading }
                    if showsPosition, !typeSize.isAccessibilitySize {
                        ToolbarItem(placement: .topBarTrailing) { position }
                    }
                }
        }
    }

    // MARK: Parts

    private var showsPosition: Bool { !deck.isEmpty && !deck.isFinished }

    /// "Vändkort" and the exam's name; with the largest text only "7 av 20".
    @ViewBuilder private var heading: some View {
        if showsPosition, typeSize.isAccessibilitySize {
            position
        } else {
            VStack(spacing: 0) {
                Text("Vändkort").font(.headline)
                Text(verbatim: title).font(.caption).foregroundStyle(LumenColor.secondaryText).lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }

    private var position: some View {
        Text("\(deck.number) av \(deck.total)")
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(LumenColor.secondaryText)
            .accessibilityLabel("Kort \(deck.number) av \(deck.total)")
    }

    @ViewBuilder private var content: some View {
        if deck.isEmpty {
            empty
        } else if let card = deck.current {
            cardScreen(card)
        } else {
            summary
        }
    }

    private var empty: some View {
        ContentUnavailableView {
            Label("Inga frågor än", systemImage: "rectangle.on.rectangle")
        } description: {
            Text("Lägg till frågor i provet, så blir de vändkort.")
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Kelly §23 (3): "Klar" like the other ends, not a small "Stäng".
            filled(String(localized: "Klar"), action: onClose)
                .accessibilityIdentifier("flashcards.done")
                .frame(maxWidth: 440)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20).padding(.bottom, 12)
        }
    }

    private func cardScreen(_ card: Flashcard) -> some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(deck.index), total: Double(max(deck.total, 1)))
                .tint(LumenColor.blue)
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .accessibilityHidden(true)
            face(card)
                .id(card.id)
                .transition(.opacity)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // At the largest text the buttons stop growing at the first accessibility size, so the card keeps room.
            buttons.padding(.horizontal, 20).padding(.bottom, 12)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    /// The whole card is a button. A long answer scrolls inside it; the buttons stay at the bottom.
    private func face(_ card: Flashcard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: deck.isTurned ? String(localized: "Svar") : String(localized: "Fråga"))
                .font(.footnote)
                .foregroundStyle(LumenColor.secondaryText)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if deck.isTurned {
                        back(card)
                    } else {
                        Text(verbatim: card.question).font(.title.bold())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .fadesWhenMoreBelow(on: Color(uiColor: .secondarySystemGroupedBackground)) // D367 punkt 4
            if !typeSize.isAccessibilitySize { // the largest text: the answer needs the room (CI 51313814451)
                Text(verbatim: deck.isTurned ? String(localized: "Tryck på kortet för att se frågan")
                                             : String(localized: "Tryck på kortet för att vända det"))
                    .font(.footnote)
                    .foregroundStyle(LumenColor.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(24)
        .frame(maxWidth: 560, maxHeight: 640, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onTapGesture { flip() }
        .rotation3DEffect(.degrees(turn), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(deck.isTurned ? String(localized: "Svar: \(spokenAnswer(card))") : String(localized: "Fråga: \(card.question)"))
        .accessibilityHint(deck.isTurned ? String(localized: "Visar frågan") : String(localized: "Visar svaret"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { flip() }
        .accessibilityFocused($cardFocused)
        .accessibilityIdentifier(deck.isTurned ? "flashcards.back" : "flashcards.front")
    }

    /// The question in small text, so one remembers what was asked, then the answer.
    @ViewBuilder private func back(_ card: Flashcard) -> some View {
        Text(verbatim: card.question).font(.subheadline).foregroundStyle(LumenColor.secondaryText)
        if card.hasAnswer {
            Text(answerText(card))
        } else {
            Text("Inget svar än.").font(.title3).foregroundStyle(LumenColor.secondaryText)
            Text("Skriv svaret i frågelistan.").font(.subheadline).foregroundStyle(LumenColor.secondaryText)
        }
    }

    /// The short answer (the first sentence, D145) semibold, the rest regular, as in the player.
    private func answerText(_ card: Flashcard) -> AttributedString {
        var lead = AttributedString(card.lead)
        lead.swiftUI.font = Font.title3.weight(.semibold)
        guard !card.rest.isEmpty else { return lead }
        var rest = AttributedString(" " + card.rest)
        rest.swiftUI.font = Font.title3
        return lead + rest
    }

    private func spokenAnswer(_ card: Flashcard) -> String {
        card.hasAnswer ? card.answer : String(localized: "Inget svar än.")
    }

    /// "Visa svar" on the front; "Inte än" and "Kan" on the back, stacked with "Kan" on top at the largest text.
    private var buttons: some View {
        Group {
            if !deck.isTurned {
                filled(String(localized: "Visa svar")) { flip() }
                    .accessibilityIdentifier("flashcards.show")
            } else if typeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    know
                    notYet
                }
            } else {
                HStack(spacing: 12) {
                    notYet
                    know
                }
            }
        }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
        .disabled(isTurning)
    }

    private var know: some View {
        filled(String(localized: "Kan")) { mark(true) }
            .accessibilityIdentifier("flashcards.know")
    }

    private var notYet: some View {
        Button { mark(false) } label: {
            // Kelly §23 (2): a clear second button, the card's ground with the full text colour, so it does not
            // look turned off beside "Kan". Same shape and height as "Kan".
            Text("Inte än").font(.headline).foregroundStyle(Color.primary).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(uiColor: .secondarySystemGroupedBackground))
        .controlSize(.large)
        .accessibilityIdentifier("flashcards.notYet")
    }

    private func filled(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            FilledButtonLabel { // A95: dark text on the light accent in dark mode
                Text(verbatim: label).font(.headline).frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    private var summary: some View {
        let missed = deck.notYet
        return ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: summaryTitle)
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: summaryLine)
                    .foregroundStyle(LumenColor.secondaryText)
                if !missed.isEmpty {
                    Text("Inte än")
                        .font(.footnote)
                        .foregroundStyle(LumenColor.secondaryText)
                        .padding(.top, 16)
                        .padding(.leading, 16)
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(missed.enumerated()), id: \.element.id) { offset, card in
                            if offset > 0 { Divider() }
                            Text(verbatim: card.question)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 12)
                        }
                    }
                    .padding(.horizontal, 16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
            .padding(20)
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .onScrollGeometryChange(for: Bool.self, of: { MoreBelow.isMore($0) }) { _, more in summaryMoreBelow = more }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // CI 51313814451 (largest text): the list showed through behind the buttons. Like `MainActionBar`, the
            // bar stops growing at the first accessibility size and has the screen's ground under it.
            summaryButtons
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .background(Color(uiColor: .systemGroupedBackground))
                // D367 punkt 4: the Inte än list was cut off with nothing to show it scrolls; the list fades out
                // just above the buttons while there is more under.
                .overlay(alignment: .top) {
                    MoreBelow.fade(Color(uiColor: .systemGroupedBackground))
                        .offset(y: -MoreBelow.height)
                        .opacity(summaryMoreBelow ? 1 : 0)
                }
        }
    }

    private var summaryTitle: String {
        let n = deck.knownCount
        let total = deck.total
        if n < total { return String(localized: "Du kan \(n) av \(total).") }
        return total == 1 ? String(localized: "Du kan kortet.") : String(localized: "Du kan alla \(total).")
    }

    private var summaryLine: String {
        let left = deck.notYet.count
        if left == 0 { return String(localized: "Nästa gång börjar korten från fråga 1.") }
        if left == 1 { return String(localized: "Det du inte kan än kommer först nästa gång.") }
        return String(localized: "De \(left) du inte kan än kommer först nästa gång.")
    }

    private var summaryButtons: some View {
        VStack(spacing: 4) {
            if let again = deck.roundWithNotYet() {
                filled(again.total == 1 ? String(localized: "Öva på den igen") : String(localized: "Öva på de \(again.total) igen")) {
                    start(again)
                }
                .accessibilityIdentifier("flashcards.again")
                Button(action: onClose) {
                    Text("Klar").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityIdentifier("flashcards.done")
            } else {
                filled(String(localized: "Klar"), action: onClose)
                    .accessibilityIdentifier("flashcards.done")
            }
        }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
    }

    // MARK: Actions

    /// Half a turn, the face changes, the other half (the movement of A46). With "Minska rörelse" the face fades over.
    private func flip() {
        guard !isTurning, !deck.isFinished else { return }
        guard !reduceMotion else {
            withAnimation(.easeOut(duration: 0.15)) { deck.turn() }
            cardFocused = true
            return
        }
        isTurning = true
        let direction: Double = deck.isTurned ? -1 : 1
        withAnimation(.easeIn(duration: 0.13)) {
            turn = 90 * direction
        } completion: {
            deck.turn()
            turn = -90 * direction
            withAnimation(.easeOut(duration: 0.17)) {
                turn = 0
            } completion: {
                isTurning = false
                cardFocused = true // VoiceOver goes to the side that now shows
            }
        }
    }

    /// The next card fades in with its front up. The round is kept at once, so the cross can close at any time.
    private func mark(_ known: Bool) {
        guard !isTurning else { return }
        var next = deck
        guard next.mark(known: known) != nil else { return }
        onKeep(next)
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { deck = next }
    }

    private func start(_ round: FlashcardDeck) {
        onKeep(round)
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { deck = round }
    }
}

extension FlashcardEntry {
    /// The line under "Vändkort" on the exam's screen.
    var subtitle: String {
        if notYet == 0 { return String(localized: "Öva utan ljud, ett kort i taget.") }
        if notYet == 1 { return String(localized: "1 kort att öva mer på") }
        let count = notYet
        return String(localized: "\(count) kort att öva mer på")
    }
}

/// D367 (Kelly 1.1 nästa, punkt 4): at the largest text the answer was cut in the middle of a line and nothing
/// showed that it scrolls. While there is more under, the lower edge fades softly into the ground; at the end it
/// is sharp. Nothing moves, so Reduce Motion has nothing to change.
enum MoreBelow {
    static let height: CGFloat = 36

    static func isMore(_ geometry: ScrollGeometry) -> Bool {
        geometry.contentSize.height + geometry.contentInsets.bottom - geometry.visibleRect.maxY > 4
    }

    static func fade(_ ground: Color) -> some View {
        LinearGradient(colors: [ground.opacity(0), ground], startPoint: .top, endPoint: .bottom)
            .frame(height: height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct FadesWhenMoreBelow: ViewModifier {
    let ground: Color
    @State private var more = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self, of: { MoreBelow.isMore($0) }) { _, isMore in more = isMore }
            .overlay(alignment: .bottom) { MoreBelow.fade(ground).opacity(more ? 1 : 0) }
    }
}

extension View {
    /// A scroll view whose lower edge fades into `ground` while there is more to scroll to.
    func fadesWhenMoreBelow(on ground: Color) -> some View { modifier(FadesWhenMoreBelow(ground: ground)) }
}
