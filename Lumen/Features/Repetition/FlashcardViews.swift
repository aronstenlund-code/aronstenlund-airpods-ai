import SwiftUI

/// N6 (D362, Kelly `docs/design/vandkort-ipad.md` §1.2): the way in, the first row on the quiz's screen above the
/// questions: the symbol in an accent box, "Vändkort" and the line under it (Angela Schrute's
/// `FlashcardEntry.subtitle`). It opens the cards (`FlashcardsView`) as a full-screen cover.
struct FlashcardsRow: View {
    let entry: FlashcardEntry
    let open: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                // The largest text: the box squeezed the symbol to a blue square (CI 51313814451); the words carry it.
                if !typeSize.isAccessibilitySize {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.accentColor, in: .rect(cornerRadius: 7, style: .continuous))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Vändkort").foregroundStyle(.primary)
                    Text(verbatim: entry.subtitle)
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
