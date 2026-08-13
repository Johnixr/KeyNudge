import Foundation

/// Turns the Accessibility API's description of a menu item's key equivalent
/// (AXMenuItemCmdChar / CmdVirtualKey / CmdGlyph / CmdModifiers) into the
/// display string macOS itself would draw, e.g. "⇧⌘T" or "⌃F2".
///
/// Pure functions — this is the part of the tracker that is unit-tested.
public enum ShortcutFormatter {

    /// AXMenuItemCmdModifiers is the Carbon MenuItemModifiers bitmask:
    /// bit 0 = shift, bit 1 = option, bit 2 = control, bit 3 = NO command.
    /// (Command is present by default; bit 3 removes it.)
    public static func modifierPrefix(_ modifiers: Int) -> String {
        var prefix = ""
        if modifiers & 0b100 != 0 { prefix += "⌃" }
        if modifiers & 0b010 != 0 { prefix += "⌥" }
        if modifiers & 0b001 != 0 { prefix += "⇧" }
        if modifiers & 0b1000 == 0 { prefix += "⌘" }
        return prefix
    }

    public static func format(char: String?, virtualKey: Int?, glyph: Int?, modifiers: Int?) -> String? {
        guard let key = keyLabel(char: char, virtualKey: virtualKey, glyph: glyph) else { return nil }
        return modifierPrefix(modifiers ?? 0) + key
    }

    static func keyLabel(char: String?, virtualKey: Int?, glyph: Int?) -> String? {
        if let glyph, let mapped = glyphLabels[glyph] {
            return mapped
        }
        if let char, let mapped = charLabel(char) {
            return mapped
        }
        if let virtualKey, let mapped = virtualKeyLabels[virtualKey] {
            return mapped
        }
        return nil
    }

    static func charLabel(_ raw: String) -> String? {
        guard let scalar = raw.unicodeScalars.first else { return nil }
        switch scalar.value {
        case 0x08, 0x7F: return "⌫"
        case 0x09: return "⇥"
        case 0x0D, 0x03: return "↩"
        case 0x1B: return "⎋"
        case 0x20: return "Space"
        // Function/arrow keys arrive as private-use scalars (NSF1FunctionKey
        // family); those are handled by glyph/virtual-key maps instead.
        case 0xF700...0xF8FF: return nil
        default:
            return scalar.value < 0x20 ? nil : raw.uppercased()
        }
    }

    /// Carbon menu glyph codes (kMenu*Glyph) → display.
    static let glyphLabels: [Int: String] = [
        2: "⇥", 3: "⇤", 4: "⌤", 5: "⇧", 6: "⌃", 7: "⌥", 9: "Space",
        10: "⌦", 11: "↩", 23: "⌫", 27: "⎋", 28: "⌧",
        98: "⇞", 99: "⇪", 100: "←", 101: "→", 102: "↖", 103: "Help",
        104: "↑", 105: "↘", 106: "↓", 107: "⇟",
        111: "F1", 112: "F2", 113: "F3", 114: "F4", 115: "F5", 116: "F6",
        117: "F7", 118: "F8", 119: "F9", 120: "F10", 121: "F11", 122: "F12",
        123: "F13", 124: "F14", 125: "F15",
    ]

    /// macOS virtual key codes (kVK_*) → display, for items that publish a
    /// virtual key but no char/glyph.
    static let virtualKeyLabels: [Int: String] = [
        36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "⎋", 76: "⌤",
        115: "↖", 116: "⇞", 117: "⌦", 119: "↘", 121: "⇟",
        123: "←", 124: "→", 125: "↓", 126: "↑",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        105: "F13", 107: "F14", 113: "F15",
    ]
}
