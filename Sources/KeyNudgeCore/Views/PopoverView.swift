import AppKit
import SwiftUI

/// The whole menu bar popover. Layout order: can KeyNudge even see anything
/// (permission), then the product itself (nudges), then today's numbers, then
/// the habit ledger — and chrome at the bottom.
public struct PopoverView: View {
    @EnvironmentObject private var state: AppState
    @State private var route: Route = .main

    /// Sub-screens are pages inside the popover, never `.sheet`s: a sheet is
    /// a separate window, and the moment it becomes key the MenuBarExtra
    /// window resigns key and auto-dismisses.
    enum Route: Equatable {
        case main
        case settings
    }

    public init() {}

    public var body: some View {
        Group {
            switch route {
            case .main:
                main
            case .settings:
                SettingsPage { route = .main }
            }
        }
        .frame(width: Metrics.popoverWidth)
        .background(Palette.background)
        .foregroundStyle(Palette.text)
        .tint(Palette.accent)
        .onAppear { state.refreshPermission() }
        .onDisappear { route = .main }
    }

    private var main: some View {
        VStack(alignment: .leading, spacing: Metrics.moduleGap) {
            header
            if !state.isTrusted {
                PermissionSection()
            }
            TipsSection()
            TodaySection()
            TopActionsSection()
            footer
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.top, 4)
        .padding(.bottom, Metrics.gutter)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text(Loc.t("app.name")).font(Typo.title)
            Spacer()
            if !state.isTrusted {
                Pill(Loc.t("status.waiting"), tone: .warning)
            } else if state.isPaused {
                Pill(Loc.t("status.paused"), tone: .neutral)
            } else {
                Pill(Loc.t("status.tracking"), tone: .accent)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
    }

    private var footer: some View {
        HStack(spacing: 4) {
            Button {
                state.isPaused.toggle()
            } label: {
                Label(Loc.t(state.isPaused ? "footer.resume" : "footer.pause"),
                      systemImage: state.isPaused ? "play.fill" : "pause.fill")
            }
            .buttonStyle(QuietButtonStyle())
            Spacer()
            Button {
                route = .settings
            } label: {
                Label(Loc.t("footer.settings"), systemImage: "gearshape")
            }
            .buttonStyle(QuietButtonStyle())
            Button {
                NSApp.terminate(nil)
            } label: {
                Label(Loc.t("footer.quit"), systemImage: "power")
            }
            .buttonStyle(QuietButtonStyle())
        }
        .padding(.top, 2)
    }
}
