import SwiftUI

/// A168 (Deangelo 2026-11-27): after Avsluta, one short sheet on Start: how much was heard, the questions whose
/// answer was asked for, and one button to practise just those again. Nothing is counted and nothing is asked of the
/// server: the sound is on the phone. A half sheet that goes away with a tap or a pull.
struct PracticeSummarySheet: View {
    let summary: PracticeSummary
    /// Ke111 §10d: the days in a row are said here, after an exam, and not on Start.
    var streakDays = 0
    let onPractise: () -> Void
    let onDone: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    /// A169: the quiz is done; felt once as the sheet comes.
    @State private var shown = false

    /// At most this many questions are listed; the rest are counted on the line under them (Kelly §19.7: the list
    /// was long, two and "+1 till" is enough to remember which).
    static let listed = 2

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            // Punkt 36 (Kelly §32): at the largest text sizes the list scrolls and the buttons stay at the bottom,
            // so Öva de 3 igen is always in sight.
            ScrollView {
                info
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 12)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                buttons
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                    .background(Color(.systemGroupedBackground))
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
        // Ke111 §13 (Kelly): a solid sheet, as Uppspelning. Start's blue button showed through, blurred.
        .presentationBackground(Color(.systemGroupedBackground))
        // Toby (T30 46201069173): the sheet's identifier went on to its buttons and replaced their own. As a
        // container it keeps to itself.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("practiceSummary.sheet")
        .sensoryFeedback(Feel.quizDone, trigger: shown)
        .onAppear { shown = true }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            info
            Spacer(minLength: 4)
            buttons
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
    }

    /// What was heard and which answers were asked for.
    private var info: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: PracticeSummaryText.title).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Text(verbatim: PracticeSummaryText.heard(summary.heard, title: summary.title))
                    .foregroundStyle(LumenColor.secondaryText)
                if let streak = PracticeSummaryText.streak(streakDays) {
                    Text(verbatim: streak)
                        .foregroundStyle(LumenColor.secondaryText)
                        .accessibilityIdentifier("practiceSummary.streak")
                }
            }
            if summary.missed.isEmpty {
                Text(verbatim: PracticeSummaryText.noneAsked)
            } else {
                Text(verbatim: PracticeSummaryText.asked(summary.missed.count)).font(.headline)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(summary.missed.prefix(Self.listed).enumerated()), id: \.offset) { _, question in
                        Label {
                            Text(verbatim: question).lineLimit(2)
                        } icon: {
                            Image(systemName: "questionmark.circle").foregroundStyle(.tint)
                        }
                    }
                    if summary.missed.count > Self.listed {
                        Text(verbatim: PracticeSummaryText.more(summary.missed.count - Self.listed))
                            .font(.subheadline)
                            .foregroundStyle(LumenColor.secondaryText)
                    }
                }
            }
        }
    }

    private var buttons: some View {
        VStack(spacing: 14) {
            if !summary.missed.isEmpty {
                Button(action: onPractise) {
                    FilledButtonLabel {
                        Label(PracticeSummaryText.practise(summary.missed.count), systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .mainButtonWidth() // Kelly 10f (D360): at most 440 points on a wide screen
                .accessibilityIdentifier("practiceSummary.practise")
            }
            Button(action: onDone) {
                Text(verbatim: PracticeSummaryText.done).frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityIdentifier("practiceSummary.done")
        }
    }
}

/// The words of the summary. Honest about what the player knows: which answers were asked for, not right or wrong.
enum PracticeSummaryText {
    static var title: String { String(localized: "Bra jobbat") }
    /// Ke111 §10d: "Du har övat 3 dagar i rad." A whole sentence, no emblem. One day is not a row, so it says
    /// nothing then.
    static func streak(_ days: Int) -> String? {
        days >= 2 ? String(localized: "Du har övat \(days) dagar i rad.") : nil
    }
    static func heard(_ n: Int, title: String) -> String {
        String(localized: "\(title) · du hörde \(DrillText.questions(n))")
    }
    static func asked(_ n: Int) -> String {
        n == 1 ? String(localized: "Du bad om svaret på 1 fråga") : String(localized: "Du bad om svaret på \(n) frågor")
    }
    static var noneAsked: String { String(localized: "Du bad inte om något svar. Spela provet igen när du vill.") }
    static func more(_ n: Int) -> String { String(localized: "+\(n) till") }
    static func practise(_ n: Int) -> String {
        n == 1 ? String(localized: "Öva den igen") : String(localized: "Öva de \(n) igen")
    }
    static var done: String { String(localized: "Klar") }
}
