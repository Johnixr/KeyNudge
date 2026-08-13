import Foundation

/// Tiny in-code localization: English + Simplified Chinese, chosen by the
/// system language. Kept as plain dictionaries (not .lproj resources) so the
/// table is greppable, diffable in review, and trivially unit-testable.
public enum Loc {
    /// Tests set this to force a language; nil follows the system.
    public static var languageOverride: String?

    static var isChinese: Bool {
        let lang = languageOverride ?? Locale.preferredLanguages.first ?? "en"
        return lang.hasPrefix("zh")
    }

    public static func t(_ key: String) -> String {
        let table = isChinese ? zh : en
        return table[key] ?? en[key] ?? key
    }

    /// `t` + `String(format:)`, for strings that carry a count.
    public static func tf(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), arguments: args)
    }

    static let en: [String: String] = [
        "app.name": "KeyNudge",
        "status.tracking": "Tracking",
        "status.paused": "Paused",
        "status.waiting": "Waiting for access",

        "permission.title": "Accessibility access needed",
        "permission.body": "KeyNudge watches which menu items you click with the mouse, so it can tell you their keyboard shortcuts. macOS requires your permission for that.",
        "permission.grant": "Grant Access",
        "permission.hint": "System Settings › Privacy & Security › Accessibility",

        "tips.title": "Nudges",
        "tips.unreadCount": "%d new",
        "tips.markAllRead": "Mark all read",
        "tips.clicked": "clicked %d× with the mouse",
        "tips.learned": "Learned",
        "tips.empty.title": "No nudges yet",
        "tips.empty.body": "Keep working normally. When you keep mouse-clicking a menu item that has a shortcut, a nudge shows up here.",

        "stats.today": "Today",
        "stats.keystrokes": "keystrokes",
        "stats.chords": "shortcuts used",
        "stats.top.title": "Most mouse-clicked menus",
        "stats.top.times": "%d×",
        "stats.top.noShortcut": "no shortcut",
        "stats.top.empty": "Nothing recorded yet.",

        "footer.pause": "Pause",
        "footer.resume": "Resume",
        "footer.settings": "Settings",
        "footer.quit": "Quit",

        "settings.title": "Settings",
        "settings.threshold": "Nudge threshold",
        "settings.threshold.desc": "Mouse clicks on the same menu item before a nudge appears.",
        "settings.launchAtLogin": "Launch at login",
        "settings.launchAtLogin.desc": "Start KeyNudge automatically when you log in. Requires the bundled app (make app), not swift run.",
        "settings.reset": "Erase all data",
        "settings.reset.confirm": "Click again to confirm",
        "settings.reset.desc": "Everything KeyNudge knows lives in one local JSON file. This deletes it.",
        "settings.privacy": "KeyNudge counts menu actions and key events. It never records what you type, and nothing leaves this Mac.",
        "settings.version": "Version",

        "common.back": "Back",
    ]

    static let zh: [String: String] = [
        "app.name": "KeyNudge",
        "status.tracking": "追踪中",
        "status.paused": "已暂停",
        "status.waiting": "等待授权",

        "permission.title": "需要辅助功能权限",
        "permission.body": "KeyNudge 通过观察你用鼠标点了哪些菜单项，来告诉你对应的快捷键。macOS 要求先获得你的授权。",
        "permission.grant": "去授权",
        "permission.hint": "系统设置 › 隐私与安全性 › 辅助功能",

        "tips.title": "提醒",
        "tips.unreadCount": "%d 条新提醒",
        "tips.markAllRead": "全部已读",
        "tips.clicked": "已用鼠标点击 %d 次",
        "tips.learned": "已学会",
        "tips.empty.title": "还没有提醒",
        "tips.empty.body": "照常使用电脑就好。当你反复用鼠标点击一个有快捷键的菜单项时，提醒会出现在这里。",

        "stats.today": "今天",
        "stats.keystrokes": "次按键",
        "stats.chords": "次快捷键",
        "stats.top.title": "最常被鼠标点击的菜单",
        "stats.top.times": "%d 次",
        "stats.top.noShortcut": "无快捷键",
        "stats.top.empty": "还没有记录。",

        "footer.pause": "暂停",
        "footer.resume": "继续",
        "footer.settings": "设置",
        "footer.quit": "退出",

        "settings.title": "设置",
        "settings.threshold": "提醒阈值",
        "settings.threshold.desc": "同一菜单项被鼠标点击多少次后出现提醒。",
        "settings.launchAtLogin": "登录时启动",
        "settings.launchAtLogin.desc": "登录后自动启动 KeyNudge。需要打包后的 App（make app），swift run 下不可用。",
        "settings.reset": "清空全部数据",
        "settings.reset.confirm": "再点一次确认",
        "settings.reset.desc": "KeyNudge 的全部数据只是本机的一个 JSON 文件，此操作会删除它。",
        "settings.privacy": "KeyNudge 只统计菜单动作与按键次数，从不记录你输入的内容，任何数据都不会离开这台电脑。",
        "settings.version": "版本",

        "common.back": "返回",
    ]
}
