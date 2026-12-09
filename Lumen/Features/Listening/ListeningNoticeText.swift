import Foundation

/// The release review (D313): the short lines under the answers on Lyssnar, in the app's language. The server's
/// and the system's own words ("Answer service: … (HTTP 503)") go to the log.
enum ListeningNoticeText {
    /// "Rapportera" did not get through.
    static var reportFailed: String { String(localized: "Det gick inte att skicka. Försök igen.") }

    /// The hands-free session ended itself after the silence the user chose (D71).
    static func endedBySilence(minutes: Int) -> String {
        String(localized: "Avslutat efter \(minutes) min tystnad. Mikrofonen är avstängd.")
    }
}
