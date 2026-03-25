import SwiftUI

struct TeleprompterView: View {
    @EnvironmentObject var viewModel: TeleprompterViewModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Status bar
                HStack {
                    // Mic indicator
                    Circle()
                        .fill(micColor)
                        .frame(width: 12, height: 12)
                    Text(statusText)
                        .font(.caption)
                        .foregroundColor(.gray)

                    Spacer()

                    if viewModel.isFloatingWindow {
                        Image(systemName: "pin.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }

                    Text("\(viewModel.currentWordIndex)/\(viewModel.scriptWords.count)")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 8)

                // Teleprompter display
                GeometryReader { geo in
                    ZStack {
                        ScrollViewReader { proxy in
                            ScrollView(.vertical, showsIndicators: false) {
                                // Top spacer to center first words
                                Spacer()
                                    .frame(height: geo.size.height / 2)

                                wordFlowView
                                    .padding(.horizontal, 40)

                                // Bottom spacer
                                Spacer()
                                    .frame(height: geo.size.height / 2)
                            }
                            .onChange(of: viewModel.currentWordIndex) { newIndex in
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    proxy.scrollTo(wordID(for: max(0, newIndex - 1)), anchor: .center)
                                }
                            }
                        }

                        // Reading line - fixed horizontal indicator
                        Rectangle()
                            .fill(Color.red.opacity(0.3))
                            .frame(height: 2)
                            .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }
                }

                // Controls bar
                ControlsView()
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
    }

    private var wordFlowView: some View {
        WrappingHStack(words: viewModel.scriptWords, fontSize: viewModel.fontSize, currentIndex: viewModel.currentWordIndex)
    }

    private func wordID(for index: Int) -> String {
        "word_\(index)"
    }

    private var micColor: Color {
        if !viewModel.isPlaying { return .gray }
        if viewModel.isPausedBySilence { return .yellow }
        if viewModel.speechService.isListening { return .green }
        return .red
    }

    private var statusText: String {
        if !viewModel.isPlaying { return "Detenido" }
        if viewModel.isPausedBySilence { return "Silencio detectado" }
        if viewModel.speechService.isListening { return "Escuchando..." }
        return "Iniciando..."
    }
}

struct WrappingHStack: View {
    let words: [String]
    let fontSize: CGFloat
    let currentIndex: Int

    var body: some View {
        VStack(alignment: .leading, spacing: fontSize * 0.3) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                Text(word + " ")
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundColor(colorForWord(at: index))
                    .background(index == currentIndex ? Color.yellow.opacity(0.3).cornerRadius(4) : nil)
                    .id("word_\(index)")
            }
        }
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
