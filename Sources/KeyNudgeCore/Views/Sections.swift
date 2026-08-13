import AppKit
import SwiftUI

// MARK: - Permission

/// Shown only while Accessibility access is missing — the one moment the app
/// is allowed to ask for something before giving anything back.
struct PermissionSection: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        Module {
            ModuleRow(title: Loc.t("permission.title"),
                      subtitle: Loc.t("permission.body"),
                      subtitleTone: Palette.textSecondary,
                      subtitleLines: 4) {
                GlyphBadge(.off) {
                    Image(systemName: "lock.fill").font(.system(size: 12, weight: .medium))
                }
            }
            HStack(spacing: 8) {
                Button(Loc.t("permission.grant")) {
                    MenuTracker.requestPermission()
                    MenuTracker.openSystemSettings()
                }
                .buttonStyle(AccentButtonStyle())
                Text(Loc.t("permission.hint"))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.horizontal, Metrics.rowPadding)
            .padding(.bottom, Metrics.rowVerticalLoose)
        }
    }
}

// MARK: - Nudges

/// The product: the inbox of "you keep mouse-clicking this — here is the key".
struct TipsSection: View {
    @EnvironmentObject private var state: AppState

    private var visibleTips: [Tip] { Array(state.orderedTips.prefix(5)) }

    var body: some View {
        Module {
            ModuleTitleRow("tips.title") {
                if state.unreadCount > 0 {
                    Pill(Loc.tf("tips.unreadCount", state.unreadCount), tone: .accent, uppercased: false)
                    Button(Loc.t("tips.markAllRead")) {
                        state.markAllRead()
                    }
                    .buttonStyle(QuietButtonStyle())
                }
            }
            if visibleTips.isEmpty {
                emptyState
            } else {
                ForEach(Array(visibleTips.enumerated()), id: \.element.id) { index, tip in
                    if index > 0 { RowDivider() }
                    tipRow(tip)
                }
            }
        }
    }

    private func tipRow(_ tip: Tip) -> some View {
        Button {
            state.markRead(tip)
        } label: {
            ModuleRow(title: "\(tip.appName) · \(tip.menuTitle)",
                      subtitle: tip.learned
                          ? Loc.t("tips.learned")
                          : Loc.tf("tips.clicked", tip.mouseCount),
                      subtitleTone: tip.learned ? Palette.positive : Palette.textTertiary) {
                GlyphBadge(tip.isUnread ? .on : .off) {
                    Image(systemName: tip.learned ? "checkmark" : "keyboard")
                        .font(.system(size: 11, weight: .semibold))
                }
            } trailing: {
                KeyCap(tip.shortcut)
            }
        }
        .buttonStyle(RowButtonStyle())
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Loc.t("tips.empty.title"))
                .font(Typo.rowTitle)
                .foregroundStyle(Palette.textSecondary)
            Text(Loc.t("tips.empty.body"))
                .font(Typo.rowSubtitle)
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Metrics.rowPadding)
        .padding(.bottom, Metrics.rowVerticalLoose)
    }
}

// MARK: - Today

/// Two counters, side by side: how much you type, and how often a chord.
struct TodaySection: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        Module {
            ModuleTitleRow("stats.today")
            HStack(spacing: 0) {
                metric(count: state.today().keystrokes, caption: Loc.t("stats.keystrokes"))
                Rectangle().fill(Palette.border).frame(width: 1, height: 32)
                metric(count: state.today().chords, caption: Loc.t("stats.chords"))
            }
            .padding(.horizontal, Metrics.rowPadding)
            .padding(.bottom, Metrics.rowVerticalLoose)
        }
    }

    private func metric(count: Int, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(count)")
                .font(Typo.rowMetric)
                .foregroundStyle(Palette.text)
            Text(caption)
                .font(Typo.caption)
                .foregroundStyle(Palette.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Habit ledger

/// The menus most often driven by mouse — the backlog of habits to fix.
struct TopActionsSection: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        Module {
            ModuleTitleRow("stats.top.title")
            let top = state.topMouseActions(limit: 3)
            if top.isEmpty {
                Text(Loc.t("stats.top.empty"))
                    .font(Typo.rowSubtitle)
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.horizontal, Metrics.rowPadding)
                    .padding(.bottom, Metrics.rowVerticalLoose)
            } else {
                ForEach(Array(top.enumerated()), id: \.element.id) { index, stat in
                    if index > 0 { RowDivider() }
                    ModuleRow(title: stat.menuTitle,
                              subtitle: "\(stat.appName) · " + Loc.tf("stats.top.times", stat.mouseCount)) {
                        GlyphBadge(.off) {
                            Image(systemName: "cursorarrow.click.2")
                                .font(.system(size: 11, weight: .medium))
                        }
                    } trailing: {
                        if stat.shortcut.isEmpty {
                            Pill(Loc.t("stats.top.noShortcut"), tone: .neutral)
                        } else {
                            KeyCap(stat.shortcut)
                        }
                    }
                }
            }
        }
    }
}
