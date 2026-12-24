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
/// semibold and has a soft tint with round corners behind it (grey while paused); the sentences that have been read
/// are the text colour toned down and those to come are the app's grey (Ke111 §5.3). Without `current` (the text's
/// own screen) everything is the text colour. `scrolls`: the player's text, which keeps the sentence being read in
/// the upper third until the user scrolls away (`follows` turns false). The app's own type everywhere: the
/// typewriter look that the texts of "Säg i AirPods" had is gone (Ke111 §5: no monospace anywhere).
struct SentenceText: UIViewRepresentable {
    let parts: [ReadingParagraph]
    var current: Int? = nil
    var paused = false
    var large = false
    var scrolls = false
    var follows: Binding<Bool>? = nil
    let onTap: (Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UITextView {
        // The text's own storage and rows, so that the mark behind the sentence can be drawn with round corners.
        let storage = NSTextStorage()
        let rows = RoundMarkLayoutManager()
        storage.addLayoutManager(rows)
        let container = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        rows.addTextContainer(container)
        context.coordinator.storage = storage
        let view = FollowingTextView(frame: .zero, textContainer: container)
        view.isEditable = false
        view.isSelectable = false
        view.backgroundColor = .clear
        // The player's text has room at its sides for the mark, which is a little wider than the sentence.
        view.textContainerInset = scrolls ? UIEdgeInsets(top: 8, left: sentenceMarkRoom, bottom: 24, right: sentenceMarkRoom) : .zero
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
        if coordinator.parts != parts || coordinator.typeSize != size || coordinator.large != large {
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
        var shown: Shown?
        /// Kept here as long as the view lives.
        var storage: NSTextStorage?
        var onTap: ((Int) -> Void)?
        var follows: Binding<Bool>?
        var wasFollowing = true
        var wantsScroll = false
        /// Every sentence's place in the text, in reading order.
        private var ranges: [NSRange] = []
        private var headings: Set<Int> = []

        /// Ke111 §5.3: the player's text is Title 3 and its headings the same size in bold.
        private var bodyFont: UIFont { UIFont.preferredFont(forTextStyle: large ? .title3 : .body) }
        private var currentFont: UIFont { Self.weighted(bodyFont, .semibold) }
        private var headingFont: UIFont { Self.weighted(UIFont.preferredFont(forTextStyle: .title3), .bold) }

        private static func weighted(_ font: UIFont, _ weight: UIFont.Weight) -> UIFont {
            let descriptor = font.fontDescriptor.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: weight]])
            return UIFont(descriptor: descriptor, size: font.pointSize)
        }

        /// The whole text once: headings bold with room above them, paragraphs with room between them. A part that
        /// `continues` the one before it is drawn in the same paragraph (D341).
        func build(in view: UITextView) {
            let text = NSMutableAttributedString()
            ranges = []
            headings = []
            for (p, part) in parts.enumerated() {
                let style = NSMutableParagraphStyle()
                style.lineSpacing = large ? 4 : 3 // Ke111 §5.3: rows about 1.4 times the letters' height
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
                    // D341: a part that continues this one (the rest of the paragraph, in a file of its own) goes on
                    // in the same paragraph, after a space.
                    let between = parts[p + 1].continues && !part.isHeading ? " " : "\n"
                    text.append(NSAttributedString(string: between, attributes: [.font: font, .paragraphStyle: style]))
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
                let ink = current.map { i == $0 ? UIColor.label : i < $0 ? Self.read : quiet } ?? UIColor.label
                storage.addAttribute(.foregroundColor, value: ink, range: range)
                if i == current {
                    storage.addAttribute(.backgroundColor, value: shown?.paused == true ? UIColor.systemFill : Self.mark, range: range)
                } else {
                    storage.removeAttribute(.backgroundColor, range: range)
                }
            }
            storage.endEditing()
        }

        /// D335: the sentences that are to come, and their headings. The app's grey (`LumenColor.secondaryText`,
        /// 6.6:1 on white), not the system's (measured 4.4:1 for the text and 3.6:1 for the headings in light mode):
        /// the text is there to be read along with, also before and after the sentence that is lit.
        static let quiet = UIColor(LumenColor.secondaryText)

        /// Ke111 §5.3: the sentences that have been read: the text colour at 55 % (4.7:1 on white, 6.3:1 on black).
        static let read = UIColor { traits in UIColor.label.resolvedColor(with: traits).withAlphaComponent(0.55) }

        /// Ke111 §5.3: the accent, soft, behind the sentence being read: 12 % in light mode. In dark mode 12 % of
        /// the light accent on black could hardly be seen, so it is 24 % there.
        private static let mark = UIColor { traits in
            let accent = UIColor(named: "AccentColor") ?? UIColor.systemBlue
            return accent.resolvedColor(with: traits).withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.24 : 0.12)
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

/// How far the mark reaches outside the sentence at each side.
private let sentenceMarkRoom: CGFloat = 4

/// Ke111 §5.3: the mark behind the sentence being read, with round corners (6 points): one piece for each row, a
/// little wider than the words. (The system's own background is square.)
final class RoundMarkLayoutManager: NSLayoutManager {
    override func fillBackgroundRectArray(_ rectArray: UnsafePointer<CGRect>, count rectCount: Int,
                                          forCharacterRange charRange: NSRange, color: UIColor) {
        guard rectCount > 0, let context = UIGraphicsGetCurrentContext() else {
            super.fillBackgroundRectArray(rectArray, count: rectCount, forCharacterRange: charRange, color: color)
            return
        }
        context.saveGState()
        context.setFillColor(color.cgColor)
        for i in 0..<rectCount {
            let rect = rectArray[i].insetBy(dx: -sentenceMarkRoom, dy: -1)
            let corner = max(0, min(6, rect.height / 2, rect.width / 2))
            context.addPath(CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil))
        }
        context.fillPath()
        context.restoreGState()
    }
}

/// Tells when it has been laid out, so the first scroll to the sentence waits for the text's size.
final class FollowingTextView: UITextView {
    var onLayout: (() -> Void)?

    /// D364: VoiceOver's double tap would send a touch to the middle of the text and start reading from whichever
    /// sentence stands there. The text is read as one element; its actions move the place.
    override func accessibilityActivate() -> Bool { true }

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?()
    }
}

/// Ke111 §5 (D335, `docs/design/bilder/genomgang/spelare.png`): the one player for every text that is read aloud
/// (Säg i AirPods, a band, Läs upp texten, a photo's notes). From the top: the arrow that hides it (when Start shows
/// what plays), the title with what happens under it, and Stoppa; a thin line with where the text is and how much is
/// left; the text, with the sentence that is read lit; the three player buttons, and the presses as a quiet row.
/// At the end: Börja om and Klar. No microphone. (Before this the texts of "Säg i AirPods" had their own look here:
/// a typewriter type, a thick black line and "● Spelar i AirPods · Varv 3 · 6:57 kvar av 10 min".)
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

    // MARK: Top (Ke111 §5.1–§5.2)

    /// A text from "Säg i AirPods" (a band too): it has its card on Start, so its player can be hidden while it plays.
    private var isSaying: Bool { session.saying != nil }

    /// A112 (D200, Kelly U2): reading aloud is off and this part has no sound. The text is read on the screen and the
    /// sentence is moved by hand (the buttons, the presses, a tap on a sentence).
    private var readsByHand: Bool {
        reader.phase == .waitingForAudio && model.soundIsNotComing(drill)
    }

    private var state: PlayerLook.State {
        PlayerLook.state(atEnd: reader.isAtEnd, paused: reader.isPaused, waiting: reader.phase == .waitingForAudio,
                         soundIsNotComing: model.soundIsNotComing(drill))
    }

    /// What the text is called: a text from "Säg i AirPods" by its first line, a band's clip by its own name, a
    /// text made in Nytt prov by its title.
    private var title: String {
        guard isSaying else { return drill.title }
        if model.playingBandClip != nil, let clip = reader.currentSection?.title { return clip }
        return SayText.name(drill.saidText)
    }

    /// The text goes round (for a time, or until it is stopped): the place is the round.
    private var lap: Int? {
        guard let saying = session.saying, saying.repeatMinutes != nil || saying.untilStopped else { return nil }
        return session.readingLap
    }

    private var top: some View {
        VStack(spacing: 8) {
            if canFold {
                // The same handle as on the system's sheets: this can be pulled down.
                Capsule().fill(LumenColor.secondaryText.opacity(0.4)).frame(width: 36, height: 5).accessibilityHidden(true)
            }
            if typeSize.isAccessibilitySize {
                // The largest text (Ke111 §15, Kelly): the text's name on one row between the arrow and Stoppa, cut
                // with "…". (Laid over each other as below, the words ran into "Stoppa".) That it plays is seen on
                // the pause button, so the state has a row only when it says something else.
                VStack(spacing: 2) {
                    HStack(spacing: 8) {
                        foldButton
                        Text(verbatim: title)
                            .font(.headline)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .frame(maxWidth: .infinity)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityValue(Text(verbatim: PlayerLook.word(state, phoneVoice: model.isReadByPhone(drill))))
                            .accessibilityIdentifier("reading.title")
                        stopButton
                    }
                    if PlayerLook.largeTextShowsState(state, phoneVoice: model.isReadByPhone(drill)) { stateWord }
                }
                .padding(.horizontal, 14)
            } else {
                ZStack {
                    VStack(spacing: 1) {
                        Text(verbatim: title)
                            .font(.headline)
                            .lineLimit(1)
                            .accessibilityAddTraits(.isHeader)
                        stateWord
                    }
                    .padding(.horizontal, 76)
                    .accessibilityElement(children: .combine)
                    HStack {
                        foldButton
                        Spacer()
                        stopButton
                    }
                    .padding(.horizontal, 14)
                }
            }
            lineAndPlace.padding(.horizontal, 24)
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .readableWidth() // Ke110 §2.3 (D335): the top stands where the text does on a wide screen
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .contentShape(Rectangle())
        .gesture(foldGesture)
    }

    /// Ke111 §5.2: the thin line, and under it where the text is and how much is left. The clock is asked once a
    /// second (the core's time is not something the view is told about).
    private var stateWord: some View {
        Text(verbatim: PlayerLook.word(state, phoneVoice: model.isReadByPhone(drill)))
            .font(.footnote)
            .foregroundStyle(LumenColor.secondaryText)
            .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
            .minimumScaleFactor(0.85)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("reading.state")
    }

    /// A150 (D231): a text from "Säg i AirPods" plays on its card on Start. The arrow takes the player down and the
    /// text plays on. (A text opened from its own page has no card to go down to, so it has no arrow: nothing may
    /// play without being seen.)
    @ViewBuilder
    private var foldButton: some View {
        if canFold {
            Button {
                model.showsPlayer = false
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 22, weight: .semibold))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(PlayerLook.hide)
            .accessibilityShowsLargeContentViewer() // D364: the symbol does not grow past its size
            .accessibilityHint("Texten spelas vidare.")
            .accessibilityIdentifier("reading.hide")
        }
    }

    @ViewBuilder
    private var stopButton: some View {
        if !reader.isAtEnd { // at the end Klar closes it, under Börja om
            Button {
                model.end()
            } label: {
                Text("Stoppa").lineLimit(1).fixedSize()
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .accessibilityHint("Stoppar uppläsningen. Du fortsätter från samma mening nästa gång.")
            .accessibilityIdentifier("reading.stop")
        }
    }

    private var lineAndPlace: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let clip = model.playingBandClip
            let place = PlayerLook.place(clip: clip, lap: lap, sentence: reader.sentenceIndex, count: reader.sentenceCount)
            let left = PlayerLook.timeLeft(atEnd: reader.isAtEnd, untilStopped: session.saying?.untilStopped == true,
                                           repeats: session.saying?.repeatMinutes != nil,
                                           repeatLeft: session.repeatSecondsLeft, onceLeft: session.readingSecondsLeft)
            VStack(spacing: 6) {
                ThinLine(fraction: PlayerLook.fraction(atEnd: reader.isAtEnd, sentence: reader.sentenceIndex, count: reader.sentenceCount,
                                                       time: clip == nil ? reader.wholeTime : nil))
                // On one row when it fits. "Mening 2 av 2 · Varv 3" and "7:00 kvar" do not at the largest text: then
                // the time stands under the place, and nothing is cut.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: place).fixedSize().accessibilityIdentifier("reading.place")
                        Spacer(minLength: 8)
                        if let left { Text(verbatim: left).fixedSize().accessibilityIdentifier("reading.left") }
                    }
                    .lineLimit(1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: place).accessibilityIdentifier("reading.place")
                        if let left { Text(verbatim: left).accessibilityIdentifier("reading.left") }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.footnote)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true) // D364: the stacked rows wrap rather than cut
                .foregroundStyle(LumenColor.secondaryText)
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: The text (Ke111 §5.3)

    private var text: some View {
        SentenceText(parts: reader.parts, current: reader.sentenceIndex, paused: reader.isPaused,
                     large: !typeSize.isAccessibilitySize, // the largest sizes: the body size is already big
                     scrolls: true, follows: $follows) { sentence in
            follows = true
            session.read(from: sentence)
        }
        // D364: the label and the actions on the text itself, not on the "Till meningen" button over it.
        .accessibilityLabel(reader.currentSentence ?? "")
        .accessibilityAction(named: "Nästa mening") { session.press(.short) }
        .accessibilityAction(named: "Förra meningen") { session.press(.pauseToggle) }
        .padding(.horizontal, 20) // 24 with the room the text keeps for its mark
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
    }

    /// Ke111 §5.7 (`slut.png`): the text does not start over by itself. Börja om and Klar are at the bottom.
    private var ended: some View {
        ContentUnavailableView {
            Label {
                Text(verbatim: PlayerLook.endTitle).font(.title2.bold())
                    // D364: "End of the te…" was cut at the largest text; the heading wraps instead.
                    .lineLimit(nil)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "text.alignleft")
            }
        } description: {
            Text(verbatim: PlayerLook.endLine(title: title))
                .foregroundStyle(LumenColor.secondaryText) // D337: the system's grey here was 3.3:1 on white
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Bottom (Ke111 §5.4–§5.7)

    /// What the screen says above the buttons: where it goes on from, why the sound waits, or nothing.
    private var statusLine: String? {
        if reader.isAtEnd { return nil }
        if reader.isPaused, !readsByHand { return PlayerLook.pausedLine(noSound: model.soundCouldNotBeMade == drill.id, lostOutput: reader.pausedForLostOutput) }
        if reader.phase == .waitingForAudio {
            if let problem = model.audio.problem(for: drill) { return problem }
            // "Gör ljudet …" stands under the title; only what is not as usual is said here.
            return model.isOffline ? String(localized: "Ingen internetanslutning. Resten av texten kommer när du är uppkopplad.") : nil
        }
        // Kelly §19.4: the row of presses under the buttons already says "● Paus"; a line above it said it twice.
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
                    .accessibilityIdentifier("reading.status")
            }
            if reader.isAtEnd {
                endButtons
            } else {
                HStack(spacing: 46) {
                    control("backward.fill", String(localized: "Förra meningen"), size: 28) { session.press(.pauseToggle) }
                    if !readsByHand { // A112 (Kelly U2): nothing plays, so there is nothing to pause
                        control(reader.isPaused ? "play.fill" : "pause.fill", reader.isPaused ? String(localized: "Fortsätt") : String(localized: "Pausa"), size: 48) {
                            session.press(.long)
                        }
                        .frame(minWidth: 64, minHeight: 64)
                    }
                    control("forward.fill", String(localized: "Nästa mening"), size: 28) { session.press(.short) }
                }
                .frame(minHeight: 64)
                .foregroundStyle(Color.primary)
                // Ke111 §14 (Kelly): the presses stand here at every text size. A text starts without the control
                // check (§10b), so this is the one place that says what the presses do. At the largest sizes the row
                // is three rows (`PressesRow`), and the text above it scrolls.
                PressesRow(titles: PlayerLook.presses(paused: reader.isPaused, byHand: readsByHand))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .readableWidth() // Ke110 §2.3 (D335): in the column, like the text above it
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(Color(.systemBackground))
        // Kelly §25.3 (D366): the network going mid-text is read out, as the line comes; the focus is elsewhere.
        .onChange(of: waitsOffline) { _, offline in
            if offline, let statusLine { AccessibilityNotification.Announcement(statusLine).post() }
        }
        .onChange(of: reader.pausedForLostOutput) { _, lost in // D366: said as it happens
            if lost { AccessibilityNotification.Announcement(PlayerLook.lostOutputLine).post() }
        }
    }

    /// D366: the text waits for sound that cannot come until the network is back.
    private var waitsOffline: Bool { !reader.isAtEnd && reader.phase == .waitingForAudio && model.isOffline }

    /// Ke111 §5.7: the filled Börja om and, under it, Klar, which closes the player.
    private var endButtons: some View {
        VStack(spacing: 4) {
            Button {
                follows = true
                session.readFromStart()
            } label: {
                FilledButtonLabel { Text("Börja om").font(.headline).frame(maxWidth: .infinity) }
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .mainButtonWidth() // Ke110, Kelly 10f: at most 440 points on a wide screen, from the one place
            .accessibilityIdentifier("reading.restart")
            Button("Klar") { model.end() }
                .frame(minHeight: 44)
                .accessibilityIdentifier("reading.done")
        }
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
        .accessibilityShowsLargeContentViewer { // D364: the symbols have fixed sizes; a long press shows them large
            Label(label, systemImage: symbol)
        }
    }
}

/// Ke111 §5.2 and §6: the thin line that says how far a text has come: the accent on the system's quiet fill.
/// 4 points in the player, 3 on the card on Start. For the eye; the words under it say the same to VoiceOver.
struct ThinLine: View {
    var fraction: Double
    var height: CGFloat = 4
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    var body: some View {
        Capsule()
            .fill(Color(.systemFill))
            .frame(height: height)
            .overlay(alignment: .leading) {
                GeometryReader { box in
                    let width = box.size.width * min(max(fraction, 0), 1)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: width > 0 ? max(width, height) : 0)
                }
            }
            .animation(SayMotion.reduces(systemReduceMotion) ? nil : .linear(duration: 0.3), value: fraction)
            .accessibilityHidden(true)
    }
}
