import SwiftUI

struct ControlsView: View {
    @EnvironmentObject var viewModel: TeleprompterViewModel

    var body: some View {
        HStack(spacing: 20) {
            Button(action: { viewModel.togglePlayPause() }) {
                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .keyboardShortcut(.space, modifiers: [])
            .help("Play/Pausa (Espacio)")

            Button(action: { viewModel.reset() }) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .help("Reiniciar (R)")

            Divider()
                .frame(height: 24)

            Image(systemName: "textformat.size")
                .foregroundColor(.gray)
            Slider(value: $viewModel.fontSize, in: TeleprompterViewModel.fontSizeRange, step: 2)
                .frame(width: 120)
                .help("Tamaño de fuente (+/-)")

            Text("\(Int(viewModel.fontSize))pt")
                .font(.caption)
                .foregroundColor(.gray)
                .frame(width: 40)

            Divider()
                .frame(height: 24)

            Button(action: {
                NotificationCenter.default.post(name: .toggleFloatingWindow, object: nil)
            }) {
                Image(systemName: viewModel.isFloatingWindow ? "pin.slash.fill" : "pin.fill")
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .foregroundColor(viewModel.isFloatingWindow ? .orange : .white)
            .help("Ventana flotante (F)")
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.9))
    }
}
