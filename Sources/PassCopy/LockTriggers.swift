import AppKit

/// Calls `onLock` when the screen locks or the Mac goes to sleep. Lives for the app's lifetime.
@MainActor
final class LockTriggers {
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []

    init(onLock: @escaping @MainActor () -> Void) {
        let distributed = DistributedNotificationCenter.default()
        let workspace = NSWorkspace.shared.notificationCenter
        let handler: @Sendable (Notification) -> Void = { _ in Task { @MainActor in onLock() } }
        observers.append((distributed, distributed.addObserver(
            forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main, using: handler)))
        observers.append((workspace, workspace.addObserver(
            forName: NSWorkspace.willSleepNotification, object: nil, queue: .main, using: handler)))
    }
}
