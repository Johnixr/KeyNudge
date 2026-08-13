import AppKit
import ServiceManagement
import SwiftUI

/// Settings as a page inside the popover (never a sheet — see PopoverView).
struct SettingsPage: View {
    @EnvironmentObject private var state: AppState
    let onBack: () -> Void

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var confirmingReset = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.moduleGap) {
            header
            behaviorModule
            dataModule
            aboutModule
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.top, 4)
        .padding(.bottom, Metrics.gutter)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button {
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(QuietButtonStyle())
            .help(Loc.t("common.back"))
            Text(Loc.t("settings.title")).font(Typo.title)
            Spacer()
        }
        .padding(.top, 8)
    }

    private var behaviorModule: some View {
        Module {
            ModuleRow(title: Loc.t("settings.threshold"),
                      subtitle: Loc.t("settings.threshold.desc"),
                      subtitleLines: 2) {
                GlyphBadge(.off) {
                    Image(systemName: "bell.badge").font(.system(size: 11, weight: .medium))
                }
            } trailing: {
                Stepper(value: $state.threshold, in: 1...10) {
                    Text("\(state.threshold)")
                        .font(Typo.numeric)
                        .frame(minWidth: 16, alignment: .trailing)
                }
            }
            RowDivider()
            ModuleRow(title: Loc.t("settings.launchAtLogin"),
                      subtitle: Loc.t("settings.launchAtLogin.desc"),
                      subtitleLines: 2) {
                GlyphBadge(launchAtLogin ? .on : .off) {
                    Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 11, weight: .medium))
                }
            } trailing: {
                Toggle("", isOn: Binding(
                    get: { launchAtLogin },
                    set: { enabled in
                        do {
                            if enabled {
                                try SMAppService.mainApp.register()
                            } else {
                                try SMAppService.mainApp.unregister()
                            }
                        } catch {
                            // Unbundled dev runs (swift run) land here.
                        }
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
            }
        }
    }

    private var dataModule: some View {
        Module {
            ModuleRow(title: Loc.t(confirmingReset ? "settings.reset.confirm" : "settings.reset"),
                      subtitle: Loc.t("settings.reset.desc"),
                      subtitleLines: 2) {
                GlyphBadge(.off) {
                    Image(systemName: "trash").font(.system(size: 11, weight: .medium))
                }
            } trailing: {
                Button(Loc.t(confirmingReset ? "settings.reset.confirm" : "settings.reset")) {
                    if confirmingReset {
                        state.resetData()
                        confirmingReset = false
                    } else {
                        confirmingReset = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            confirmingReset = false
                        }
                    }
                }
                .buttonStyle(QuietButtonStyle())
                .foregroundStyle(Palette.danger)
            }
        }
    }

    private var aboutModule: some View {
        Module {
            ModuleRow(title: Loc.t("app.name"),
                      subtitle: Loc.t("settings.privacy"),
                      subtitleLines: 3) {
                GlyphBadge(.off) {
                    Image(systemName: "hand.raised").font(.system(size: 11, weight: .medium))
                }
            } trailing: {
                Text("\(Loc.t("settings.version")) \(appVersion)")
                    .font(Typo.caption)
                    .foregroundStyle(Palette.textTertiary)
            }
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }
}
