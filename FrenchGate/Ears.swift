import AVFoundation
import FrenchGateCore
import Speech

/// What was understood: with any French word possible, and with the expected answer as a hint if there was one.
struct Heard: Hashable {
    let freely: String
    let withHint: String
}

/// Turns French speech into text.
@MainActor
protocol Ears: AnyObject {
    /// Listens until the speaker falls silent or `stop` is called. `began` is called once it is really listening.
    /// - Parameter hint: the expected answer, to understand the same recording a second time. It hides mistakes, so only the speaking test uses it.
    func listen(hint: String?, began: () -> Void) async throws -> Heard
    func stop()
}

@MainActor
func makeEars() -> any Ears { MadeUpEars.isWanted ? MadeUpEars() : AppleEars() }

/// Uses the speech recognition built into the iPhone, and only the part that works without sending anything to Apple.
@MainActor
final class AppleEars: Ears {
    struct Problem: LocalizedError {
        let errorDescription: String?
        init(_ text: String) { errorDescription = text }
    }

    private static let mostSeconds = 12.0
    private var isStopped = false

    func stop() { isStopped = true }

    func listen(hint: String?, began: () -> Void) async throws -> Heard {
        isStopped = false
        let recognizer = try await prepare()
        let audio = AVAudioSession.sharedInstance()
        try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audio.setActive(true)
        defer { try? audio.setActive(false, options: .notifyOthersOnDeactivation) }

        let recording = Recording()
        let engine = AVAudioEngine()
        try recording.start(engine)
        let first = Listening(recognizer, hint: nil)
        recording.pass(to: first.request)
        began()
        let start = Date.now
        while !isStopped, !Task.isCancelled, !first.isDone, Date.now.timeIntervalSince(start) < Self.mostSeconds {
            if recording.isOver(lastWord: first.lastChange) { break }
            try? await Task.sleep(for: .milliseconds(100))
        }
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        first.request.endAudio()
        let freely = try await first.text()

        guard let hint, !Task.isCancelled else { return Heard(freely: freely, withHint: "") }
        // The same recording once more, now knowing the answer.
        let second = Listening(recognizer, hint: hint)
        recording.pass(to: second.request)
        second.request.endAudio()
        return Heard(freely: freely, withHint: try await second.text())
    }

    private func prepare() async throws -> SFSpeechRecognizer {
        guard await AVAudioApplication.requestRecordPermission(), await Self.mayRecognize() else {
            throw Problem("French Gate may not use the microphone or speech recognition. You can allow both in the iPhone's Settings, under Apps, French Gate.")
        }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "fr-FR")), recognizer.supportsOnDeviceRecognition else {
            throw Problem("Your iPhone can't understand French by itself yet. In its Settings, under General, Keyboard, turn on Dictation and add French as a dictation language. Give it a few minutes on Wi-Fi, then try again.")
        }
        guard recognizer.isAvailable else { throw Problem("Speech recognition is busy right now. Try again in a moment.") }
        return recognizer
    }

    private nonisolated static func mayRecognize() async -> Bool {
        await withCheckedContinuation { answer in
            SFSpeechRecognizer.requestAuthorization { answer.resume(returning: $0 == .authorized) }
        }
    }
}

/// One go at turning a recording into text.
@MainActor
final class Listening {
    let request = SFSpeechAudioBufferRecognitionRequest()
    private(set) var isDone = false
    /// When the text last changed. `nil` until something is heard.
    private(set) var lastChange: Date?
    private var heard = ""
    private var error: Error?
    private var task: SFSpeechRecognitionTask?

    init(_ recognizer: SFSpeechRecognizer, hint: String?) {
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.addsPunctuation = false
        if let hint { request.contextualStrings = [hint] }
        recognizer.queue = .main
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString, isLast = result?.isFinal == true || error != nil
            MainActor.assumeIsolated { self?.update(text, isLast: isLast, error) }
        }
    }

    private func update(_ text: String?, isLast: Bool, _ error: Error?) {
        guard !isDone else { return }
        if let text, !text.isEmpty, text != heard {
            heard = text
            lastChange = .now
        }
        self.error = error
        isDone = isLast
    }

    /// The final text, once all sound was passed on.
    func text() async throws -> String {
        let start = Date.now
        while !isDone, !Task.isCancelled, Date.now.timeIntervalSince(start) < 6 { try? await Task.sleep(for: .milliseconds(50)) }
        if !isDone { task?.cancel() }
        // 1110 only means that nothing was said.
        if heard.isEmpty, let error = error as NSError?, error.code != 1110 { throw AppleEars.Problem("Your iPhone could not understand this. Try again. (\(error.localizedDescription))") }
        return heard
    }
}

/// Keeps what the microphone hears, to pass it on more than once. It arrives on a thread of its own, hence the lock.
final class Recording: @unchecked Sendable {
    private let lock = NSLock()
    private var buffers: [AVAudioPCMBuffer] = []
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var end = EndOfSpeech()

    func start(_ engine: AVAudioEngine) throws {
        let format = engine.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw AppleEars.Problem("The microphone is not available.") }
        engine.inputNode.installTap(onBus: 0, bufferSize: 2048, format: format) { @Sendable [self] buffer, _ in add(buffer) }
        try engine.start()
    }

    func add(_ buffer: AVAudioPCMBuffer) {
        let level = Self.level(of: buffer)
        lock.withLock {
            if let level { end.hear(level: level, at: Date.now.timeIntervalSinceReferenceDate) }
            buffers.append(buffer)
            request?.append(buffer)
        }
    }

    func isOver(lastWord: Date?) -> Bool {
        lock.withLock { end.isOver(at: Date.now.timeIntervalSinceReferenceDate, lastWord: lastWord?.timeIntervalSinceReferenceDate) }
    }

    /// How loud it is, in decibels.
    private static func level(of buffer: AVAudioPCMBuffer) -> Double? {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return nil }
        let count = Int(buffer.frameLength), stride = buffer.stride
        let power = (0..<count).reduce(0.0) { $0 + Double(samples[$1 * stride] * samples[$1 * stride]) } / Double(count)
        return 10 * log10(max(power, 1e-10))
    }

    /// Passes on everything so far, and what is still to come.
    func pass(to request: SFSpeechAudioBufferRecognitionRequest) {
        lock.withLock {
            buffers.forEach(request.append)
            self.request = request
        }
    }
}

/// For the app tests, which have no microphone: hears every trick, but only when listening freely. Without a hint, it hears a mistake.
@MainActor
final class MadeUpEars: Ears {
    static var isWanted: Bool { UserDefaults.standard.bool(forKey: "madeUpEars") }

    func listen(hint: String?, began: () -> Void) async throws -> Heard {
        guard let hint else { return Heard(freely: "zut 2 fois", withHint: "") }
        return Heard(freely: Spoken.lines.first { $0.expected == hint }?.say.lowercased() ?? "", withHint: hint)
    }
    func stop() {}
}
