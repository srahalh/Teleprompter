import Foundation
import Combine
import SwiftUI

final class TeleprompterViewModel: ObservableObject {
    static let fontSizeRange: ClosedRange<CGFloat> = 20...120
    static let speedRange: ClosedRange<Double> = 0.5...5.0
    static let wordsPerLineRange: ClosedRange<Int> = 3...15

    @Published var scriptWords: [String] = []
    @Published var lineBreaks: Set<Int> = []
    @Published var paragraphBreaks: Set<Int> = []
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
    private var isStabilizing: Bool = false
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
        var words: [String] = []
        var breaks: Set<Int> = []
        var paraBreaks: Set<Int> = []
        var pendingParagraph = false

        let lines = content.components(separatedBy: .newlines)
        for line in lines {
            let lineWords = line.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            guard !lineWords.isEmpty else {
                if !words.isEmpty { pendingParagraph = true }
                continue
            }
            if !words.isEmpty {
                breaks.insert(words.count)
                if pendingParagraph {
                    paraBreaks.insert(words.count)
                }
            }
            pendingParagraph = false
            words.append(contentsOf: lineWords)
        }

        scriptWords = words
        lineBreaks = breaks
        paragraphBreaks = paraBreaks
        normalizedScriptWords = words.map(normalize)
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

        speechService.onSessionRestarted = { [weak self] in
            guard let self = self else { return }
            self.recognizedWordCount = 0
            // Ignore first results after restart — the new session needs a moment to stabilize
            self.isStabilizing = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                self.isStabilizing = false
            }
        }
    }

    private func matchWords(_ recognizedWords: [String]) {
        guard isPlaying, !isStabilizing else { return }

        isPausedBySilence = false

        let newWords = Array(recognizedWords.dropFirst(recognizedWordCount))
        guard !newWords.isEmpty else { return }
        recognizedWordCount = recognizedWords.count

        // Only process the last few words of the batch — prevents cascade jumps when
        // a large accumulated batch arrives after a lag or session restart
        let wordsToProcess = Array(newWords.suffix(3))

        for word in wordsToProcess {
            let normalizedRecognized = normalize(word)

            let searchRange = currentWordIndex..<min(currentWordIndex + 8, normalizedScriptWords.count)
            for i in searchRange {
                if wordsMatch(normalizedRecognized, normalizedScriptWords[i]) {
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
