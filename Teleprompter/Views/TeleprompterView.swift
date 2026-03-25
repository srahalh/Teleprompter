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
                                chunkSize: viewModel.wordsPerLine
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

    var body: some View {
        VStack(alignment: .leading, spacing: fontSize * 0.5) {
            ForEach(chunkIndices, id: \.self) { chunkIndex in
                let start = chunkIndex * chunkSize
                let end = min(start + chunkSize, words.count)

                ZStack(alignment: .topLeading) {
                    // Invisible anchors for each word in this chunk
                    // Only the current word's anchor matters for scrolling
                    if currentIndex >= start && currentIndex < end {
                        Color.clear
                            .frame(height: 1)
                            .id("word_\(currentIndex)")
                    }

                    buildChunkText(start: start, end: end)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var chunkIndices: [Int] {
        guard !words.isEmpty else { return [] }
        let count = (words.count + chunkSize - 1) / chunkSize
        return Array(0..<count)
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
