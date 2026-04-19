import Foundation
import Speech
import AVFoundation
import Combine

final class SpeechRecognitionService: ObservableObject {
    @Published var isListening: Bool = false

    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "es-ES"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    private var silenceTimer: Timer?
    var onSilenceDetected: (() -> Void)?
    var onWordsRecognized: (([String]) -> Void)?

    private let silenceThreshold: TimeInterval = 2.5
    private var shouldBeListening = false

    var onSessionRestarted: (() -> Void)?

    var isAvailable: Bool {
        speechRecognizer?.isAvailable ?? false
    }

    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                completion(status == .authorized)
            }
        }
    }

    func startListening() throws {
        shouldBeListening = true
        try startSession()
    }

    func stopListening() {
        shouldBeListening = false
        stopSession()
    }

    private func startSession() throws {
        stopSession()

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { return }

        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.requiresOnDeviceRecognition = false

        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                let text = result.bestTranscription.formattedString
                let words = text.split(separator: " ").map(String.init)
                DispatchQueue.main.async {
                    self.onWordsRecognized?(words)
                    self.resetSilenceTimer()
                }
            }

            if error != nil || (result?.isFinal ?? false) {
                self.stopSession()
                // Auto-restart when the session ends naturally (session limit ~60s)
                if self.shouldBeListening && error == nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                        guard let self = self, self.shouldBeListening else { return }
                        try? self.startSession()
                        self.onSessionRestarted?()
                    }
                } else if !self.shouldBeListening {
                    DispatchQueue.main.async { self.isListening = false }
                }
            }
        }

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        DispatchQueue.main.async {
            self.isListening = true
        }

        resetSilenceTimer()
    }

    private func stopSession() {
        silenceTimer?.invalidate()
        silenceTimer = nil

        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil

        DispatchQueue.main.async {
            self.isListening = false
        }
    }

    private func resetSilenceTimer() {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: silenceThreshold, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
                self?.onSilenceDetected?()
            }
        }
    }
}
