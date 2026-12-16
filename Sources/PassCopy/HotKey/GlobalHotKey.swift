import Carbon
import Foundation

/// System-wide hotkey via Carbon `RegisterEventHotKey` (no Accessibility permission needed).
@MainActor
final class GlobalHotKey {
    /// ⌘⇧P — the single place the Quick Access shortcut is defined.
    static let quickAccess = (keyCode: UInt32(kVK_ANSI_P), modifiers: UInt32(cmdKey | shiftKey))

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    fileprivate let handler: () -> Void

    init?(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        self.handler = handler
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let installStatus = InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let userData else { return noErr }
            let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
            MainActor.assumeIsolated { hotKey.handler() }
            return noErr
        }, 1, &spec, selfPtr, &handlerRef)
        let id = EventHotKeyID(signature: OSType(0x5043_5059), id: 1) // 'PCPY'
        let registerStatus = RegisterEventHotKey(keyCode, modifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef)
        guard installStatus == noErr, registerStatus == noErr else {
            NSLog("PassCopy: failed to register hotkey (install \(installStatus), register \(registerStatus))")
            return nil
        }
    }
}
