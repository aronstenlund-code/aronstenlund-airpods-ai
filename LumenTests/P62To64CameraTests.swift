import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, points 62 and 64: what the camera's question says about the photo, and what a failed scan says.
@MainActor
@Suite struct P62To64CameraTests {
    private func question(_ language: String) throws -> String {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let data = try Data(contentsOf: URL(fileURLWithPath: path).appendingPathComponent("InfoPlist.strings"))
        let table = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        return try #require(table["NSCameraUsageDescription"] as? String)
    }

    /// Fota in Säg reads the page on the phone (`NoteScan`); Nytt prov sends the photo (`DrillMaterial.pages`).
    @Test func theCameraQuestionSaysBothWays() throws {
        let swedish = try question("sv"), english = try question("en")
        #expect(swedish.contains("I Säg i AirPods läses texten på telefonen, och bilden skickas inte."))
        #expect(swedish.contains("När du gör ett prov skickas bilden en gång till EarMinds server"))
        #expect(swedish.hasSuffix("EarMind sparar den inte."))
        #expect(english.contains("In Say in AirPods the text is read on your phone, and the photo is not sent."))
        #expect(english.contains("When you make a quiz the photo is sent once to EarMind's server"))
        #expect(english.hasSuffix("EarMind does not save it."))
        // The plist's own line, for any other language, is the English one.
        #expect(Bundle.main.infoDictionary?["NSCameraUsageDescription"] as? String == english)
    }

    @Test func aFailedScanSaysWhatToDo() {
        var pages = 0, cancels = 0
        var lines: [String] = []
        let scanner = PageScanner { _ in pages += 1 } onCancel: { cancels += 1 } onProblem: { lines.append($0) }
        scanner.makeCoordinator().failed("the camera stopped")
        #expect(lines == ["Kameran kunde inte fota sidan. Försök igen, eller välj bilder ur bildbiblioteket."])
        #expect(pages == 0 && cancels == 0, "it is not taken for Avbryt")
        #expect(AppLanguage.en.bundle.localizedString(forKey: PageScanner.problemLine, value: "(missing)", table: nil)
                == "The camera couldn't take the photo. Try again, or choose pictures from your photo library.")
    }
}
