import SwiftUI

struct ContentView: View {
    @EnvironmentObject var scriptManager: ScriptManager
    @EnvironmentObject var viewModel: TeleprompterViewModel
    @State private var showEditor = false

    var body: some View {
        Group {
            if viewModel.isFloatingWindow {
                // Floating mode: teleprompter only, no sidebar
                floatingContent
            } else {
                // Normal mode: sidebar + detail
                NavigationView {
                    ScriptListSidebar(showEditor: $showEditor)

                    detailContent
                }
            }
        }
        .frame(minWidth: viewModel.isFloatingWindow ? 400 : 700, minHeight: viewModel.isFloatingWindow ? 300 : 500)
        .onReceive(NotificationCenter.default.publisher(for: .toggleFloatingWindow)) { _ in
            toggleFloatingWindow()
        }
        .background(KeyboardShortcutHandler())
        .background(WindowConfigurator())
    }

    @ViewBuilder
    private var detailContent: some View {
        if let script = scriptManager.selectedScript {
            if showEditor {
                ScriptEditorView(script: script, showEditor: $showEditor)
            } else {
                TeleprompterView()
                    .task(id: script.id) {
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

    @ViewBuilder
    private var floatingContent: some View {
        if let script = scriptManager.selectedScript {
            TeleprompterView()
                .task(id: script.id) {
                    viewModel.loadScript(script.content)
                }
        } else {
            VStack(spacing: 16) {
                Image(systemName: "text.alignleft")
                    .font(.system(size: 48))
                    .foregroundColor(.secondary)
                Text("No hay guion seleccionado")
                    .font(.title3)
                    .foregroundColor(.secondary)
                Text("Pulsa F para salir del modo flotante")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black)
        }
    }

    private func toggleFloatingWindow() {
        viewModel.isFloatingWindow.toggle()
        guard let window = NSApp.keyWindow ?? NSApp.mainWindow else { return }
        if viewModel.isFloatingWindow {
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            window.isOpaque = false
            window.backgroundColor = .black
            window.titlebarAppearsTransparent = true
        } else {
            window.level = .normal
            window.collectionBehavior = []
            window.titlebarAppearsTransparent = false
        }
    }
}

extension Notification.Name {
    static let toggleFloatingWindow = Notification.Name("toggleFloatingWindow")
    static let teleprompterToggle = Notification.Name("teleprompterToggle")
    static let teleprompterReset = Notification.Name("teleprompterReset")
    static let teleprompterFontUp = Notification.Name("teleprompterFontUp")
    static let teleprompterFontDown = Notification.Name("teleprompterFontDown")
    static let teleprompterAutoScroll = Notification.Name("teleprompterAutoScroll")
}

struct KeyboardShortcutHandler: NSViewRepresentable {
    func makeNSView(context: Context) -> KeyCaptureView {
        KeyCaptureView()
    }

    func updateNSView(_ nsView: KeyCaptureView, context: Context) {}
}

class KeyCaptureView: NSView {
    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        if let firstResponder = window?.firstResponder, firstResponder is NSTextView {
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
        case 0: // A
            NotificationCenter.default.post(name: .teleprompterAutoScroll, object: nil)
        case 3: // F
            NotificationCenter.default.post(name: .toggleFloatingWindow, object: nil)
        default:
            super.keyDown(with: event)
        }
    }
}

struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                window.titlebarAppearsTransparent = true
                window.backgroundColor = .black
                window.title = ""
                window.titleVisibility = .hidden
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
