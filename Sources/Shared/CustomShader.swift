import CryptoKit
import Foundation

/// The wallpaper extension cannot open the gallery's Application Support folder.
/// Carry a snapshot in the existing opaque Configuration field, never a host path.
struct CustomShader: Codable {
    let name: String
    let source: Data
    let preview: Data
    static let sourceLimit = 128 * 1024
    private static let magic = Data("ShaderPaper/1\0".utf8)

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    var id: String { "local:" + name + ":" + Self.digest(source) }
    var fileKey: String { Self.digest(Data(name.utf8)) }

    func validate() throws {
        guard !name.isEmpty, name.utf8.count <= 100,
              name.rangeOfCharacter(from: .controlCharacters.union(CharacterSet(charactersIn: "/:"))) == nil else {
            throw failure("Use a short shader name without slashes, colons or control characters.")
        }
        guard source.count <= Self.sourceLimit, let code = String(data: source, encoding: .utf8),
              !code.isEmpty, !code.contains("\0") else {
            throw failure("Use a nonempty UTF-8 shader up to 128 KiB.")
        }
        guard !code.contains("shader-paper-data:"), !code.contains("shader-paper-texture:"),
              !code.contains("shader-paper-mesh-vertices:"), !code.contains("shader-paper-static:") else {
            throw failure("Custom shaders must be self-contained, single-pass Metal source.")
        }
        guard preview.count <= 128 * 1024 else { throw failure("Shader preview is too large.") }
    }

    func configuration() throws -> Data {
        try validate()
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return try Self.magic + encoder.encode(self)
    }

    static func decode(_ data: Data) throws -> Self? {
        guard data.starts(with: magic) else { return nil }
        guard data.count <= 270 * 1024 else { throw failure("Invalid custom shader size.") }
        let shader = try PropertyListDecoder().decode(Self.self, from: data.dropFirst(magic.count))
        try shader.validate()
        return shader
    }

    static func selectionID(_ data: Data) -> String? {
        if data.starts(with: magic) { return try? decode(data)?.id }
        return String(data: data, encoding: .utf8)
    }

    /// Paths are derived only from digests. A new revision gets a distinct
    /// surface/program key, including while an older compilation is in flight.
    func materialize(in root: URL) throws -> ShaderEntry {
        try validate()
        let dir = root.appendingPathComponent(Self.digest(Data(id.utf8)))
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("Custom.shader")
        let thumbnail = dir.appendingPathComponent("Preview.jpg")
        if (try? Data(contentsOf: url)) != source { try source.write(to: url, options: .atomic) }
        if !preview.isEmpty, (try? Data(contentsOf: thumbnail)) != preview {
            try preview.write(to: thumbnail, options: .atomic)
        }
        return ShaderEntry(id: id, sourceURL: url, thumbnailURL: thumbnail, customName: name)
    }
}
