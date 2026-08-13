import AppKit
import Combine
import KeyNudgeCore
import SwiftUI

/// Menu bar entry point — deliberately AppKit, not SwiftUI's MenuBarExtra.
///
/// MenuBarExtra(.window) is hosted through a Control Center scene on recent
/// macOS, and a label that re-renders can leave the item in a state where
/// clicks send scene updates but never present the window (seen on macOS 26:
/// repeated NSSceneFenceAction, then "No windows open yet"). NSStatusItem +
/// NSPopover is the classic path every proven menu bar app takes: the click
/// handler is ours, the window is ours, nothing is hosted anywhere else.
///
/// All logic lives in KeyNudgeCore so it stays unit testable; this file only
/// wires AppKit to the shared AppState.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let state = AppState()
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar app: no Dock icon. (LSUIElement covers the bundled app;
        // this covers `swift run`.)
        NSApp.setActivationPolicy(.accessory)

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "KeyNudge")
            button.imagePosition = .imageLeading
            button.target = self
            button.action = #selector(togglePopover)
        }
        statusItem = item

        let host = NSHostingController(rootView: PopoverView().environmentObject(state))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient

        // Permission prompt and tracker start happen strictly AFTER launch —
        // never during process init, where event monitors and TCC prompts
        // are undefined behavior.
        state.bootstrap()

        state.$tips
            .map { $0.lazy.filter(\.isUnread).count }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] count in self?.updateBadge(count) }
            .store(in: &cancellables)
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            state.refreshPermission()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            // Buttons in the popover take clicks regardless, but text fields
            // only take keystrokes in the active app.
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    /// "There is something to learn" stays visible without opening anything.
    private func updateBadge(_ count: Int) {
        guard let button = statusItem?.button else { return }
        button.image = NSImage(
            systemSymbolName: count > 0 ? "keyboard.badge.ellipsis" : "keyboard",
            accessibilityDescription: "KeyNudge"
        )
        button.title = count > 0 ? " \(count)" : ""
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
