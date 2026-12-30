<img src="docs/icon.png" width="96" alt="">

# PadDisplay

**A small menu bar app that gives your Mac a screen in the shape of your iPad – for remote desktop that is readable, fills the display and sends fewer pixels.**

macOS 14 or later · no account, no network access, no dependencies · GPL-3.0

<img src="docs/settings.png" width="560" alt="PadDisplay settings: a list of resolutions with width, height and a Retina switch, a picker for the iPad model, and switches for start at login, last resolution and shortcuts">

## The problem

I spent a week working on my Mac from an 11-inch iPad Air, over Screen Sharing (VNC) and Tailscale. It worked, but it was not nice:

- **Wrong shape.** The Mac has no monitor attached, so macOS made up a single 1920 × 1080 screen. That is 16:9; the iPad is closer to 4:3. About a fifth of the iPad stayed black.
- **Text too small.** A desktop meant for a large monitor, squeezed onto 11 inches.
- **Nothing to switch to.** A normal resolution switcher did not help: macOS offered exactly one mode.
- **Too many pixels.** With a 4K monitor it is worse. For writing prompts, mail or code, most of those pixels are wasted, but they still have to be captured, compressed, sent and decoded.

So PadDisplay does not switch the existing screen. It creates a **virtual display** with the iPad's own proportions and makes it the main one.

## Fewer pixels

| Mode | Pixels per frame | Compared with 1080p | Compared with 4K |
|---|---:|---:|---:|
| 4K monitor, 3840 × 2160 | 8.29 million | 400 % | 100 % |
| macOS without a monitor, 1920 × 1080 | 2.07 million | 100 % | 25 % |
| **Fast**, 1180 × 820 | **0.97 million** | **47 %** | **12 %** |
| **More space**, 1600 × 1112 | 1.78 million | 86 % | 21 % |
| **Sharp**, 1180 × 820 Retina | 3.87 million | 187 % | 47 % |

**On a slow connection** use *Fast*. Every full-screen change carries less than half the pixels of 1080p, so there is less to send and less to wait for.

**For battery life** the same applies: the iPad receives and decodes less, the Mac captures and compresses less.

**On good Wi-Fi** use *Sharp*: same layout, crisp text, but more data than 1080p.

> The table is arithmetic, not a benchmark. How much data and battery you save depends on your remote desktop app, its compression and what is on screen. I have not measured either yet – if you do, please open an issue.

## Install

You need Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/DesignStraub/paddisplay.git
cd paddisplay
./scripts/build.sh --install
open /Applications/PadDisplay.app
```

Because you build it yourself, macOS does not complain about an unknown developer.

## Use

Click the iPad icon in the menu bar and pick a mode, or use the shortcuts:

| Shortcut | Mode |
|---|---|
| ⌃⌥⌘1 … ⌃⌥⌘9 | your resolutions, in order |
| ⌃⌥⌘0 | off, back to the normal display |

After turning it on, PadDisplay asks **“Can you see this?”** If you do not answer within 20 seconds, it goes back by itself. A black picture can't lock you out. Quitting the app also restores the normal display.

### Settings

- **Resolutions** – add, rename, change or delete them, with or without Retina
- **Match your iPad** – pick your model and get three suggestions in its proportions
- **Start at login**
- **Turn on the last resolution at launch** – only one you have confirmed before
- **Shortcuts** on or off
- **Time until it goes back**, 10 to 60 seconds

The app is in English and German.

## Tips for working from an iPad

- **Dictation:** VNC does not carry the iPad's microphone to the Mac. If an app has its own iPad version, use that and dictate with the iPad keyboard.
- **Restarts:** PadDisplay starts after you log in. With FileVault on, someone may have to unlock the Mac on site after a restart.
- **Safety:** do not open Screen Sharing to the internet. Use a VPN such as Tailscale or WireGuard.

## How it works

macOS can create displays that exist only in software, through the CoreGraphics classes `CGVirtualDisplay…`. PadDisplay creates one, sets the mode you picked, makes it the main display and lets all others mirror it. The change belongs to the app: when it ends, macOS restores the old setup.

One thing that cost us time, in case you build something similar: the new display is there at once, but **its list of modes stays empty while your app is waiting for it**. macOS only delivers the modes when the event loop is free. Waiting in a loop, even one that runs the run loop by hand, never sees them. `PadScreen.swift` therefore checks from a timer.

```
Sources/
├── main.swift          menu bar, switching
├── PadScreen.swift     the virtual display
├── ConfirmPanel.swift  “Can you see this?” with countdown
├── Settings.swift      resolutions, iPad models, login item
├── SettingsView.swift  settings window
├── HotKeys.swift       global shortcuts
├── Checks.swift        tests that never touch your display
└── Bridge.h            the private classes
scripts/build.sh        build, check, install
```

`PadDisplay --check` tests the logic without changing your screen. The build runs it every time.

## Limitations

- **Private interface.** Apple does not document `CGVirtualDisplay`. A macOS update can break it, and the app can't go into the App Store.
- **Tested on one setup:** Mac mini (M2 Pro) without a monitor, macOS 27.0.1, iPad Air 11″ (M3), Screen Sharing over Tailscale, with the three default modes and the first version of the app. The settings of version 1.0 have passed the logic checks but have had little real use yet. Other Macs, attached monitors, other iPads and custom sizes should work but are untested.
- PadDisplay changes the screen, not the connection. It does not replace your remote desktop app.

## License

[GNU General Public License v3.0](LICENSE). Built with [Claude Code](https://claude.com/claude-code). A project by [OneHumanity Labs](https://oneplanetonehumanity.com).
