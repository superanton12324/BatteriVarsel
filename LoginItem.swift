import AppKit
import ServiceManagement

/// Starts the app every time you log in. It is turned on the first time the app runs.
enum LoginItem {
    private static let setUpKey = "loginItemSetUp"

    static var isOn: Bool {
        let status = SMAppService.mainApp.status
        return status == .enabled || status == .requiresApproval
    }

    static func setUpFirstTime() {
        guard !UserDefaults.standard.bool(forKey: setUpKey) else { return }
        UserDefaults.standard.set(true, forKey: setUpKey)
        set(true)
    }

    static func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Batteri-varsel: could not change the login item: \(error.localizedDescription)")
        }
    }
}
