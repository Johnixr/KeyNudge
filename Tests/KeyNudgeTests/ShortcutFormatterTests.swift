import Testing
@testable import KeyNudgeCore

@Suite struct ShortcutFormatterTests {
    @Test func plainCommandChar() {
        #expect(ShortcutFormatter.format(char: "t", virtualKey: nil, glyph: nil, modifiers: 0) == "⌘T")
    }

    @Test func shiftCommand() {
        #expect(ShortcutFormatter.format(char: "s", virtualKey: nil, glyph: nil, modifiers: 1) == "⇧⌘S")
    }

    @Test func optionCommand() {
        #expect(ShortcutFormatter.format(char: "w", virtualKey: nil, glyph: nil, modifiers: 2) == "⌥⌘W")
    }

    @Test func controlWithoutCommand() {
        // bit 2 = control, bit 3 = no command
        #expect(ShortcutFormatter.format(char: "f", virtualKey: nil, glyph: nil, modifiers: 4 | 8) == "⌃F")
    }

    @Test func allModifiersOrderedControlOptionShiftCommand() {
        #expect(ShortcutFormatter.format(char: "a", virtualKey: nil, glyph: nil, modifiers: 1 | 2 | 4) == "⌃⌥⇧⌘A")
    }

    @Test func specialChars() {
        #expect(ShortcutFormatter.format(char: "\r", virtualKey: nil, glyph: nil, modifiers: 0) == "⌘↩")
        #expect(ShortcutFormatter.format(char: "\u{08}", virtualKey: nil, glyph: nil, modifiers: 0) == "⌘⌫")
        #expect(ShortcutFormatter.format(char: "\t", virtualKey: nil, glyph: nil, modifiers: 0) == "⌘⇥")
        #expect(ShortcutFormatter.format(char: " ", virtualKey: nil, glyph: nil, modifiers: 0) == "⌘Space")
    }

    @Test func glyphBeatsChar() {
        // F11 as glyph 121 with a garbage char: glyph wins.
        #expect(ShortcutFormatter.format(char: "\u{F70E}", virtualKey: nil, glyph: 121, modifiers: 0) == "⌘F11")
    }

    @Test func functionKeyCharFallsThroughToVirtualKey() {
        // Private-use function-key scalar is not printable; kVK 122 = F1.
        #expect(ShortcutFormatter.format(char: "\u{F704}", virtualKey: 122, glyph: nil, modifiers: 8) == "F1")
    }

    @Test func arrowVirtualKeys() {
        #expect(ShortcutFormatter.format(char: nil, virtualKey: 123, glyph: nil, modifiers: 0) == "⌘←")
        #expect(ShortcutFormatter.format(char: nil, virtualKey: 126, glyph: nil, modifiers: 2) == "⌥⌘↑")
    }

    @Test func noKeyMeansNoShortcut() {
        #expect(ShortcutFormatter.format(char: nil, virtualKey: nil, glyph: nil, modifiers: 0) == nil)
        #expect(ShortcutFormatter.format(char: "", virtualKey: nil, glyph: nil, modifiers: 0) == nil)
        // Glyph 0 = null glyph, unknown vk: still nothing.
        #expect(ShortcutFormatter.format(char: nil, virtualKey: 999, glyph: 0, modifiers: 0) == nil)
    }

    @Test func lowercaseIsUppercased() {
        #expect(ShortcutFormatter.format(char: "n", virtualKey: nil, glyph: nil, modifiers: 0) == "⌘N")
    }
}
