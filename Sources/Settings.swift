import Foundation

/// UI text in German or English, depending on the system language.
func L(_ de: String, _ en: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("de") == true ? de : en
}

struct PixelSize: Hashable { let w: Int; let h: Int }

struct Preset: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var width: Int
    var height: Int
    var retina: Bool

    static let widths = 640...3840
    static let heights = 400...2400

    var scale: Int { retina ? 2 : 1 }
    var pixels: PixelSize { PixelSize(w: width * scale, h: height * scale) }
    var title: String { "\(name) – \(width) × \(height)" + (retina ? " Retina" : "") }

    /// Valid range and even numbers – virtual displays do not like odd sizes.
    var cleaned: Preset {
        var p = self
        p.width = min(max(width, Self.widths.lowerBound), Self.widths.upperBound) / 2 * 2
        p.height = min(max(height, Self.heights.lowerBound), Self.heights.upperBound) / 2 * 2
        if p.name.trimmingCharacters(in: .whitespaces).isEmpty { p.name = L("Ohne Namen", "Untitled") }
        return p
    }
}

/// Native panel sizes in landscape. The presets are derived from them.
struct Tablet: Identifiable, Hashable {
    let name: String
    let w: Int
    let h: Int
    var id: String { name }

    static let all = [
        Tablet(name: "iPad Air 11″ / iPad 10.9″ / iPad 11″", w: 2360, h: 1640),
        Tablet(name: "iPad Air 13″ / iPad Pro 12.9″", w: 2732, h: 2048),
        Tablet(name: "iPad Pro 11″ (M4 / M5)", w: 2420, h: 1668),
        Tablet(name: "iPad Pro 13″ (M4 / M5)", w: 2752, h: 2064),
        Tablet(name: "iPad Pro 11″ (2018–2022)", w: 2388, h: 1668),
        Tablet(name: "iPad mini 8.3″", w: 2266, h: 1488),
        Tablet(name: "iPad 10.2″", w: 2160, h: 1620),
    ]

    var presets: [Preset] {
        let wide = 1600
        return [
            Preset(name: L("Schnell", "Fast"), width: w / 2, height: h / 2, retina: false),
            Preset(name: L("Scharf", "Sharp"), width: w / 2, height: h / 2, retina: true),
            Preset(name: L("Mehr Platz", "More space"), width: wide,
                   height: Int((Double(wide) * Double(h) / Double(w)).rounded()), retina: false),
        ].map(\.cleaned)
    }
}

final class Settings: ObservableObject {
    private let store: UserDefaults

    @Published var presets: [Preset] { didSet { savePresets() } }
    @Published var hotKeys: Bool { didSet { store.set(hotKeys, forKey: "hotKeys") } }
    @Published var resume: Bool { didSet { store.set(resume, forKey: "resume") } }
    @Published var revertSeconds: Int { didSet { store.set(revertSeconds, forKey: "revertSeconds") } }

    /// Last mode the user confirmed; only this one may be restored without asking.
    var lastConfirmed: UUID? {
        get { store.string(forKey: "lastConfirmed").flatMap(UUID.init) }
        set { store.set(newValue?.uuidString, forKey: "lastConfirmed") }
    }

    init(store: UserDefaults = .standard) {
        self.store = store
        store.register(defaults: ["hotKeys": true, "resume": false, "revertSeconds": 20])
        let saved = store.data(forKey: "presets").flatMap { try? JSONDecoder().decode([Preset].self, from: $0) }
        presets = (saved ?? Tablet.all[0].presets).map(\.cleaned)
        hotKeys = store.bool(forKey: "hotKeys")
        resume = store.bool(forKey: "resume")
        revertSeconds = min(max(store.integer(forKey: "revertSeconds"), 10), 60)
        if saved == nil { savePresets() }   // keep the ids stable
    }

    private func savePresets() {
        if let d = try? JSONEncoder().encode(presets) { store.set(d, forKey: "presets") }
    }
}

/// Login item as a plain LaunchAgent: easy to see, easy to remove.
enum LoginItem {
    static let label = "com.oneplanetonehumanity.paddisplay"
    static var file: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }
    static var isOn: Bool { FileManager.default.fileExists(atPath: file.path) }

    static func plist(app: String) -> [String: Any] {
        ["Label": label,
         "ProgramArguments": ["/usr/bin/open", "-g", app],
         "RunAtLoad": true,
         "LimitLoadToSessionType": "Aqua"]
    }

    static func set(_ on: Bool) throws {
        if on {
            let d = try PropertyListSerialization.data(fromPropertyList: plist(app: Bundle.main.bundlePath),
                                                       format: .xml, options: 0)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try d.write(to: file, options: .atomic)
        } else if isOn {
            try FileManager.default.removeItem(at: file)
        }
    }
}
