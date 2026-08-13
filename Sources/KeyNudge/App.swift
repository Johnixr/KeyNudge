import AppKit
import KeyNudgeCore
import SwiftUI

/// Menu bar entry point. All logic lives in KeyNudgeCore so it stays unit
/// testable; this file only owns the Scene and the shared AppState instance.
@main
struct KeyNudgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var state: AppState

    init() {
        let state = AppState()
        state.bootstrap()
        _state = StateObject(wrappedValue: state)
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environmentObject(state)
        } label: {
            // The unread count rides next to the mark, so "there is something
            // to learn" is visible without opening anything.
            Image(systemName: state.unreadCount > 0 ? "keyboard.badge.ellipsis" : "keyboard")
            if state.unreadCount > 0 {
                Text("\(state.unreadCount)")
            }
        }
        .menuBarExtraStyle(.window)
    }
}

/// SwiftPM builds a plain executable; when run unbundled the Dock icon is
/// suppressed here instead of via LSUIElement: this is a menu bar app.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
