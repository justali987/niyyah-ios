import AVFoundation
import Lottie
import SwiftUI

/// The illustrated circle at the centre of a scene step: a looping Lottie animation when the step
/// bundles one, the SF Symbol otherwise.
///
/// The symbol is never *replaced*, only upgraded: it renders as the placeholder while the animation
/// loads, stays if loading fails (a corrupt or missing file must degrade to exactly what shipped
/// before Lottie existed, not to a blank circle), and is used outright when the user has Reduce
/// Motion on — a permanently looping animation is precisely what that setting asks not to see.
struct ClipStepIllustration: View {
    let step: ClipStep
    let fallbackSymbol: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(NiyyahColor.emeraldSoft)
                .frame(width: 220, height: 220)

            if let name = step.lottie, !reduceMotion {
                LottieView {
                    try await DotLottieFile.named(name)
                } placeholder: {
                    symbolView
                }
                .playing(loopMode: .loop)
                .frame(width: 200, height: 200)
                .clipShape(Circle())
            } else {
                symbolView
            }
        }
    }

    private var symbolView: some View {
        Image(systemName: step.symbol.isEmpty ? fallbackSymbol : step.symbol)
            .font(.system(size: 96, weight: .light))
            .foregroundStyle(NiyyahColor.emerald)
            .symbolRenderingMode(.hierarchical)
            .contentTransition(.opacity)
    }
}

// MARK: - Remote video

/// A plain `AVPlayerLayer` surface — deliberately not `VideoPlayer`/`AVPlayerViewController`,
/// because those bring the system transport bar (a scrubber) and the kids' player rule is that
/// there is nothing to drag. All control stays with `ClipPlayerView`'s own three buttons.
struct ClipVideoSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerLayerHostView {
        let view = PlayerLayerHostView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ uiView: PlayerLayerHostView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
    }

    final class PlayerLayerHostView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
