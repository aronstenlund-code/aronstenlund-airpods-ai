import SwiftUI
import UIKit

/// A92 (D166, Kelly Ke57 `docs/design/hjalp.md`): "Fråga om EarMind", a sheet with Klar. Empty: one line of what it
/// is, three suggestions as rows (a tap sends the question) and "Prova på en kort text". After a question: bubbles as
/// in Meddelanden, the question to the right in the accent colour and the answer to the left, whole at once (no
/// typing animation, so VoiceOver reads one thing at a time). No mascot, no avatar, no sparkle. The answers come from
/// `HelpAnswering` (K57); they are only about the app.
struct HelpChatView: View {
    let model: RepetitionModel
    /// A question offered first: "Hur fungerar trycken?" from the controls, "Vad kan jag fota?" from Nytt prov.
    var suggestion: String?
    /// Sends `suggestion` at once when the sheet opens (a caller that already knows the question, and the scenes).
    var askNow = false
    /// Opens the place an answer points at ("Öppna Styr med dina AirPods"). Without it the link is not shown.
    var onOpen: ((HelpPlace) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    /// D308: the sheet about third-party AI comes before a question is sent; while it is up nothing is being written.
    @Environment(AIDisclosureDesk.self) private var aiDesk: AIDisclosureDesk?

    /// Toby (T71, 2026-12-05): "EarMind skriver" stood under the sheet while it asked, although nothing had been sent.
    /// The answer's place is shown when there is an answer or a line, or while one is really being waited for.
    nonisolated static func showsAnswerPlace(hasAnswerOrLine: Bool, sheetIsUp: Bool) -> Bool {
        hasAnswerOrLine || !sheetIsUp
    }

    /// Toby (T71, 2026-12-05; the app's log in 48345244391): a typed question stayed in the field, and neither Skicka
    /// nor a submit came. The field has several rows, and there the keyboard's send key gives a new line. So a new
    /// line typed at the end is the send key: the question before it is returned, to be sent (empty: nothing was
    /// written). Nil for everything else, also a pasted text with lines in it.
    nonisolated static func typedSend(old: String, new: String) -> String? {
        guard new.count == old.count + 1, new.hasSuffix("\n"), new.dropLast() == old[...] else { return nil }
        return old.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Toby (T77, 2026-12-12): after the keyboard had been dragged down, a tap in the field brought it up over the
    /// last answer, and the chat stayed where it was. When the ground under the chat rises (the keyboard comes up,
    /// the field grows a row) the chat rolls so that the last answer stands above it. When the ground sinks the chat
    /// is left where the reader has it.
    nonisolated static func followsGroundUp(from old: CGFloat, to new: CGFloat) -> Bool {
        new - old > 1
    }

    private struct Message: Identifiable, Equatable {
        let id = UUID()
        var question: String
        var answer: HelpAnswer?
        var problem: String?
    }

    @State private var messages: [Message] = []
    @State private var draft = ""
    @State private var isAsking = false
    @State private var showsTry = false
    /// How much of the chat's lower end the field and the keyboard cover (`followsGroundUp`).
    @State private var ground: CGFloat = 0

    private nonisolated static var suggestions: [String] { [String(localized: "Hur fungerar trycken?"), String(localized: "Hur delar jag ett prov?"), String(localized: "Varför blev det färre frågor?")] }

    private var offered: [String] {
        guard let suggestion, !Self.suggestions.contains(suggestion) else { return Self.suggestions }
        return [suggestion] + Self.suggestions
    }

    var body: some View {
        NavigationStack {
            Group {
                if messages.isEmpty { start } else { conversation }
            }
            .safeAreaInset(edge: .bottom) { inputBar }
            .navigationTitle("Fråga om EarMind")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Klar") { dismiss() } }
            }
            .navigationDestination(isPresented: $showsTry) {
                HelpTryView(model: model) { dismiss() }
            }
            .onAppear {
                if askNow, messages.isEmpty, let suggestion { ask(suggestion) }
            }
        }
    }

    // MARK: Empty

    private var start: some View {
        List {
            Section {
                Text("Fråga hur något i EarMind fungerar. Svaren handlar bara om appen.")
                    .foregroundStyle(LumenColor.secondaryText)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
            }
            Section {
                ForEach(offered, id: \.self) { question in
                    Button {
                        ask(question)
                    } label: {
                        Text(verbatim: question)
                    }
                }
            } header: { Text("Förslag").foregroundStyle(LumenColor.secondaryText) }
            Section {
                Button {
                    showsTry = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "text.badge.plus").accessibilityHidden(true) // A95
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Prova på en kort text").foregroundStyle(Color.primary)
                            Text("EarMind gör 3 frågor med svar. Kostar krediter.")
                                .font(.subheadline)
                                .foregroundStyle(LumenColor.secondaryText)
                        }
                    }
                }
            } header: { Text("Prova").foregroundStyle(LumenColor.secondaryText) }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: The conversation

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(messages) { message in
                        bubbles(message)
                    }
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages) {
                // D313: with Reduce Motion the newest row is simply there; the list does not roll to it.
                withAnimation(SayMotion.scroll(SayMotion.reduces(systemReduceMotion))) { proxy.scrollTo("end", anchor: .bottom) }
            }
            // Toby T77: the keyboard and the field are the chat's lower safe area; when it grows the end follows up.
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { new in
                let old = ground
                ground = new
                guard Self.followsGroundUp(from: old, to: new) else { return }
                withAnimation(SayMotion.scroll(SayMotion.reduces(systemReduceMotion))) { proxy.scrollTo("end", anchor: .bottom) }
            }
            // The same once the keyboard stands still, should the safe area have been told before the list could roll.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                withAnimation(SayMotion.scroll(SayMotion.reduces(systemReduceMotion))) { proxy.scrollTo("end", anchor: .bottom) }
            }
        }
    }

    @ViewBuilder
    private func bubbles(_ message: Message) -> some View {
        Text(verbatim: message.question)
            .foregroundStyle(LumenColor.onBlue)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(.tint, in: RoundedRectangle(cornerRadius: 18))
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.leading, 48)
            .accessibilityLabel("Du: \(message.question)")

        if Self.showsAnswerPlace(hasAnswerOrLine: message.answer != nil || message.problem != nil,
                                 sheetIsUp: aiDesk?.flow.isAsking == true) {
        VStack(alignment: .leading, spacing: 8) {
            if let answer = message.answer {
                Text(verbatim: answer.text).accessibilityLabel("EarMind: \(answer.text)") // A95: who says it
                if let hint = answer.hint, !hint.isEmpty {
                    Text(verbatim: hint)
                }
                if let place = answer.place, let onOpen {
                    Button {
                        onOpen(place)
                    } label: {
                        Text(verbatim: place.title).multilineTextAlignment(.leading)
                    }
                }
            } else if let problem = message.problem {
                Text(verbatim: problem)
                Button("Försök igen") { retry(message) }
            } else {
                ProgressView().accessibilityLabel("EarMind skriver")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.trailing, 48)
        }
    }

    // MARK: The field

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            // Kelly 1.1 nästa, punkt 23: the placeholder in the help texts' grey, as in the Säg field (§24 punkt 3).
            TextField("Fråga om EarMind", text: $draft,
                      prompt: Text("Fråga om EarMind").foregroundStyle(LumenColor.secondaryText), axis: .vertical)
                .lineLimit(1...4)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                .submitLabel(.send)
                .onSubmit {
                    Log.repetition.info("Help: return pressed in the field (\(draft.count, privacy: .public) characters)")
                    ask(draft)
                }
                .onChange(of: draft) { old, new in
                    // The keyboard's send key, where it comes as a new line and not as a submit (`typedSend`).
                    guard let question = Self.typedSend(old: old, new: new) else { return }
                    Log.repetition.info("Help: the keyboard's send key came as a new line (\(question.count, privacy: .public) characters)")
                    draft = old // never an empty line left in the field
                    if !question.isEmpty { ask(question) }
                }
                .accessibilityIdentifier("help.field")
            Button {
                Log.repetition.info("Help: Skicka pressed (\(draft.count, privacy: .public) characters)")
                ask(draft)
            } label: {
                Image(systemName: "arrow.up.circle.fill").font(.title)
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isAsking)
            .accessibilityLabel("Skicka")
            .accessibilityIdentifier("help.send") // the keyboard's send key has the same word; this is the app's button
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        // As `MainActionBar`: the field stops growing at the first accessibility size ("Fråga o…" with the largest
        // text, CI 43541166865) and has a hairline above it.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(.regularMaterial)
        .overlay(alignment: .top) { Divider() }
    }

    // MARK: Asking

    private func ask(_ question: String) {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        // Toby (T71, 2026-12-05): a typed question stayed in the field after Skicka and nothing told why. What a
        // question did is in the log, one line (as Spela's, T36): its length only, never its words.
        Log.repetition.info("Help: a question (\(text.count, privacy: .public) characters, already asking \(isAsking, privacy: .public), a helper \(model.help != nil, privacy: .public))")
        guard !text.isEmpty, !isAsking, let help = model.help else { return }
        draft = ""
        // The server answers each question on its own; the earlier turns are kept for the screen.
        let history = messages.compactMap { earlier in
            earlier.answer.map { HelpTurn(question: earlier.question, answer: $0.text) }
        }
        let message = Message(question: text)
        messages.append(message)
        isAsking = true
        Task {
            do throws(HelpError) {
                let answer = try await help.answer(text, history: history)
                update(message.id) { $0.answer = answer }
                AccessibilityNotification.Announcement(answer.text).post() // A95: the answer is read when it comes
            } catch {
                update(message.id) { $0.problem = error.userMessage }
                AccessibilityNotification.Announcement(error.userMessage).post()
            }
            isAsking = false
        }
    }

    private func retry(_ message: Message) {
        guard !isAsking else { return }
        messages.removeAll { $0.id == message.id }
        ask(message.question)
    }

    private func update(_ id: UUID, _ change: (inout Message) -> Void) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        change(&messages[index])
    }
}

/// Ke57 "Prova på en kort text": a form with a text, what it costs, then the three questions with their short
/// answers as rows. **Gör frågor**, then **Spara som prov**, fixed at the bottom; Gör om as a text button.
struct HelpTryView: View {
    let model: RepetitionModel
    let onSaved: () -> Void
    @State private var text = ""
    @State private var draft: DrillDraft?
    @State private var isMaking = false
    @State private var problem: String?
    @State private var showsCredits = false // punkt 25: Fyll på, as on the quiz's screen (punkt 13)

    private var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        Form {
            Section {
                TextField("Text", text: $text, axis: .vertical).lineLimit(4...10)
                    .disabled(model.quotaUsedUp) // Kelly Ke64 T5: nobody writes for nothing
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Klistra in eller skriv några meningar. Kostar krediter.") // punkt 25 (D351)
                    if let line = model.quota?.line { Text(verbatim: line + ".") }
                }
                .foregroundStyle(LumenColor.secondaryText)
            }

            if let problem { Section { Text(verbatim: problem) } }

            if let draft {
                Section {
                    ForEach(draft.items) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.shownQuestion).fontWeight(.semibold)
                            Text(verbatim: item.shownShort).font(.subheadline).foregroundStyle(LumenColor.secondaryText)
                        }
                    }
                } header: { Text("Frågor").foregroundStyle(LumenColor.secondaryText) }
                Section {
                    Button("Gör om") { make() }.disabled(isMaking || isEmpty)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if draft == nil {
                // A104 (D175): no questions left is said before anything is sent.
                MainActionBar(title: String(localized: "Gör frågor"),
                              note: model.quotaUsedUp ? CreditText.usedUpShort() : nil,
                              isBusy: isMaking,
                              isDisabled: isMaking || isEmpty || model.quotaUsedUp,
                              noteLink: model.quotaUsedUp && model.shop != nil
                                  ? (ShopText.refill, { showsCredits = true }) : nil) { make() }
            } else {
                MainActionBar(title: String(localized: "Spara som prov"), isBusy: isMaking, isDisabled: isMaking) { save() }
            }
        }
        .sheet(isPresented: $showsCredits) { CreditsSheet(model: model) }
        .navigationTitle("Prova på en kort text")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// K57 `try`: 3 questions with answers, counted as 3 of the month's questions (D166).
    private func make() {
        guard let help = model.help, !isMaking else { return }
        isMaking = true
        problem = nil
        let source = text
        Task {
            do throws(HelpError) {
                draft = try await help.tryText(source)
            } catch {
                problem = error.userMessage
            }
            isMaking = false
        }
    }

    private func save() {
        guard let draft else { return }
        let subject = draft.summary.subject.trimmingCharacters(in: .whitespaces)
        let items = draft.items.filter { !$0.short.isEmpty }
        guard !items.isEmpty else { return }
        let drill = model.save(Drill(title: subject.isEmpty ? String(localized: "Nytt prov") : String(localized: "\(subject)provet"),
                                     summary: draft.summary, items: items, questionCount: items.count))
        model.openDrill = drill.id // Start opens it
        onSaved()
    }
}
