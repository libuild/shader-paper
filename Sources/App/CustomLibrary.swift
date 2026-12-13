import AppKit
import CoreVideo

struct CustomLibrary {
    let root: URL
    static let shared = CustomLibrary(root: URL.applicationSupportDirectory.appendingPathComponent("Shader Paper/Custom"))

    private func url(for shader: CustomShader) -> URL {
        root.appendingPathComponent(shader.fileKey + ".shaderpaper")
    }

    var installed: [CustomShader] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        return urls.compactMap { file -> CustomShader? in
            guard file.pathExtension == "shaderpaper",
                  let shader = try? CustomShader.decode(Data(contentsOf: file)),
                  url(for: shader).lastPathComponent == file.lastPathComponent else { return nil }
            return shader
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func remove(_ shader: CustomShader) throws {
        let file = url(for: shader)
        guard try CustomShader.decode(Data(contentsOf: file))?.id == shader.id else {
            throw failure("The shader has changed. Refresh the gallery and try again.")
        }
        try FileManager.default.removeItem(at: file)
    }

    /// Compile and render the exact snapshot before replacing a working import.
    /// Neither preview nor import touches the wallpaper store or registers an extension.
    func prepare(_ url: URL, install: Bool, previewURL: URL? = nil) throws -> CustomShader {
        guard ["shader", "metal"].contains(url.pathExtension.lowercased()),
              try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw failure("Choose a .shader or .metal file.")
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let source = try handle.read(upToCount: CustomShader.sourceLimit + 1) ?? Data()
        let name = url.deletingPathExtension().lastPathComponent.precomposedStringWithCanonicalMapping
        let draft = CustomShader(name: name, source: source, preview: Data())
        let temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temporary) }
        let entry = try draft.materialize(in: temporary)
        let kernel = try ShaderKernel(program: ShaderRenderer.makeProgram(for: entry))
        _ = try kernel.frame(time: 47, size: CGSize(width: 240, height: 384))
        let frame = try kernel.frame(time: 18, size: CGSize(width: 640, height: 400))
        CVPixelBufferLockBaseAddress(frame, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(frame, .readOnly) }
        guard let image = CGContext(data: CVPixelBufferGetBaseAddress(frame), width: 640, height: 400,
            bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(frame),
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)?.makeImage()
        else { throw failure("Could not render a preview.") }
        let bitmap = NSBitmapImageRep(cgImage: image)
        if let previewURL {
            guard previewURL.pathExtension.lowercased() == "png",
                  let png = bitmap.representation(using: .png, properties: [:]) else {
                throw failure("Choose a .png output path.")
            }
            try png.write(to: previewURL, options: .atomic)
        }
        guard let jpeg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            throw failure("Could not encode the thumbnail.")
        }
        let shader = CustomShader(name: name, source: source, preview: jpeg)
        let data = try shader.configuration()
        if install {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try data.write(to: self.url(for: shader), options: .atomic)
        }
        return shader
    }
}
