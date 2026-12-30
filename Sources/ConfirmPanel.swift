import AppKit

/// Calls `tick` every second and `expired` once at zero, unless cancelled.
final class Countdown {
    private var timer: Timer?
    private(set) var left: Int

    init(seconds: Int, interval: Double = 1, tick: @escaping (Int) -> Void, expired: @escaping () -> Void) {
        left = seconds
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] t in
            guard let self else { return t.invalidate() }
            self.left -= 1
            if self.left > 0 { tick(self.left) } else { t.invalidate(); expired() }
        }
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }
    func cancel() { timer?.invalidate(); timer = nil }
}

/// "Can you see this?" – goes back by itself if nobody answers, so a black
/// remote picture can never lock you out. Not modal: a modal dialog would not
/// reliably end from a timer.
final class ConfirmPanel: NSObject {
    private var panel: NSPanel?
    private var countdown: Countdown?
    private var answer: ((Bool) -> Void)?

    func ask(seconds: Int, _ answer: @escaping (Bool) -> Void) {
        close()
        self.answer = answer
        let title = NSTextField(labelWithString: L("Siehst du das Bild?", "Can you see this?"))
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        func text(_ s: Int) -> String { L("Automatisch zurück in \(s) s.", "Going back in \(s) s.") }
        let info = NSTextField(labelWithString: text(seconds))
        info.textColor = .secondaryLabelColor
        let back = NSButton(title: L("Zurück", "Go back"), target: self, action: #selector(no))
        back.keyEquivalent = "\u{1b}"
        let keep = NSButton(title: L("Behalten", "Keep"), target: self, action: #selector(yes))
        keep.keyEquivalent = "\r"
        for b in [back, keep] { b.controlSize = .large }
        let buttons = NSStackView(views: [back, keep])
        let stack = NSStackView(views: [title, info, buttons])
        stack.orientation = .vertical
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 28, bottom: 22, right: 28)

        let p = NSPanel(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        p.title = "PadDisplay"
        p.contentView = stack
        p.setContentSize(stack.fittingSize)
        p.level = .floating
        p.isReleasedWhenClosed = false
        p.center()
        panel = p
        countdown = Countdown(seconds: seconds, tick: { info.stringValue = text($0) },
                              expired: { [weak self] in self?.finish(false) })
        NSApp.activate()
        p.makeKeyAndOrderFront(nil)
    }

    /// Drops an open question without answering it.
    func close() {
        countdown?.cancel(); countdown = nil
        panel?.orderOut(nil); panel = nil
        answer = nil
    }
    @objc private func yes() { finish(true) }
    @objc private func no() { finish(false) }
    private func finish(_ keep: Bool) {
        let a = answer
        close()
        a?(keep)
    }
}
