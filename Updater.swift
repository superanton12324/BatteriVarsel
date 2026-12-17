import AppKit
import CryptoKit

// Finds the newest release on GitHub, checks the download and replaces the app with it.

struct UpdateError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

struct Release: Decodable {
    struct Asset: Decodable {
        let name: String
        let digest: String?
        let browser_download_url: URL
    }

    let tag_name: String
    let assets: [Asset]

    var version: String { tag_name.hasPrefix("v") ? String(tag_name.dropFirst()) : tag_name }
}

enum Updater {
    static let repo = "superanton12324/BatteriVarsel"
    static let page = URL(string: "https://github.com/\(repo)")!

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    static func isNewer(_ version: String, than other: String) -> Bool {
        version.compare(other, options: .numeric) == .orderedDescending
    }

    static func latest() async throws -> Release {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw UpdateError("GitHub svarede ikke som forventet. Prøv igen senere.")
        }
        return try JSONDecoder().decode(Release.self, from: data)
    }

    /// Replaces this app with the release. Nothing is changed until every check has passed.
    static func install(_ release: Release) async throws {
        let app = Bundle.main.bundleURL
        let files = FileManager.default
        // An app opened straight from the DMG or the Downloads folder runs from a read-only copy.
        guard app.pathExtension == "app", !app.path.contains("/AppTranslocation/"),
              files.isWritableFile(atPath: app.deletingLastPathComponent().path) else {
            throw UpdateError("Flyt Batteri-varsel til mappen Programmer, åbn den derfra, og prøv igen.")
        }
        guard let asset = release.assets.first(where: { $0.name == "Batteri-varsel.dmg" }),
              asset.browser_download_url.absoluteString.hasPrefix("https://github.com/\(repo)/"),
              let digest = asset.digest, digest.hasPrefix("sha256:") else {
            throw UpdateError("Den nye version mangler en fil, der kan hentes.")
        }

        let work = files.temporaryDirectory.appendingPathComponent("batteri-varsel-\(UUID().uuidString)")
        try files.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: work) }

        let (download, response) = try await URLSession.shared.download(from: asset.browser_download_url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw UpdateError("Filen kunne ikke hentes fra GitHub.")
        }
        let dmg = work.appendingPathComponent("update.dmg")
        try files.moveItem(at: download, to: dmg)

        let hash = SHA256.hash(data: try Data(contentsOf: dmg)).map { String(format: "%02x", $0) }.joined()
        guard "sha256:" + hash == digest.lowercased() else {
            throw UpdateError("Den hentede fil er beskadiget. Prøv igen.")
        }

        let mount = work.appendingPathComponent("mount")
        try files.createDirectory(at: mount, withIntermediateDirectories: true)
        try run("/usr/bin/hdiutil", "attach", "-nobrowse", "-readonly", "-mountpoint", mount.path, dmg.path)
        defer { try? run("/usr/bin/hdiutil", "detach", "-force", mount.path) }

        // The copy is placed on the same disk as the app, so the swap happens in one step.
        let staging = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? files.removeItem(at: staging) }
        let fresh = staging.appendingPathComponent("Batteri-varsel.app")
        try files.copyItem(at: mount.appendingPathComponent("Batteri-varsel.app"), to: fresh)

        try run("/usr/bin/codesign", "--verify", "--deep", "--strict", fresh.path)
        let plist = NSDictionary(contentsOf: fresh.appendingPathComponent("Contents/Info.plist"))
        guard plist?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
              plist?["CFBundleShortVersionString"] as? String == release.version else {
            throw UpdateError("Den hentede app passer ikke til version \(release.version).")
        }
        _ = try files.replaceItemAt(app, withItemAt: fresh)
    }

    /// Opens the new version as soon as this one has quit.
    static func relaunch() throws {
        let helper = Process()
        helper.executableURL = URL(fileURLWithPath: "/bin/sh")
        helper.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; open -n \"$2\"", "sh",
                            String(ProcessInfo.processInfo.processIdentifier), Bundle.main.bundlePath]
        try helper.run()
    }

    private static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw UpdateError("Opdateringen kunne ikke pakkes ud og kontrolleres.")
        }
    }
}

// MARK: - Menu item

final class UpdateMenu: NSObject {
    let item = NSMenuItem(title: "Søg efter opdateringer…", action: #selector(check), keyEquivalent: "")

    override init() {
        super.init()
        item.target = self
    }

    @objc private func check() {
        Task { @MainActor in
            busy("Søger efter opdateringer…")
            defer { ready() }
            do {
                let release = try await Updater.latest()
                guard Updater.isNewer(release.version, than: Updater.currentVersion) else {
                    ask("Du har den nyeste version", "Batteri-varsel \(Updater.currentVersion) er installeret.", ["OK"])
                    return
                }
                guard ask("Batteri-varsel \(release.version) er klar",
                          "Du har version \(Updater.currentVersion). Appen henter den nye version og genstarter.",
                          ["Opdater", "Ikke nu"]) else { return }
                busy("Henter opdatering…")
                try await Updater.install(release)
                try Updater.relaunch()
                NSApp.terminate(nil)
            } catch {
                if ask("Opdateringen mislykkedes", error.localizedDescription, ["OK", "Åbn GitHub"]) == false {
                    NSWorkspace.shared.open(Updater.page)
                }
            }
        }
    }

    private func busy(_ title: String) {
        item.title = title
        item.isEnabled = false
    }

    private func ready() {
        item.title = "Søg efter opdateringer…"
        item.isEnabled = true
    }

    /// Returns true when the first button was chosen.
    @discardableResult
    private func ask(_ title: String, _ text: String, _ buttons: [String]) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        buttons.forEach { alert.addButton(withTitle: $0) }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }
}
