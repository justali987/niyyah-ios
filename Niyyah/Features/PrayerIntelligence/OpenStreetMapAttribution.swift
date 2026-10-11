import SwiftUI

/// The credit OpenStreetMap's licence asks for wherever its data is shown.
///
/// Nearby places come from OpenStreetMap, which is licensed under the Open Database Licence and
/// asks to be credited as "© OpenStreetMap contributors" with a way to reach the licence terms. The
/// older prayer-space finder already carries a credit; this is the same one for Prayer Assistant and
/// Today, shown with any result that came from the data.
struct OpenStreetMapAttribution: View {

    nonisolated static let copyrightURL = URL(string: "https://www.openstreetmap.org/copyright")!

    var body: some View {
        Link(destination: Self.copyrightURL) {
            Text("Map data © OpenStreetMap contributors")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
                .underline()
        }
        .accessibilityHint("Opens the OpenStreetMap copyright page")
    }
}
