import Foundation
import ServiceManagement

enum LaunchAtLogin {
    private static let configuredKey = "didConfigureLaunchAtLogin"

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func set(_ on: Bool) throws {
        if on {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    /// Turns launch-at-login on the first time the app runs (default on, per spec).
    static func configureDefaultIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: configuredKey) else { return }
        try? set(true)
        defaults.set(true, forKey: configuredKey)
    }
}
