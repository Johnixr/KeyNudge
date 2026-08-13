import Foundation

/// One menu action KeyNudge has seen — identified by app + full menu path,
/// with separate mouse and keyboard counters.
public struct ActionStat: Codable, Identifiable, Equatable {
    public var id: String
    public var appName: String
    public var bundleID: String
    /// Menu path from the menu bar down, e.g. ["File", "New Tab"].
    public var menuPath: [String]
    /// Display form of the shortcut ("⇧⌘T"), empty if the item has none.
    public var shortcut: String
    public var mouseCount: Int
    public var keyboardCount: Int
    /// The mouseCount at which the last nudge was issued, so the next nudge
    /// waits for a full threshold of NEW clicks instead of firing every time.
    public var remindedAt: Int
    public var lastAt: Date

    public var menuTitle: String { menuPath.last ?? "" }

    public static func makeID(bundleID: String, menuPath: [String]) -> String {
        bundleID + "|" + menuPath.joined(separator: "›")
    }

    public init(appName: String, bundleID: String, menuPath: [String], shortcut: String, date: Date) {
        self.id = Self.makeID(bundleID: bundleID, menuPath: menuPath)
        self.appName = appName
        self.bundleID = bundleID
        self.menuPath = menuPath
        self.shortcut = shortcut
        self.mouseCount = 0
        self.keyboardCount = 0
        self.remindedAt = 0
        self.lastAt = date
    }
}

/// One unread-badge item: "you mouse-clicked X n times — its shortcut is Y".
public struct Tip: Codable, Identifiable, Equatable {
    public var id: UUID
    public var actionID: String
    public var appName: String
    public var menuTitle: String
    public var shortcut: String
    /// Total mouse clicks on the action when the tip was (last) raised.
    public var mouseCount: Int
    public var createdAt: Date
    public var readAt: Date?
    /// Set when the user was later seen invoking the action by keyboard.
    public var learned: Bool

    public var isUnread: Bool { readAt == nil }

    public init(action: ActionStat, date: Date) {
        self.id = UUID()
        self.actionID = action.id
        self.appName = action.appName
        self.menuTitle = action.menuTitle
        self.shortcut = action.shortcut
        self.mouseCount = action.mouseCount
        self.createdAt = date
        self.readAt = nil
        self.learned = false
    }
}

/// Per-day key counters. Counts only — never characters.
public struct DayCount: Codable, Equatable {
    public var keystrokes: Int
    /// Key presses carrying ⌘ or ⌃ — i.e. shortcut chords.
    public var chords: Int

    public init(keystrokes: Int = 0, chords: Int = 0) {
        self.keystrokes = keystrokes
        self.chords = chords
    }
}

/// A menu selection as reported by the tracker.
public struct MenuSelection: Equatable {
    public var appName: String
    public var bundleID: String
    public var menuPath: [String]
    /// Display form ("⇧⌘T"), nil when the item has no shortcut.
    public var shortcut: String?
    /// True when the selection was driven by the keyboard (shortcut, or
    /// arrow-keys + return inside an open menu) rather than the mouse.
    public var viaKeyboard: Bool

    public init(appName: String, bundleID: String, menuPath: [String],
                shortcut: String?, viaKeyboard: Bool) {
        self.appName = appName
        self.bundleID = bundleID
        self.menuPath = menuPath
        self.shortcut = shortcut
        self.viaKeyboard = viaKeyboard
    }
}
