import AppKit
import SwiftUI

/// Developer commands. None of them touches the real displays or opens a window.
///   --check             test the logic
///   --snapshot out.png  picture of the settings window for the README
func developerCommand(_ args: [String]) -> (() -> Void)? {
    if args.contains("--check") { return check }
    if let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count { return { snapshot(args[i + 1]) } }
    return nil
}

private func check() {
    var failures = 0
    func expect(_ ok: Bool, _ what: String) {
        print((ok ? "ok    " : "FAIL  ") + what)
        if !ok { failures += 1 }
    }
    let suite = "paddisplay.check.\(getpid())"
    let store = UserDefaults(suiteName: suite)!
    let a = Settings(store: store)
    expect(a.presets.map(\.pixels) == [PixelSize(w: 1180, h: 820), PixelSize(w: 2360, h: 1640), PixelSize(w: 1600, h: 1112)],
           "default presets match the sizes tested on a real Mac")
    expect(PadScreen.sizes(for: a.presets) == [PixelSize(w: 2360, h: 1640), PixelSize(w: 1600, h: 1112), PixelSize(w: 1180, h: 820)],
           "display offers exactly the tested modes")
    expect(Settings(store: store).presets == a.presets, "default presets keep their ids")
    a.presets.append(Preset(name: "X", width: 1280, height: 890, retina: true))
    a.revertSeconds = 35; a.resume = true; a.hotKeys = false; a.lastConfirmed = a.presets[3].id
    let b = Settings(store: store)
    expect(b.presets == a.presets && b.revertSeconds == 35 && b.resume && !b.hotKeys && b.lastConfirmed == a.presets[3].id,
           "settings survive a restart")
    let c = Preset(name: " ", width: 9999, height: 301, retina: false).cleaned
    expect(c.width == 3840 && c.height == 400 && c.name != " ", "out-of-range values are corrected")
    expect(Tablet.all.allSatisfy { t in
        t.presets.allSatisfy { p in
            p == p.cleaned && abs(Double(p.width) / Double(p.height) - Double(t.w) / Double(t.h)) < 0.005 }
    }, "suggestions keep the aspect ratio of every iPad")
    expect(PadScreen().needsNewDisplay(a.presets[0]), "first switch needs a new display and therefore a confirmation")
    let plist = LoginItem.plist(app: "/Applications/A & B.app")
    expect((try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)) != nil, "login item is a valid plist")
    store.removePersistentDomain(forName: suite)

    var ticks: [Int] = [], expired = 0, cancelledExpired = 0
    let one = Countdown(seconds: 3, interval: 0.05, tick: { ticks.append($0) }, expired: { expired += 1 })
    let two = Countdown(seconds: 2, interval: 0.05, tick: { _ in }, expired: { cancelledExpired += 1 })
    two.cancel()
    RunLoop.main.run(until: Date().addingTimeInterval(0.6))
    expect(ticks == [2, 1] && expired == 1 && one.left == 0, "countdown goes back exactly once")
    expect(cancelledExpired == 0, "a confirmed picture is not taken back")
    print(failures == 0 ? "all checks passed" : "\(failures) failed")
    exit(failures == 0 ? 0 : 1)
}

private func snapshot(_ path: String) {
    let suite = "paddisplay.snapshot.\(getpid())"
    let store = UserDefaults(suiteName: suite)!
    let view = NSHostingView(rootView: SettingsView(settings: Settings(store: store)))
    view.appearance = NSAppearance(named: .aqua)
    view.frame = NSRect(x: 0, y: 0, width: 560, height: 620)
    let w = NSWindow(contentRect: view.frame, styleMask: [.titled], backing: .buffered, defer: false)
    w.appearance = view.appearance
    w.contentView = view          // never ordered front
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    view.layoutSubtreeIfNeeded()
    let px = 2
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 560 * px, pixelsHigh: 620 * px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = view.bounds.size
    view.cacheDisplay(in: view.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    store.removePersistentDomain(forName: suite)
}
