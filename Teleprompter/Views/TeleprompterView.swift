import SwiftUI

struct TeleprompterView: View {
    @EnvironmentObject var viewModel: TeleprompterViewModel
    @EnvironmentObject var scriptManager: ScriptManager

    private var scriptName: String {
        scriptManager.selectedScript?.name ?? "Sin guion"
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            GeometryReader { geo in
                // Red line at 40% from top — current word sits just above it
                let lineRatio: CGFloat = 0.4
                let lineY = geo.size.height * lineRatio

                ZStack {
                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            Spacer()
                                .frame(height: lineY)

                            ScriptTextFlow(
                                words: viewModel.scriptWords,
                                fontSize: viewModel.fontSize,
                                currentIndex: viewModel.currentWordIndex,
                                chunkSize: viewModel.wordsPerLine,
                                lineBreaks: viewModel.lineBreaks,
                                paragraphBreaks: viewModel.paragraphBreaks,
                                onWordDoubleTapped: { index in
                                    viewModel.jumpToWord(at: index)
                                }
                            )
                            .padding(.horizontal, 40)

                            Spacer()
                                .frame(height: geo.size.height * (1 - lineRatio))
                        }
                        .onChange(of: viewModel.currentWordIndex) { newIndex in
                            withAnimation(.easeInOut(duration: 0.4)) {
                                // Place the word at lineRatio of the viewport height
                                // so it sits right above the red line
                                proxy.scrollTo(
                                    "word_\(max(0, newIndex))",
                                    anchor: UnitPoint(x: 0.5, y: lineRatio)
                                )
                            }
                        }
                    }

                    Rectangle()
                        .fill(Color.red.opacity(0.4))
                        .frame(height: 2)
                        .position(x: geo.size.width / 2, y: lineY)
                }
            }
        }
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .navigation) {
                HStack(spacing: 8) {
                    Button(action: {
                        NotificationCenter.default.post(name: .toggleSidebar, object: nil)
                    }) {
                        Image(systemName: "sidebar.left")
                    }
                    .help("Sidebar (S)")

                    Text(scriptName)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                }
            }
            ToolbarItemGroup(placement: .primaryAction) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(viewModel.statusInfo.color)
                        .frame(width: 8, height: 8)
                    Text(viewModel.statusInfo.text)
                        .font(.system(size: 10))
                        .foregroundColor(.gray)

                    Divider().frame(height: 14)

                    Button(action: { viewModel.togglePlayPause() }) {
                        Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                    }
                    .help("Play/Pausa (Espacio)")

                    Button(action: { viewModel.reset() }) {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .help("Reiniciar (R)")

                    Divider().frame(height: 14)

                    Button(action: { viewModel.toggleAutoScroll() }) {
                        Image(systemName: viewModel.isAutoScrolling ? "scroll.fill" : "scroll")
                    }
                    .help("Auto-scroll (A)")

                    Slider(value: $viewModel.scrollSpeed, in: TeleprompterViewModel.speedRange, step: 0.5)
                        .frame(width: 100)
                        .controlSize(.small)
                        .tint(.white.opacity(0.6))
                        .onChange(of: viewModel.scrollSpeed) { _ in
                            viewModel.restartAutoScrollIfNeeded()
                        }
                        .help("Velocidad")
                    EditableValueField(
                        value: $viewModel.scrollSpeed,
                        range: TeleprompterViewModel.speedRange,
                        format: "%.1f",
                        suffix: "x"
                    )

                    Divider().frame(height: 14)

                    Image(systemName: "textformat.size")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                    Slider(value: $viewModel.fontSize, in: TeleprompterViewModel.fontSizeRange, step: 2)
                        .frame(width: 100)
                        .controlSize(.small)
                        .tint(.white.opacity(0.6))
                        .help("Tamaño de fuente (+/-)")
                    EditableValueField(
                        value: fontSizeBinding,
                        range: Double(TeleprompterViewModel.fontSizeRange.lowerBound)...Double(TeleprompterViewModel.fontSizeRange.upperBound),
                        format: "%.0f"
                    )

                    Divider().frame(height: 14)

                    Image(systemName: "text.word.spacing")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                    Slider(value: wordsPerChunkBinding, in: Double(TeleprompterViewModel.wordsPerLineRange.lowerBound)...Double(TeleprompterViewModel.wordsPerLineRange.upperBound), step: 1)
                        .frame(width: 80)
                        .controlSize(.small)
                        .tint(.white.opacity(0.6))
                        .help("Palabras por bloque")
                    EditableValueField(
                        value: wordsPerChunkBinding,
                        range: Double(TeleprompterViewModel.wordsPerLineRange.lowerBound)...Double(TeleprompterViewModel.wordsPerLineRange.upperBound),
                        format: "%.0f"
                    )

                    Divider().frame(height: 14)

                    Button(action: {
                        NotificationCenter.default.post(name: .toggleFloatingWindow, object: nil)
                    }) {
                        Image(systemName: viewModel.isFloatingWindow ? "pin.slash.fill" : "pin.fill")
                    }
                    .help("Ventana flotante (F)")

                    Text("\(viewModel.currentWordIndex)/\(viewModel.scriptWords.count)")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                }
                .padding(.leading, 8)
                .padding(.trailing, 16)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .teleprompterToggle)) { _ in
            viewModel.togglePlayPause()
        }
        .onReceive(NotificationCenter.default.publisher(for: .teleprompterReset)) { _ in
            viewModel.reset()
        }
        .onReceive(NotificationCenter.default.publisher(for: .teleprompterFontUp)) { _ in
            viewModel.adjustFontSize(by: 4)
        }
        .onReceive(NotificationCenter.default.publisher(for: .teleprompterFontDown)) { _ in
            viewModel.adjustFontSize(by: -4)
        }
        .onReceive(NotificationCenter.default.publisher(for: .teleprompterAutoScroll)) { _ in
            viewModel.toggleAutoScroll()
        }
    }

    private var fontSizeBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.fontSize) },
            set: { viewModel.fontSize = CGFloat($0) }
        )
    }

    private var wordsPerChunkBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.wordsPerLine) },
            set: { viewModel.wordsPerLine = Int($0) }
        )
    }
}

/// Renders words as flowing text grouped into chunks.
/// Each chunk is a concatenated Text for natural wrapping.
/// An invisible anchor view is placed at each word for scroll targeting.
struct ScriptTextFlow: View {
    let words: [String]
    let fontSize: CGFloat
    let currentIndex: Int
    let chunkSize: Int
    var lineBreaks: Set<Int> = []
    var paragraphBreaks: Set<Int> = []
    var onWordDoubleTapped: ((Int) -> Void)?

    private struct Chunk: Hashable {
        let start: Int
        let end: Int
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(chunks, id: \.self) { chunk in
                ZStack(alignment: .topLeading) {
                    if currentIndex >= chunk.start && currentIndex < chunk.end {
                        Color.clear
                            .frame(height: 1)
                            .id("word_\(currentIndex)")
                    }

                    buildChunkText(start: chunk.start, end: chunk.end)
                        .fixedSize(horizontal: false, vertical: true)
                        .overlay(
                            TappableWordsOverlay(
                                words: Array(words[chunk.start..<chunk.end]),
                                startIndex: chunk.start,
                                fontSize: fontSize,
                                onDoubleTap: onWordDoubleTapped
                            )
                        )
                }
                // Extra gap after this chunk if the next chunk starts a paragraph
                let spacingAfter: CGFloat = paragraphBreaks.contains(chunk.end) ? fontSize * 1.2 : fontSize * 0.45
                Spacer().frame(height: spacingAfter)
            }
        }
    }

    private var chunks: [Chunk] {
        guard !words.isEmpty else { return [] }
        var result: [Chunk] = []
        var i = 0
        while i < words.count {
            var end = min(i + chunkSize, words.count)
            // Cut chunk short at line break boundaries
            for j in (i + 1)..<end {
                if lineBreaks.contains(j) {
                    end = j
                    break
                }
            }
            result.append(Chunk(start: i, end: end))
            i = end
        }
        return result
    }

    private func buildChunkText(start: Int, end: Int) -> Text {
        var result = Text("")
        for i in start..<end {
            let separator = i == start ? "" : " "
            let word = Text(separator + words[i])
                .font(.system(size: fontSize, weight: i == currentIndex ? .bold : .medium, design: .rounded))
                .foregroundColor(colorForWord(at: i))
                .underline(i == currentIndex, color: .yellow)
            result = result + word
        }
        return result
    }

    private func colorForWord(at index: Int) -> Color {
        if index < currentIndex {
            return .gray.opacity(0.4)
        } else if index == currentIndex {
            return .yellow
        } else {
            return .white
        }
    }
}

/// Invisible overlay that detects double-taps on individual words using NSView hit-testing.
struct TappableWordsOverlay: NSViewRepresentable {
    let words: [String]
    let startIndex: Int
    let fontSize: CGFloat
    var onDoubleTap: ((Int) -> Void)?

    func makeNSView(context: Context) -> TappableWordsNSView {
        let view = TappableWordsNSView()
        view.words = words
        view.startIndex = startIndex
        view.fontSize = fontSize
        view.onDoubleTap = onDoubleTap
        return view
    }

    func updateNSView(_ nsView: TappableWordsNSView, context: Context) {
        nsView.words = words
        nsView.startIndex = startIndex
        nsView.fontSize = fontSize
        nsView.onDoubleTap = onDoubleTap
    }
}

class TappableWordsNSView: NSView {
    var words: [String] = []
    var startIndex: Int = 0
    var fontSize: CGFloat = 48
    var onDoubleTap: ((Int) -> Void)?

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            let location = convert(event.locationInWindow, from: nil)
            if let wordIndex = wordAt(point: location) {
                onDoubleTap?(wordIndex)
                return
            }
        }
        super.mouseDown(with: event)
    }

    /// Approximate which word was clicked by measuring text widths.
    private func wordAt(point: NSPoint) -> Int? {
        let font = NSFont.systemFont(ofSize: fontSize, weight: .medium)
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        var x: CGFloat = 0
        let lineHeight = font.ascender - font.descender + font.leading
        // Flip y coordinate (NSView is bottom-up, but layout is top-down)
        let flippedY = bounds.height - point.y
        let row = Int(flippedY / lineHeight)

        // Simple single-line approximation: measure cumulative word widths
        // This works well for chunks that fit on one line
        var cumulativeWidths: [(index: Int, start: CGFloat, end: CGFloat)] = []
        for (i, word) in words.enumerated() {
            let prefix = i == 0 ? "" : " "
            let text = prefix + word
            let width = (text as NSString).size(withAttributes: attrs).width
            cumulativeWidths.append((startIndex + i, x, x + width))
            x += width
        }

        // If text wraps, estimate row from y position
        let lineWidth = bounds.width
        guard lineWidth > 0 else { return nil }

        // Re-calculate with wrapping
        var currentX: CGFloat = 0
        var currentRow = 0
        var wordRects: [(index: Int, row: Int, start: CGFloat, end: CGFloat)] = []

        for (i, word) in words.enumerated() {
            let prefix = i == 0 ? "" : " "
            let text = prefix + word
            let width = (text as NSString).size(withAttributes: attrs).width

            if currentX + width > lineWidth && i > 0 {
                currentRow += 1
                currentX = 0
                // Re-measure without leading space for wrapped word
                let wrappedWidth = (word as NSString).size(withAttributes: attrs).width
                wordRects.append((startIndex + i, currentRow, 0, wrappedWidth))
                currentX = wrappedWidth
            } else {
                wordRects.append((startIndex + i, currentRow, currentX, currentX + width))
                currentX += width
            }
        }

        // Find word at clicked position
        for rect in wordRects {
            if rect.row == row && point.x >= rect.start && point.x <= rect.end {
                return rect.index
            }
        }

        // Fallback: find closest word on the same row
        let sameRow = wordRects.filter { $0.row == row }
        return sameRow.min(by: {
            let midA = ($0.start + $0.end) / 2
            let midB = ($1.start + $1.end) / 2
            return abs(midA - point.x) < abs(midB - point.x)
        })?.index
    }
}

/// Small clickable/editable numeric field for toolbar values.
struct EditableValueField: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var format: String = "%.0f"
    var suffix: String = ""

    @State private var isEditing = false
    @State private var editText = ""

    var body: some View {
        if isEditing {
            TextField("", text: $editText, onCommit: {
                if let num = Double(editText.replacingOccurrences(of: suffix, with: "")) {
                    value = min(range.upperBound, max(range.lowerBound, num))
                }
                isEditing = false
            })
            .textFieldStyle(.plain)
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .frame(width: 36)
            .multilineTextAlignment(.center)
            .onExitCommand { isEditing = false }
        } else {
            Text(String(format: format, value) + suffix)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.gray)
                .frame(minWidth: 24)
                .onTapGesture {
                    editText = String(format: format, value)
                    isEditing = true
                }
                .help("Clic para editar")
        }
    }
}
