# KeyNudge

**A menu bar coach that turns your mouse habits into keyboard shortcuts.**

[中文说明 →](README.zh-CN.md)

Every time you mouse-click a menu item that already has a keyboard shortcut, KeyNudge quietly takes note. Click the same one enough times and a nudge appears in your menu bar — an unread badge that, when opened, tells you: *you've clicked "New Tab" 5 times — try ⌘T.* When KeyNudge later sees you actually use the shortcut, the nudge flips to **Learned**. ✓

Think [Key Promoter X](https://plugins.jetbrains.com/plugin/9792-key-promoter-x), but for **every app on your Mac**, not just your IDE.

## How it works

- KeyNudge listens for `AXMenuItemSelected` through the macOS Accessibility API on whichever app is frontmost.
- When a menu item is activated, it reads the item's title, its menu path, and its key equivalent (`AXMenuItemCmdChar` & friends) — the same data macOS uses to draw the shortcut next to the item.
- A global key-down monitor supplies two things: a timestamp that distinguishes keyboard-driven activations from mouse-driven ones, and two daily counters (total key presses, shortcut chords).
- Mouse-driven activations of items *that have a shortcut* accumulate; past a threshold (default 3, configurable) a nudge is raised and the menu bar icon shows an unread count.

## Privacy

This is a keystroke-adjacent app, so the rules are strict and simple:

- **No characters are ever read, stored, or logged.** The key monitor bumps counters and a timestamp — nothing else.
- What is stored: menu item titles you clicked (e.g. "File › New Tab"), the app they belong to, and counts.
- Everything lives in one local JSON file: `~/Library/Application Support/KeyNudge/state.json`. Nothing leaves your Mac. No network code exists in this codebase.

## Install

Requires macOS 14+. Xcode is not needed — Command Line Tools are enough.

```bash
git clone https://github.com/Johnixr/KeyNudge.git
cd KeyNudge
make install   # builds, bundles, ad-hoc signs, copies to /Applications
open /Applications/KeyNudge.app
```

On first launch, grant Accessibility access (System Settings › Privacy & Security › Accessibility). KeyNudge starts tracking the moment access is granted — no restart needed.

> macOS grants Accessibility per binary: if you rebuild, re-toggle the grant for the new binary.

## Develop

```bash
swift build    # debug build
swift test     # unit tests (swift-testing, no Xcode required)
make run       # run unbundled from the menu bar
make app       # dist/KeyNudge.app
```

| Path | What it is |
|---|---|
| `Sources/KeyNudge/main.swift` | AppKit shell: NSStatusItem + NSPopover, assembly only |
| `Sources/KeyNudgeCore/MenuTracker.swift` | Accessibility plumbing: AXObserver, key monitor |
| `Sources/KeyNudgeCore/ShortcutFormatter.swift` | AX key-equivalent → "⇧⌘T" (pure, tested) |
| `Sources/KeyNudgeCore/AppState.swift` | counters → nudges → persistence (pure, tested) |
| `Sources/KeyNudgeCore/Theme.swift` | design tokens: ink & neutral grays, one blue |
| `Sources/KeyNudgeCore/Views/` | popover, nudge inbox, stats, settings |

## Roadmap

- [ ] App icon
- [ ] Nudges for non-menu habits (window switching, tab switching)
- [ ] Weekly digest ("your shortcut ratio went up 12%")
- [ ] **Windows port — contributors wanted.** The concept maps cleanly (UI Automation + `InvokePattern`); the author only owns a Mac. If you want to build it, open an issue and take the lead.

## License

[MIT](LICENSE)
