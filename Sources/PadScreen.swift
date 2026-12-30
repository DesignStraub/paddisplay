import AppKit

func onlineDisplays() -> [CGDirectDisplayID] {
    var n: UInt32 = 0
    var ids = [CGDirectDisplayID](repeating: 0, count: 16)
    CGGetOnlineDisplayList(16, &ids, &n)
    return Array(ids.prefix(Int(n)))
}

func displayModes(_ id: CGDirectDisplayID) -> [CGDisplayMode] {
    let o = [kCGDisplayShowDuplicateLowResolutionModes: kCFBooleanTrue] as CFDictionary
    return (CGDisplayCopyAllDisplayModes(id, o) as? [CGDisplayMode]) ?? []
}

func after(_ s: Double, _ f: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f)
}

/// The virtual display. While it is on, all other displays mirror it.
final class PadScreen {
    private var display: CGVirtualDisplay?
    private var offered: [PixelSize] = []
    private var request = 0
    private(set) var active: UUID?

    /// Every pixel size the presets need, largest first. A Retina preset also
    /// needs its plain size.
    static func sizes(for presets: [Preset]) -> [PixelSize] {
        var all = Set(presets.map(\.pixels))
        for p in presets { all.insert(PixelSize(w: p.width, h: p.height)) }
        return all.sorted { ($0.w, $0.h) > ($1.w, $1.h) }
    }

    /// True if switching to `p` creates a new display, so the picture may go black.
    func needsNewDisplay(_ p: Preset) -> Bool {
        display == nil || !Set(Self.sizes(for: [p])).isSubset(of: offered)
    }

    /// Asynchronous on purpose: macOS only reports the modes of a new display
    /// while the app's event loop is free to run.
    func apply(_ p: Preset, all: [Preset], done: @escaping (Bool) -> Void) {
        request += 1
        let req = request
        let go = {
            guard req == self.request else { return }
            if self.display == nil && !self.create(Self.sizes(for: all + [p])) { return done(false) }
            self.waitForMode(p, req, tries: 50, done)
        }
        if display != nil && needsNewDisplay(p) {
            release()
            after(0.5, go)
        } else {
            go()
        }
    }

    func off() {
        request += 1
        release()
    }

    private func waitForMode(_ p: Preset, _ req: Int, tries: Int, _ done: @escaping (Bool) -> Void) {
        guard req == request, let id = display?.displayID else { return }   // overtaken or switched off
        let mode = displayModes(id).first {
            $0.width == p.width && $0.height == p.height && $0.pixelWidth == p.pixels.w
        }
        if let mode, onlineDisplays().contains(id) {
            let ok = configure(id, mode)
            if ok { active = p.id } else if active == nil { release() }
            return done(ok)
        }
        if tries == 0 {
            if active == nil { release() }
            return done(false)
        }
        after(0.1) { self.waitForMode(p, req, tries: tries - 1, done) }
    }

    private func configure(_ id: CGDirectDisplayID, _ mode: CGDisplayMode) -> Bool {
        var cfg: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&cfg) == .success else { return false }
        CGConfigureDisplayWithDisplayMode(cfg, id, mode, nil)
        CGConfigureDisplayOrigin(cfg, id, 0, 0)
        for other in onlineDisplays() where other != id {
            CGConfigureDisplayMirrorOfDisplay(cfg, other, id)
        }
        // .forAppOnly: when the app ends, macOS restores the old setup by itself
        return CGCompleteDisplayConfiguration(cfg, .forAppOnly) == .success
    }

    private func release() {
        if let id = display?.displayID {
            var cfg: CGDisplayConfigRef?
            if CGBeginDisplayConfiguration(&cfg) == .success {
                for other in onlineDisplays() where other != id && CGDisplayMirrorsDisplay(other) == id {
                    CGConfigureDisplayMirrorOfDisplay(cfg, other, kCGNullDirectDisplay)
                }
                CGCompleteDisplayConfiguration(cfg, .forAppOnly)
            }
        }
        display = nil
        offered = []
        active = nil
    }

    private func create(_ sizes: [PixelSize]) -> Bool {
        let maxW = sizes.map(\.w).max() ?? 0, maxH = sizes.map(\.h).max() ?? 0
        let d = CGVirtualDisplayDescriptor()
        d.queue = .main
        d.name = "PadDisplay"
        d.maxPixelsWide = UInt32(maxW)
        d.maxPixelsHigh = UInt32(maxH)
        d.sizeInMillimeters = CGSize(width: Double(maxW) / 264 * 25.4, height: Double(maxH) / 264 * 25.4)
        d.vendorID = 0x5044; d.productID = 0x0011; d.serialNum = 1
        d.redPrimary = CGPoint(x: 0.640, y: 0.330)      // sRGB
        d.greenPrimary = CGPoint(x: 0.300, y: 0.600)
        d.bluePrimary = CGPoint(x: 0.150, y: 0.060)
        d.whitePoint = CGPoint(x: 0.3127, y: 0.3290)
        guard let v = CGVirtualDisplay(descriptor: d) else { return false }
        let s = CGVirtualDisplaySettings()
        s.hiDPI = 1
        s.modes = sizes.map { CGVirtualDisplayMode(width: UInt32($0.w), height: UInt32($0.h), refreshRate: 60) }
        guard v.apply(s) else { return false }
        display = v
        offered = sizes
        return true
    }
}
