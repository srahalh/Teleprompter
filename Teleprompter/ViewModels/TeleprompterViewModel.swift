import Foundation
import Combine
import SwiftUI

final class TeleprompterViewModel: ObservableObject {
    static let fontSizeRange: ClosedRange<CGFloat> = 20...120

    @Published var scriptWords: [String] = []
    @Published var currentWordIndex: Int = 0
    @Published var isPlaying: Bool = false
    @Published var isPausedBySilence: Bool = false
    @Published var fontSize: CGFloat = 48
    @Published var manualScrollSpeed: Double = 1.0
    @Published var isFloatingWindow: Bool = false
    @Published var isAuthorized: Bool = false

    let speechService = SpeechRecognitionService()

    private var normalizedScriptWords: [String] = []
    private var recognizedWordCount: Int = 0
    private var cancellables = Set<AnyCancellable>()

    var statusInfo: (color: Color, text: String) {
        if !isPlaying { return (.gray, "Detenido") }
        if isPausedBySilence { return (.yellow, "Silencio detectado") }
        if speechService.isListening { return (.green, "Escuchando...") }
        return (.red, "Iniciando...")
    }

    init() {
        setupSpeechCallbacks()
        speechService.requestAuthorization { [weak self] authorized in
            self?.isAuthorized = authorized
        }
    }

    func loadScript(_ content: String) {
        scriptWords = content
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        normalizedScriptWords = scriptWords.map(normalize)
        currentWordIndex = 0
        recognizedWordCount = 0
    }

    func togglePlayPause() {
        if isPlaying { pause() } else { play() }
    }

    func play() {
        guard !scriptWords.isEmpty else { return }
        isPlaying = true
        isPausedBySilence = false
        recognizedWordCount = 0
        try? speechService.startListening()
    }

    func pause() {
        isPlaying = false
        speechService.stopListening()
    }

    func reset() {
        pause()
        currentWordIndex = 0
        recognizedWordCount = 0
        isPausedBySilence = false
    }

    func adjustFontSize(by delta: CGFloat) {
        let newSize = fontSize + delta
        fontSize = max(Self.fontSizeRange.lowerBound, min(Self.fontSizeRange.upperBound, newSize))
    }

    private func setupSpeechCallbacks() {
        speechService.onWordsRecognized = { [weak self] words in
            self?.matchWords(words)
        }

        speechService.onSilenceDetected = { [weak self] in
            guard let self = self, self.isPlaying else { return }
            self.isPausedBySilence = true
        }
    }

    private func matchWords(_ recognizedWords: [String]) {
        guard isPlaying else { return }

        isPausedBySilence = false

        let newWords = Array(recognizedWords.dropFirst(recognizedWordCount))
        guard !newWords.isEmpty else { return }
        recognizedWordCount = recognizedWords.count

        for word in newWords {
            let normalizedRecognized = normalize(word)

            // Lookahead tolerance for speech recognition variations
            let searchRange = currentWordIndex..<min(currentWordIndex + 5, normalizedScriptWords.count)
            for i in searchRange {
                if wordsMatch(normalizedRecognized, normalizedScriptWords[i]) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentWordIndex = i + 1
                    }
                    break
                }
            }
            // No match in lookahead = improvisation — don't advance
        }
    }

    private func normalize(_ word: String) -> String {
        word.lowercased()
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "es"))
            .replacingOccurrences(of: "[^a-z0-9]", with: "", options: .regularExpression)
    }

    private func wordsMatch(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        if a.isEmpty || b.isEmpty { return false }
        if a.count >= 3 && b.count >= 3 {
            return a.hasPrefix(String(b.prefix(3))) || b.hasPrefix(String(a.prefix(3)))
        }
        return false
    }
}
