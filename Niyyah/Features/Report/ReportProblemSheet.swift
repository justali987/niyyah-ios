import SwiftUI
import UIKit

/// Reports a defect in three taps: open, pick a reason, send.
///
/// No text field anywhere, which is the whole design. A tester handed the job of checking Al-Kahf
/// should not have to describe a diacritic in prose, and the facts that actually identify the defect
/// — which ayah, which typeface, at what size, which codepoints — are ones they could not supply
/// even if they wanted to. `ProblemReport` collects those; the tester only says which *kind* of
/// thing is wrong. They can still type into the draft before sending, and the draft invites a
/// screenshot, but nothing requires it.
///
/// Picking a reason sends immediately rather than enabling a Send button below. One tap less, and
/// there is nothing on this screen a tester could get wrong and need to correct first.
struct ReportProblemSheet: View {

    /// The report's context with `reason` unset — the reason is whichever row is tapped, so the
    /// value passed in here is a placeholder that is always replaced.
    let context: ProblemReport.Context

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    /// Set when no draft could be opened — no address configured yet, or no mail app would take the
    /// URL. Presents the share sheet instead, so the report is never simply lost.
    @State private var toShare: PreparedReport?

    private struct PreparedReport: Identifiable {
        let id = UUID()
        let text: String
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(context.area.reasons) { reason in
                        Button { send(reason) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(reason.label)
                                    .foregroundStyle(NiyyahColor.textPrimary)
                                if let hint = reason.hint {
                                    Text(hint)
                                        .font(NiyyahFont.caption)
                                        .foregroundStyle(NiyyahColor.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("What’s wrong?")
                } footer: {
                    Text("Tap one and a message opens, already filled in. Read it, then send.")
                }

                // Shown rather than described in a privacy policy nobody opens. Rahmah's privacy
                // screen promises no tracking, so a feature that sends anything at all has to say
                // exactly what, in the place where it happens.
                Section {
                    included("Which ayah and surah you were reading", "text.book.closed")
                    included("The typeface, text size and spacing on screen", "textformat.size")
                    included("Your iOS version, iPhone model and the app build", "iphone")
                } header: {
                    Text("What gets sent")
                } footer: {
                    Text("Nothing about you: no location, no prayer history, no name, no account. You see the whole message before it sends, and nothing sends if you cancel it.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(NiyyahColor.canvas)
            .navigationTitle("Report a problem")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(item: $toShare) { prepared in
                ShareReportSheet(text: prepared.text)
            }
        }
    }

    private func included(_ text: LocalizedStringKey, _ symbol: String) -> some View {
        Label {
            Text(text)
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(NiyyahColor.accent)
        }
    }

    /// Builds the report for the chosen reason and opens a draft, falling back to the share sheet.
    ///
    /// Whether a draft can be opened is decided *before* opening one, with `canOpenURL`, rather than
    /// from `openURL`'s completion handler. The completion form would be the more natural fit — it
    /// reports whether the URL was actually accepted — but it is an escaping closure assigning to
    /// `@State`, which is the same Swift 6 isolation trap that `onPreferenceChange` sprang in
    /// `SurahReaderView`. This is synchronous, asks nothing of the concurrency checker, and reaches
    /// the same decision. `mailto:` needs no `LSApplicationQueriesSchemes` entry to be queried.
    ///
    /// Three ways to end up sharing instead, and all three are ordinary rather than errors: no
    /// address is configured yet, the components would not form a URL, or the phone has no mail app.
    private func send(_ reason: ProblemReport.Reason) {
        var chosen = context
        chosen.reason = reason
        let body = ProblemReport.body(chosen)

        guard let address = ReportDestination.address,
              let url = ProblemReport.mailtoURL(
                  address: address,
                  subject: ProblemReport.subject(chosen),
                  body: body
              ),
              UIApplication.shared.canOpenURL(url)
        else {
            toShare = PreparedReport(text: body)
            return
        }

        openURL(url)
        dismiss()
    }
}

/// The fallback: hands the report to whatever the person wants to send it with.
///
/// Its own view because `ShareLink` is a view and the fallback is reached from a callback — there is
/// no way to raise a share sheet imperatively.
private struct ShareReportSheet: View {
    let text: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                Text("Send this however you like")
                    .font(NiyyahFont.cardTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)

                Text("No mail app picked this up. The report is ready — share it by message, or any other way you prefer.")
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                ShareLink(item: text) {
                    Text("Share the report")
                        .font(NiyyahFont.captionStrong)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.sm)
                }
                .buttonStyle(.borderedProminent)

                ScrollView {
                    Text(text)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(NiyyahColor.textTertiary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(Spacing.screenMargin)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(NiyyahColor.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
