import SwiftUI

/// Kelly Ke110 §2 (D334, 1.1): the readable column. On a wide screen (an iPad, upright or on its side) everything
/// lies in a column of at most 672 points in the middle, and the background goes out to the edges. The rule reads
/// the width alone: narrower than the column and its gutters (an iPhone, a shared screen, a narrow window) the
/// screen is as it was. No screen has numbers of its own; they are all here.
enum ReadableColumn {
    /// The system's readable width at the standard text size. It grows with the text (`@ScaledMetric`).
    static let width: CGFloat = 672
    /// The least air beside the column.
    static let gutter: CGFloat = 20
    /// The main button at the bottom follows the column but is never wider than this.
    static let mainButton: CGFloat = 440
    /// Ke110 §2.3: a flip card is at most this wide, in the middle.
    static let card: CGFloat = 560

    /// The margin on each side that leaves `column` in the middle of `width`. Nil: no column, the screen as it is.
    static func margin(in width: CGFloat, column: CGFloat = ReadableColumn.width) -> CGFloat? {
        guard width > column + 2 * gutter else { return nil }
        return (width - column) / 2
    }
}

/// For a list, a form or a scroll view: the rows lie in the column, and the view itself still scrolls from edge to
/// edge.
private struct ReadableColumnMargins: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var column = ReadableColumn.width
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .contentMargins(.horizontal, ReadableColumn.margin(in: width, column: column), for: .scrollContent)
    }
}

/// For content that does not scroll (a player, a text): at most the column wide, in the middle.
private struct ReadableColumnWidth: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var column = ReadableColumn.width
    let alignment: Alignment

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: column, alignment: alignment)
            .frame(maxWidth: .infinity)
    }
}

/// Says whether the view is wide enough to have the column, for a screen that moves something of its own into it
/// (the big title, which the navigation bar would keep at the edge of the window).
private struct ReadableColumnReader: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var column = ReadableColumn.width
    @Binding var hasColumn: Bool

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
            hasColumn = ReadableColumn.margin(in: width, column: column) != nil
        }
    }
}

extension View {
    /// True in `hasColumn` while the view is wide enough for the readable column.
    func readsReadableColumn(_ hasColumn: Binding<Bool>) -> some View { modifier(ReadableColumnReader(hasColumn: hasColumn)) }

    /// A list, a form or a scroll view whose content lies in the readable column on a wide screen.
    func readableColumn() -> some View { modifier(ReadableColumnMargins()) }

    /// Content that does not scroll, at most the readable column wide and in the middle.
    func readableWidth(alignment: Alignment = .center) -> some View { modifier(ReadableColumnWidth(alignment: alignment)) }

    /// The main button at the bottom: at most 440 points wide, in the middle.
    func mainButtonWidth() -> some View {
        frame(maxWidth: ReadableColumn.mainButton).frame(maxWidth: .infinity)
    }
}
