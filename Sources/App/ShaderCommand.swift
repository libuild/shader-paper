import Foundation

enum ShaderCommand {
    static let help = """
    Usage: shaderpaper COMMAND
      set FILE.shader | ID      Validate, import and apply a file, or apply an existing ID
      new FILE.shader           Write a starter shader without replacing a file
      preview FILE OUTPUT.png   Compile and render without installing
      import FILE               Add or update a custom shader and print its ID
      list                      Show wallpaper IDs
      restore                   Restore the previous wallpaper
      install-cli               Link this app’s CLI in ~/.local/bin
      register                  Register the wallpaper extension

    Use trusted, single-pass .metal or .shader files up to 128 KiB.
    Provide vertex_main and fragment_main. Optional constant float buffers
    are 0 (animation seconds) and 1 (local hour).
    Set applies to wallpaper and screen saver on all displays and Spaces.
    """

    static func install(in directory: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".local/bin")) throws -> URL {
        let manager = FileManager.default
        let tool = ShaderLibrary.bundle.bundleURL.appendingPathComponent("Contents/MacOS/shaderpaper")
        guard manager.isExecutableFile(atPath: tool.path) else { throw failure("Bundled CLI missing.") }
        let link = directory.appendingPathComponent("shaderpaper")
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        if (try? manager.destinationOfSymbolicLink(atPath: link.path)) == tool.path { return link }
        // Leave other tools (including broken links) untouched.
        try manager.createSymbolicLink(at: link, withDestinationURL: tool)
        return link
    }

    static func run(_ args: [String], library: CustomLibrary = .shared,
                    activate: (String) throws -> Void = WallpaperSelection.activate) throws {
        let first = args.first ?? "help"
        let command = first.hasPrefix("--") ? String(first.dropFirst(2)) : first
        switch (command, args.count) {
        case ("help", 0...1), ("-h", 1):
            print(help)
        case ("install-cli", 1):
            print(try install().path)
        case ("set", 2):
            let file = URL(fileURLWithPath: args[1])
            if !args[1].hasPrefix("local:"), ["metal", "shader"].contains(file.pathExtension.lowercased()) {
                let shader = try library.prepare(file, install: true)
                // Pin the revision so a concurrent import cannot substitute a different file.
                try activate(shader.id)
                print("Selected local:" + shader.name)
            } else {
                try activate(args[1])
                print("Selected " + args[1])
            }
        case ("new", 2):
            guard let template = ShaderLibrary.bundle.url(forResource: "Fold", withExtension: "shader") else {
                throw failure("Starter shader missing from the app bundle.")
            }
            let output = URL(fileURLWithPath: args[1])
            guard ["shader", "metal"].contains(output.pathExtension.lowercased()) else {
                throw failure("Choose a .shader or .metal file.")
            }
            try Data(contentsOf: template).write(to: output, options: .withoutOverwriting)
            print(output.path)
        case ("list", 1):
            for entry in ShaderLibrary.entries { print(entry.id) }
            for shader in library.installed { print("local:" + shader.name) }
        case ("preview", 3):
            _ = try library.prepare(URL(fileURLWithPath: args[1]), install: false,
                                    previewURL: URL(fileURLWithPath: args[2]))
            print(args[2])
        case ("import", 2):
            let shader = try library.prepare(URL(fileURLWithPath: args[1]), install: true)
            print("local:" + shader.name)
        case ("activate", 2):
            try activate(args[1])
            print("Selected \(args[1]) for wallpaper and screen saver.")
        case ("restore", 1):
            try WallpaperSelection.restore()
            print("Previous wallpaper restored.")
        case ("register", 1):
            try WallpaperSelection.register()
            print("Native shader extension registered.")
        default:
            throw failure(help)
        }
    }
}
