import AppKit
import SwiftUI

// Design tokens.
//
// The layout system (Control Center-style modules, two-line rows, circular
// state glyphs, one accent spent only where emphasis is earned) follows the
// UseMyAgents desktop app. KeyNudge keeps the same neutral ink-on-paper
// chrome but carries its own accent: a vivid keyboard blue (#0A84FF) used
// for "on" states, unread badges and the single primary action of a screen.
// Chrome is ink and neutral grays; monospace for anything counted or typed.
// Light/dark follow `NSApp.effectiveAppearance`: no forced theme.

public enum Palette {
    private static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }

    private static func hex(_ value: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: alpha
        )
    }

    public static let background = dynamic(light: hex(0xF7F7F8), dark: hex(0x0B0C0D))
    public static let surface = dynamic(light: hex(0xFFFFFF), dark: hex(0x151618))
    public static let surfaceAlt = dynamic(light: hex(0xEFF0F1), dark: hex(0x1D1F21))
    public static let border = dynamic(light: hex(0xE4E5E7), dark: hex(0x282B2E))
    public static let borderStrong = dynamic(light: hex(0xC7CACD), dark: hex(0x3C4045))
    public static let text = dynamic(light: hex(0x0C0E10), dark: hex(0xF2F3F4))
    public static let textSecondary = dynamic(light: hex(0x3E4348), dark: hex(0xC3C7CB))
    public static let textTertiary = dynamic(light: hex(0x6E747A), dark: hex(0x858C93))
    /// The brand blue, for fills/rings/dots/"on" states — NOT a text color.
    public static let accent = dynamic(light: hex(0x0A84FF), dark: hex(0x0A84FF))
    public static let accentHover = dynamic(light: hex(0x006EE6), dark: hex(0x3D9BFF))
    /// Readable blue for text sitting on bg/surface.
    public static let accentInk = dynamic(light: hex(0x0060C7), dark: hex(0x63AFFF))
    public static let accentSoft = dynamic(light: hex(0xE1EFFF), dark: hex(0x0C2A47))
    /// Default strong-action fill (ink button, paper label).
    public static let ink = dynamic(light: hex(0x111315), dark: hex(0xF2F3F4))
    public static let inkHover = dynamic(light: hex(0x2A2D30), dark: hex(0xD9DBDD))
    public static let onInk = dynamic(light: hex(0xFFFFFF), dark: hex(0x0B0C0D))
    public static let positive = dynamic(light: hex(0x128A38), dark: hex(0x4FE47A))
    public static let warning = dynamic(light: hex(0xA16207), dark: hex(0xEAB308))
    public static let danger = dynamic(light: hex(0xD92D20), dark: hex(0xF87171))

    /// Badge fills: semantic hue at 15% (light) / 25% (dark).
    public static let positiveSoft = dynamic(light: hex(0x128A38, alpha: 0.15), dark: hex(0x4FE47A, alpha: 0.25))
    public static let warningSoft = dynamic(light: hex(0xA16207, alpha: 0.15), dark: hex(0xEAB308, alpha: 0.25))
    public static let dangerSoft = dynamic(light: hex(0xD92D20, alpha: 0.15), dark: hex(0xF87171, alpha: 0.25))
    /// Text on top of the accent fill.
    public static let onAccent = Color(nsColor: hex(0xFFFFFF))
}

/// Body never drops below 13pt (macOS Headline/Body); every counted number is
/// monospace with tabular figures.
public enum Typo {
    public static let title = Font.system(size: 15, weight: .semibold)
    /// Title of a module row — the "Wi-Fi" line of a Control Center block.
    public static let rowTitle = Font.system(size: 13, weight: .medium)
    /// Second line of a module row. 11pt = macOS Subheadline.
    public static let rowSubtitle = Font.system(size: 11, weight: .regular)
    public static let body = Font.system(size: 13, weight: .regular)
    public static let bodyStrong = Font.system(size: 13, weight: .medium)
    public static let caption = Font.system(size: 11, weight: .regular)
    public static let captionStrong = Font.system(size: 11, weight: .medium)
    /// Row-level ledger figure: big enough to be the point of its line.
    public static let rowMetric = Font.system(size: 20, weight: .semibold, design: .monospaced).monospacedDigit()
    /// Inline ledger numbers: counts inside a row.
    public static let numeric = Font.system(size: 11, weight: .medium, design: .monospaced).monospacedDigit()
    /// Commands, ids, keys.
    public static let mono = Font.system(size: 11, weight: .regular, design: .monospaced)
    /// A keyboard shortcut shown as the point of its row.
    public static let keycap = Font.system(size: 12, weight: .medium, design: .monospaced)
}

public enum Metrics {
    public static let popoverWidth: CGFloat = 360
    public static let gutter: CGFloat = 12
    public static let radiusSmall: CGFloat = 6
    /// Also the module radius.
    public static let radiusMedium: CGFloat = 10
    /// Gap between modules — tight, so they tile into one panel instead of
    /// drifting apart into separate cards.
    public static let moduleGap: CGFloat = 8
    /// Diameter of the circular state glyph that leads every module row.
    public static let glyph: CGFloat = 28
    /// Left inset of a divider between module rows: it starts where the text
    /// starts, so the glyph column reads as one continuous rail.
    public static var rowDividerInset: CGFloat { rowPadding + glyph + rowGlyphGap }
    public static let rowPadding: CGFloat = 12
    public static let rowGlyphGap: CGFloat = 8
    public static let rowVertical: CGFloat = 8
    public static let rowVerticalLoose: CGFloat = 12
}

// MARK: - Modules
//
// The popover is built from modules, borrowed structurally from the macOS
// Control Center: one rounded block per subject, rows of at most two lines
// inside it, a circular glyph on the left carrying state by fill, and
// everything else pushed behind a drill-down.

/// One Control Center block: a rounded surface holding rows.
public struct Module<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    /// Fill and a hairline, and no shadow at all: the popover window carries
    /// the only shadow in the picture; modules separate by fill contrast.
    public var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.radiusMedium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.radiusMedium, style: .continuous)
                    .strokeBorder(Palette.border, lineWidth: 1)
            )
    }
}

/// Naming line inside a module — "电池 … 67%". Sentence case at row-title
/// size, not a tracked uppercase eyebrow.
public struct ModuleTitleRow<Trailing: View>: View {
    private let title: String
    private let trailing: Trailing

    public init(_ titleKey: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = Loc.t(titleKey)
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(Typo.rowTitle)
                .foregroundStyle(Palette.text)
            Spacer(minLength: 4)
            trailing
        }
        .padding(.horizontal, Metrics.rowPadding)
        .padding(.top, Metrics.rowVerticalLoose)
        .padding(.bottom, Metrics.rowVertical)
    }
}

extension ModuleTitleRow where Trailing == EmptyView {
    public init(_ titleKey: String) {
        self.init(titleKey) { EmptyView() }
    }
}

/// Fill of a circular state glyph. Exactly two cases — on/live gets the
/// accent, everything else is flat gray. Severity is carried by text color,
/// never by tinting the disc as well.
public enum GlyphFill {
    case on
    case off
}

/// Circular state glyph: the Control Center tell where a filled circle means
/// "on" and a flat gray one means "off".
public struct GlyphBadge<Content: View>: View {
    private let fill: GlyphFill
    private let size: CGFloat
    private let content: Content

    public init(_ fill: GlyphFill, size: CGFloat = Metrics.glyph, @ViewBuilder content: () -> Content) {
        self.fill = fill
        self.size = size
        self.content = content()
    }

    public var body: some View {
        ZStack {
            Circle().fill(fill == .on ? Palette.accent : Palette.surfaceAlt)
            content.foregroundStyle(fill == .on ? Palette.onAccent : Palette.textSecondary)
        }
        .frame(width: size, height: size)
    }
}

/// A two-line module row: glyph, title, one line of status, optional trailing
/// control. The two-line ceiling is the whole discipline of this layout — if
/// a fact does not fit here it belongs elsewhere, not squeezed into a third
/// line.
public struct ModuleRow<Glyph: View, Trailing: View>: View {
    private let title: String
    private let subtitle: String?
    private let subtitleTone: Color
    private let subtitleLines: Int
    private let glyph: Glyph
    private let trailing: Trailing

    public init(title: String,
                subtitle: String? = nil,
                subtitleTone: Color = Palette.textTertiary,
                subtitleLines: Int = 1,
                @ViewBuilder glyph: () -> Glyph,
                @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.subtitleTone = subtitleTone
        self.subtitleLines = subtitleLines
        self.glyph = glyph()
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: Metrics.rowGlyphGap) {
            glyph
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typo.rowTitle)
                    .foregroundStyle(Palette.text)
                    .lineLimit(1)
                if let subtitle {
                    Text(subtitle)
                        .font(Typo.rowSubtitle)
                        .foregroundStyle(subtitleTone)
                        .lineLimit(subtitleLines)
                        .fixedSize(horizontal: false, vertical: subtitleLines > 1)
                }
            }
            Spacer(minLength: 6)
            trailing
        }
        .padding(.horizontal, Metrics.rowPadding)
        .padding(.vertical, Metrics.rowVertical)
    }
}

extension ModuleRow where Trailing == EmptyView {
    public init(title: String,
                subtitle: String? = nil,
                subtitleTone: Color = Palette.textTertiary,
                subtitleLines: Int = 1,
                @ViewBuilder glyph: () -> Glyph) {
        self.init(title: title, subtitle: subtitle, subtitleTone: subtitleTone,
                  subtitleLines: subtitleLines, glyph: glyph) { EmptyView() }
    }
}

/// Hairline between module rows, inset to the text column.
public struct RowDivider: View {
    private let inset: CGFloat

    public init(inset: CGFloat = Metrics.rowDividerInset) {
        self.inset = inset
    }

    public var body: some View {
        Rectangle()
            .fill(Palette.border)
            .frame(height: 1)
            .padding(.leading, inset)
    }
}

/// A keyboard shortcut drawn as a physical keycap: monospace on a raised
/// surface with a hairline. The one place in the app where the payload IS a
/// key combination, so it earns its own chrome.
public struct KeyCap: View {
    private let shortcut: String

    public init(_ shortcut: String) {
        self.shortcut = shortcut
    }

    public var body: some View {
        Text(shortcut)
            .font(Typo.keycap)
            .foregroundStyle(Palette.text)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Palette.surfaceAlt, in: RoundedRectangle(cornerRadius: Metrics.radiusSmall, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.radiusSmall, style: .continuous)
                    .strokeBorder(Palette.borderStrong, lineWidth: 1)
            )
            .lineLimit(1)
            .fixedSize()
    }
}

/// Press feedback for a whole row that acts as a button. No fill of its own:
/// the row already sits on a surface.
public struct RowButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.55 : 1)
    }
}

/// Wax-seal status pill: small caps, tight tracking, tinted fill + 35% border.
public struct Pill: View {
    public enum Tone { case neutral, positive, warning, danger, accent }

    private let text: String
    private let tone: Tone
    private let uppercased: Bool

    public init(_ text: String, tone: Tone = .neutral, uppercased: Bool = true) {
        self.text = text
        self.tone = tone
        self.uppercased = uppercased
    }

    private var foreground: Color {
        switch tone {
        case .neutral: return Palette.textTertiary
        case .positive: return Palette.positive
        case .warning: return Palette.warning
        case .danger: return Palette.danger
        case .accent: return Palette.accentInk
        }
    }

    private var background: Color {
        switch tone {
        case .neutral: return Palette.surfaceAlt
        case .positive: return Palette.positiveSoft
        case .warning: return Palette.warningSoft
        case .danger: return Palette.dangerSoft
        case .accent: return Palette.accentSoft
        }
    }

    private var stroke: Color {
        tone == .neutral ? Palette.border : foreground.opacity(0.35)
    }

    public var body: some View {
        Text(uppercased ? text.uppercased() : text)
            .font(uppercased ? Typo.captionStrong : Typo.numeric)
            .kerning(0.4)
            .foregroundStyle(foreground)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(background, in: Capsule())
            .overlay(Capsule().strokeBorder(stroke, lineWidth: 1))
            .lineLimit(1)
    }
}

/// Primary action: ink fill — the accent is for states, not chrome.
public struct AccentButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typo.bodyStrong)
            .foregroundStyle(Palette.onInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(configuration.isPressed ? Palette.inkHover : Palette.ink)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.radiusMedium, style: .continuous))
            .offset(y: configuration.isPressed ? 1 : 0)
            .contentShape(Rectangle())
    }
}

/// Ghost/tertiary action: no border, muted ink, surface-2 on press.
public struct QuietButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typo.captionStrong)
            .foregroundStyle(configuration.isPressed ? Palette.text : Palette.textTertiary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(configuration.isPressed ? Palette.surfaceAlt : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.radiusSmall, style: .continuous))
            .contentShape(Rectangle())
    }
}
