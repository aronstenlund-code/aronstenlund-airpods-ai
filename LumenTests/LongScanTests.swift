import Foundation
import Testing
import UIKit
@testable import Lumen

/// Point 84 (Toby 2027-01-01): a scan of 42 pages (`AppTests/E2E/Notes/t83-manga.pdf`, pictures only) gave nothing in
/// the Simulator, in Säg or in Nytt prov. The pages must come, fast enough, and without all forty being in memory as
/// pictures at once: a phone ends an app that takes too much.
@Suite(.serialized) struct LongScanTests {
    private var scan: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("AppTests/E2E/Notes/t83-manga.pdf")
    }

    /// What the process takes now, in MB (the number iOS goes by).
    private nonisolated static func footprint() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : 0
    }

    @Test(.timeLimit(.minutes(5))) func aScanOfFortyTwoPagesGivesItsFirstForty() async throws {
        let before = Self.footprint()
        let sampler = Task.detached { () -> Double in
            var peak = 0.0
            while !Task.isCancelled { peak = max(peak, Self.footprint()); try? await Task.sleep(for: .milliseconds(5)) }
            return peak
        }
        let began = ContinuousClock.now
        let read = await SayFile.read(scan)
        let took = ContinuousClock.now - began
        sampler.cancel()
        let grew = await sampler.value - before
        guard case .pages(let pages, let isCut) = read else { Issue.record("a scan gives its pages, not \(read)"); return }
        let size = try #require(UIImage(data: pages[0])?.cgImage)
        print("LONGSCAN pages \(pages.count), \(size.width)x\(size.height) px, \(pages.reduce(0) { $0 + $1.count } / 1024) KB, \(took), +\(Int(grew)) MB at most")
        #expect(pages.count == 40 && isCut)
        #expect(max(size.width, size.height) <= 1_600)
        #expect(grew < 200, "\(Int(grew)) MB")
    }

    /// Apple's reader on the same pages, as in Kolla texten.
    @Test(.timeLimit(.minutes(5))) func theFortyPagesAreReadOnThePhone() async throws {
        guard case .pages(let pages, cut: true) = await SayFile.read(scan) else { Issue.record("a scan gives its pages"); return }
        let began = ContinuousClock.now
        let read = try #require(await NoteScan.read(pages, after: .none, with: VisionNoteReader()))
        print("LONGSCAN read \(read.pages) pages, \(read.text.text.count) characters, \(ContinuousClock.now - began)")
        #expect(read.pages == 40)
        #expect(read.text.text.contains("avdunstar"))
    }
}
