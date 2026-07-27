import AVFoundation
import Foundation

/// Reads a clip's captions aloud using the on-device speech synthesiser.
///
/// ## Why synthesis, and why only the caption
/// Synthesis is here because it costs nothing, needs no network and adds nothing to the app
/// download — the same reasons the clips themselves are rendered rather than streamed. A child who
/// can't read yet still gets a narrated clip.
///
/// It speaks **only the English caption, never the Arabic line**. A text-to-speech voice
/// mispronouncing a phrase like `بِسْمِ اللَّٰهِ` is not a rough edge to polish later; it's the kind of
/// thing that makes a parent delete the app. Arabic is shown on screen to be read by a person, and
/// the synthesiser is never handed it. When real voiceover is recorded, that's what carries the
/// Arabic — not this.
///
/// The audio session category is deliberately left alone. `AthanPlayer` owns the session; a kids'
/// caption reader has no business reconfiguring it out from under the adhan.
@MainActor
final class ClipNarrator {
    private let synthesizer = AVSpeechSynthesizer()

    /// Speaks `text`, cutting off anything already in progress so captions can't stack up when a
    /// step advances early.
    func speak(_ text: String, locale: Locale) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: locale.identifier)
            ?? AVSpeechSynthesisVoice(language: "en-US")
        // A little under the default: these are explanations for children, not announcements.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        utterance.pitchMultiplier = 1.05
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}
