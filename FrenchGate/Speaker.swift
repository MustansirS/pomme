import AVFoundation
import SwiftUI

/// Reads French aloud with the voice built into the iPhone, so it needs no internet or audio files.
@MainActor @Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()

    private(set) var isSpeaking = false
    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// The best French voice on this iPhone: one downloaded in its Settings, or the standard one.
    private var voice: AVSpeechSynthesisVoice? {
        let better = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "fr-FR" && $0.quality != .default }
        return better.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "fr-FR")
    }

    /// - Parameter wasAsked: a tap is heard even in silent mode; reading automatically respects it.
    func say(_ text: String, wasAsked: Bool = true) {
        synthesizer.stopSpeaking(at: .immediate)
        guard let voice else { return }
        // Music gets quieter for a moment rather than stopping.
        let audio = AVAudioSession.sharedInstance()
        try? audio.setCategory(wasAsked ? .playback : .ambient, options: .duckOthers)
        try? audio.setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func ended() {
        // Starting something new also ends what came before.
        guard !synthesizer.isSpeaking else { return }
        isSpeaking = false
        // The microphone may have taken over in the meantime.
        guard AVAudioSession.sharedInstance().category != .record else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in ended() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in ended() }
    }
}

struct SpeakerButton: View {
    let text: String

    var body: some View {
        Button { Speaker.shared.say(text) } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.action)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Hear it in French")
        .accessibilityValue(text)
        .accessibilityIdentifier("speak")
    }
}
