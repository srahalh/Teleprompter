import SwiftUI

struct TeleprompterView: View {
    @EnvironmentObject var viewModel: TeleprompterViewModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Circle()
                        .fill(viewModel.statusInfo.color)
                        .frame(width: 12, height: 12)
                    Text(viewModel.statusInfo.text)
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

                GeometryReader { geo in
                    ZStack {
                        ScrollViewReader { proxy in
                            ScrollView(.vertical, showsIndicators: false) {
                                Spacer()
                                    .frame(height: geo.size.height / 2)

                                ScriptWordFlow(
                                    words: viewModel.scriptWords,
                                    fontSize: viewModel.fontSize,
                                    currentIndex: viewModel.currentWordIndex
                                )
                                .padding(.horizontal, 40)

                                Spacer()
                                    .frame(height: geo.size.height / 2)
                            }
                            .onChange(of: viewModel.currentWordIndex) { newIndex in
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    proxy.scrollTo(ScriptWordFlow.wordID(for: max(0, newIndex - 1)), anchor: .center)
                                }
                            }
                        }

                        Rectangle()
                            .fill(Color.red.opacity(0.3))
                            .frame(height: 2)
                            .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }
                }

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
}

struct ScriptWordFlow: View {
    let words: [String]
    let fontSize: CGFloat
    let currentIndex: Int

    static func wordID(for index: Int) -> String {
        "word_\(index)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: fontSize * 0.3) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                Text(word + " ")
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundColor(colorForWord(at: index))
                    .background(index == currentIndex ? Color.yellow.opacity(0.3).cornerRadius(4) : nil)
                    .id(Self.wordID(for: index))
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
