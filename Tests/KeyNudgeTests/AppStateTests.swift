import Foundation
import Testing
@testable import KeyNudgeCore

/// Each test gets its own temp store directory so persistence is exercised
/// for real without tests seeing each other's data.
private func makeState() -> (AppState, URL) {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("KeyNudgeTests-\(UUID().uuidString)", isDirectory: true)
    return (AppState(directory: dir), dir)
}

private func mouseClick(_ menu: String = "New Tab", shortcut: String? = "⌘T") -> MenuSelection {
    MenuSelection(appName: "Safari", bundleID: "com.apple.Safari",
                  menuPath: ["File", menu], shortcut: shortcut, viaKeyboard: false)
}

@Suite struct AppStateTests {
    @Test func thresholdRaisesOneTip() {
        let (state, _) = makeState()
        for _ in 0..<3 { state.record(mouseClick()) }
        #expect(state.tips.count == 1)
        #expect(state.unreadCount == 1)
        #expect(state.tips[0].shortcut == "⌘T")
        #expect(state.tips[0].mouseCount == 3)

        // Clicks 4 and 5 update nothing; click 6 re-raises the SAME unread
        // tip (updated in place), never a duplicate.
        for _ in 0..<3 { state.record(mouseClick()) }
        #expect(state.tips.count == 1)
        #expect(state.tips[0].mouseCount == 6)
    }

    @Test func noTipWithoutShortcut() {
        let (state, _) = makeState()
        for _ in 0..<5 { state.record(mouseClick("Show Substitutions", shortcut: nil)) }
        #expect(state.tips.isEmpty)
        #expect(state.stats.values.first?.mouseCount == 5)
    }

    @Test func keyboardUseMarksTipLearned() {
        let (state, _) = makeState()
        for _ in 0..<3 { state.record(mouseClick()) }
        #expect(state.unreadCount == 1)

        var viaKeyboard = mouseClick()
        viaKeyboard.viaKeyboard = true
        state.record(viaKeyboard)

        #expect(state.unreadCount == 0)
        #expect(state.tips[0].learned)
        #expect(state.stats.values.first?.keyboardCount == 1)
    }

    @Test func readTipDoesNotBlockFutureNudges() {
        let (state, _) = makeState()
        for _ in 0..<3 { state.record(mouseClick()) }
        state.markAllRead()
        #expect(state.unreadCount == 0)

        // A full new threshold of clicks raises a fresh tip.
        for _ in 0..<3 { state.record(mouseClick()) }
        #expect(state.tips.count == 2)
        #expect(state.unreadCount == 1)
    }

    @Test func pausedRecordsNothing() {
        let (state, _) = makeState()
        state.isPaused = true
        state.record(mouseClick())
        state.noteKeyDown(isChord: true)
        #expect(state.stats.isEmpty)
        #expect(state.today().keystrokes == 0)
    }

    @Test func dailyCounters() {
        let (state, _) = makeState()
        state.noteKeyDown(isChord: false)
        state.noteKeyDown(isChord: true)
        state.noteKeyDown(isChord: true)
        #expect(state.today() == DayCount(keystrokes: 3, chords: 2))
    }

    @Test func persistenceRoundTrip() {
        let (state, dir) = makeState()
        for _ in 0..<3 { state.record(mouseClick()) }
        state.noteKeyDown(isChord: true)
        state.threshold = 5
        state.saveNow()

        let reloaded = AppState(directory: dir)
        #expect(reloaded.tips.count == 1)
        #expect(reloaded.threshold == 5)
        #expect(reloaded.today().chords == 1)
        #expect(reloaded.stats.values.first?.mouseCount == 3)
    }

    @Test func topMouseActionsOrdering() {
        let (state, _) = makeState()
        for _ in 0..<2 { state.record(mouseClick("Copy", shortcut: "⌘C")) }
        for _ in 0..<5 { state.record(mouseClick("Paste", shortcut: "⌘V")) }
        state.record(mouseClick("Cut", shortcut: "⌘X"))
        let top = state.topMouseActions(limit: 2)
        #expect(top.map(\.menuTitle) == ["Paste", "Copy"])
    }

    @Test func resetErasesEverything() {
        let (state, dir) = makeState()
        for _ in 0..<3 { state.record(mouseClick()) }
        state.resetData()
        #expect(state.stats.isEmpty && state.tips.isEmpty)
        let reloaded = AppState(directory: dir)
        #expect(reloaded.stats.isEmpty && reloaded.tips.isEmpty)
    }

    @Test func unreadOrderedFirst() {
        let (state, _) = makeState()
        for _ in 0..<3 { state.record(mouseClick("Copy", shortcut: "⌘C")) }
        state.markAllRead()
        for _ in 0..<3 { state.record(mouseClick("Paste", shortcut: "⌘V")) }
        #expect(state.orderedTips.first?.menuTitle == "Paste")
        #expect(state.orderedTips.count == 2)
    }
}

@Suite struct LocalizationTests {
    @Test func englishAndChineseTables() {
        Loc.languageOverride = "en"
        #expect(Loc.t("footer.quit") == "Quit")
        Loc.languageOverride = "zh-Hans"
        #expect(Loc.t("footer.quit") == "退出")
        #expect(Loc.tf("tips.clicked", 4) == "已用鼠标点击 4 次")
        Loc.languageOverride = nil
    }

    @Test func everyEnglishKeyHasChinese() {
        #expect(Set(Loc.en.keys) == Set(Loc.zh.keys))
    }
}
