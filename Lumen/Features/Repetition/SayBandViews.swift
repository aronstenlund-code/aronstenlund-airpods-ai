import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

// A173 (D280, D281, Kelly Ke99 §2b, §2c, §3–§6; the core is Angela Schrute's A174, `SayBandModel`): the views of the
// clips. "Spela in" (one's own voice, played just as it is), "Bifoga en video" (its sound, taken out on the phone),
// and the band: the clips after each other, "När?", "Hur länge?" and the one button. Nothing is uploaded, nothing is
// counted for one's own sound, and what plays or waits to play is always on the screen.

/// The dark card of "Säg i AirPods" (Ke69), for the cards that stand where the field stands.
private struct SayDarkCard: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(16)
            .foregroundStyle(SayText.ink)
            .background(scheme == .dark ? SayText.fieldDark : SayText.field, in: RoundedRectangle(cornerRadius: 16))
            .overlay { if scheme == .dark { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5) } }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .environment(\.colorScheme, .dark)
    }
}

extension View {
    func sayDarkCard() -> some View { modifier(SayDarkCard()) }
}

/// The opened choice says which it is, and closes back to the choices.
struct SayOpenHeader: View {
    let choice: SayChoice
    var onClose: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: choice.symbol).foregroundStyle(SayText.accent).accessibilityHidden(true)
            Text(verbatim: SayStartText.title(choice))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true) // at the largest text it wraps; it is never cut
            Spacer(minLength: 8)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressFeedback)
            .accessibilityLabel(SayStartText.close)
            .accessibilityIdentifier("say.choice.close")
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}

/// Ke99 §2b, D281: one big round red button. A press starts and the time counts up; a press more stops, and the
/// recording is on the band, to be played just as it is.
struct SayRecordCard: View {
    let band: SayBandModel
    /// A recording was kept.
    var onDone: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            SayOpenHeader(choice: .record) {
                band.cancelRecording()
                onClose()
            }
            Button {
                if band.isRecording {
                    band.stopRecording() // kept as the band's last clip; `onChange` below goes on from there
                } else {
                    Task { await band.startRecording() }
                }
            } label: {
                Image(systemName: band.isRecording ? "stop.fill" : "mic.fill")
                    .contentTransition(.symbolEffect(.replace))
                    .font(.title)
                    .foregroundStyle(Color.white)
                    .frame(width: 84, height: 84)
                    .background(Color.red, in: Circle())
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressFeedbackRound)
            .accessibilityLabel(band.isRecording ? OwnDeckText.stopRecording : SayStartText.title(.record))
            .accessibilityIdentifier(band.isRecording ? "say.record.stop" : "say.record")
            .sensoryFeedback(trigger: band.isRecording) { old, new in !old && new ? .start : old && !new ? .stop : nil }
            if band.isRecording {
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text(verbatim: SayBandText.clock(band.recordingElapsed))
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .accessibilityLabel(OwnDeckText.seconds(band.recordingElapsed))
                        .accessibilityAddTraits(.updatesFrequently)
                }
            } else {
                Text(verbatim: SayStartText.recordPrompt)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let problem = band.problem {
                Text(verbatim: problem)
                    .font(.footnote.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("say.band.problem")
            }
            VStack(spacing: 2) {
                Text(verbatim: SayStartText.recordStays)
                Text(verbatim: SayStartText.microphoneOnly)
            }
            .font(.footnote)
            .foregroundStyle(SayText.dim)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sayDarkCard()
        // A recording was kept: by the press, or because the longest time was reached.
        .onChange(of: band.clips.count) { old, new in if new > old { onDone() } }
        .onDisappear { if band.isRecording { band.cancelRecording() } } // nothing records unseen
    }
}

/// Ke99 §2c: the photo library, videos only (Filer beside it). The sound is taken out on the phone, with a plain
/// progress line; the video itself is never sent anywhere and not kept.
struct SayVideoCard: View {
    let band: SayBandModel
    /// The video's sound is on the band.
    var onDone: () -> Void
    var onClose: () -> Void

    @State private var isPicking = false
    @State private var picked: PhotosPickerItem?
    @State private var isImporting = false
    /// The video is being copied out of the library, before its sound is taken out.
    @State private var isFetching = false
    @State private var note: String?

    private var isWorking: Bool { isFetching || band.videoProgress != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SayOpenHeader(choice: .video, onClose: onClose)
            if isWorking {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: SayStartText.takingOut).font(.headline)
                    if let progress = band.videoProgress {
                        ProgressView(value: progress).tint(SayText.accent)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("say.video.working")
            } else {
                // Kelly (review of A173): one button; Filer is a small row under it (further in, Ke99 §2c).
                VStack(alignment: .leading, spacing: 4) { choosers }
            }
            if let line = note ?? band.problem {
                Text(verbatim: line)
                    .font(.footnote.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("say.band.problem")
            }
            Text(verbatim: SayStartText.videoStays)
                .font(.footnote)
                .foregroundStyle(SayText.dim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sayDarkCard()
        // Outside the card's dark colour scheme, so the system's pickers look as usual.
        .photosPicker(isPresented: $isPicking, selection: $picked, matching: .videos)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.movie], allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first { Task { await add(url) } }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            picked = nil
            Task { await fetch(item) }
        }
        .onAppear {
            #if DEBUG
            if SayText.stagedChoice == .video { return } // the screenshots: the card, not the library over it
            #endif
            if !isWorking { isPicking = true } // the choice opens the library at once
        }
    }

    @ViewBuilder
    private var choosers: some View {
        Button { isPicking = true } label: { Label(SayStartText.chooseVideo, systemImage: "video").lineLimit(1) }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(SayText.accent)
            .foregroundStyle(Color.black)
            .accessibilityIdentifier("say.video.choose")
        Button { isImporting = true } label: {
            Text(verbatim: SayStartText.fromFiles)
                .font(.subheadline)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressFeedback)
        .foregroundStyle(SayText.accent)
        .accessibilityIdentifier("say.video.files")
    }

    /// The library hands over a copy in the app's temporary folder (`PickedVideo`); the model removes it when the
    /// sound has been taken out.
    private func fetch(_ item: PhotosPickerItem) async {
        note = nil
        isFetching = true
        let video = try? await item.loadTransferable(type: PickedVideo.self)
        isFetching = false
        guard let video else {
            note = SayBandText.videoFailed
            return
        }
        await add(video.url)
    }

    private func add(_ url: URL) async {
        note = nil
        if await band.addVideo(from: url) != nil { onDone() }
    }
}

/// D281: a band that waits for its time ("Om en timme"). What waits is always on the screen, whatever else is open:
/// a clear countdown in the Lock Screen's words, what will happen, and the way to call it off. (A press on the
/// AirPods does nothing during the wait, so Avbryt here is the way.)
struct SayWaitingCard: View {
    let band: SayBandModel
    /// The player, for the wait's own state (the time has come but the AirPods are out).
    let session: RepetitionSession
    let later: SayLater

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TimelineView(.periodic(from: .now, by: 15)) { context in
                // A177 (Ke103): a chosen clock time is said as the clock time ("Startar 07:00"); "Om en timme" counts
                // the minutes. The Lock Screen's words. D298 (Ke107 §4): a start more than an hour away comes by its
                // reminder, and the card says that ("Påminnelse i morgon 07:00"): nothing waits with sound.
                Label(session.waitsForHeadphones ? SayBandText.waitsForAirPods : SayBandText.waits(later, now: context.date),
                      systemImage: session.waitsForHeadphones ? "airpods" : later.startsByReminder ? "bell" : "clock")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(SayText.accent)
                    .accessibilityIdentifier("say.later")
            }
            if !later.startsByReminder {
                Text(verbatim: SayStartText.keepAirPodsIn)
                    .font(.footnote)
                    .foregroundStyle(SayText.dim)
                    .fixedSize(horizontal: false, vertical: true)
                if later.untilStopped == true { // Ke103: no end. (D298: no wait with sound is longer than an hour.)
                    Text(verbatim: SayBandText.battery)
                        .font(.footnote)
                        .foregroundStyle(SayText.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button {
                band.cancelLater()
            } label: {
                Text(verbatim: SayStartText.cancelLater).lineLimit(1)
            }
            .buttonStyle(SayCapsuleStyle())
            .accessibilityIdentifier("say.later.cancel")
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sayDarkCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("say.waiting")
    }
}

/// D298 (Ke107 §4): a start more than an hour away comes by its reminder, so without notifications it never comes.
/// The line says so, and this is the way to turn them on.
struct SayNotificationsButton: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
        } label: {
            Text(verbatim: String(localized: "Inställningar")).lineLimit(1)
        }
        .buttonStyle(SayCapsuleStyle())
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityIdentifier("say.notifications.settings")
    }
}

/// Ke99 §3–§6, D281: the band. Its clips in order (a long press moves or removes one; a recording and a video can be
/// listened to here), "Lägg till fler" with the three choices in a smaller size, and then the two small questions
/// and the one button. One press on Spela is enough: now and once are chosen. A band that waits for its time says
/// when it starts, counts down, and can be called off.
struct SayBandCard: View {
    let band: SayBandModel
    /// The band waits for its time (the card above says when): then there is nothing to choose or press here.
    var waits = false
    /// A low screen: the answers are a little lower, so Spela is nearer.
    var compact = false
    @Binding var storedHowLong: Int
    var onAdd: (SayChoice) -> Void

    @State private var when: SayWhen = .now
    @State private var askingTime = false
    @State private var askingLength = false
    @State private var answersUnfolded = false
    @State private var isStarting = false
    @State private var cost: Int?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { SayMotion.reduces(systemReduceMotion) }

    private var howLong: SayHowLong { SayHowLong.chosen(stored: storedHowLong) }
    private var hasText: Bool { band.clips.contains { $0.kind == .text } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if band.clips.count > 1 {
                Text(verbatim: SayBandText.summary(clips: band.clips.count, seconds: band.seconds))
                    .font(.subheadline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("say.band.summary")
            }
            VStack(spacing: 0) {
                ForEach(Array(band.clips.enumerated()), id: \.element.id) { index, clip in
                    if index > 0 { Rectangle().fill(SayText.edge).frame(height: 0.5).accessibilityHidden(true) }
                    row(clip, at: index)
                }
            }
            if !band.clips.isEmpty { addMore }
            if let problem = band.problem {
                Text(verbatim: problem)
                    .font(.footnote.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("say.band.problem")
                if problem == SayBandText.needsReminders { SayNotificationsButton() } // D298 (Ke107 §4)
            }
            if !waits, !band.clips.isEmpty {
                if SayStart.foldsAnswers(lowScreen: compact, unfolded: answersUnfolded) {
                    // Kelly (2026-12-01 19:32): on a low screen the two questions are one row, so Spela is in sight.
                    SayAnswersRow(words: SayStartText.answers(when, howLong)) { answersUnfolded = true }
                } else {
                    question(SayStartText.when) {
                        SaySegments(options: SayWhen.allCases, title: { (option: SayWhen) in SayStartText.title(option) },
                                    selection: $when, identifier: "say.when", firstRow: 2,
                                    choose: (SayStartText.pickTime, { askingTime = true }), compact: compact)
                    }
                    // D281: in the test mode only, a wait of two minutes, to try on a phone what an hour does.
                    .contextMenu {
                        if let delay = band.testDelay {
                            Button(SayStartText.inTwoMinutes, systemImage: "clock") { play(after: delay) }
                        }
                    }
                    if let line = SayBandText.laterLine(when, now: Date()) {
                        Text(verbatim: line)
                            .font(.footnote)
                            .foregroundStyle(SayText.dim)
                            .fixedSize(horizontal: false, vertical: true)
                            .transition(SayMotion.appear)
                    }
                    question(SayStartText.howLong) {
                        SaySegments(options: SayHowLong.offered, title: { (option: SayHowLong) in SayStartText.title(option) },
                                    selection: Binding(get: { howLong }, set: { storedHowLong = $0.rawValue }),
                                    identifier: "say.howLong", firstRow: 3,
                                    choose: (SayStartText.pickLength, { askingLength = true }), compact: compact)
                    }
                    // Kelly (2026-12-01 21:40): the length, where the button says the time only, and the battery's words.
                    if let line = SayStartText.underLine(when, howLong) {
                        Text(verbatim: line)
                            .font(.footnote)
                            .foregroundStyle(SayText.dim)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("say.battery")
                    }
                }
                playButton
                // One's own sound is free; the texts' cost is said when it is known (no empty row meanwhile).
                if let line = hasText ? cost.map({ SayStartText.cost($0) }) : SayStartText.free {
                    Text(verbatim: line)
                        .font(.footnote)
                        .foregroundStyle(SayText.dim)
                        .monospacedDigit()
                        .frame(maxWidth: .infinity, alignment: .center)
                        .accessibilityIdentifier("say.band.cost")
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .animation(SayMotion.change(reduceMotion), value: band.clips)
        .animation(SayMotion.change(reduceMotion), value: when)
        .animation(SayMotion.change(reduceMotion), value: answersUnfolded)
        // D313: the line above Spela ("I 1 tim 30 min. …", the battery's words) comes and goes with the length.
        .animation(SayMotion.change(reduceMotion), value: storedHowLong)
        .sayDarkCard()
        .modifier(SayWheels(askingTime: $askingTime, askingLength: $askingLength, when: $when, storedHowLong: $storedHowLong))
        .task(id: band.clips) { cost = await band.cost() }
        .onDisappear { band.stopPreview() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("say.band")
    }

    private func question(_ title: String, @ViewBuilder answers: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: title)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            answers()
        }
    }

    private func symbol(_ kind: SayClip.Kind) -> String {
        switch kind {
        case .text: SayChoice.write.symbol
        case .recording: SayChoice.record.symbol
        case .video: SayChoice.video.symbol
        }
    }

    /// One clip: its kind, its first words (or "Inspelning 0:42", "Video 2:14"), and for one's own sound "Lyssna".
    private func row(_ clip: SayClip, at index: Int) -> some View {
        let listens = band.previewing == clip.id
        let name = clip.kind == .text ? SayText.name(clip.text ?? "") : clip.line
        // At the largest text sizes the length stands under the name, so the name has the row's width.
        let stacks = typeSize.isAccessibilitySize
        let length = Text(verbatim: NoteText.about(clip.seconds)).font(.footnote).foregroundStyle(SayText.dim).monospacedDigit()
        return HStack(spacing: 10) {
            Image(systemName: symbol(clip.kind))
                .foregroundStyle(SayText.accent)
                .frame(minWidth: 26) // at the largest text the symbol is wider, and it went in over the name
                .accessibilityHidden(true)
            // Kelly (review of A173): a text is called by its first line only.
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name)
                    .font(.body)
                    .lineLimit(stacks ? 2 : 1)
                if stacks, clip.kind == .text { length }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if clip.kind == .text {
                if !stacks { length.fixedSize() }
            } else {
                Button {
                    if listens { band.stopPreview() } else { Task { await band.preview(clip.id) } }
                } label: {
                    Image(systemName: listens ? "stop.fill" : "play.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .font(.footnote.weight(.bold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressFeedbackRound)
                .foregroundStyle(SayText.accent)
                .accessibilityLabel(SayStartText.spoken(listens ? SayStartText.stopListening : SayStartText.listen, clip: name))
                .accessibilityIdentifier("say.band.listen")
            }
            Menu {
                actions(clip, at: index)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .foregroundStyle(SayText.ink)
            .accessibilityLabel(SayStartText.spoken(SayStartText.clipActions, clip: name))
            .accessibilityIdentifier("say.band.clip.more")
        }
        .frame(minHeight: 48)
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("say.band.clip")
        .contextMenu { actions(clip, at: index) }
    }

    /// What can be done with a clip. A178: the same choices in the row's own "…" (seen, and a finger wide) and in a
    /// long press.
    @ViewBuilder
    private func actions(_ clip: SayClip, at index: Int) -> some View {
        if clip.kind == .recording {
            Button(SayStartText.recordAgain, systemImage: "mic") {
                band.remove(clip.id)
                onAdd(.record)
            }
        }
        if index > 0 { Button(SayStartText.moveUp, systemImage: "arrow.up") { band.move(clip.id, by: -1) } }
        if index < band.clips.count - 1 { Button(SayStartText.moveDown, systemImage: "arrow.down") { band.move(clip.id, by: 1) } }
        Button(SayStartText.remove, systemImage: "trash", role: .destructive) { band.remove(clip.id) }
    }

    /// A178 (Aron 2026-12-01; Ke99 §6): one more clip is always one press away. The three choices stand on the band
    /// as three buttons side by side, under "Lägg till fler"; nothing has to be unfolded first.
    @ViewBuilder
    private var addMore: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: SayStartText.addMore)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { kinds }
                VStack(spacing: 8) { kinds }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("say.band.add")
    }

    private var kinds: some View {
        ForEach(SayChoice.allCases, id: \.self) { kind in
            Button {
                onAdd(kind)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: kind.symbol).foregroundStyle(SayText.accent).accessibilityHidden(true)
                    Text(verbatim: SayStartText.short(kind)).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(SayText.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(SayText.edge, lineWidth: 1) }
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.pressFeedback)
            .accessibilityLabel(SayStartText.title(kind))
            .accessibilityIdentifier("say.band.add.\(kind.rawValue)")
        }
    }

    /// The one button says exactly what happens: "Spela nu", "Spela om en timme, i en kvart".
    private var playButton: some View {
        Button {
            play()
        } label: {
            HStack(spacing: 8) {
                if isStarting { ProgressView().controlSize(.small) } else { Image(systemName: when == .now ? "play.fill" : "clock").accessibilityHidden(true) }
                Text(verbatim: SayStartText.button(when, howLong))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
            }
            .font(.title3.weight(.semibold)) // Ke104 (1): as the card's own Spela
            .frame(maxWidth: .infinity, minHeight: 34)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(SayText.accent)
        .foregroundStyle(isStarting ? SayText.ink.opacity(0.85) : Color.black)
        .disabled(isStarting || band.isRecording || band.videoProgress != nil)
        .accessibilityIdentifier("say.play")
    }

    private func play(after delay: TimeInterval? = nil) {
        guard !isStarting else { return }
        isStarting = true
        let (when, howLong) = (self.when, self.howLong)
        Task {
            // A no is said in `band.problem`. (The test mode's two minutes: `delay`.)
            if let delay {
                await band.playLater(after: delay, repeatMinutes: howLong.repeatMinutes)
                self.when = .now
            } else if when.isLater {
                _ = await band.playLater(when, howLong) // A177: in an hour or at the chosen time
                self.when = .now
            } else {
                _ = await band.play(howLong)
            }
            isStarting = false
        }
    }
}
