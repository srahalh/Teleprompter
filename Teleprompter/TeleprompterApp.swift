import SwiftUI

@main
struct TeleprompterApp: App {
    @StateObject private var scriptManager = ScriptManager()
    @StateObject private var viewModel = TeleprompterViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(scriptManager)
                .environmentObject(viewModel)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
