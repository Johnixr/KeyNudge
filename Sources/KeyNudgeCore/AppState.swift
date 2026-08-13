import Foundation
import Combine

/// The whole app state: action counters, nudges, daily key counts, settings,
/// and persistence. Pure logic — the Accessibility plumbing lives in
/// MenuTracker and calls into this. Everything here runs on the main thread
/// (tracker callbacks arrive on the main run loop; views observe directly).
public final class AppState: ObservableObject {
    @Published public private(set) var stats: [String: ActionStat] = [:]
    @Published public private(set) var tips: [Tip] = []
    @Published public private(set) var daily: [String: DayCount] = [:]
    @Published public var isPaused: Bool = false { didSet { scheduleSave() } }
    /// Mouse clicks on the same item before a nudge fires.
    @Published public var threshold: Int = 3 { didSet { scheduleSave() } }
    @Published public private(set) var isTrusted: Bool = false

    private let storeURL: URL
    private var saveWork: DispatchWorkItem?
    private var tracker: MenuTracker?
    private var permissionTimer: Timer?

    public var unreadCount: Int { tips.lazy.filter(\.isUnread).count }

    /// Unread first, then newest first — the reading order of an inbox.
    public var orderedTips: [Tip] {
        tips.sorted { a, b in
            if a.isUnread != b.isUnread { return a.isUnread }
            return a.createdAt > b.createdAt
        }
    }

    public init(directory: URL? = nil) {
        let dir = directory ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KeyNudge", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.storeURL = dir.appendingPathComponent("state.json")
        load()
    }

    // MARK: - Recording

    public func record(_ selection: MenuSelection, date: Date = Date()) {
        guard !isPaused, !selection.menuPath.isEmpty else { return }
        let id = ActionStat.makeID(bundleID: selection.bundleID, menuPath: selection.menuPath)
        var stat = stats[id] ?? ActionStat(appName: selection.appName,
                                           bundleID: selection.bundleID,
                                           menuPath: selection.menuPath,
                                           shortcut: selection.shortcut ?? "",
                                           date: date)
        // An item's shortcut can change (or appear) between launches.
        if let shortcut = selection.shortcut { stat.shortcut = shortcut }
        stat.lastAt = date

        if selection.viaKeyboard {
            stat.keyboardCount += 1
            markLearned(actionID: id, date: date)
        } else {
            stat.mouseCount += 1
            if !stat.shortcut.isEmpty, stat.mouseCount - stat.remindedAt >= threshold {
                stat.remindedAt = stat.mouseCount
                raiseTip(for: stat, date: date)
            }
        }
        stats[id] = stat
        scheduleSave()
    }

    /// A nudge per action, not per click: re-raising an action whose tip is
    /// still unread updates that tip in place instead of stacking duplicates.
    private func raiseTip(for stat: ActionStat, date: Date) {
        if let idx = tips.firstIndex(where: { $0.actionID == stat.id && $0.isUnread }) {
            tips[idx].mouseCount = stat.mouseCount
            tips[idx].createdAt = date
            tips[idx].shortcut = stat.shortcut
        } else {
            tips.append(Tip(action: stat, date: date))
        }
    }

    /// The user just invoked this action by keyboard — its unread nudges are
    /// done, and get the "learned" state instead of plain read.
    private func markLearned(actionID: String, date: Date) {
        for idx in tips.indices where tips[idx].actionID == actionID && tips[idx].isUnread {
            tips[idx].readAt = date
            tips[idx].learned = true
        }
    }

    public func noteKeyDown(isChord: Bool, date: Date = Date()) {
        guard !isPaused else { return }
        let key = Self.dayKey(date)
        var day = daily[key] ?? DayCount()
        day.keystrokes += 1
        if isChord { day.chords += 1 }
        daily[key] = day
        if daily.count > 60 { pruneDays(keeping: 30, until: date) }
        scheduleSave()
    }

    public func today(_ date: Date = Date()) -> DayCount {
        daily[Self.dayKey(date)] ?? DayCount()
    }

    public func topMouseActions(limit: Int = 3) -> [ActionStat] {
        Array(stats.values
            .filter { $0.mouseCount > 0 }
            .sorted { ($0.mouseCount, $0.lastAt.timeIntervalSince1970) > ($1.mouseCount, $1.lastAt.timeIntervalSince1970) }
            .prefix(limit))
    }

    // MARK: - Tips

    public func markRead(_ tip: Tip, date: Date = Date()) {
        guard let idx = tips.firstIndex(where: { $0.id == tip.id }), tips[idx].isUnread else { return }
        tips[idx].readAt = date
        scheduleSave()
    }

    public func markAllRead(date: Date = Date()) {
        for idx in tips.indices where tips[idx].isUnread {
            tips[idx].readAt = date
        }
        scheduleSave()
    }

    public func resetData() {
        stats = [:]
        tips = []
        daily = [:]
        saveNow()
    }

    // MARK: - Tracking lifecycle

    /// Called once at app launch (not from tests): prompt for Accessibility
    /// access if needed, then start tracking as soon as it is granted.
    public func bootstrap() {
        refreshPermission()
        if isTrusted {
            startTracker()
        } else {
            MenuTracker.requestPermission()
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.refreshPermission()
                if self.isTrusted {
                    self.permissionTimer?.invalidate()
                    self.permissionTimer = nil
                    self.startTracker()
                }
            }
        }
    }

    public func refreshPermission() {
        // Assign only on change: every @Published write re-renders observers,
        // and a timer republishing an unchanged `false` every 2 seconds is
        // exactly the kind of pointless churn that destabilizes menu bar UI.
        let trusted = MenuTracker.isTrusted
        if trusted != isTrusted {
            isTrusted = trusted
        }
    }

    private func startTracker() {
        guard tracker == nil else { return }
        let tracker = MenuTracker()
        tracker.onMenuSelection = { [weak self] selection in
            self?.record(selection)
        }
        tracker.onKeyDown = { [weak self] isChord in
            self?.noteKeyDown(isChord: isChord)
        }
        tracker.start()
        self.tracker = tracker
    }

    // MARK: - Persistence

    private struct Persisted: Codable {
        var stats: [String: ActionStat]
        var tips: [Tip]
        var daily: [String: DayCount]
        var threshold: Int
        var isPaused: Bool
    }

    private func load() {
        guard let data = try? Data(contentsOf: storeURL),
              let persisted = try? JSONDecoder().decode(Persisted.self, from: data) else { return }
        stats = persisted.stats
        tips = persisted.tips
        daily = persisted.daily
        threshold = persisted.threshold
        isPaused = persisted.isPaused
    }

    private func scheduleSave() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow() }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    public func saveNow() {
        saveWork?.cancel()
        let persisted = Persisted(stats: stats, tips: tips, daily: daily,
                                  threshold: threshold, isPaused: isPaused)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(persisted) {
            try? data.write(to: storeURL, options: .atomic)
        }
    }

    // MARK: - Days

    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    private func pruneDays(keeping days: Int, until date: Date) {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: date) ?? date
        let cutoffKey = Self.dayKey(cutoff)
        daily = daily.filter { $0.key >= cutoffKey }
    }
}
