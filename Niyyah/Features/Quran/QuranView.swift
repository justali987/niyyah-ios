import SwiftUI

/// The 114-surah list — the only screen in Niyyah that needs a network connection (see
/// `QuranService`'s doc comment). Tapping a surah pushes `SurahReaderView`.
struct QuranView: View {

    /// Width of the Arabic name column in the surah list. See the comment at its use site.
    private static let arabicColumnWidth: CGFloat = 120

    @State private var surahs: [SurahSummary] = []
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        Group {
            if !surahs.isEmpty {
                list
            } else if isLoading {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage {
                retryState(errorMessage)
            }
        }
        .navigationTitle("Quran")
        .navigationBarTitleDisplayMode(.inline)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationDestination(for: Int.self) { number in
            SurahReaderView(surahNumber: number)
        }
        .task { await load() }
    }

    private var list: some View {
        List(surahs) { surah in
            NavigationLink(value: surah.number) {
                HStack(spacing: Spacing.sm) {
                    ZStack {
                        Circle().fill(NiyyahColor.accentSoft).frame(width: 34, height: 34)
                        Text("\(surah.number)")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(NiyyahColor.accent)
                    }
                    // English stays left-to-right inside the mirrored row — the layout flips, the
                    // English does not.
                    //
                    // `maxWidth: .infinity` rather than a `Spacer()` after it. With a spacer, this
                    // block was sized to its own content and pinned against the number, so its
                    // *inner* edge moved with the length of the name: measured on a device, English
                    // titles began anywhere from 188pt to 209pt down the same list. Filling the
                    // available width instead gives every row the same starting edge.
                    //
                    // The `.frame` is written before `.environment` deliberately. Environment flows
                    // down the tree, so a modifier earlier in the chain sits *inside* it — which is
                    // what makes `.leading` here mean the left, as the English reads, rather than
                    // the right, as the mirrored row would otherwise resolve it.
                    VStack(alignment: .leading, spacing: 1) {
                        Text(surah.englishName)
                            .font(NiyyahFont.cardTitle)
                            .foregroundStyle(NiyyahColor.textPrimary)
                            // Pinned to one line so the row's height cannot depend on a name's
                            // length. The widest measured is 109pt in a 145pt column, so this
                            // never bites today — it is here so that it cannot start to.
                            .lineLimit(1)
                            .minimumScaleFactor(0.9)
                        Text("\(surah.englishNameTranslation) · \(surah.numberOfAyahs) ayahs")
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.textSecondary)
                            // **Two lines, always, whether or not the second is used.**
                            //
                            // Measured on a device: this column is about 145pt wide, and the
                            // subtitle wraps whenever the translated name is long. "The Women
                            // · 176 ayahs" needs ~148pt and misses by three; "The Family of
                            // Imraan · 200 ayahs" needs ~208pt and misses by sixty. So roughly
                            // half the rows wrapped and half did not, and the list alternated
                            // between 75.7pt and 96.7pt tall in no order a reader could predict.
                            // That unevenness was the whole of what looked wrong — measured
                            // against the same screenshot, the English edge sat at 196.7pt and
                            // the Arabic at 65.0pt in every single row.
                            //
                            // Sixty points cannot be reclaimed by narrowing the Arabic column, so
                            // the choice was to change the height or the content. Reserving the
                            // space keeps every word: nothing is truncated, nothing is scaled
                            // down to fit, and no row is taller than its neighbour. The cost is
                            // about one and a half surahs of what fits on screen, paid evenly.
                            .lineLimit(2, reservesSpace: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)

                    // A fixed column, because it is what holds the English edge still: the English
                    // block fills whatever is left, so anything variable beside it moves that edge
                    // straight back.
                    //
                    // `.trailing` resolves to the left in this mirrored row, which keeps these names
                    // exactly where they already sit. Measured on a device they begin at 65.0pt in
                    // every single row — this column was never the defect, and `.leading` here would
                    // have "fixed" it by moving it. Aligning Arabic at its reading start is the
                    // stricter convention and would be defensible; it is simply not what is wrong.
                    //
                    // The widest name measured is 96pt; the rest is headroom. A name that still
                    // overruns scales down rather than truncating, because a clipped surah name is
                    // worse than a slightly smaller one.
                    Text(surah.name)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: Self.arabicColumnWidth, alignment: .trailing)
                }
            }
            .listRowBackground(NiyyahColor.surface)
        }
        // The surah list reads right-to-left like the reader it leads into: the number sits on the
        // right where an Arabic reader starts, the disclosure arrow points the way the page turns.
        .environment(\.layoutDirection, .rightToLeft)
        .scrollContentBackground(.hidden)
        .refreshable { await load(force: true) }
    }

    private func retryState(_ message: String) -> some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "wifi.slash").font(.system(size: 32)).foregroundStyle(NiyyahColor.textTertiary)
            Text(message).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary).multilineTextAlignment(.center)
            Button("Try again") { Task { await load(force: true) } }
                .buttonStyle(SecondaryButtonStyle())
        }
        .padding(Spacing.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func load(force: Bool = false) async {
        guard surahs.isEmpty || force else { return }
        isLoading = true
        errorMessage = nil
        do {
            surahs = try await QuranService.shared.surahList()
        } catch {
            errorMessage = String(localized: "Couldn't load the surah list. Check your connection and try again.")
        }
        isLoading = false
    }
}

#Preview {
    NavigationStack { QuranView() }
}
