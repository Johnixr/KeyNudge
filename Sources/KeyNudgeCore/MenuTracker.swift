import AppKit
import ApplicationServices

/// The Accessibility plumbing.
///
/// Strategy (the Key Promoter idea, system-wide): register for
/// `AXMenuItemSelected` on whatever app is frontmost. When the user activates
/// a menu item, macOS hands us the AXUIElement; from it we read the item's
/// title, its menu path, and its key equivalent. A global key-down monitor
/// tells us whether the activation was keyboard-driven (a recent key press)
/// or mouse-driven — the mouse-driven ones are what KeyNudge nudges about.
///
/// Privacy: the key monitor only bumps counters (total presses, chord
/// presses) and a timestamp. Characters are never read, stored, or logged.
public final class MenuTracker {
    public var onMenuSelection: ((MenuSelection) -> Void)?
    /// Called for every global key-down; the Bool is "carries ⌘ or ⌃".
    public var onKeyDown: ((Bool) -> Void)?

    private var observer: AXObserver?
    private var observedElement: AXUIElement?
    private var observedApp: NSRunningApplication?
    private var keyMonitor: Any?
    private var workspaceToken: NSObjectProtocol?
    private var lastKeyDownAt: Date = .distantPast

    /// How recently a key must have gone down for a menu activation to count
    /// as keyboard-driven. Shortcut activations fire within a few ms; mouse
    /// journeys through a menu take much longer than this.
    private let keyboardWindow: TimeInterval = 0.5

    public init() {}

    deinit { stop() }

    // MARK: - Permission

    public static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows the system "wants to control this computer" prompt.
    public static func requestPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    public static func openSystemSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    // MARK: - Lifecycle

    public func start() {
        guard Self.isTrusted else { return }

        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return }
            self.lastKeyDownAt = Date()
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let isChord = flags.contains(.command) || flags.contains(.control)
            self.onKeyDown?(isChord)
        }

        workspaceToken = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil, queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            self?.attach(to: app)
        }

        if let frontmost = NSWorkspace.shared.frontmostApplication {
            attach(to: frontmost)
        }
    }

    public func stop() {
        detach()
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let workspaceToken {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceToken)
            self.workspaceToken = nil
        }
    }

    // MARK: - Per-app observer

    private func attach(to app: NSRunningApplication) {
        detach()
        // Not our own menus, and processes without a UI have no menu bar.
        guard app.bundleIdentifier != Bundle.main.bundleIdentifier,
              app.activationPolicy == .regular || app.activationPolicy == .accessory else { return }

        var created: AXObserver?
        guard AXObserverCreate(app.processIdentifier, menuTrackerCallback, &created) == .success,
              let axObserver = created else { return }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard AXObserverAddNotification(axObserver, appElement, "AXMenuItemSelected" as CFString, refcon) == .success else { return }

        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(axObserver), .commonModes)
        observer = axObserver
        observedElement = appElement
        observedApp = app
    }

    private func detach() {
        if let observer {
            if let observedElement {
                AXObserverRemoveNotification(observer, observedElement, "AXMenuItemSelected" as CFString)
            }
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        observedElement = nil
        observedApp = nil
    }

    // MARK: - Selection handling

    fileprivate func handleSelection(of element: AXUIElement) {
        guard let app = observedApp else { return }
        let path = Self.menuPath(of: element)
        guard let title = path.last, !title.isEmpty else { return }

        let shortcut = Self.shortcut(of: element)
        let viaKeyboard = Date().timeIntervalSince(lastKeyDownAt) < keyboardWindow

        onMenuSelection?(MenuSelection(
            appName: app.localizedName ?? app.bundleIdentifier ?? "?",
            bundleID: app.bundleIdentifier ?? "unknown",
            menuPath: path,
            shortcut: shortcut,
            viaKeyboard: viaKeyboard
        ))
    }

    /// Walks parents from the activated item up to the menu bar, collecting
    /// the titles of AXMenuItem / AXMenuBarItem levels (AXMenu containers have
    /// no title). Returns top-down, e.g. ["File", "New Tab"].
    static func menuPath(of element: AXUIElement) -> [String] {
        var titles: [String] = []
        var current: AXUIElement? = element
        var hops = 0
        while let el = current, hops < 12 {
            let role = axString(el, kAXRoleAttribute)
            if role == "AXMenuBar" || role == "AXApplication" { break }
            if role == "AXMenuItem" || role == "AXMenuBarItem",
               let title = axString(el, kAXTitleAttribute), !title.isEmpty {
                titles.append(title)
            }
            current = axElement(el, kAXParentAttribute)
            hops += 1
        }
        return titles.reversed()
    }

    static func shortcut(of element: AXUIElement) -> String? {
        ShortcutFormatter.format(
            char: axString(element, "AXMenuItemCmdChar"),
            virtualKey: axInt(element, "AXMenuItemCmdVirtualKey"),
            glyph: axInt(element, "AXMenuItemCmdGlyph"),
            modifiers: axInt(element, "AXMenuItemCmdModifiers")
        )
    }
}

/// C callback for AXObserver — no captures allowed, so the tracker rides
/// along in refcon.
private func menuTrackerCallback(observer: AXObserver, element: AXUIElement,
                                 notification: CFString, refcon: UnsafeMutableRawPointer?) {
    guard let refcon else { return }
    let tracker = Unmanaged<MenuTracker>.fromOpaque(refcon).takeUnretainedValue()
    tracker.handleSelection(of: element)
}

// MARK: - AX attribute helpers

private func axValue(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
    var ref: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, attribute as CFString, &ref) == .success else { return nil }
    return ref
}

private func axString(_ element: AXUIElement, _ attribute: String) -> String? {
    axValue(element, attribute) as? String
}

private func axInt(_ element: AXUIElement, _ attribute: String) -> Int? {
    (axValue(element, attribute) as? NSNumber)?.intValue
}

private func axElement(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
    guard let ref = axValue(element, attribute), CFGetTypeID(ref) == AXUIElementGetTypeID() else { return nil }
    return (ref as! AXUIElement)
}
