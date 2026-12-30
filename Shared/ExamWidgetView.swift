import AppIntents
import SwiftUI
import WidgetKit

/// The face of the widget "Nästa prov" (A44), small or medium. In `Shared/` so the app's pictures can show it too
/// (1.1 nästa, point 65). The smallest iPhone's widgets are 148 high: what does not fit gives way in order, the logo
/// and then the streak, and the exam's name, the days left and Förhör mig are never cut.
struct ExamWidgetView: View {
    let snapshot: ExamWidgetSnapshot?
    var now = Date()
    var isMedium = false

    var body: some View {
        Group {
            if let snapshot, let name = snapshot.examName, let left = snapshot.daysLeftText(now: now) {
                if isMedium { medium(snapshot, name: name, left: left) } else { small(snapshot, name: name, left: left) }
            } else {
                empty
            }
        }
        .dynamicTypeSize(...WidgetTextSize.largest) // 1.1 nästa, point 37
        .foregroundStyle(LumenColor.ink)
    }

    private func small(_ snapshot: ExamWidgetSnapshot, name: String, left: String) -> some View {
        let days = snapshot.liveStreak(now: now)
        return ViewThatFits(in: .vertical) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    LumenLogo(size: 18)
                    Spacer(minLength: 4)
                    streak(days)
                }
                Spacer(minLength: 0)
                smallName(name)
                badge(left)
                quizButton(false)
            }
            VStack(alignment: .leading, spacing: 4) {
                Spacer(minLength: 0)
                smallName(name)
                ViewThatFits(in: .horizontal) { // "14 dagar kvar" has no room for the streak beside it at 148
                    HStack(spacing: 6) {
                        badge(left)
                        streak(days)
                    }
                    badge(left)
                }
                quizButton(true)
            }
        }
    }

    private func smallName(_ name: String) -> some View {
        Text(verbatim: name)
            .font(LumenFont.text(17, .bold))
            .lineLimit(WidgetTextSize.lines(name))
            .minimumScaleFactor(0.75)
    }

    private func medium(_ snapshot: ExamWidgetSnapshot, name: String, left: String) -> some View {
        HStack(spacing: 16) {
            ViewThatFits(in: .vertical) {
                mediumWords(snapshot, name: name, left: left, caption: true, tight: false)
                mediumWords(snapshot, name: name, left: left, caption: true, tight: true)
                mediumWords(snapshot, name: name, left: left, caption: false, tight: true)
            }
            if let percent = snapshot.readyPct {
                VStack(spacing: 4) {
                    ZStack {
                        Circle().stroke(LumenColor.soft, lineWidth: 8)
                        Circle()
                            .trim(from: 0, to: Double(min(max(percent, 0), 100)) / 100)
                            .stroke(LumenColor.blue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(verbatim: "\(percent) %").font(LumenFont.text(18, .bold)).monospacedDigit()
                    }
                    .frame(width: 86, height: 86)
                    Text("redo").font(LumenFont.text(13)).foregroundStyle(LumenColor.muted)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(percent) procent redo")
            }
        }
    }

    private func mediumWords(_ snapshot: ExamWidgetSnapshot, name: String, left: String, caption: Bool, tight: Bool) -> some View {
        VStack(alignment: .leading, spacing: tight ? 4 : 6) {
            if caption {
                HStack(spacing: 8) {
                    LumenLogo(size: 18)
                    Text("NÄSTA PROV").font(LumenFont.text(12, .semibold)).foregroundStyle(LumenColor.muted).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Text(verbatim: name).font(LumenFont.text(20, .bold)).lineLimit(1).minimumScaleFactor(0.8)
            HStack(spacing: 8) {
                badge(left)
                streak(snapshot.liveStreak(now: now))
            }
            quizButton(tight)
        }
    }

    private var empty: some View {
        ViewThatFits(in: .vertical) {
            emptyFace(logo: true, line: true, tight: false)
            emptyFace(logo: false, line: true, tight: true)
            emptyFace(logo: false, line: false, tight: true)
        }
    }

    private func emptyFace(logo: Bool, line: Bool, tight: Bool) -> some View {
        VStack(alignment: .leading, spacing: tight ? 4 : 8) {
            if logo { LumenLogo(size: 22) }
            Spacer(minLength: 0)
            Text("Har du prov snart?")
                .font(LumenFont.text(17, .bold))
                .fixedSize(horizontal: false, vertical: true)
            if line {
                Text("Lägg till det i EarMind.")
                    .font(LumenFont.text(13))
                    .foregroundStyle(LumenColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            quizButton(tight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func quizButton(_ tight: Bool) -> some View {
        Button(intent: StartQuizIntent()) {
            Text("Förhör mig")
                .font(LumenFont.text(15, .semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: tight ? 30 : 36)
        }
        .buttonStyle(.plain)
        .foregroundStyle(LumenColor.onBlue)
        .background(LumenColor.blue, in: RoundedRectangle(cornerRadius: 12))
    }

    private func badge(_ text: String) -> some View {
        Text(verbatim: text)
            .font(LumenFont.text(13, .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(LumenColor.blue)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(LumenColor.soft, in: Capsule())
    }

    @ViewBuilder
    private func streak(_ days: Int) -> some View {
        if days > 0 {
            HStack(spacing: 3) {
                Image(systemName: "flame.fill").font(.system(size: 12, weight: .semibold))
                Text(verbatim: "\(days)").font(LumenFont.text(14, .bold)).monospacedDigit()
            }
            .foregroundStyle(LumenColor.blue)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(days == 1 ? String(localized: "Svit: 1 dag") : String(localized: "Svit: \(days) dagar i rad"))
        }
    }
}
