import AppKit
import IOKit.ps
import ImageIO
import UniformTypeIdentifiers
import UserNotifications

// MARK: - Battery

struct BatteryReading {
    let percent: Int
    let onBattery: Bool
}

func readBattery() -> BatteryReading? {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
          let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
    else { return nil }

    for source in sources {
        guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
              (desc[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType,
              let current = desc[kIOPSCurrentCapacityKey] as? Int,
              let capacity = desc[kIOPSMaxCapacityKey] as? Int,
              capacity > 0
        else { continue }

        let onBattery = (desc[kIOPSPowerSourceStateKey] as? String) == kIOPSBatteryPowerValue
        let percent = Int((Double(current) / Double(capacity) * 100).rounded())
        return BatteryReading(percent: percent, onBattery: onBattery)
    }
    return nil
}

// MARK: - Notifications

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifier()

    func setUp() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert]) { granted, error in
            if !granted {
                NSLog("BatteriVarsel: notifikationer er ikke tilladt. Slå dem til under Systemindstillinger > Notifikationer.")
            }
            if let error { NSLog("BatteriVarsel: \(error.localizedDescription)") }
        }
    }

    /// Show banners even though the app has no windows.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list])
    }

    func sendDrop(from: Int, to: Int, drop: Int) {
        PopupController.shared.show(from: from, to: to, drop: drop)
    }
}

// MARK: - Animation for the popup and the GIF

enum BatteryAnimation {
    static let canvas = CGSize(width: 720, height: 400)
    static let frameCount = 36
    static let frameDelay = 0.04
    static let holdDelay = 3.0

    static func makeGIF(from: Int, to: Int, drop: Int) -> URL? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("batteri-\(UUID().uuidString).gif")
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frameCount, nil)
        else { return nil }

        // The first frame is also the static preview in the banner, so it shows the
        // final state (35 %, −5 %). The animation then lets the lost charge fade into the glass.
        for i in 0..<frameCount {
            let p = Double(i) / Double(frameCount - 1)
            let ghost = 1 - easeInOut(clamp((p - 0.15) / 0.6))
            let lift = sin(p * Double.pi) * 8

            guard let image = drawFrame(level: Double(to),
                                        shown: to,
                                        lost: Double(from - to),
                                        ghost: ghost,
                                        deltaText: "\u{2212}\(drop) %",
                                        deltaAlpha: 1,
                                        deltaRise: lift)
            else { continue }

            let delay = i == frameCount - 1 ? holdDelay : frameDelay
            let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary
            CGImageDestinationAddImage(dest, image, props)
        }

        return CGImageDestinationFinalize(dest) ? url : nil
    }

    /// One frame of the drop animation, with the same timing as the GIF.
    static func frame(at i: Int, from: Int, to: Int, drop: Int) -> CGImage? {
        let p = Double(i) / Double(frameCount - 1)
        let ghost = 1 - easeInOut(clamp((p - 0.15) / 0.6))
        let lift = sin(p * Double.pi) * 8
        return drawFrame(level: Double(to), shown: to, lost: Double(from - to), ghost: ghost,
                         deltaText: "\u{2212}\(drop) %", deltaAlpha: 1, deltaRise: lift)
    }

    static func drawFrame(level: Double, shown: Int, lost: Double, ghost: Double,
                          deltaText: String, deltaAlpha: Double, deltaRise: Double) -> CGImage? {
        let w = Int(canvas.width), h = Int(canvas.height)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        defer { NSGraphicsContext.restoreGraphicsState() }

        // Transparent outside the glass card. GIF only supports on/off transparency,
        // so the glass look is a light gradient with a bright rim, not real blur.
        let glassRect = NSRect(origin: .zero, size: canvas).insetBy(dx: 6, dy: 6)
        let glass = NSBezierPath(roundedRect: glassRect, xRadius: 56, yRadius: 56)
        NSGradient(colors: [NSColor(srgbRed: 1.00, green: 1.00, blue: 1.00, alpha: 1),
                            NSColor(srgbRed: 0.93, green: 0.95, blue: 0.98, alpha: 1),
                            NSColor(srgbRed: 0.80, green: 0.86, blue: 0.93, alpha: 1)],
                   atLocations: [0, 0.45, 1], colorSpace: .sRGB)?
            .draw(in: glass, angle: -90)
        glass.lineWidth = 6
        NSColor(srgbRed: 1.00, green: 1.00, blue: 1.00, alpha: 1).setStroke()
        glass.stroke()

        // Battery body and terminal.
        let gray = NSColor(srgbRed: 0.56, green: 0.56, blue: 0.58, alpha: 1)
        let body = NSRect(x: 155, y: 150, width: 390, height: 120)

        let outline = NSBezierPath(roundedRect: body.insetBy(dx: 4.5, dy: 4.5), xRadius: 26, yRadius: 26)
        outline.lineWidth = 9
        gray.setStroke()
        outline.stroke()

        gray.setFill()
        NSBezierPath(roundedRect: NSRect(x: 551, y: 190, width: 14, height: 40), xRadius: 6, yRadius: 6).fill()

        // Charge level.
        let clamped = max(0, min(100, level))
        let innerWidth = (body.width - 28) * CGFloat(clamped / 100)
        if innerWidth > 2 {
            let radius = min(16, innerWidth / 2)
            let fill = NSBezierPath(roundedRect: NSRect(x: body.minX + 14, y: body.minY + 14,
                                                        width: innerWidth, height: body.height - 28),
                                    xRadius: radius, yRadius: radius)
            batteryColor(level: clamped).setFill()
            fill.fill()
        }

        // The lost charge, shown as a red segment that fades into the glass.
        if lost > 0 && ghost > 0.01 {
            let innerTotal = body.width - 28
            let x0 = body.minX + 14 + innerTotal * CGFloat(clamped / 100)
            let ghostRect = NSRect(x: x0, y: body.minY + 14,
                                   width: innerTotal * CGFloat(lost / 100), height: body.height - 28)
            NSColor(srgbRed: 1.00, green: 0.27, blue: 0.23, alpha: CGFloat(ghost)).setFill()
            NSBezierPath(rect: ghostRect).fill()
        }

        // Percentage under the battery.
        drawCentered("\(shown) %",
                     font: roundedFont(size: 96, weight: .bold),
                     color: NSColor(white: 0.11, alpha: 1),
                     centerX: canvas.width / 2, y: 36, alpha: 1)

        // The drop, floating in above the battery.
        if deltaAlpha > 0 {
            drawCentered(deltaText,
                         font: roundedFont(size: 56, weight: .semibold),
                         color: NSColor(srgbRed: 1.0, green: 0.23, blue: 0.19, alpha: 1),
                         centerX: canvas.width / 2, y: 292 + CGFloat(deltaRise),
                         alpha: CGFloat(deltaAlpha))
        }

        return ctx.makeImage()
    }

    static func batteryColor(level: Double) -> NSColor {
        if level > 20 { return NSColor(srgbRed: 0.20, green: 0.78, blue: 0.35, alpha: 1) }
        if level > 10 { return NSColor(srgbRed: 1.00, green: 0.80, blue: 0.04, alpha: 1) }
        return NSColor(srgbRed: 1.00, green: 0.27, blue: 0.23, alpha: 1)
    }

    static func roundedFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.rounded),
           let font = NSFont(descriptor: descriptor, size: size) {
            return font
        }
        return base
    }

    static func drawCentered(_ text: String, font: NSFont, color: NSColor, centerX: CGFloat, y: CGFloat, alpha: CGFloat) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color.withAlphaComponent(alpha)
        ]
        let string = NSAttributedString(string: text, attributes: attributes)
        let size = string.size()
        string.draw(at: NSPoint(x: centerX - size.width / 2, y: y))
    }

    static func clamp(_ x: Double) -> Double { max(0, min(1, x)) }
    static func easeInOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
}

// MARK: - App icon (run with --icon <folder> at build time)

func drawIcon(_ ctx: CGContext, pixels: CGFloat) {
    ctx.saveGState()
    ctx.scaleBy(x: pixels / 1024, y: pixels / 1024)

    let squircle = CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1024, height: 1024),
                          cornerWidth: 230, cornerHeight: 230, transform: nil)
    ctx.addPath(squircle)
    ctx.clip()

    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [CGColor(red: 1, green: 1, blue: 1, alpha: 1),
                                       CGColor(red: 0.88, green: 0.88, blue: 0.90, alpha: 1)] as CFArray,
                              locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 0, y: 0), options: [])

    let dark = CGColor(red: 0.23, green: 0.23, blue: 0.25, alpha: 1)
    let green = CGColor(red: 0.20, green: 0.78, blue: 0.35, alpha: 1)

    ctx.setStrokeColor(dark)
    ctx.setLineWidth(56)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 240, y: 390, width: 544, height: 244),
                       cornerWidth: 86, cornerHeight: 86, transform: nil))
    ctx.strokePath()

    ctx.setFillColor(dark)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 830, y: 478, width: 56, height: 68),
                       cornerWidth: 22, cornerHeight: 22, transform: nil))
    ctx.fillPath()

    ctx.setFillColor(green)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 268, y: 418, width: 330, height: 188),
                       cornerWidth: 40, cornerHeight: 40, transform: nil))
    ctx.fillPath()

    ctx.restoreGState()
}

func makeIcon(into directory: String) {
    let sizes: [(Int, String)] = [
        (16, "icon_16x16.png"), (32, "icon_16x16@2x.png"),
        (32, "icon_32x32.png"), (64, "icon_32x32@2x.png"),
        (128, "icon_128x128.png"), (256, "icon_128x128@2x.png"),
        (256, "icon_256x256.png"), (512, "icon_256x256@2x.png"),
        (512, "icon_512x512.png"), (1024, "icon_512x512@2x.png")
    ]
    for (pixels, name) in sizes {
        guard let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { continue }
        drawIcon(ctx, pixels: CGFloat(pixels))
        guard let image = ctx.makeImage(),
              let dest = CGImageDestinationCreateWithURL(
                URL(fileURLWithPath: directory).appendingPathComponent(name) as CFURL,
                UTType.png.identifier as CFString, 1, nil)
        else { continue }
        CGImageDestinationAddImage(dest, image, nil)
        CGImageDestinationFinalize(dest)
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let update = UpdateMenu()

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        LoginItem.set(!LoginItem.isOn)
        sender.state = LoginItem.isOn ? .on : .off
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Notifier.shared.setUp()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "battery.100percent", accessibilityDescription: "Batteri-varsel")
        let menu = NSMenu()
        menu.autoenablesItems = false
        let test = NSMenuItem(title: "Send testnotifikation", action: nil, keyEquivalent: "")
        test.submenu = makeTestMenu()
        menu.addItem(test)
        let charge = NSMenuItem(title: "Test opladning", action: nil, keyEquivalent: "")
        charge.submenu = makeChoiceMenu(ChargeScene.allCases.map { ($0.title, $0.rawValue) }, action: #selector(sendCharge(_:)))
        menu.addItem(charge)
        let peek = NSMenuItem(title: "Test notch-kig", action: nil, keyEquivalent: "")
        peek.submenu = makeChoiceMenu(PeekKind.allCases.map { ($0.title, $0.rawValue) }, action: #selector(sendPeek(_:)))
        menu.addItem(peek)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Indstillinger…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(update.item)
        LoginItem.setUpFirstTime()
        let login = NSMenuItem(title: "Start ved login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.target = self
        login.state = LoginItem.isOn ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Afslut Batteri-varsel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item

        BatteryMonitor.shared.start()
        NotchWatcher.shared.start()

        // "--test" shows a random entrance; "--test cape" shows that one (names in Entrance).
        if let flag = CommandLine.arguments.firstIndex(of: "--test") {
            let name = CommandLine.arguments.dropFirst(flag + 1).first ?? ""
            PopupController.shared.show(from: 40, to: 35, drop: 5, entrance: Entrance(rawValue: name))
        }
    }

    private func makeTestMenu() -> NSMenu {
        let menu = NSMenu()
        func add(_ title: String, _ entrance: Entrance?) {
            let item = NSMenuItem(title: title, action: #selector(sendTest(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = entrance?.rawValue
            menu.addItem(item)
        }
        add("Tilfældig", nil)
        menu.addItem(.separator())
        Entrance.allCases.forEach { add($0.title, $0) }
        return menu
    }

    @objc private func sendTest(_ sender: NSMenuItem) {
        let entrance = (sender.representedObject as? String).flatMap(Entrance.init(rawValue:))
        PopupController.shared.show(from: 40, to: 35, drop: 5, entrance: entrance)
    }

    private func makeChoiceMenu(_ choices: [(String, String)], action: Selector) -> NSMenu {
        let menu = NSMenu()
        for (title, name) in [("Tilfældig", "")] + choices {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.representedObject = name
            menu.addItem(item)
            if name.isEmpty { menu.addItem(.separator()) }
        }
        return menu
    }

    @objc private func sendCharge(_ sender: NSMenuItem) {
        let percent = readBattery()?.percent ?? 60
        PopupController.shared.showCharging(percent: percent,
                                            scene: (sender.representedObject as? String).flatMap(ChargeScene.init(rawValue:)))
    }

    @objc private func sendPeek(_ sender: NSMenuItem) {
        // The menu is still closing, so wait a moment.
        let kind = (sender.representedObject as? String).flatMap(PeekKind.init(rawValue:)) ?? .next()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NotchWatcher.shared.peek(kind) }
    }

    @objc private func openSettings() { SettingsWindow.shared.show() }
}

// MARK: - Entry point

let arguments = CommandLine.arguments
if arguments.count >= 3 && arguments[1] == "--icon" {
    makeIcon(into: arguments[2])
    exit(0)
}

// "--update" installs the newest release without asking, then opens it.
if arguments.contains("--update") {
    Task {
        do {
            let release = try await Updater.latest()
            guard Updater.isNewer(release.version, than: Updater.currentVersion) else {
                print("Nyeste version er allerede installeret: \(Updater.currentVersion)")
                exit(0)
            }
            try await Updater.install(release)
            try Updater.relaunch()
            print("Opdateret fra \(Updater.currentVersion) til \(release.version)")
            exit(0)
        } catch {
            print("Fejl: \(error.localizedDescription)")
            exit(1)
        }
    }
    dispatchMain()
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
