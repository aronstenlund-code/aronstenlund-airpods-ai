import CoreGraphics
import Testing
@testable import Lumen

/// Kelly Ke110 §2 (D334, 1.1): on a wide screen everything lies in a column of at most 672 points in the middle.
/// The rule reads the width alone, so a narrow window on an iPad looks as an iPhone does.
@Suite struct Ke110ReadableColumnTests {
    @Test func onAWideScreenTheMarginLeavesTheColumnInTheMiddle() {
        #expect(ReadableColumn.margin(in: 820) == 74, "iPad (A16) upright: (820 − 672) / 2")
        #expect(ReadableColumn.margin(in: 1180) == 254, "the same iPad on its side: more air, nothing else")
    }

    @Test func narrowerThanTheColumnAndItsGuttersNothingChanges() {
        for width: CGFloat in [320, 375, 402, 440, 507, 672, 712] {
            #expect(ReadableColumn.margin(in: width) == nil, "\(width) points: as today")
        }
        #expect(ReadableColumn.margin(in: 713) == 20.5, "the first width with a column: its margin is the gutter")
        #expect(ReadableColumn.margin(in: 0) == nil, "before the width is known")
    }

    @Test func theColumnGrowsWithTheTextSize() {
        // `@ScaledMetric` gives the column its width at the reader's text size.
        #expect(ReadableColumn.margin(in: 1180, column: 900) == 140)
        #expect(ReadableColumn.margin(in: 820, column: 900) == nil, "a column wider than the screen: the screen as it is")
    }

    @Test func theMainButtonIsAtMost440Points() {
        #expect(ReadableColumn.mainButton == 440)
        #expect(ReadableColumn.mainButton < ReadableColumn.width)
    }

    // D335: on a wide screen the big title is the list's first row, in the column, and the bar does not say it twice.
    @Test func theBarIsEmptyWhenTheTitleStandsInTheColumn() {
        #expect(DrillText.barTitle("Biologiprovet", inList: false, largeText: false) == "Biologiprovet", "an iPhone: the bar's big title")
        #expect(DrillText.barTitle("Biologiprovet", inList: true, largeText: false) == "", "a wide screen: the row has it")
        #expect(DrillText.barTitle("Biologiprovet", inList: true, largeText: true) == "Biologiprovet", "the largest text keeps the bar's small title")
    }
}
