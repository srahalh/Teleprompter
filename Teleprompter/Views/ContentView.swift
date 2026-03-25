import SwiftUI

struct ContentView: View {
    @EnvironmentObject var scriptManager: ScriptManager
    @EnvironmentObject var viewModel: TeleprompterViewModel
    @State private var showEditor = false

    var body: some View {
        NavigationView {
            ScriptListSidebar(showEditor: $showEditor)

            if let script = scriptManager.selectedScript {
                if showEditor {
                    ScriptEditorView(script: script, showEditor: $showEditor)
                } else {
                    TeleprompterView()
                        .onAppear {
                            viewModel.loadScript(script.content)
                        }
                        .onChange(of: script.id) { _ in
                            viewModel.loadScript(script.content)
                        }
                }
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "text.alignleft")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary)
                    Text("Selecciona o crea un guion")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black)
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .onReceive(NotificationCenter.default.publisher(for: .toggleFloatingWindow)) { _ in
            toggleFloatingWindow()
        }
        .background(KeyboardShortcutHandler())
    }

    private func toggleFloatingWindow() {
        viewModel.isFloatingWindow.toggle()
        guard let window = NSApplication.shared.windows.first else { return }
        if viewModel.isFloatingWindow {
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        } else {
            window.level = .normal
            window.collectionBehavior = []
        }
    }
}

extension Notification.Name {
    static let toggleFloatingWindow = Notification.Name("toggleFloatingWindow")
}

struct KeyboardShortcutHandler: NSViewRepresentable {
    func makeNSView(context: Context) -> KeyCaptureView {
        let view = KeyCaptureView()
        DispatchQueue.main.async {
            view.window?.makeFirstResponder(view)
        }
        return view
    }

    func updateNSView(_ nsView: KeyCaptureView, context: Context) {}
}

class KeyCaptureView: NSView {
    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        // Don't capture when editing text
        if let firstResponder = window?.firstResponder,
           firstResponder is NSTextView {
            super.keyDown(with: event)
            return
        }

        switch event.keyCode {
        case 49: // Space
            NotificationCenter.default.post(name: .teleprompterToggle, object: nil)
        case 15: // R
            NotificationCenter.default.post(name: .teleprompterReset, object: nil)
        case 24: // +
            NotificationCenter.default.post(name: .teleprompterFontUp, object: nil)
        case 27: // -
            NotificationCenter.default.post(name: .teleprompterFontDown, object: nil)
        case 3: // F
            NotificationCenter.default.post(name: .toggleFloatingWindow, object: nil)
        default:
            super.keyDown(with: event)
        }
    }
}

extension Notification.Name {
    static let teleprompterToggle = Notification.Name("teleprompterToggle")
    static let teleprompterReset = Notification.Name("teleprompterReset")
    static let teleprompterFontUp = Notification.Name("teleprompterFontUp")
    static let teleprompterFontDown = Notification.Name("teleprompterFontDown")
}
