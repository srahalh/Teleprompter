import SwiftUI

struct ScriptEditorView: View {
    @EnvironmentObject var scriptManager: ScriptManager
    @State var script: Script
    @Binding var showEditor: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Nombre del guion", text: $script.name)
                    .textFieldStyle(.plain)
                    .font(.title2)
                    .padding(.horizontal)

                Spacer()

                Button("Guardar") {
                    scriptManager.updateScript(script)
                    scriptManager.selectedScript = script
                    showEditor = false
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Cancelar") {
                    showEditor = false
                }
            }
            .padding()

            Divider()

            TextEditor(text: $script.content)
                .font(.system(size: 16, design: .monospaced))
                .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
