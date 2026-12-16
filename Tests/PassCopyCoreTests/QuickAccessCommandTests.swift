import AppKit
import Testing
@testable import PassCopyCore

@Suite struct QuickAccessCommandTests {
    private func cmd(_ code: UInt16, _ chars: String? = nil, _ mods: NSEvent.ModifierFlags = []) -> QuickAccessCommand? {
        QuickAccessCommand.from(keyCode: code, charactersIgnoringModifiers: chars, modifiers: mods)
    }

    @Test func arrowsEscapeReturn() {
        #expect(cmd(126) == .moveUp)
        #expect(cmd(125) == .moveDown)
        #expect(cmd(53) == .dismiss)
        #expect(cmd(36, "\r") == .swallow)
        #expect(cmd(76) == .swallow)
    }

    @Test func copyShortcuts() {
        #expect(cmd(8, "c", [.command, .shift]) == .copyPassword)
        #expect(cmd(8, "C", [.command, .shift]) == .copyPassword)
        #expect(cmd(32, "u", [.command, .shift]) == .copyUsername)
        // Device-dependent bits (e.g. caps lock, numeric pad) must not matter.
        #expect(cmd(8, "c", [.command, .shift, .capsLock]) == .copyPassword)
    }

    @Test func otherKeysPassThrough() {
        #expect(cmd(8, "c", [.command]) == nil)
        #expect(cmd(8, "c", [.command, .shift, .option]) == nil)
        #expect(cmd(35, "p") == nil)
        #expect(cmd(0, "a") == nil)
    }
}
