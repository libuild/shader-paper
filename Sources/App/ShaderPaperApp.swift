import SwiftUI
import UniformTypeIdentifiers

@main struct ShaderPaperApp: App {
    init() {
        let args = Array(CommandLine.arguments.dropFirst())
        let cli = URL(fileURLWithPath: CommandLine.arguments[0]).lastPathComponent == "shaderpaper"
        guard cli || args.first?.hasPrefix("--") == true else { return }
        do {
            try ShaderCommand.run(args)
            exit(0)
        } catch {
            fputs("\(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
    var body: some Scene {
        WindowGroup("Shader Paper") { GalleryView().tint(.lamplight) }
            .defaultSize(width: 920, height: 740)
            .windowResizability(.contentMinSize)
            .commands {
                CommandGroup(after: .appInfo) {
                    Button("Install Command Line Tool…") {
                        let alert = NSAlert()
                        do {
                            let path = try ShaderCommand.install()
                            alert.messageText = "Installed shaderpaper"
                            alert.informativeText = "Run “shaderpaper help” in Terminal. If ~/.local/bin isn’t on your PATH, use " + path.path
                        } catch {
                            alert.messageText = "Couldn’t install shaderpaper"
                            alert.informativeText = error.localizedDescription
                        }
                        alert.runModal()
                    }
                }
            }
    }
}

extension Color {
    /// The amber under the icon's sheet, taken deeper: the app's one accent. It
    /// is deeper still in light mode so links and the selection ring keep their
    /// contrast on a pale window.
    static let lamplight = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0.73, green: 0.47, blue: 0.20, alpha: 1)
            : NSColor(srgbRed: 0.60, green: 0.37, blue: 0.13, alpha: 1)
    })
}

private enum GalleryItem: Identifiable {
    case bundled(ShaderEntry)
    case custom(CustomShader)

    var id: String {
        switch self {
        case .bundled(let entry): entry.id
        case .custom(let shader): shader.id
        }
    }
    var name: String {
        switch self {
        case .bundled(let entry): entry.name
        case .custom(let shader): shader.name
        }
    }
    var thumbnail: NSImage? {
        switch self {
        case .bundled(let entry): NSImage(contentsOf: entry.thumbnailURL)
        case .custom(let shader): NSImage(data: shader.preview)
        }
    }
}

struct GalleryView: View {
    @State private var chosen = ShaderLibrary.defaultShader
    @State private var active = WallpaperSelection.current()
    @State private var message: String?
    @State private var error: String?
    @State private var custom = CustomLibrary.shared.installed
    @State private var importing = false
    @State private var removing = false
    private let bundled = ShaderLibrary.entries.map(GalleryItem.bundled)
    private var entries: [GalleryItem] { custom.map(GalleryItem.custom) + bundled }
    private var selectedCustom: CustomShader? { custom.first { $0.id == chosen } }

    private func refresh() {
        custom = CustomLibrary.shared.installed
        active = WallpaperSelection.current()
        if !entries.contains(where: { $0.id == chosen }) {
            chosen = ShaderLibrary.defaultShader
            message = nil
        }
    }

    private func importShader() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["shader", "metal"].compactMap { UTType(filenameExtension: $0) }
        panel.message = "Choose trusted Metal source. Importing replaces a custom shader with the same name."
        panel.prompt = "Import"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importing = true
        Task {
            defer { importing = false }
            do {
                let shader = try await Task.detached(priority: .userInitiated) {
                    try CustomLibrary.shared.prepare(url, install: true)
                }.value
                refresh()
                chosen = shader.id
                message = "Imported. Choose Use as Wallpaper to apply this version."
            } catch { self.error = error.localizedDescription }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("A little space to think.").font(.system(size: 30, weight: .medium, design: .serif))
                    Text("Moves while you’re away. Holds its place while you work.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: importShader) {
                    Label(importing ? "Rendering…" : "Import Shader…", systemImage: "plus")
                }.disabled(importing).padding(.top, 3)
                Text("\(entries.count) WALLPAPERS").font(.system(size: 10, weight: .semibold)).tracking(2).foregroundStyle(.secondary).padding(.top, 10)
            }
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 16)], spacing: 18) {
                    ForEach(entries) { entry in
                        Button { chosen = entry.id; message = nil } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                if let thumbnail = entry.thumbnail {
                                    Image(nsImage: thumbnail).resizable().aspectRatio(1.6, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 9))
                                }
                                HStack {
                                    Text(entry.name).lineLimit(1).font(.system(size: 12, weight: chosen == entry.id ? .semibold : .regular))
                                    Spacer()
                                    if case .custom = entry {
                                        Text("CUSTOM").font(.caption2).foregroundStyle(.secondary)
                                    }
                                    if active == entry.id { Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint) }
                                }.padding(.horizontal, 2)
                            }
                            .padding(7)
                            .background(chosen == entry.id ? Color.lamplight.opacity(0.08) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(chosen == entry.id ? Color.lamplight : Color.primary.opacity(0.08), lineWidth: chosen == entry.id ? 2 : 1))
                            .contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("Choose \(entry.name)")
                    }
                }.padding(2)
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedCustom?.name ?? chosen).font(.headline).lineLimit(1)
                    Text(message ?? "Wallpaper and screen saver · all displays and Spaces")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let shader = selectedCustom {
                    Button("Remove…") { removing = true }
                        .confirmationDialog("Remove \(shader.name) from the gallery?", isPresented: $removing) {
                            Button("Remove", role: .destructive) {
                                do {
                                    try CustomLibrary.shared.remove(shader)
                                    refresh()
                                } catch { self.error = error.localizedDescription }
                            }
                        } message: { Text("The original file and current wallpaper will stay in place.") }
                }
                Button("Use as Wallpaper") {
                    do { try WallpaperSelection.activate(chosen); active = chosen; message = "Ready. You can close this window." }
                    catch { self.error = error.localizedDescription }
                }.buttonStyle(.borderedProminent).controlSize(.large)
            }
            HStack {
                Button("Wallpaper Settings") { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension")!) }
                Spacer()
                Button("Restore Previous Wallpaper") {
                    do { try WallpaperSelection.restore(); active = WallpaperSelection.current(); message = "Previous wallpaper restored." }
                    catch { self.error = error.localizedDescription }
                }.disabled(!FileManager.default.fileExists(atPath: WallpaperSelection.support.appendingPathComponent("Previous.plist").path))
            }.font(.caption).buttonStyle(.plain).foregroundStyle(.tint)
        }
        .padding(26).frame(minWidth: 720, minHeight: 540)
        .onAppear { if let active, entries.contains(where: { $0.id == active }) { chosen = active } }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh() }
        .alert("Shader Paper", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }
}
