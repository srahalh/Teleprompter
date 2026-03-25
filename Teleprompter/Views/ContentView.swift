import SwiftUI

struct ContentView: View {
    @EnvironmentObject var scriptManager: ScriptManager
    @EnvironmentObject var viewModel: TeleprompterViewModel
    @State private var showEditor = false

    var body: some View {
        Group {
            if viewModel.isFloatingWindow {
                floatingContent
            } else {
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
        .onReceive(NotificationCenter.default.publisher(for: .toggleSidebar)) { _ in
            toggleSidebar()
        }
        .background(KeyboardShortcutHandler())
        .background(WindowConfigurator())
    }

    private func toggleSidebar() {
        NSApp.keyWindow?.firstResponder?.tryToPerform(
            #selector(NSSplitViewController.toggleSidebar(_:)), with: nil
        )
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
            .navigationTitle("")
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
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .black
        window.title = ""
        window.titleVisibility = .hidden
        if viewModel.isFloatingWindow {
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            window.isOpaque = false
        } else {
            window.level = .normal
            window.collectionBehavior = []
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
    static let toggleSidebar = Notification.Name("toggleSidebar")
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
        case 1: // S
            NotificationCenter.default.post(name: .toggleSidebar, object: nil)
        case 3: // F
            NotificationCenter.default.post(name: .toggleFloatingWindow, object: nil)
        default:
            super.keyDown(with: event)
        }
    }
}

struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = WindowObserverView()
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

class WindowObserverView: NSView {
    private var observer: NSObjectProtocol?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureWindow()
        // Re-apply after layout changes
        observer = NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification,
            object: window?.contentView,
            queue: .main
        ) { [weak self] _ in
            self?.configureWindow()
        }
    }

    override func removeFromSuperview() {
        if let observer = observer {
            NotificationCenter.default.removeObserver(observer)
        }
        super.removeFromSuperview()
    }

    private func configureWindow() {
        guard let window = window else { return }
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .black
        window.title = ""
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        window.toolbar?.showsBaselineSeparator = false

        // Remove the grey visual effect views from the titlebar
        if let titlebarContainer = window.standardWindowButton(.closeButton)?.superview?.superview {
            removeVisualEffectBackgrounds(from: titlebarContainer)
        }
        // Also check the content view's hierarchy for toolbar backgrounds
        if let themeFrame = window.contentView?.superview {
            for subview in themeFrame.subviews {
                if String(describing: type(of: subview)).contains("NSTitlebar") {
                    removeVisualEffectBackgrounds(from: subview)
                }
            }
        }
    }

    private func removeVisualEffectBackgrounds(from view: NSView) {
        for subview in view.subviews {
            if let effectView = subview as? NSVisualEffectView {
                effectView.material = .underWindowBackground
                effectView.state = .inactive
                effectView.isHidden = true
            }
            removeVisualEffectBackgrounds(from: subview)
        }
    }
}
