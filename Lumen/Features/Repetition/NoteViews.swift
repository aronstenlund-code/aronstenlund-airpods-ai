import AVFoundation
import SwiftUI
import UIKit

// A171 (D276, Kelly Ke98 `docs/design/anteckningar.md`): notes into Säg i AirPods. Two views: the sheet "Kolla
// texten" after a photo (the text the phone read, to correct before listening), and the list "Stycken" under the
// card (jump to a part, compress it or take it away). No new mode and no new colours; the system's own parts (D160).

/// The pages that were just photographed, for the sheet.
struct NoteCheck: Identifiable {
    let id = UUID()
    var pages: [Data]
    /// Point 78: the scanned pdf the pages come from, for the line when the phone finds no text in it.
    var file: String?
    /// The scan had more pages than are read: said over the text.
    var isCut = false
}

/// "Kolla texten": the text of the photographed pages, read on the phone, in an ordinary field that can be
/// corrected. What the phone was unsure of is underlined with dots. Fota en sida till adds a page after what is
/// there. The photos are gone when their text has been read.
///
/// Ke111 §8 (D335: a photo goes straight to sound): at its foot the filled button "Spela i AirPods", which plays the
/// text at once with what is chosen on Start, and under it "Ändra texten först", which puts the text in the Säg
/// field and plays nothing (what Klar at the top did before).
struct CheckTextSheet: View {
    let reader: any NoteReading
    /// The scan had more pages than are read.
    var isCut = false
    /// Point 78: the scanned pdf that is read; nil for photos, and once a page has been photographed instead.
    @State private var file: String?
    /// "Spela i AirPods": the text, as corrected, to play at once. Nil where nothing can play it.
    let onPlay: ((String) -> Void)?
    /// "Ändra texten först": the text, as corrected, into the field.
    let onDone: (String) -> Void
    @State private var waiting: [Data]
    @State private var scan = ScannedText.none
    @State private var text = ""
    @State private var pages = 0
    @State private var isReading = true
    @State private var isTaking = false
    @State private var cameraNote: String?
    @State private var keyboardIsUp = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    init(pages: [Data], file: String? = nil, isCut: Bool = false, reader: any NoteReading, onPlay: ((String) -> Void)? = nil, onDone: @escaping (String) -> Void) {
        self.reader = reader
        self.isCut = isCut
        self.onPlay = onPlay
        self.onDone = onDone
        _waiting = State(initialValue: pages)
        _file = State(initialValue: file)
    }

    #if DEBUG
    /// The pictures: the sheet with a page already read.
    init(staged: ScannedText, pages: Int) {
        reader = VisionNoteReader()
        onPlay = { _ in }
        onDone = { _ in }
        _waiting = State(initialValue: [])
        _scan = State(initialValue: staged)
        _text = State(initialValue: staged.text)
        _pages = State(initialValue: pages)
        _isReading = State(initialValue: false)
    }
    #endif

    private var nothingFoundLine: String { file.map(SayFile.noTextLine) ?? NoteText.nothingFound }
    private var found: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// Ke111 §8: what stands at the sheet's foot.
    enum Foot: Equatable, Sendable {
        /// "Spela i AirPods" the whole width, "Ändra texten först" under it.
        case stacked
        /// The keyboard is up: the two in one row, so the text that is corrected keeps its room.
        case row
        /// Nothing can play the text here: "Klar" alone.
        case doneOnly
    }

    nonisolated static func foot(found: Bool, canPlay: Bool, keyboardIsUp: Bool) -> Foot? {
        guard found else { return nil }
        guard canPlay else { return .doneOnly }
        return keyboardIsUp ? .row : .stacked
    }

    /// Ke111 §8: the line over the text: "Bilden sparas inte.", and what the dots mean when there are dots.
    nonisolated static func topLine(uncertain: Bool) -> String {
        uncertain ? NoteText.readOnPhone + " " + NoteText.uncertainHint : NoteText.readOnPhone
    }

    /// D313 (Kelly 10 Dec): the lines about the page as they stand last in what scrolls, under the text, at the
    /// accessibility text sizes. Fixed above the text they took half an iPhone SE there, and the text to check got
    /// one row. Nil at the other sizes: the lines stand above the text as before.
    nonisolated static func scrollingLines(largeText: Bool, uncertain: Bool) -> String? {
        guard largeText else { return nil }
        return uncertain ? NoteText.readOnPhone + "\n" + NoteText.uncertainHint : NoteText.readOnPhone
    }

    /// What VoiceOver calls the text: its title, and the lines when they scroll with it (they are drawn inside the
    /// text view there, which is one element).
    nonisolated static func spokenTitle(lines: String?) -> String {
        guard let lines else { return NoteText.checkTitle }
        return NoteText.checkTitle + ". " + lines.replacingOccurrences(of: "\n", with: " ")
    }

    var body: some View {
        NavigationStack {
            Group {
                if isReading, !found {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(verbatim: NoteText.reading).foregroundStyle(LumenColor.secondaryText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityElement(children: .combine)
                } else if !found {
                    ContentUnavailableView {
                        Label(nothingFoundLine, systemImage: "text.viewfinder")
                    } description: {
                        if let cameraNote { Text(verbatim: cameraNote) }
                    } actions: {
                        // Kelly (review of A171): air above it, and toned as "Fota en sida till".
                        Button { takeAnother() } label: { Label(file == nil ? NoteText.again : SayMaterialStep.photo.title, systemImage: "camera") }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.capsule)
                            .tint(.accentColor)
                            .padding(.top, 16)
                            .accessibilityIdentifier("noteCheck.again")
                    }
                } else {
                    checked
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(NoteText.checkTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(String(localized: "Avbryt")) { dismiss() } }
            }
            // Ke111 §8: the buttons at the foot (Klar stood at the top right before).
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let foot = Self.foot(found: found, canPlay: onPlay != nil, keyboardIsUp: keyboardIsUp) { footButtons(foot) }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardIsUp = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardIsUp = false }
        .sheet(isPresented: $isTaking) {
            NoteCamera { taken in
                isTaking = false
                file = nil
                waiting = taken
            } onCancel: {
                isTaking = false
            } onProblem: { line in
                isTaking = false
                cameraNote = line
            }
            .ignoresSafeArea()
        }
        .task(id: waiting) { await read() }
        .onChange(of: cameraNote) { _, note in
            if let note { AccessibilityNotification.Announcement(note).post() }
        }
        .interactiveDismissDisabled(found) // a pull does not throw a corrected text away
        .accessibilityIdentifier("noteCheck.sheet")
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Ke111 §8: "Spela i AirPods" (filled, the sheet's one big button) and "Ändra texten först" (a text button).
    @ViewBuilder
    private func footButtons(_ foot: Foot) -> some View {
        let play = Button {
            onPlay?(trimmed)
            dismiss()
        } label: {
            FilledButtonLabel {
                Label(SayStartText.playInAirPods, systemImage: "play.fill")
                    .font(foot == .stacked ? .title3.weight(.semibold) : .subheadline.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: foot == .stacked ? .infinity : nil, minHeight: foot == .stacked ? 30 : nil)
            }
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(foot == .stacked ? .large : .regular)
        .disabled(isReading)
        .accessibilityIdentifier("noteCheck.play")
        // (Its id is the one Klar had: it does what Klar did.)
        let done = Button {
            onDone(trimmed)
            dismiss()
        } label: {
            Text(verbatim: foot == .doneOnly ? String(localized: "Klar") : NoteText.editFirst)
                .font(.subheadline.weight(foot == .doneOnly ? .semibold : .regular))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: foot == .row ? nil : .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .disabled(isReading)
        .accessibilityIdentifier("noteCheck.done")
        Group {
            switch foot {
            case .stacked:
                VStack(spacing: 2) {
                    play
                    done
                }
            case .row:
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        done
                        Spacer(minLength: 8)
                        play
                    }
                    VStack(spacing: 2) {
                        play
                        done
                    }
                }
            case .doneOnly:
                done
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, foot == .row ? 6 : 4)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var checked: some View {
        let lines = Self.scrollingLines(largeText: typeSize.isAccessibilitySize, uncertain: !scan.uncertain.isEmpty)
        return VStack(alignment: .leading, spacing: 10) {
            if lines == nil {
                // D313 (the audit of 2026-12-10): the line is never cut; the text under it gives way.
                Text(verbatim: Self.topLine(uncertain: !scan.uncertain.isEmpty))
                    .fixedSize(horizontal: false, vertical: true)
                    .font(.footnote)
                    .foregroundStyle(LumenColor.secondaryText)
                    .padding(.horizontal, 20)
            }
            if isCut {
                Text(verbatim: SayFile.pagesCutLine)
                    .fixedSize(horizontal: false, vertical: true)
                    .font(.footnote)
                    .foregroundStyle(LumenColor.secondaryText)
                    .padding(.horizontal, 20)
                    .accessibilityIdentifier("noteCheck.cut")
            }
            CheckedTextView(text: $text, scan: scan, lines: lines)
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 16)
                .accessibilityLabel(Self.spokenTitle(lines: lines))
                .accessibilityIdentifier("noteCheck.text")
            if let cameraNote {
                Text(verbatim: cameraNote).font(.footnote).padding(.horizontal, 20)
            }
            // D313: at the largest text the button was cut beside the page count ("Fot a…"). There the count stands
            // under the button, and the button's words may take two rows.
            let stacks = typeSize.isAccessibilitySize
            let row = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
            row {
                Button { takeAnother() } label: {
                    HStack(spacing: 6) {
                        if isReading { ProgressView().controlSize(.small).accessibilityHidden(true) }
                        Label(NoteText.another, systemImage: "camera")
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(stacks ? .roundedRectangle(radius: 18) : .capsule)
                .tint(.accentColor)
                .disabled(isReading)
                .accessibilityIdentifier("noteCheck.another")
                if !stacks { Spacer(minLength: 8) }
                Text(verbatim: NoteText.pages(pages))
                    .font(.footnote)
                    .foregroundStyle(LumenColor.secondaryText)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .padding(.top, 8)
    }

    /// As in the card (Ke50 §2): after a no to the camera the sheet says what to do instead of a black camera.
    private func takeAnother() {
        if let line = NoteCamera.blockedLine() {
            cameraNote = line
        } else {
            cameraNote = nil
            isTaking = true
        }
    }

    /// Reads the pages that wait, one after the other, and puts their text after what is there. A corrected text
    /// keeps its corrections; its marks stay only while it is untouched.
    private func read() async {
        let pagesToRead = waiting
        guard !pagesToRead.isEmpty else {
            if pages == 0, scan.isEmpty { isReading = false }
            return
        }
        isReading = true
        let before = text == scan.text ? scan : ScannedText(text: text, uncertain: [])
        guard let read = await NoteScan.read(pagesToRead, after: before, with: reader) else { return } // the sheet was closed
        let all = read.text
        scan = all
        text = all.text
        pages += read.pages
        waiting = []
        isReading = false
        AccessibilityNotification.Announcement(all.isEmpty ? nothingFoundLine : isCut ? NoteText.checkTitle + ". " + SayFile.pagesCutLine : NoteText.checkTitle).post()
    }
}

/// The camera for notes: the system's document camera (several pages in a row) where it exists, else one photo.
/// Each page is drawn upright as a JPEG that only lives until its text has been read.
struct NoteCamera: View {
    let onPages: ([Data]) -> Void
    let onCancel: () -> Void
    /// Point 64: the camera failed; the line to show when its sheet is down.
    let onProblem: (String) -> Void

    var body: some View {
        if PageScanner.isAvailable {
            PageScanner { images in onPages(images.compactMap { ExamMaterials.jpeg($0) }) } onCancel: { onCancel() } onProblem: { onProblem($0) }
        } else {
            PagePhotoPicker { image in onPages([ExamMaterials.jpeg(image)].compactMap { $0 }) } onCancel: { onCancel() }
        }
    }

    /// Why the camera cannot be opened (the user said no to it); nil when it can.
    static func blockedLine() -> String? {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        guard status == .denied || status == .restricted else { return nil }
        return String(localized: "EarMind får inte använda kameran. Tillåt den i Inställningar, eller välj bilder ur bildbiblioteket.")
    }
}

/// An ordinary text view (the system's body text, not the card's monospaced) that shows the unsure stretches with a
/// dotted underline. Typing is never underlined; a stretch that is corrected loses its dots as it is rewritten.
struct CheckedTextView: UIViewRepresentable {
    @Binding var text: String
    let scan: ScannedText
    /// D313: lines drawn last in what scrolls, under the text (the accessibility text sizes), or nil.
    var lines: String?

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeUIView(context: Context) -> LinedTextView {
        let view = LinedTextView()
        view.delegate = context.coordinator
        view.backgroundColor = .clear
        view.adjustsFontForContentSizeCategory = true
        view.textContainerInset = UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0)
        view.alwaysBounceVertical = true
        view.keyboardDismissMode = .interactive
        view.typingAttributes = Self.plain
        return view
    }

    func updateUIView(_ view: LinedTextView, context: Context) {
        if view.lines != lines { view.lines = lines }
        guard context.coordinator.shown != scan else { return } // only a newly read page replaces what is there
        context.coordinator.shown = scan
        view.attributedText = Self.attributed(scan)
        view.typingAttributes = Self.plain
    }

    static var plain: [NSAttributedString.Key: Any] {
        [.font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label]
    }

    static func attributed(_ scan: ScannedText) -> NSAttributedString {
        let out = NSMutableAttributedString(string: scan.text, attributes: plain)
        let length = out.length
        for range in scan.uncertain where range.location >= 0 && range.location + range.length <= length {
            out.addAttributes([.underlineStyle: NSUnderlineStyle.single.union(.patternDot).rawValue,
                               .underlineColor: UIColor.secondaryLabel], range: range)
        }
        return out
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        let text: Binding<String>
        var shown: ScannedText?

        init(text: Binding<String>) { self.text = text }

        func textViewDidChange(_ textView: UITextView) { text.wrappedValue = textView.text }

        func textViewDidChangeSelection(_ textView: UITextView) { textView.typingAttributes = CheckedTextView.plain }
    }
}

/// The text view of "Kolla texten" with lines of its own last in what scrolls (D313, Kelly 10 Dec): at the
/// accessibility text sizes the lines about the page stand under the text and are reached by scrolling, instead of
/// standing fixed above it (where they took half an iPhone SE). First in what scrolls they hid the text when the
/// sheet opened, and it looked as if nothing had been read. The lines are drawn in the room the text leaves at the
/// bottom; they are not part of the text and cannot be edited. VoiceOver gets them in the view's name
/// (`CheckTextSheet.spokenTitle`).
final class LinedTextView: UITextView {
    private static let edge: CGFloat = 12
    private static let gap: CGFloat = 10
    private let label = UILabel()
    private var measured: (width: CGFloat, size: CGFloat, text: String?, height: CGFloat)?

    var lines: String? {
        didSet {
            label.text = lines
            label.isHidden = (lines ?? "").isEmpty
            setNeedsLayout()
        }
    }

    /// The text grew or shrank: the lines follow its end.
    override var contentSize: CGSize {
        didSet { if contentSize != oldValue, !label.isHidden { setNeedsLayout() } }
    }

    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = UIColor(LumenColor.secondaryText) // as the lines above the text at the other sizes (A148)
        label.isAccessibilityElement = false
        label.isHidden = true
        addSubview(label)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        var inset = Self.edge
        if !label.isHidden {
            let side = textContainerInset.left + textContainer.lineFragmentPadding
            let width = max(0, bounds.width - 2 * side)
            if measured?.width != width || measured?.size != label.font.pointSize || measured?.text != label.text {
                let height = ceil(label.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height)
                measured = (width, label.font.pointSize, label.text, height) // not again for every scrolled point
            }
            let height = measured?.height ?? 0
            inset += Self.gap + height
            // The content ends with the bottom inset: the lines stand in it, a gap under the text's last row.
            if textContainerInset.bottom == inset {
                label.frame = CGRect(x: side, y: contentSize.height - inset + Self.gap, width: width, height: height)
            }
        }
        if textContainerInset.bottom != inset { textContainerInset.bottom = inset } // lays out again, then places the lines
    }
}

/// "Stycken · 6": the text's parts as rows in one card under the Säg card. A tap plays from that part; a long press
/// gives Komprimera stycket and Ta bort stycket; Komprimera allt stands at the top. The part that is being read is
/// marked with the accent colour.
struct NotePartsList: View {
    let parts: [NotePart]
    var tempo: Double = 1
    /// The part being read now (from 0), if this text plays.
    var current: Int?
    /// Compress is on offer (there is something that can shorten).
    var canCompress = false
    /// Something is being compressed or started: the rows wait.
    var isBusy = false
    let onPlay: (NotePart) -> Void
    var onCompress: (NotePart) -> Void = { _ in }
    var onDelete: (NotePart) -> Void = { _ in }
    /// A172 (Ke98 §3): the part that is read again and again, and the choice that turns it on and off. Nil while the
    /// text does not play: there is nothing to repeat then.
    var repeating: Int?
    var onRepeat: ((NotePart) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Kelly (review of A171): no "Komprimera allt" here; the card's own Komprimera does that, and one part
            // is compressed with a long press.
            Text(verbatim: NoteText.heading(parts.count))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(LumenColor.secondaryText)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(parts) { part in
                    if part.id > 0 { Divider().padding(.leading, 16) }
                    row(part)
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func row(_ part: NotePart) -> some View {
        let isCurrent = current == part.id
        let about = NoteText.about(NoteParts.seconds(chars: part.chars, tempo: tempo))
        return Button { onPlay(part) } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: part.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.primary))
                        .lineLimit(1)
                    if !part.preview.isEmpty {
                        Text(verbatim: part.preview)
                            .font(.footnote)
                            .foregroundStyle(LumenColor.secondaryText)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                // Kelly (review of A171): the length is always seen, to the right in grey; only the words are cut.
                Text(verbatim: about)
                    .font(.footnote)
                    .foregroundStyle(LumenColor.secondaryText)
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
                if repeating == part.id {
                    Image(systemName: "repeat")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
                Image(systemName: isCurrent ? "waveform" : "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiaryLabel)))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressFeedback)
        .disabled(isBusy)
        .accessibilityLabel(Text(verbatim: "\(NoteText.place(part.id + 1, of: parts.count)). \(part.title). \(about)"
                                 + (repeating == part.id ? ". \(NoteText.repeats)" : "")))
        .accessibilityHint(NoteText.playFromHere)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier("notes.part")
        .contextMenu {
            if let onRepeat {
                Button(repeating == part.id ? NoteText.stopRepeat : NoteText.repeatPart, systemImage: "repeat") { onRepeat(part) }
            }
            if canCompress, SayCompression.offers(part.text) {
                Button(NoteText.compressPart, systemImage: "arrow.down.right.and.arrow.up.left") { onCompress(part) }
            }
            Button(NoteText.deletePart, systemImage: "trash", role: .destructive) { onDelete(part) }
        }
    }
}
