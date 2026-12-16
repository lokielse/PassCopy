import AppKit

public enum QuickAccessCommand: Equatable, Sendable {
    case moveUp, moveDown, copyPassword, copyUsername, dismiss, swallow
}

extension QuickAccessCommand {
    static let upArrow: UInt16 = 126
    static let downArrow: UInt16 = 125
    static let escape: UInt16 = 53
    static let returnKey: UInt16 = 36
    static let enterKey: UInt16 = 76

    /// Maps a key-down event in the Quick Access panel to a command.
    /// Returns nil when the event should go to the search field. While an input method is
    /// composing (marked text), navigation/Return/Esc belong to the input method.
    public static func from(keyCode: UInt16, charactersIgnoringModifiers: String?, modifiers: NSEvent.ModifierFlags, isComposing: Bool = false) -> QuickAccessCommand? {
        let mods = modifiers.intersection([.command, .shift, .option, .control])
        if !isComposing {
            switch keyCode {
            case upArrow where mods.isEmpty: return .moveUp
            case downArrow where mods.isEmpty: return .moveDown
            case escape: return .dismiss
            case returnKey, enterKey: return .swallow
            default: break
            }
        }
        guard mods == [.command, .shift] else { return nil }
        switch charactersIgnoringModifiers?.lowercased() {
        case "c": return .copyPassword
        case "u": return .copyUsername
        default: return nil
        }
    }
}
