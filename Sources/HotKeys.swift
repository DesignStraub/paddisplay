import AppKit
import Carbon.HIToolbox

/// Global shortcuts ⌃⌥⌘0…9. Needs no accessibility permission.
final class HotKeys {
    private var refs: [EventHotKeyRef] = []
    private var installed = false
    static var handler: (Int) -> Void = { _ in }

    func set(count: Int) {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        guard count > 0 else { return }
        install()
        let codes = [kVK_ANSI_0, kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4,
                     kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        for (n, code) in codes.prefix(count + 1).enumerated() {
            var ref: EventHotKeyRef?
            let st = RegisterEventHotKey(UInt32(code), UInt32(controlKey | optionKey | cmdKey),
                                         EventHotKeyID(signature: 0x50444953, id: UInt32(n)),
                                         GetApplicationEventTarget(), 0, &ref)
            if let ref { refs.append(ref) } else { NSLog("Shortcut \(n) not registered: \(st)") }
        }
    }

    private func install() {
        guard !installed else { return }
        installed = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, ev, _ in
            var id = EventHotKeyID()
            GetEventParameter(ev, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            let n = Int(id.id)
            DispatchQueue.main.async { HotKeys.handler(n) }
            return noErr
        }, 1, &spec, nil, nil)
    }
}
