import AppKit
import IOKit.ps
import ImageIO
import UniformTypeIdentifiers
import UserNotifications

// MARK: - Settings

/// Send a notification every time the battery falls this many percentage points.
let stepPercent = 5
/// How often the battery level is read.
let pollSeconds: TimeInterval = 20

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

/// Tracks the level the last notification was sent at, and fires each time
/// the battery has dropped `stepPercent` below it while on battery power.
final class BatteryMonitor {
    private var anchor: Int?

    func tick() {
        guard let reading = readBattery() else { return }

        // Plugged in: start counting from scratch when unplugged again.
        guard reading.onBattery else {
            anchor = nil
            return
        }

        guard let start = anchor else {
            anchor = reading.percent
            return
        }

        if reading.percent > start {
            anchor = reading.percent
            return
        }

        let drop = start - reading.percent
        if drop >= stepPercent {
            Notifier.shared.sendDrop(from: start, to: reading.percent, drop: drop)
            anchor = reading.percent
        }
    }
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

// MARK: - Popup (a Liquid Glass panel that shows the battery drop)

/// Draws the battery, the drop and the percentage, plus a pixel figure that walks in,
/// takes the lost 5 % and carries it out of the popup. The figure is a pixel sprite
/// drawn after the mascot in the Claude Code terminal. It has no background of its own:
/// the glass comes from the panel, and the battery colors are system colors.
final class BatteryPopupView: NSView {
    var from = 0
    var to = 0
    var drop = 0
    /// 0 to 0.4: walks in. 0.4 to 0.55: takes the lost charge. 0.55 to 1: carries it out.
    var progress: Double = 0 { didSet { needsDisplay = true } }

    /// Pixel rows, top first. "X" is body, "E" is an eye, "." is empty.
    private let spriteRows = [
        "..XXXXXXX..",
        "..XEXXXEX..",
        "XXXXXXXXXXX",
        "..XXXXXXX..",
        "..XXXXXXX..",
        "..X.X.X.X..",
    ]
    private let pixel: CGFloat = 4
    private let spriteColor = NSColor(srgbRed: 0.851, green: 0.467, blue: 0.341, alpha: 1)

    override func draw(_ dirtyRect: NSRect) {
        let level = max(0, min(100, Double(to))) / 100
        let lostLevel = Double(max(0, from - to)) / 100
        let ease = BatteryAnimation.easeInOut
        let clamp = BatteryAnimation.clamp

        let walkT = ease(clamp(progress / 0.4))
        let grabT = clamp((progress - 0.4) / 0.15)
        let carryT = ease(clamp((progress - 0.55) / 0.45))
        let lift = sin(progress * Double.pi) * 6

        let body = NSRect(x: bounds.midX - 110, y: 76, width: 220, height: 72)
        let inner = body.insetBy(dx: 10, dy: 10)
        let fillWidth = inner.width * CGFloat(level)
        let lostWidth = inner.width * CGFloat(lostLevel)
        let segmentX = inner.minX + fillWidth
        let grabX = segmentX + lostWidth / 2
        let bodyTop = body.maxY

        // Drop, floating above the battery.
        drawText("\u{2212}\(drop) %", font: BatteryAnimation.roundedFont(size: 30, weight: .semibold),
                 color: .systemRed, centerX: bounds.midX, y: 176 + CGFloat(lift))

        // Battery body and terminal.
        let outline = NSBezierPath(roundedRect: body.insetBy(dx: 3, dy: 3), xRadius: 18, yRadius: 18)
        outline.lineWidth = 5
        NSColor.secondaryLabelColor.setStroke()
        outline.stroke()
        NSColor.secondaryLabelColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: body.maxX + 4, y: body.midY - 10, width: 8, height: 20),
                     xRadius: 3, yRadius: 3).fill()

        // Charge level, in a system color that matches the level.
        if fillWidth > 2 {
            let fill = NSBezierPath(roundedRect: NSRect(x: inner.minX, y: inner.minY,
                                                        width: fillWidth, height: inner.height),
                                    xRadius: 10, yRadius: 10)
            batteryColor(level: level * 100).setFill()
            fill.fill()
        }

        // The lost charge stays on the battery until the figure takes it.
        if lostWidth > 0 && grabT < 1 {
            NSColor.systemRed.withAlphaComponent(CGFloat(1 - grabT)).setFill()
            NSRect(x: segmentX, y: inner.minY, width: lostWidth, height: inner.height).fill()
        }

        // The figure walks along the top edge, then carries the piece out of the popup.
        let spriteWidth = CGFloat(spriteRows[0].count) * pixel
        let spriteHeight = CGFloat(spriteRows.count) * pixel
        let startX: CGFloat = -40
        var figX = startX + (grabX - startX) * CGFloat(walkT)
        var bottom = bodyTop
        var legPhase: Double? = nil

        if carryT > 0 {
            figX = grabX + (bounds.maxX + 60 - grabX) * CGFloat(carryT)
            bottom = bodyTop + CGFloat(carryT) * 40 + CGFloat(sin(carryT * Double.pi)) * 40
        } else if progress < 0.4 {
            // Four full steps while walking, with a small bounce on each step.
            let phase = (progress / 0.4) * 2 * Double.pi * 4
            legPhase = phase
            bottom += CGFloat(abs(sin(phase))) * 1.5
        }

        drawSprite(centerX: figX, bottom: bottom, legPhase: legPhase)

        if progress >= 0.45 {
            // The piece rides above the figure's head.
            NSColor.systemRed.setFill()
            NSBezierPath(roundedRect: NSRect(x: figX - max(12, lostWidth) / 2,
                                             y: bottom + spriteHeight + 3,
                                             width: max(12, lostWidth), height: 8),
                         xRadius: 3, yRadius: 3).fill()
        }

        // Percentage under the battery.
        drawText("\(to) %", font: BatteryAnimation.roundedFont(size: 40, weight: .bold),
                 color: .labelColor, centerX: bounds.midX, y: 18)
        _ = spriteWidth
    }

    /// Draws the sprite centred on `centerX`, standing on `bottom`. During a walk the
    /// two pairs of legs take turns lifting one pixel, given by `legPhase`.
    private func drawSprite(centerX: CGFloat, bottom: CGFloat, legPhase: Double?) {
        let cols = spriteRows[0].count
        let left = centerX - CGFloat(cols) * pixel / 2
        let lastRow = spriteRows.count - 1

        for (r, row) in spriteRows.enumerated() {
            for (c, ch) in row.enumerated() where ch != "." {
                var y = bottom + CGFloat(lastRow - r) * pixel
                if r == lastRow, let phase = legPhase {
                    // Legs at columns 2 and 6 step against those at 4 and 8.
                    let frontPair = (c == 2 || c == 6)
                    let lifted = frontPair ? sin(phase) < 0 : sin(phase) >= 0
                    if lifted { y += pixel }
                }
                let cell = NSRect(x: left + CGFloat(c) * pixel, y: y, width: pixel, height: pixel)
                if ch == "E" {
                    NSColor.black.withAlphaComponent(0.85).setFill()
                } else {
                    spriteColor.setFill()
                }
                NSBezierPath(rect: cell).fill()
            }
        }
    }

    private func batteryColor(level: Double) -> NSColor {
        if level > 20 { return .systemGreen }
        if level > 10 { return .systemYellow }
        return .systemRed
    }

    private func drawText(_ text: String, font: NSFont, color: NSColor, centerX: CGFloat, y: CGFloat) {
        let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let size = string.size()
        string.draw(at: NSPoint(x: centerX - size.width / 2, y: y))
    }
}

/// Click anywhere on the popup to close it.
final class PopupRoot: NSView {
    var onClick: (() -> Void)?
    override func mouseDown(with event: NSEvent) { onClick?() }
}

final class PopupController {
    static let shared = PopupController()
    private var panel: NSPanel?
    private var timer: Timer?

    func show(from: Int, to: Int, drop: Int) {
        close()

        let size = NSSize(width: 360, height: 220)
        guard let screen = NSScreen.main else { return }
        let area = screen.visibleFrame
        let rect = NSRect(x: area.maxX - size.width - 16, y: area.maxY - size.height - 16,
                          width: size.width, height: size.height)

        let panel = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let battery = BatteryPopupView(frame: NSRect(origin: .zero, size: size))
        battery.from = from
        battery.to = to
        battery.drop = drop

        let root = PopupRoot(frame: NSRect(origin: .zero, size: size))
        root.onClick = { [weak self] in self?.close() }

        // Liquid Glass on macOS 26 and later; a system material before that.
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: root.bounds)
            glass.style = .regular
            glass.cornerRadius = 32
            glass.contentView = battery
            glass.autoresizingMask = [.width, .height]
            root.addSubview(glass)
        } else {
            let material = NSVisualEffectView(frame: root.bounds)
            material.material = .hudWindow
            material.blendingMode = .behindWindow
            material.state = .active
            material.wantsLayer = true
            material.layer?.cornerRadius = 32
            material.autoresizingMask = [.width, .height]
            battery.frame = material.bounds
            battery.autoresizingMask = [.width, .height]
            material.addSubview(battery)
            root.addSubview(material)
        }

        panel.contentView = root
        panel.orderFrontRegardless()
        self.panel = panel

        // Step the animation: the battery and the drop run once, then the popup closes.
        // 90 steps of frameDelay, about 3.6 s: long enough for the figure to walk, grab and leave.
        let steps = 90
        var index = 0
        battery.progress = 0
        timer = Timer.scheduledTimer(withTimeInterval: BatteryAnimation.frameDelay, repeats: true) { [weak self] t in
            index += 1
            if index < steps {
                battery.progress = Double(index) / Double(steps - 1)
            } else {
                t.invalidate()
                // Hold the final frame, then close this popup (not a newer one).
                DispatchQueue.main.asyncAfter(deadline: .now() + BatteryAnimation.holdDelay) {
                    if self?.panel === panel { self?.close() }
                }
            }
        }
    }

    func close() {
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel = nil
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
    private var timer: Timer?
    private let monitor = BatteryMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        Notifier.shared.setUp()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "battery.100percent", accessibilityDescription: "Batteri-varsel")
        let menu = NSMenu()
        let test = NSMenuItem(title: "Send testnotifikation", action: #selector(sendTest), keyEquivalent: "")
        test.target = self
        menu.addItem(test)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Afslut Batteri-varsel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item

        monitor.tick()
        timer = Timer.scheduledTimer(withTimeInterval: pollSeconds, repeats: true) { [weak self] _ in
            self?.monitor.tick()
        }

        if CommandLine.arguments.contains("--test") {
            sendTest()
        }
    }

    @objc func sendTest() {
        Notifier.shared.sendDrop(from: 40, to: 35, drop: 5)
    }
}

// MARK: - Entry point

let arguments = CommandLine.arguments
if arguments.count >= 3 && arguments[1] == "--icon" {
    makeIcon(into: arguments[2])
    exit(0)
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
