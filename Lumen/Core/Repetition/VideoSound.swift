import AVFoundation
import CoreTransferable
import UIKit
import UniformTypeIdentifiers

enum VideoSoundError: Error, Equatable, Sendable {
    /// The video has no sound track.
    case noSound
    case failed(String)
}

/// A174 (D280): what came out of a video. Only the sound is kept, and a small first picture for the card.
struct VideoSound: Equatable, Sendable {
    var seconds: Double
    /// The video's first picture as JPEG; nil when it could not be made.
    var poster: Data?
}

/// A174 (D280): takes the sound out of a video, on the phone. The video is never uploaded and never kept: the caller
/// gives a copy and removes it afterwards. Behind a protocol so the tests can put a pretend one in its place.
protocol VideoSoundExtracting: Sendable {
    /// The sound file's extension ("m4a").
    var fileExtension: String { get }
    /// Writes the video's sound to `sound`. `progress` is called with 0…1 while it works.
    func extract(from video: URL, to sound: URL, progress: @escaping @Sendable (Double) -> Void) async throws -> VideoSound
}

/// The real one: AVFoundation's own export of the sound track to AAC in an m4a file. No network, no model.
struct AVVideoSoundExtractor: VideoSoundExtracting {
    let fileExtension = "m4a"
    /// The card's picture is small: at most this many points on its longest side.
    static let posterSide: CGFloat = 640

    func extract(from video: URL, to sound: URL, progress: @escaping @Sendable (Double) -> Void) async throws -> VideoSound {
        let asset = AVURLAsset(url: video)
        let tracks: [AVAssetTrack]
        do {
            tracks = try await asset.loadTracks(withMediaType: .audio)
        } catch {
            throw VideoSoundError.failed(error.localizedDescription)
        }
        guard !tracks.isEmpty else { throw VideoSoundError.noSound }
        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw VideoSoundError.failed("no export session for the sound")
        }
        try? FileManager.default.removeItem(at: sound)
        let states = export.states(updateInterval: 0.2)
        let watching = Task {
            for await state in states {
                if case .exporting(let made) = state { progress(made.fractionCompleted) }
            }
        }
        defer { watching.cancel() }
        do {
            try await export.export(to: sound, as: .m4a)
        } catch {
            throw VideoSoundError.failed(error.localizedDescription)
        }
        let seconds = (try? await AVURLAsset(url: sound).load(.duration).seconds) ?? 0
        guard seconds > 0 else { throw VideoSoundError.noSound }
        return VideoSound(seconds: seconds, poster: await Self.poster(of: asset))
    }

    private static func poster(of asset: AVURLAsset) async -> Data? {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: posterSide, height: posterSide)
        guard let image = try? await generator.image(at: .zero).image else { return nil }
        return UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
    }
}

/// A174: a video chosen in the photo library (`PhotosPicker(matching: .videos)`), as a copy in the app's temporary
/// folder. The picker runs outside the app, so no access to the library is asked for. `SayBandModel.addVideo` removes
/// the copy when the sound has been taken out.
struct PickedVideo: Transferable, Sendable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let kind = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory.appending(path: "picked-\(UUID().uuidString).\(kind)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedVideo(url: copy)
        }
    }
}

#if LUMEN_TESTMODE
/// A174: a pretend video for the Simulator and Toby's tests (`-FakeVideoSound 1`): "taking out the sound" writes
/// three seconds of silence at once, whatever the file is. Only in the test builds (Debug and Beta), never in Release.
struct PretendVideoSound: VideoSoundExtracting {
    static let argument = "FakeVideoSound"
    static let seconds: Double = 3
    let fileExtension = "wav"

    static func isRequested(_ defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: argument)
    }

    func extract(from video: URL, to sound: URL, progress: @escaping @Sendable (Double) -> Void) async throws -> VideoSound {
        progress(0.5)
        do {
            try WAVWriter.write(samples: [Int16](repeating: 0, count: Int(Self.seconds) * 16_000), sampleRate: 16_000, to: sound)
        } catch {
            throw VideoSoundError.failed(String(describing: error))
        }
        progress(1)
        return VideoSound(seconds: Self.seconds, poster: nil)
    }
}
#endif
