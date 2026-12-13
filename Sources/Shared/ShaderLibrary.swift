import Foundation

struct ShaderEntry: Identifiable {
    let id: String
    let sourceURL: URL
    let thumbnailURL: URL
    var customName: String? = nil
    var name: String { customName ?? id }
}

enum ShaderLibrary {
    static let provider = "com.avisualmeditation.wallpaper.shader-extension"
    static let defaultShader = "GPT6-Astra-II"
    // A symlink in ~/.local/bin can make Foundation treat bin as the bundle.
    // Resolve the executable before locating resources and the embedded provider.
    static let bundle: Bundle = {
        guard let executable = Bundle.main.executableURL else { return .main }
        let root = executable.resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        guard root.pathExtension == "app", let app = Bundle(url: root) else { return .main }
        return app
    }()

    static var entries: [ShaderEntry] {
        guard let resources = bundle.resourceURL else { return [] }
        return entries(in: resources)
    }
    static func entries(in resources: URL) -> [ShaderEntry] {
        let root = resources.appendingPathComponent("shaders")
        return ((try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "shader" }
            .map { ShaderEntry(id: $0.deletingPathExtension().lastPathComponent, sourceURL: $0,
                thumbnailURL: resources.appendingPathComponent("Previews/\($0.deletingPathExtension().lastPathComponent).png")) }
            .sorted { $0.id.localizedStandardCompare($1.id) == .orderedAscending }
    }
    static func entry(_ name: String) -> ShaderEntry? { entries.first { $0.id == name } }
}
