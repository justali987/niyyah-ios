import SwiftUI

/// The 114-surah list — the only screen in Niyyah that needs a network connection (see
/// `QuranService`'s doc comment). Tapping a surah pushes `SurahReaderView`.
struct QuranView: View {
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
                    VStack(alignment: .leading, spacing: 1) {
                        Text(surah.englishName)
                            .font(NiyyahFont.cardTitle)
                            .foregroundStyle(NiyyahColor.textPrimary)
                        Text("\(surah.englishNameTranslation) · \(surah.numberOfAyahs) ayahs")
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.textSecondary)
                    }
                    Spacer()
                    Text(surah.name)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .environment(\.layoutDirection, .rightToLeft)
                }
            }
            .listRowBackground(NiyyahColor.surface)
        }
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
