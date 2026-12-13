import AppKit

@main struct CustomShaderTests {
    static func reject(_ body: () throws -> Void) {
        do { try body(); fatalError("Expected rejection") } catch {}
    }

    static func main() throws {
        let root = URL(fileURLWithPath: "build").appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let library = CustomLibrary(root: root.appendingPathComponent("gallery"))
        let source = try String(contentsOfFile: "examples/Fold.shader", encoding: .utf8)
        let url = root.appendingPathComponent("Vercel X.shader")
        let png = root.appendingPathComponent("preview.png")
        try source.write(to: url, atomically: true, encoding: .utf8)
        _ = try library.prepare(url, install: false, previewURL: png)
        precondition(library.installed.isEmpty && NSImage(contentsOf: png) != nil)
        var selections: [String] = []
        func run(_ args: [String]) throws {
            try ShaderCommand.run(args, library: library) { selections.append($0) }
        }
        try run(["set", url.path])
        let first = library.installed[0]
        precondition(selections == [first.id])
        try run(["set", "Vercel X"])
        try run(["set", "local:Vercel X"])
        precondition(selections == [first.id, "Vercel X", "local:Vercel X"])
        reject { try run(["set"]) }
        reject { try run(["set", url.path, "extra"]) }
        precondition(first.id != "Vercel X" && first.name == "Vercel X")
        precondition(library.installed.map(\.id) == [first.id])
        let config = try first.configuration()
        let linked = try WallpaperSelection.linked([:], shader: first.id, configuration: config)
        let blob = try PropertyListSerialization.data(fromPropertyList: linked, format: .binary, options: 0)
        let decoded = try PropertyListSerialization.propertyList(from: blob, format: nil)
        precondition(WallpaperSelection.selected(in: decoded) == first.id)
        precondition(CustomShader.selectionID(Data("Vercel X".utf8)) == "Vercel X")
        reject { _ = try CustomShader.decode(Data(config.dropLast())) }
        for invalid in ["bad syntax", "#include <metal_stdlib>", "// shader-paper-data: Sidecar.shaderdata 1 abc\n" + source,
                        source.replacingOccurrences(of: "buffer(0)", with: "buffer(9)"),
                        String(repeating: " ", count: CustomShader.sourceLimit + 1)] {
            try invalid.write(to: url, atomically: true, encoding: .utf8)
            reject { try run(["set", url.path]) }
            precondition(selections.count == 3)
            precondition(library.installed.map(\.id) == [first.id])
        }
        try (source + "\n// updated").write(to: url, atomically: true, encoding: .utf8)
        try run(["--set", url.path])
        let updated = library.installed[0]
        precondition(selections.last == updated.id)
        precondition(updated.id != first.id && library.installed.map(\.id) == [updated.id])
        reject { try library.remove(first) }
        try library.remove(updated)
        precondition(library.installed.isEmpty)
        try FileManager.default.removeItem(at: url)

        // The sandbox gets only configuration bytes, even after the original disappears.
        let snapshot = try CustomShader.decode(config)!
        let entry = try snapshot.materialize(in: root.appendingPathComponent("extension"))
        precondition(entry.id == first.id && NSImage(contentsOf: entry.thumbnailURL) != nil)
        let kernel = try ShaderKernel(program: ShaderRenderer.makeProgram(for: entry))
        _ = try kernel.frame(time: 7, size: CGSize(width: 320, height: 180))
        print("PASS: CLI set, custom preview, import, invalid edits, replacement, removal and offline rendering")
    }
}
