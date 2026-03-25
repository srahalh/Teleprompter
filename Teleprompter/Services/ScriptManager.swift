import Foundation
import AppKit
import UniformTypeIdentifiers

final class ScriptManager: ObservableObject {
    @Published var scripts: [Script] = []
    @Published var selectedScript: Script?

    private let storageKey = "teleprompter_scripts"

    init() {
        loadScripts()
    }

    func addScript(_ script: Script) {
        scripts.append(script)
        saveScripts()
    }

    func updateScript(_ script: Script) {
        if let index = scripts.firstIndex(where: { $0.id == script.id }) {
            var updated = script
            updated.updatedAt = Date()
            scripts[index] = updated
            saveScripts()
        }
    }

    func deleteScript(_ script: Script) {
        scripts.removeAll { $0.id == script.id }
        if selectedScript?.id == script.id {
            selectedScript = nil
        }
        saveScripts()
    }

    func createFromClipboard() {
        guard let text = NSPasteboard.general.string(forType: .string), !text.isEmpty else { return }
        let script = Script(name: "Desde portapapeles", content: text)
        addScript(script)
        selectedScript = script
    }

    func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType.plainText,
            UTType(filenameExtension: "md") ?? .plainText,
            UTType(filenameExtension: "docx") ?? .data
        ].compactMap { $0 }
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let ext = url.pathExtension.lowercased()
        var content = ""
        let name = url.deletingPathExtension().lastPathComponent

        switch ext {
        case "txt", "md":
            content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        case "docx":
            content = extractDocxText(from: url)
        default:
            content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        }

        guard !content.isEmpty else { return }

        let script = Script(name: name, content: content)
        addScript(script)
        selectedScript = script
    }

    private func extractDocxText(from url: URL) -> String {
        // Basic DOCX extraction: unzip and parse document.xml
        guard let archive = try? Data(contentsOf: url) else { return "" }

        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let zipPath = tempDir.appendingPathComponent("doc.zip")
        try? archive.write(to: zipPath)

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        task.arguments = ["-o", zipPath.path, "-d", tempDir.path]
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        try? task.run()
        task.waitUntilExit()

        let docXML = tempDir.appendingPathComponent("word/document.xml")
        guard let xmlData = try? Data(contentsOf: docXML),
              let xmlString = String(data: xmlData, encoding: .utf8) else { return "" }

        // Strip XML tags to get plain text
        let stripped = xmlString
            .replacingOccurrences(of: "<w:p[^>]*>", with: "\n", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return stripped
    }

    private func saveScripts() {
        if let data = try? JSONEncoder().encode(scripts) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadScripts() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Script].self, from: data) else { return }
        scripts = decoded
    }
}
