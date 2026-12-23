import SwiftUI

// N6 (D362, Kelly `docs/design/vandkort-ipad.md` del 1 och §2.3): a quiz's questions as cards to tap through
// without sound. The question on the front, the answer on the back, and the user says if they knew it. No AirPods,
// no sound, no server, no credits. These are the views only: the order of the cards and what is kept on the phone
// (which were "Inte än", where the round stopped) come from Angela Schrute's core, through `FlashcardsView`'s
// `cards`, `start`, `onMark` and `onLeave`.

/// One card as the views show it: the question, the short answer (the answer's first sentence, D145) and the rest.
struct FlashcardFace: Identifiable, Equatable, Sendable {
    let id: UUID
    let question: String
    let short: String
    let rest: String

    var hasAnswer: Bool { !short.isEmpty || !rest.isEmpty }

    init(id: UUID = UUID(), question: String, short: String, rest: String) {
        self.id = id
        self.question = question
        self.short = short
        self.rest = rest
    }

    /// The shown texts (A102), so numbers and formulas look as in a book. The long answer begins with the short
    /// one word for word (D145); the rest is what comes after it.
    init(_ item: DrillItem) {
        let short = item.shownShort.trimmingCharacters(in: .whitespacesAndNewlines)
        let whole = item.shownAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        let rest = !short.isEmpty && whole.hasPrefix(short) ? String(whole.dropFirst(short.count)) : (short.isEmpty ? whole : "")
        self.init(id: item.id, question: item.shownQuestion.trimmingCharacters(in: .whitespacesAndNewlines),
                  short: short, rest: rest.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

/// Kelly §1.10: the words.
enum FlashcardText {
    static var title: String { String(localized: "Vändkort") }
    static var rowLine: String { String(localized: "Öva utan ljud, ett kort i taget.") }
    static func rowLine(notYet: Int) -> String {
        guard notYet > 0 else { return rowLine }
        return notYet == 1 ? String(localized: "1 kort att öva mer på") : String(localized: "\(notYet) kort att öva mer på")
    }
    static func position(_ number: Int, of count: Int) -> String { String(localized: "\(number) av \(count)") }
    static func spokenPosition(_ number: Int, of count: Int) -> String { String(localized: "Kort \(number) av \(count)") }
    static func known(_ known: Int, of count: Int) -> String {
        known == count ? String(localized: "Du kan alla \(count).") : String(localized: "Du kan \(known) av \(count).")
    }
    static func notYetFirst(_ n: Int) -> String {
        n == 1 ? String(localized: "Den du inte kan än kommer först nästa gång.")
               : String(localized: "De \(n) du inte kan än kommer först nästa gång.")
    }
    static var startsOver: String { String(localized: "Nästa gång börjar korten från fråga 1.") }
    static func again(_ n: Int) -> String {
        n == 1 ? String(localized: "Öva på den igen") : String(localized: "Öva på de \(n) igen")
    }
}

/// The cover: the cards, and at the end of the round what the user knew. `start` is the card to open on (the
/// place kept from last time); `onMark` is told each Kan (true) and Inte än (false); `onLeave` is told where the
/// user stopped, `cards.count` when the round came to its end.
struct FlashcardsView: View {
    let title: String
    let cards: [FlashcardFace]
    var start = 0
    var onMark: (UUID, Bool) -> Void = { _, _ in }
    var onLeave: (Int) -> Void = { _ in }
    /// The screenshot scenes: the back of the first card, or the end with these cards known.
    var stagedFlipped = false
    var stagedKnown: Set<UUID>?

    @State private var round: [FlashcardFace]?
    @State private var index = 0
    @State private var flipped = false
    @State private var known: [UUID] = []
    @State private var notYet: [UUID] = []
    @State private var finished = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    private var deck: [FlashcardFace] { round ?? cards }

    var body: some View {
        NavigationStack {
            Group {
                if deck.isEmpty {
                    empty
                } else if finished {
                    FlashcardsEnd(deck: deck, known: known, notYet: notYet, again: practiseAgain, done: leave)
                } else {
                    FlashcardRound(card: deck[min(index, deck.count - 1)], number: index + 1, count: deck.count,
                                   flipped: $flipped, mark: mark)
                        .id(deck[min(index, deck.count - 1)].id) // the next card fades in (Kelly §1.5)
                        .transition(.opacity)
                }
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(navigationTitle)
            .navigationSubtitle(typeSize.isAccessibilitySize || finished ? "" : title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "Stäng"), systemImage: "xmark", action: leave)
                        .accessibilityIdentifier("flashcards.close")
                }
                if !finished, !deck.isEmpty, !typeSize.isAccessibilitySize {
                    ToolbarItem(placement: .topBarTrailing) { positionText }
                }
            }
        }
        .onAppear(perform: begin)
    }

    private var navigationTitle: String {
        guard !finished, !deck.isEmpty else { return FlashcardText.title }
        return typeSize.isAccessibilitySize ? FlashcardText.position(index + 1, of: deck.count) : FlashcardText.title
    }

    private var positionText: some View {
        Text(verbatim: FlashcardText.position(index + 1, of: deck.count))
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(LumenColor.secondaryText)
            .accessibilityLabel(FlashcardText.spokenPosition(index + 1, of: deck.count))
            .accessibilityIdentifier("flashcards.position")
    }

    private var empty: some View {
        ContentUnavailableView {
            Label(String(localized: "Inga frågor än"), systemImage: "rectangle.on.rectangle")
        } description: {
            Text("Lägg till frågor i provet, så blir de vändkort.")
        } actions: {
            Button(String(localized: "Stäng"), action: leave).buttonStyle(.borderedProminent)
        }
    }

    private func begin() {
        index = min(max(start, 0), max(cards.count - 1, 0))
        flipped = stagedFlipped
        if let stagedKnown {
            known = cards.map(\.id).filter(stagedKnown.contains)
            notYet = cards.map(\.id).filter { !stagedKnown.contains($0) }
            finished = true
        }
    }

    private func mark(_ knew: Bool) {
        let card = deck[index]
        onMark(card.id, knew)
        if knew { known.append(card.id) } else { notYet.append(card.id) }
        withAnimation(.easeInOut(duration: 0.2)) {
            flipped = false
            if index + 1 < deck.count { index += 1 } else { finished = true }
        }
        if finished { onLeave(deck.count) }
    }

    /// Öva på de N igen: a round with only those, which ends the same way and counts only them (Kelly §1.7).
    private func practiseAgain() {
        let again = deck.filter { notYet.contains($0.id) }
        withAnimation(.easeInOut(duration: 0.2)) {
            round = again
            index = 0
            known = []
            notYet = []
            flipped = false
            finished = false
        }
    }

    private func leave() {
        if !finished, round == nil { onLeave(index) }
        dismiss()
    }
}

/// One card and its buttons. The whole card is a button that turns it; Visa svar under it does the same, for the
/// one who does not see that the card can be tapped (Kelly §1.3). On the back: Inte än and Kan (§1.4).
private struct FlashcardRound: View {
    let card: FlashcardFace
    let number: Int
    let count: Int
    @Binding var flipped: Bool
    let mark: (Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var answerIsFocused: Bool
    @State private var turn: Double = 0
    @State private var isTurning = false

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(number - 1), total: Double(count))
                .tint(.accentColor)
                .accessibilityHidden(true)
                .readableWidth()
            Spacer(minLength: 12)
            Button(action: turnCard) {
                if flipped { FlashcardBack(card: card) } else { FlashcardFront(card: card) }
            }
            .buttonStyle(.plain)
            .rotation3DEffect(.degrees(turn), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .disabled(isTurning)
            .frame(maxWidth: ReadableColumn.card)
            .padding(.horizontal, 20)
            .accessibilityLabel(flipped ? answerLabel : String(localized: "Fråga: \(card.question)"))
            .accessibilityHint(flipped ? String(localized: "Visar frågan") : String(localized: "Visar svaret"))
            .accessibilityFocused($answerIsFocused)
            .accessibilityIdentifier(flipped ? "flashcards.back" : "flashcards.front")
            Spacer(minLength: 12)
        }
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) { buttons.padding(.horizontal, 20).padding(.bottom, 8) }
    }

    private var answerLabel: String {
        card.hasAnswer ? String(localized: "Svar: \(card.short) \(card.rest)") : String(localized: "Svar: Inget svar än.")
    }

    @ViewBuilder private var buttons: some View {
        if flipped {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { notYetButton; knowButton }
                VStack(spacing: 12) { knowButton; notYetButton } // Kan överst (Kelly §1.9)
            }
            .frame(maxWidth: ReadableColumn.mainButton)
            .frame(maxWidth: .infinity)
        } else {
            Button(action: turnCard) {
                Text("Visa svar").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .mainButtonWidth()
            .accessibilityIdentifier("flashcards.show")
        }
    }

    private var knowButton: some View {
        Button { mark(true) } label: { Text("Kan").frame(maxWidth: .infinity) }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("flashcards.know")
    }

    private var notYetButton: some View {
        Button { mark(false) } label: { Text("Inte än").frame(maxWidth: .infinity) }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("flashcards.notYet")
    }

    /// The turn round the upright axis in about 0.3 s, as in A46: half a turn in, the face changes, half a turn out
    /// (Kelly §1.5). With Minska rörelse the face fades over instead (0.15 s).
    private func turnCard() {
        guard !isTurning else { return }
        guard !reduceMotion else {
            withAnimation(.easeInOut(duration: 0.15)) { flipped.toggle() }
            focusAnswer()
            return
        }
        isTurning = true
        let direction: Double = flipped ? -1 : 1
        withAnimation(.easeIn(duration: 0.13)) {
            turn = 90 * direction
        } completion: {
            flipped.toggle()
            turn = -90 * direction
            withAnimation(.easeOut(duration: 0.17)) {
                turn = 0
            } completion: {
                isTurning = false
                focusAnswer()
            }
        }
    }

    private func focusAnswer() { if flipped { answerIsFocused = true } } // the focus moves to the answer (Kelly §1.9)
}

/// The card's own surface: the card colour on the grouped ground, radius 20, no shadow and no frame (Kelly §1.3).
private struct CardSurface<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        content
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20, style: .continuous))
    }
}

private struct FlashcardFront: View {
    let card: FlashcardFace
    var body: some View {
        CardSurface {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Fråga").font(.footnote).foregroundStyle(LumenColor.secondaryText)
                        Text(verbatim: card.question)
                            .font(.title.bold())
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                Text("Tryck på kortet för att vända det").font(.footnote).foregroundStyle(LumenColor.secondaryText)
            }
        }
    }
}

private struct FlashcardBack: View {
    let card: FlashcardFace
    var body: some View {
        CardSurface {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView { // a long answer scrolls inside the card; the buttons stay at the bottom (Kelly §1.4)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Svar").font(.footnote).foregroundStyle(LumenColor.secondaryText)
                        Text(verbatim: card.question)
                            .font(.subheadline)
                            .foregroundStyle(LumenColor.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        if card.hasAnswer {
                            answer.font(.title3).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text("Inget svar än.").font(.title3).foregroundStyle(LumenColor.secondaryText)
                            Text("Skriv svaret i frågelistan.").font(.subheadline).foregroundStyle(LumenColor.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                Text("Tryck på kortet för att se frågan").font(.footnote).foregroundStyle(LumenColor.secondaryText)
            }
        }
    }

    /// The first sentence (the short answer) semibold and the rest regular, as in the player (Kelly §1.4).
    private var answer: Text {
        var short = AttributedString(card.short)
        short.font = .title3.weight(.semibold)
        guard !card.rest.isEmpty else { return Text(short) }
        let rest = AttributedString(card.short.isEmpty ? card.rest : " " + card.rest)
        return Text(short + rest)
    }
}

/// The end of a round (Kelly §1.7): "Du kan 14 av 20.", the ones that were not known, and Öva på de N igen.
private struct FlashcardsEnd: View {
    let deck: [FlashcardFace]
    let known: [UUID]
    let notYet: [UUID]
    let again: () -> Void
    let done: () -> Void

    private var missed: [FlashcardFace] { deck.filter { notYet.contains($0.id) } }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: FlashcardText.known(known.count, of: deck.count))
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("flashcards.end.title")
                    Text(verbatim: missed.isEmpty ? FlashcardText.startsOver : FlashcardText.notYetFirst(missed.count))
                        .foregroundStyle(LumenColor.secondaryText)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
            }
            if !missed.isEmpty {
                Section(String(localized: "Inte än")) {
                    ForEach(missed) { card in Text(verbatim: card.question) }
                }
            }
        }
        .readableColumn()
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if missed.isEmpty {
                    Button(action: done) { Text("Klar").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).controlSize(.large).mainButtonWidth()
                        .accessibilityIdentifier("flashcards.done")
                } else {
                    Button(action: again) { Text(verbatim: FlashcardText.again(missed.count)).frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).controlSize(.large).mainButtonWidth()
                        .accessibilityIdentifier("flashcards.again")
                    Button("Klar", action: done).accessibilityIdentifier("flashcards.done")
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }
}

/// The way in, the first row on the quiz's screen above the questions (Kelly §1.2): the symbol in an accent box,
/// "Vändkort" and the line under it. It opens the cards as a full-screen cover.
struct FlashcardsRow: View {
    let notYet: Int
    let open: () -> Void
    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                Image(systemName: "rectangle.on.rectangle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color.accentColor, in: .rect(cornerRadius: 7, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: FlashcardText.title).foregroundStyle(.primary)
                    Text(verbatim: FlashcardText.rowLine(notYet: notYet))
                        .font(.subheadline)
                        .foregroundStyle(LumenColor.secondaryText)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityIdentifier("drill.flashcards")
    }
}
