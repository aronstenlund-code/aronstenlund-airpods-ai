import Testing
import UIKit
@testable import Lumen

/// D313 (Deangelo 2026-12-12, "kontrollera att det inte hackar"): the small pictures of the pages in Nytt prov were
/// made anew from each page's whole JPEG (up to 1 600 px) every time the form was drawn again, that is at every
/// letter written in the name. Now a page is made small once and kept until it is removed. No network.
@MainActor
@Suite struct D313PageThumbnailTests {
    private func page(_ width: CGFloat, _ height: CGFloat, _ color: UIColor = .systemTeal) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        return ExamMaterials.jpeg(image) ?? Data()
    }

    @Test func aPageIsMadeSmallOnceAndIsTheSamePictureAtTheNextLetter() throws {
        let thumbnails = PageThumbnails()
        let photo = page(1_200, 1_600)
        let first = try #require(thumbnails.image(for: photo))
        #expect(max(first.size.width * first.scale, first.size.height * first.scale) <= PageThumbnails.longestSide)
        #expect(thumbnails.image(for: photo) === first, "the form is drawn again: no new picture is made")
        #expect(thumbnails.count == 1)
    }

    @Test func theSmallPictureStillFillsItsFrameUprightAndLyingDown() throws {
        let thumbnails = PageThumbnails()
        // The frame is 64 × 84 points, at most 3 pixels a point: 192 × 252 pixels to fill.
        for (width, height) in [(1_200, 1_600), (1_600, 1_200), (1_600, 900)] as [(CGFloat, CGFloat)] {
            let small = try #require(thumbnails.image(for: page(width, height, width > height ? .systemOrange : .systemTeal)))
            #expect(small.size.width * small.scale >= 192 && small.size.height * small.scale >= 252)
            #expect(abs(small.size.width / small.size.height - width / height) < 0.02, "the page keeps its shape")
        }
    }

    @Test func aRemovedPageIsForgottenAndTheOthersStay() throws {
        let thumbnails = PageThumbnails()
        let first = page(1_200, 1_600), second = page(1_600, 1_200, .systemOrange)
        let kept = try #require(thumbnails.image(for: second))
        _ = thumbnails.image(for: first)
        #expect(thumbnails.count == 2)
        thumbnails.forget(first)
        #expect(thumbnails.count == 1)
        #expect(thumbnails.image(for: second) === kept)
    }

    @Test func somethingThatIsNotAPictureGivesNothingAndIsNotKept() {
        let thumbnails = PageThumbnails()
        #expect(thumbnails.image(for: Data("inte en bild".utf8)) == nil)
        #expect(thumbnails.image(for: Data()) == nil)
        #expect(thumbnails.count == 0)
    }
}
