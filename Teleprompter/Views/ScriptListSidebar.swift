import SwiftUI

struct ScriptListSidebar: View {
    @EnvironmentObject var scriptManager: ScriptManager
    @EnvironmentObject var viewModel: TeleprompterViewModel
    @Binding var showEditor: Bool

    var body: some View {
        List(selection: $scriptManager.selectedScript) {
            Section("Guiones") {
                ForEach(scriptManager.scripts) { script in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(script.name)
                                .font(.headline)
                            Text("\(script.content.prefix(60))...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        scriptManager.selectedScript = script
                        showEditor = false
                        viewModel.loadScript(script.content)
                    }
                    .contextMenu {
                        Button("Editar") {
                            scriptManager.selectedScript = script
                            showEditor = true
                        }
                        Button("Eliminar", role: .destructive) {
                            scriptManager.deleteScript(script)
                        }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 220)
        .toolbar {
            ToolbarItemGroup {
                Button(action: {
                    let script = Script()
                    scriptManager.addScript(script)
                    scriptManager.selectedScript = script
                    showEditor = true
                }) {
                    Image(systemName: "plus")
                }
                .help("Nuevo guion")

                Button(action: { scriptManager.createFromClipboard() }) {
                    Image(systemName: "doc.on.clipboard")
                }
                .help("Pegar desde portapapeles")

                Button(action: { scriptManager.importFile() }) {
                    Image(systemName: "square.and.arrow.down")
                }
                .help("Importar archivo")
            }
        }
    }
}
