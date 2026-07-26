import SwiftUI
import AVFoundation

/// One surah: Arabic text, an English translation per ayah, and a tap-to-play recitation (Mishary
/// Alafasy). Deliberately left at the default `AVAudioSession` category (respects the silent switch,
/// unlike the athan) — a Quran recitation isn't a time-sensitive alert the way a call to prayer is.
struct SurahReaderView: View {
    let surahNumber: Int

    @State private var detail: SurahDetail?
    @State private var errorMessage: String?
    @State private var player: AVPlayer?
    @State private var playingAyahID: Int?

    var body: some View {
        Group {
            if let detail {
                reader(detail)
            } else if let errorMessage {
                retryState(errorMessage)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(detail?.englishName ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .task(id: surahNumber) { await load() }
        .onDisappear { stop() }
    }

    private func reader(_ detail: SurahDetail) -> some View {
        List {
            Section {
                VStack(spacing: 4) {
                    Text(detail.arabicName)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .environment(\.layoutDirection, .rightToLeft)
                    Text(detail.englishNameTranslation)
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            ForEach(detail.ayahs) { ayah in
                Button {
                    toggle(ayah)
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        HStack(alignment: .top) {
                            Image(systemName: playingAyahID == ayah.id ? "pause.circle.fill" : "play.circle")
                                .foregroundStyle(NiyyahColor.accent)
                            Spacer(minLength: Spacing.xs)
                            Text("\(ayah.id)")
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textTertiary)
                        }
                        Text(ayah.arabic)
                            .font(.system(size: 21, weight: .medium))
                            .foregroundStyle(NiyyahColor.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)
                        Text(ayah.translation)
                            .font(NiyyahFont.callout)
                            .foregroundStyle(NiyyahColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .buttonStyle(.plain)
                .listRowBackground(NiyyahColor.surface)
            }
        }
        .scrollContentBackground(.hidden)
    }

    private func retryState(_ message: String) -> some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "wifi.slash").font(.system(size: 32)).foregroundStyle(NiyyahColor.textTertiary)
            Text(message).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary).multilineTextAlignment(.center)
            Button("Try again") { Task { await load() } }
                .buttonStyle(SecondaryButtonStyle())
        }
        .padding(Spacing.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func load() async {
        errorMessage = nil
        do {
            detail = try await QuranService.shared.surahDetail(number: surahNumber)
        } catch {
            errorMessage = String(localized: "Couldn't load this surah. Check your connection and try again.")
        }
    }

    private func toggle(_ ayah: AyahDisplay) {
        if playingAyahID == ayah.id {
            stop()
            return
        }
        guard let url = ayah.audioURL else { return }
        stop()
        let newPlayer = AVPlayer(url: url)
        player = newPlayer
        playingAyahID = ayah.id
        newPlayer.play()
        // Reset the play/pause icon once the recitation ends. A `.task` tied to the view's lifecycle
        // (rather than a NotificationCenter closure capturing @State directly) keeps this on the
        // structured-concurrency side of Swift 6's isolation checking.
        Task {
            for await _ in NotificationCenter.default.notifications(named: .AVPlayerItemDidPlayToEndTime, object: newPlayer.currentItem) {
                if playingAyahID == ayah.id { playingAyahID = nil }
                break
            }
        }
    }

    private func stop() {
        player?.pause()
        player = nil
        playingAyahID = nil
    }
}

#Preview {
    NavigationStack { SurahReaderView(surahNumber: 1) }
}
