import SwiftUI
import UIKit

// A106 (D185, Kelly Ke63 `docs/design/lasa.md`): the views of a text read aloud. The text itself (`SentenceText`),
// the texts' words in one place (`ReadingText`), and the player (`ReadingPlayerView`): like the lyrics in Musik that
// follow the song. The sentence being read is the one thing that is lit, the text scrolls with it, a tap on a
// sentence reads from there, and the system's player buttons do what the AirPods' presses do.

/// The words about a text, the same on Start, on the text's own screen and in Nytt prov (Ke63 §5).
enum ReadingText {
    static func sentences(_ n: Int) -> String { n == 1 ? String(localized: "1 mening") : String(localized: "\(n) meningar") }

    /// "cirka {m} min": about 15 characters a second at the normal tempo.
    static func minutes(_ parts: [ReadingParagraph]) -> Int {
        let chars = parts.reduce(0) { $0 + $1.sentences.reduce(0) { $0 + $1.count } }
        return max(1, Int((Double(chars) / 900).rounded(.up)))
    }

    static func minutes(_ drill: Drill) -> Int { minutes(drill.readingParts) }

    /// "Texten räknas som 1 fråga."
    static func countsAs(_ n: Int) -> String { String(localized: "Texten räknas som \(DrillText.questions(n)).") }
}

/// The text with its headings, every sentence a place to tap. With `current` the sentence being read is full colour,
/// semibold and has a soft tint behind it (grey while paused), and the others are quiet; without it (the text's own
/// screen) everything is the text colour. `scrolls`: the player's text, which keeps the sentence being read in the
/// upper third until the user scrolls away (`follows` turns false).
struct SentenceText: UIViewRepresentable {
    let parts: [ReadingParagraph]
    var current: Int? = nil
    var paused = false
    var large = false
    /// A115 (Ke69): the text of "Säg i AirPods" in the system's monospaced type, in the body size.
    var monospaced = false
    var scrolls = false
    var follows: Binding<Bool>? = nil
    let onTap: (Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UITextView {
        let view = FollowingTextView(usingTextLayoutManager: false)
        view.isEditable = false
        view.isSelectable = false
        view.backgroundColor = .clear
        view.textContainerInset = scrolls ? UIEdgeInsets(top: 8, left: 0, bottom: 24, right: 0) : .zero
        view.textContainer.lineFragmentPadding = 0
        view.isScrollEnabled = scrolls
        view.showsVerticalScrollIndicator = false
        view.adjustsFontForContentSizeCategory = false
        view.delegate = context.coordinator
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:)))
        view.addGestureRecognizer(tap)
        view.onLayout = { [weak coordinator = context.coordinator, weak view] in
            guard let coordinator, let view else { return }
            coordinator.scrollIfWanted(view)
        }
        // VoiceOver: one text; the sentence buttons under it (the player) and Starta prov move the place.
        view.accessibilityTraits = .staticText
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onTap = onTap
        coordinator.follows = follows
        let size = context.environment.dynamicTypeSize
        if coordinator.parts != parts || coordinator.typeSize != size || coordinator.large != large
            || coordinator.monospaced != monospaced {
            coordinator.monospaced = monospaced
            coordinator.parts = parts
            coordinator.typeSize = size
            coordinator.large = large
            coordinator.build(in: view)
            coordinator.shown = nil
        }
        let state = Coordinator.Shown(current: current, paused: paused)
        if coordinator.shown != state {
            let moved = coordinator.shown?.current != current
            coordinator.shown = state
            coordinator.colour(view)
            if moved { coordinator.wantsScroll = true }
        }
        if scrolls, follows?.wrappedValue != false, coordinator.wasFollowing == false { coordinator.wantsScroll = true }
        coordinator.wasFollowing = follows?.wrappedValue != false
        coordinator.scrollIfWanted(view)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        guard !scrolls, let width = proposal.width, width > 0, width.isFinite else { return nil }
        let fitted = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: ceil(fitted.height))
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        struct Shown: Equatable {
            var current: Int?
            var paused: Bool
        }

        var parts: [ReadingParagraph] = []
        var typeSize: DynamicTypeSize?
        var large = false
        var monospaced = false
        var shown: Shown?
        var onTap: ((Int) -> Void)?
        var follows: Binding<Bool>?
        var wasFollowing = true
        var wantsScroll = false
        /// Every sentence's place in the text, in reading order.
        private var ranges: [NSRange] = []
        private var headings: Set<Int> = []

        private var bodyFont: UIFont {
            let font = UIFont.preferredFont(forTextStyle: large && !monospaced ? .title3 : .body)
            guard monospaced, let mono = font.fontDescriptor.withDesign(.monospaced) else { return font }
            return UIFont(descriptor: mono, size: font.pointSize)
        }
        private var currentFont: UIFont { Self.weighted(bodyFont, .semibold) }
        private var headingFont: UIFont { Self.weighted(UIFont.preferredFont(forTextStyle: large ? .title2 : .title3), .bold) }

        private static func weighted(_ font: UIFont, _ weight: UIFont.Weight) -> UIFont {
            let descriptor = font.fontDescriptor.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: weight]])
            return UIFont(descriptor: descriptor, size: font.pointSize)
        }

        /// The whole text once: headings bold with room above them, paragraphs with room between them.
        func build(in view: UITextView) {
            let text = NSMutableAttributedString()
            ranges = []
            headings = []
            for (p, part) in parts.enumerated() {
                let style = NSMutableParagraphStyle()
                style.lineSpacing = 3
                style.paragraphSpacing = part.isHeading ? 4 : 14
                if part.isHeading { // Kelly Ke64 L5: a heading is never broken in the middle of a word
                    style.hyphenationFactor = 0
                    style.lineBreakStrategy = []
                    style.lineBreakMode = .byWordWrapping
                }
                if part.isHeading, p > 0 { style.paragraphSpacingBefore = 8 }
                let font = part.isHeading ? headingFont : bodyFont
                for (s, sentence) in part.sentences.enumerated() {
                    if s > 0 { text.append(NSAttributedString(string: " ", attributes: [.font: font, .paragraphStyle: style])) }
                    let start = text.length
                    text.append(NSAttributedString(string: sentence, attributes: [.font: font, .paragraphStyle: style,
                                                                                  .foregroundColor: UIColor.label]))
                    if part.isHeading { headings.insert(ranges.count) }
                    ranges.append(NSRange(location: start, length: text.length - start))
                }
                if p < parts.count - 1 {
                    text.append(NSAttributedString(string: "\n", attributes: [.font: font, .paragraphStyle: style]))
                }
            }
            view.attributedText = text
            view.invalidateIntrinsicContentSize()
        }

        /// Only the colours, the weight and the mark change when the sentence does; the place on the screen stays.
        func colour(_ view: UITextView) {
            let storage = view.textStorage
            let current = shown?.current
            let quiet = Self.quiet
            storage.beginEditing()
            for (i, range) in ranges.enumerated() where range.location + range.length <= storage.length {
                let heading = headings.contains(i)
                let font = heading ? headingFont : (i == current ? currentFont : bodyFont)
                storage.addAttribute(.font, value: font, range: range)
                storage.addAttribute(.foregroundColor, value: current == nil || i == current ? UIColor.label : quiet, range: range)
                if i == current {
                    storage.addAttribute(.backgroundColor, value: shown?.paused == true ? UIColor.systemFill : Self.mark, range: range)
                } else {
                    storage.removeAttribute(.backgroundColor, range: range)
                }
            }
            storage.endEditing()
        }

        /// D335: the sentences that are not being read, and the headings. The app's grey (`LumenColor.secondaryText`,
        /// 6.6:1 on white), not the system's (measured 4.4:1 for the text and 3.6:1 for the headings in light mode):
        /// the text is there to be read along with, also before and after the sentence that is lit.
        static let quiet = UIColor(LumenColor.secondaryText)

        /// Ke63 `tintsoft`: the accent, soft, behind the sentence being read.
        private static let mark = UIColor { traits in
            let accent = UIColor(named: "AccentColor") ?? UIColor.systemBlue
            return accent.resolvedColor(with: traits).withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.30 : 0.14)
        }

        /// The sentence being read in the upper third (Ke63 §3.2), once the text has its size.
        func scrollIfWanted(_ view: UITextView) {
            guard wantsScroll, view.isScrollEnabled, follows?.wrappedValue != false, view.bounds.height > 0,
                  let current = shown?.current, ranges.indices.contains(current) else { return }
            let range = ranges[current]
            guard let start = view.position(from: view.beginningOfDocument, offset: range.location),
                  let end = view.position(from: start, offset: range.length),
                  let textRange = view.textRange(from: start, to: end) else { return }
            let rect = view.firstRect(for: textRange)
            guard rect.minY.isFinite, !rect.isNull else { return }
            wantsScroll = false
            let top = -view.adjustedContentInset.top
            let bottom = max(top, view.contentSize.height + view.adjustedContentInset.bottom - view.bounds.height)
            let y = min(max(rect.minY - view.bounds.height / 3, top), bottom)
            view.setContentOffset(CGPoint(x: 0, y: y), animated: !UIAccessibility.isReduceMotionEnabled && view.window != nil)
        }

        @objc func tapped(_ recognizer: UITapGestureRecognizer) {
            guard let view = recognizer.view as? UITextView else { return }
            let point = recognizer.location(in: view)
            guard let position = view.closestPosition(to: point) else { return }
            let offset = view.offset(from: view.beginningOfDocument, to: position)
            // The space after a sentence belongs to it; a tap under the last line is no sentence.
            guard let i = ranges.firstIndex(where: { offset >= $0.location && offset <= $0.location + $0.length }) else { return }
            onTap?(i)
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            if follows?.wrappedValue == true { follows?.wrappedValue = false }
        }
    }
}

/// Tells when it has been laid out, so the first scroll to the sentence waits for the text's size.
final class FollowingTextView: UITextView {
    var onLayout: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?()
    }
}

/// Ke63 `spelare.png`: Avsluta and the name, "Mening 5 av 9" with the heading and a thin line, the text, the system's
/// three player buttons and the presses as a quiet row. No microphone.
struct ReadingPlayerView: View {
    let model: RepetitionModel
    let reader: ReadingPlayer
    let drill: Drill
    @State private var follows = true
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { SayMotion.reduces(systemReduceMotion) }
    /// A150 (Kelly Ke83): how far the player is pulled down by the finger, and the height it can go.
    @State private var pull: CGFloat = 0
    @State private var height: CGFloat = 0
    @State private var isFolding = false

    private var session: RepetitionSession { model.session }

    /// A150: a text from "Säg i AirPods" that plays can be folded down to its card on Start, where it plays on.
    private var canFold: Bool { isSaying && !reader.isAtEnd && !model.isReadingAloudOff(drill) }

    var body: some View {
        VStack(spacing: 0) {
            top
            if reader.isAtEnd {
                ended
            } else {
                text.readableWidth() // Ke110 §2.3: rows of about 60–70 characters on a wide screen
            }
        }
        .safeAreaInset(edge: .bottom) { bottom }
        .background(Color(.systemBackground))
        .onChange(of: reader.currentHeading) { follows = true } // Ke63 §3.2: the next heading takes the text back
        // A150 (Kelly Ke83): the player follows the finger down, with Start behind it, and can be let go half-way.
        .offset(y: SayMotion.pulled(pull))
        .presentationBackground(.clear)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .accessibilityAction(.escape) { if canFold { model.showsPlayer = false } }
        // Toby (T36 44439180293, and T48 point 3): a tap on the card's text did not open the player, once in a
        // while. With the card's own line this says whether the tap came and whether the player was shown.
        .onAppear { Log.repetition.info("Reading: the player is on the screen") }
        #if DEBUG
        .task { if SayText.stagedFold { await runFoldDemo() } }
        #endif
    }

    /// The pull on the top of the player (the text below scrolls, so it is not pulled from there).
    private var foldGesture: some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
            .onChanged { value in
                guard canFold, !isFolding else { return }
                pull = value.translation.height // one to one, from where it was taken hold of
            }
            .onEnded { value in
                guard canFold, !isFolding else { return }
                if SayMotion.folds(projected: value.predictedEndTranslation.height, height: height) {
                    fold(velocity: value.velocity.height)
                } else {
                    withAnimation(SayMotion.settle(reduceMotion)) { pull = 0 }
                }
            }
    }

    /// Goes on down at the speed the finger had, and is gone when it is out of sight. Nothing stops: the text plays
    /// on its card on Start.
    private func fold(velocity: CGFloat) {
        isFolding = true
        let left = max(height - pull, 1)
        let down: Animation = reduceMotion ? .easeOut(duration: 0.15)
            : .interpolatingSpring(duration: 0.3, bounce: 0, initialVelocity: velocity / left)
        withAnimation(down) {
            pull = max(height, 1)
        } completion: {
            var gone = Transaction()
            gone.disablesAnimations = true // it is already out of sight
            withTransaction(gone) { model.showsPlayer = false }
        }
    }

    #if DEBUG
    /// The Simulator recording: a pull that is let go half-way and goes back, then one that folds the player down.
    private func runFoldDemo() async {
        func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        await pause(1.5)
        withAnimation(.linear(duration: 0.5)) { pull = 150 }
        await pause(0.7)
        withAnimation(SayMotion.settle(reduceMotion)) { pull = 0 }
        await pause(1.2)
        withAnimation(.linear(duration: 0.4)) { pull = 260 }
        await pause(0.45)
        fold(velocity: 900)
    }
    #endif

    // MARK: Top

    private var place: String { String(localized: "Mening \(min(reader.sentenceIndex + 1, reader.sentenceCount)) av \(reader.sentenceCount)") }

    /// A115 (D203, Ke69 `spelar.png`): a text from "Säg i AirPods". The player says that it plays, all the time it
    /// does, and how much is left of the repetition.
    private var isSaying: Bool { session.saying != nil }

    /// "● Spelar i AirPods" while sound is playing; otherwise what is true instead.
    @ViewBuilder
    private var sayingIndicator: some View {
        let plays = reader.phase == .reading && !reader.isPaused
        HStack(spacing: 6) {
            // Kelly S1: not red (red is recording in iOS, and the microphone is not used): the accent colour.
            Circle().fill(plays ? Color.accentColor : Color.secondary).frame(width: 8, height: 8).accessibilityHidden(true)
            Text(plays ? String(localized: "Spelar i AirPods") : reader.isAtEnd ? String(localized: "Klart") : reader.isPaused ? String(localized: "Pausad") : String(localized: "Spelar inte"))
                .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// "Varv 3 · 7:12 kvar av 10 min" while it repeats, else "Mening 2 av 5".
    @ViewBuilder
    private var placeLine: some View {
        if let minutes = session.saying?.repeatMinutes {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let left = session.repeatSecondsLeft
                Text(verbatim: left > 0 ? String(localized: "Varv \(session.readingLap) · \(SayText.clock(left)) kvar av \(SayText.howLong(minutes))")
                                        : String(localized: "Varv \(session.readingLap) · sista varvet"))
            }
        } else {
            Text(verbatim: place)
        }
    }

    private var top: some View {
        VStack(spacing: 10) {
            if canFold {
                // The same handle as on the system's sheets: this can be pulled down.
                Capsule().fill(LumenColor.secondaryText.opacity(0.4)).frame(width: 36, height: 5).accessibilityHidden(true)
            }
            ZStack {
                Text(verbatim: drill.title)
                    .font(.subheadline)
                    .foregroundStyle(LumenColor.secondaryText)
                    .lineLimit(1)
                    .padding(.horizontal, 84)
                    .accessibilityHidden(typeSize.isAccessibilitySize)
                    .opacity(typeSize.isAccessibilitySize ? 0 : 1)
                HStack {
                    Button("Avsluta") { model.end() }
                        .accessibilityHint("Avslutar uppläsningen. Du fortsätter från samma mening nästa gång.")
                    Spacer()
                    // A150 (D231): a text from "Säg i AirPods" plays on its card on Start, and a tap on the card brought
                    // this player up from below. It goes back down the same way and the text plays on; before this the
                    // only way out was Avsluta, which stops it.
                    if isSaying, !reader.isAtEnd, !model.isReadingAloudOff(drill) {
                        Button {
                            model.showsPlayer = false
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.body.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Tillbaka till Start")
                        .accessibilityHint("Texten spelas vidare.")
                    }
                }
            }
            VStack(spacing: 8) {
                if isSaying { sayingIndicator }
                HStack(alignment: .firstTextBaseline) {
                    placeLine.monospacedDigit()
                    Spacer(minLength: 8)
                    if let heading = reader.currentHeading, !typeSize.isAccessibilitySize {
                        Text(verbatim: heading).lineLimit(1)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(LumenColor.secondaryText)
                ProgressView(value: Double(min(reader.sentenceIndex + 1, reader.sentenceCount)),
                             total: Double(max(reader.sentenceCount, 1)))
                    .tint(Color.primary)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .readableWidth() // Ke110 §2.3 (D335): Avsluta and the line stand where the text does on a wide screen
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .contentShape(Rectangle())
        .gesture(foldGesture)
    }

    // MARK: The text

    private var text: some View {
        SentenceText(parts: reader.parts, current: reader.sentenceIndex, paused: reader.isPaused,
                     large: !typeSize.isAccessibilitySize, // the largest sizes: the body size is already big
                     monospaced: isSaying,
                     scrolls: true, follows: $follows) { sentence in
            follows = true
            session.read(from: sentence)
        }
        .padding(.horizontal, 20)
        // Kelly Ke64 L6: the row above the sentence fades out under the progress line instead of being cut off.
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 14)
                Color.black
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if !follows {
                Button {
                    follows = true
                } label: {
                    Label("Till meningen", systemImage: "arrow.up.and.down.text.horizontal")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .background(.regularMaterial, in: Capsule())
                .padding(.trailing, 16)
                .padding(.bottom, 12)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
        }
        .accessibilityLabel(reader.currentSentence ?? "")
        .accessibilityAction(named: "Nästa mening") { session.press(.short) }
        .accessibilityAction(named: "Förra meningen") { session.press(.pauseToggle) }
    }

    /// Ke63 `spelare-slut.png`: the text does not start over by itself.
    private var ended: some View {
        ContentUnavailableView {
            Label("Slut på texten", systemImage: "text.alignleft")
        } description: {
            Text("Du har lyssnat igenom hela \(drill.title).")
                .foregroundStyle(LumenColor.secondaryText) // D337: the system's grey here was 3.3:1 on white
        } actions: {
            Button {
                follows = true
                session.readFromStart()
            } label: {
                FilledButtonLabel { Text("Börja om").font(.headline).padding(.horizontal, 24) }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Bottom

    /// What the screen says under the text: paused, waiting for the sound, or nothing.
    private var statusLine: String? {
        if reader.isAtEnd { return nil }
        if reader.isPaused, !readsByHand { return String(localized: "Pausad. Fortsätter från början av meningen.") }
        if reader.phase == .waitingForAudio {
            if let problem = model.audio.problem(for: drill) { return problem }
            return model.isOffline ? String(localized: "Ingen internetanslutning. Resten av texten kommer när du är uppkopplad.") : String(localized: "Gör ljudet …")
        }
        return nil
    }

    private var bottom: some View {
        VStack(spacing: 12) {
            if let statusLine {
                Text(verbatim: statusLine)
                    .font(.subheadline)
                    .foregroundStyle(LumenColor.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !reader.isAtEnd {
                HStack(spacing: 44) {
                    control("backward.fill", String(localized: "Förra meningen"), size: 26) { session.press(.pauseToggle) }
                    if !readsByHand { // A112 (Kelly U2): nothing plays, so there is nothing to pause
                        control(reader.isPaused ? "play.fill" : "pause.fill", reader.isPaused ? String(localized: "Fortsätt") : String(localized: "Pausa"), size: 44) {
                            session.press(.long)
                        }
                        .frame(minWidth: 64, minHeight: 64)
                    }
                    control("forward.fill", String(localized: "Nästa mening"), size: 26) { session.press(.short) }
                }
                .frame(minHeight: 64)
                .foregroundStyle(Color.primary)
            }
            // As for the questions (Kelly S2): with the largest text the presses are on the control check and the
            // buttons say the same, so the text gets the room.
            if !typeSize.isAccessibilitySize || reader.isAtEnd { PressesRow(titles: presses) }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .readableWidth() // Ke110 §2.3 (D335): in the column, like the text above it
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(Color(.systemBackground))
    }

    /// A112 (D200, Kelly U2): reading aloud is off and this part has no sound. The text is read on the screen and the
    /// sentence is moved by hand (the buttons, the presses, a tap on a sentence).
    private var readsByHand: Bool {
        reader.phase == .waitingForAudio && model.soundIsNotComing(drill)
    }

    /// Ke63 §5: what the AirPods' presses do now.
    private var presses: [(event: RepetitionEvent, dots: Int, title: String)] {
        let previous: (event: RepetitionEvent, dots: Int, title: String) = (.pauseToggle, 3, String(localized: "Förra meningen"))
        if readsByHand { return [(event: .short, dots: 2, title: String(localized: "Nästa mening")), previous] }
        if reader.isAtEnd { return [(event: .long, dots: 1, title: String(localized: "Börja om")), previous] }
        return [(event: .long, dots: 1, title: reader.isPaused ? String(localized: "Fortsätt") : String(localized: "Paus")),
                (event: .short, dots: 2, title: String(localized: "Nästa mening")), previous]
    }

    private func control(_ symbol: String, _ label: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
