import Foundation
import Combine
import SwiftUI

final class TeleprompterViewModel: ObservableObject {
    static let fontSizeRange: ClosedRange<CGFloat> = 20...120
    static let speedRange: ClosedRange<Double> = 0.5...5.0
    static let wordsPerLineRange: ClosedRange<Int> = 3...15

    @Published var scriptWords: [String] = []
    @Published var currentWordIndex: Int = 0
    @Published var isPlaying: Bool = false
    @Published var isPausedBySilence: Bool = false
    @Published var fontSize: CGFloat = 48
    @Published var scrollSpeed: Double = 1.5
    @Published var wordsPerLine: Int = 6
    @Published var isAutoScrolling: Bool = false
    @Published var isFloatingWindow: Bool = false
    @Published var isAuthorized: Bool = false

    private var autoScrollTimer: Timer?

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
        if isAutoScrolling { startAutoScroll() }
    }

    func pause() {
        isPlaying = false
        speechService.stopListening()
        stopAutoScroll()
    }

    func reset() {
        pause()
        currentWordIndex = 0
        recognizedWordCount = 0
        isPausedBySilence = false
    }

    func jumpToWord(at index: Int) {
        guard index >= 0, index < scriptWords.count else { return }
        // Reset speech recognition so matching resumes from new position
        recognizedWordCount = 0
        if isPlaying {
            speechService.stopListening()
            try? speechService.startListening()
            if isAutoScrolling { startAutoScroll() }
        }
        withAnimation(.easeInOut(duration: 0.3)) {
            currentWordIndex = index
        }
    }

    func restartAutoScrollIfNeeded() {
        if isAutoScrolling && isPlaying {
            startAutoScroll()
        }
    }

    func toggleAutoScroll() {
        isAutoScrolling.toggle()
        if isAutoScrolling && isPlaying {
            startAutoScroll()
        } else {
            stopAutoScroll()
        }
    }

    private func startAutoScroll() {
        stopAutoScroll()
        let interval = 1.0 / scrollSpeed
        autoScrollTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self, self.isPlaying, self.currentWordIndex < self.scriptWords.count else {
                self?.stopAutoScroll()
                return
            }
            DispatchQueue.main.async {
                if !self.isPausedBySilence {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        self.currentWordIndex += 1
                    }
                }
            }
        }
    }

    private func stopAutoScroll() {
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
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

            let searchRange = currentWordIndex..<min(currentWordIndex + 5, normalizedScriptWords.count)
            for i in searchRange {
                if wordsMatch(normalizedRecognized, normalizedScriptWords[i]) {
                    // Speech match takes priority — restart auto-scroll from new position
                    if isAutoScrolling { startAutoScroll() }
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentWordIndex = i + 1
                    }
                    break
                }
            }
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
