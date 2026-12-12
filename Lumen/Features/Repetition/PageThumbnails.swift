import ImageIO
import UIKit

/// D313 (Deangelo 2026-12-12, "kontrollera att det inte hackar"): the small pictures of the pages in Nytt prov.
/// A page is a JPEG of up to 1 600 px (`ExamMaterials.jpeg`), and the row drew each one with `UIImage(data:)` in the
/// view's body: a new picture, read in full size, for every page every time the form was drawn again (each letter in
/// the name, each choice). Here a page is read once, straight to the small size, and kept until the page is removed.
/// Not observed: making a picture must not draw the form again.
@MainActor
final class PageThumbnails {
    /// The frame is 64 × 84 points and fills (`scaledToFill`): 252 pixels high at 3 pixels a point. Twice that on
    /// the longest side fills the frame for a page lying down too (up to 2:1), at about a tenth of the page's pixels.
    nonisolated static let longestSide: CGFloat = 504

    private var images: [Data: UIImage] = [:]

    var count: Int { images.count }

    func image(for page: Data) -> UIImage? {
        if let image = images[page] { return image }
        guard let image = Self.small(page) else { return nil }
        images[page] = image
        return image
    }

    func forget(_ page: Data) {
        images[page] = nil
    }

    /// ImageIO reads a JPEG directly at a smaller size, so the whole page is never held in memory.
    nonisolated static func small(_ page: Data) -> UIImage? {
        guard !page.isEmpty,
              let source = CGImageSourceCreateWithData(page as CFData, [kCGImageSourceShouldCache: false] as CFDictionary)
        else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}
