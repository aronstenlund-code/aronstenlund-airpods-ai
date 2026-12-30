import SwiftUI
import UIKit
import VisionKit

/// A79 (Kelly Ke49 "Fota sidor"): the camera stays open for several pages in a row. Apple's document camera finds
/// the page, straightens it and takes the next one; "Spara" gives all of them. Where it is not supported (the
/// Simulator) the single-photo picker stands in.
struct PageScanner: UIViewControllerRepresentable {
    let onPages: ([UIImage]) -> Void
    let onCancel: () -> Void
    /// 1.1 nästa, point 64: the scan failed. The line says what happened and what to do; the camera closes with it
    /// (it closed without a word before).
    let onProblem: (String) -> Void

    static var problemLine: String { String(localized: "Kameran kunde inte fota sidan. Försök igen, eller välj bilder ur bildbiblioteket.") }

    static var isAvailable: Bool { VNDocumentCameraViewController.isSupported }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPages: onPages, onCancel: onCancel, onProblem: onProblem) }

    @MainActor
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onPages: ([UIImage]) -> Void
        let onCancel: () -> Void
        let onProblem: (String) -> Void

        init(onPages: @escaping ([UIImage]) -> Void, onCancel: @escaping () -> Void, onProblem: @escaping (String) -> Void) {
            self.onPages = onPages
            self.onCancel = onCancel
            self.onProblem = onProblem
        }

        func failed(_ message: String) {
            Log.repetition.error("Page scanner: \(message, privacy: .public)")
            onProblem(PageScanner.problemLine)
        }

        // nonisolated + assumeIsolated: right whether or not the SDK marks this delegate as main-actor (iOS calls it on
        // the main thread either way).
        nonisolated func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                                      didFinishWith scan: VNDocumentCameraScan) {
            let pages = (0..<scan.pageCount).map { scan.imageOfPage(at: $0) }
            MainActor.assumeIsolated { onPages(pages) }
        }

        nonisolated func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            MainActor.assumeIsolated { onCancel() }
        }

        nonisolated func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                                      didFailWithError error: any Error) {
            let message = error.localizedDescription
            MainActor.assumeIsolated { failed(message) }
        }
    }
}
