# Contributing to KeyNudge

Thanks for looking! Issues and PRs are welcome.

## Ground rules

1. **Privacy is the product.** No PR that reads, stores, or transmits typed
   characters will be merged, no matter how useful the feature. Counters and
   menu-item titles only, one local JSON file, zero network code.
2. **Testable core.** Logic goes in `KeyNudgeCore` with tests
   (`swift-testing`); the executable target stays a thin `@main` shell.
   The Accessibility plumbing (`MenuTracker`) is the only intentionally
   untested file — keep it thin and push anything parseable into pure
   functions (see `ShortcutFormatter`).
3. **Design restraint.** The UI follows a Control Center-style module system
   (see `Theme.swift`): two-line rows, one accent color spent only where
   emphasis is earned, monospace for anything counted. If a feature needs a
   third line, it probably needs a drill-down instead.

## Dev loop

```bash
swift build
swift test
make run     # unbundled, from the menu bar
make app     # dist/KeyNudge.app (ad-hoc signed)
```

macOS grants Accessibility per binary — after a rebuild, re-toggle KeyNudge
in System Settings › Privacy & Security › Accessibility.

## Windows port

The concept ports cleanly: Windows UI Automation raises
`UIA_Invoke_InvokedEventId` for menu activations, and `AcceleratorKey` /
`AccessKey` properties carry the shortcut. The author only owns a Mac, so the
Windows implementation is open for a contributor to own end to end — open an
issue to claim it. A `windows/` subdirectory with its own toolchain is the
expected shape; share the nudge/threshold semantics and the privacy rules.
