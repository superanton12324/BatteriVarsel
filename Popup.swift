import AppKit

// The popup has two windows: a glass panel with the battery, and a transparent
// window covering the whole screen where the figure moves around.

// MARK: - Shared battery geometry

struct BatteryLayout {
    static let size = NSSize(width: 360, height: 220)
    static let body = NSRect(x: 70, y: 76, width: 220, height: 72)
    static let inner = body.insetBy(dx: 10, dy: 10)

    let from: Int
    let to: Int
    let drop: Int

    var fillWidth: CGFloat { Self.inner.width * CGFloat(max(0, min(100, to))) / 100 }

    /// The charge that was lost, right next to what is left.
    var piece: NSRect {
        NSRect(x: Self.inner.minX + fillWidth, y: Self.inner.minY,
               width: max(6, Self.inner.width * CGFloat(max(0, from - to)) / 100),
               height: Self.inner.height)
    }
}

// MARK: - Battery

final class BatteryPopupView: NSView {
    let layoutInfo: BatteryLayout
    /// 0 = the piece is still in the battery, 1 = it has been pulled out.
    var pulled: CGFloat = 0 { didSet { if pulled != oldValue { needsDisplay = true } } }
    /// Fades in the drop once the figure is out of the way.
    var dropAlpha: CGFloat = 0 { didSet { if dropAlpha != oldValue { needsDisplay = true } } }
    var showsPiece = true { didSet { needsDisplay = true } }

    init(layout: BatteryLayout, scale: CGFloat = 1) {
        layoutInfo = layout
        super.init(frame: NSRect(x: 0, y: 0, width: BatteryLayout.size.width * scale,
                                 height: BatteryLayout.size.height * scale))
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func draw(_ dirtyRect: NSRect) {
        // Everything is drawn at normal size and scaled to the size of the view.
        let zoom = bounds.width / BatteryLayout.size.width
        NSGraphicsContext.current?.cgContext.scaleBy(x: zoom, y: zoom)

        let info = layoutInfo
        let body = BatteryLayout.body
        let inner = BatteryLayout.inner

        let outline = NSBezierPath(roundedRect: body.insetBy(dx: 3, dy: 3), xRadius: 18, yRadius: 18)
        outline.lineWidth = 5
        NSColor.secondaryLabelColor.setStroke()
        outline.stroke()
        NSColor.secondaryLabelColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: body.maxX + 4, y: body.midY - 10, width: 8, height: 20),
                     xRadius: 3, yRadius: 3).fill()

        if info.fillWidth > 2 {
            let color: NSColor = info.to > 20 ? .systemGreen : info.to > 10 ? .systemYellow : .systemRed
            color.setFill()
            let radius = min(10, info.fillWidth / 2)
            NSBezierPath(roundedRect: NSRect(x: inner.minX, y: inner.minY, width: info.fillWidth, height: inner.height),
                         xRadius: radius, yRadius: radius).fill()
        }

        if showsPiece {
            NSColor.systemRed.setFill()
            NSBezierPath(roundedRect: info.piece, xRadius: 3, yRadius: 3).fill()
        }

        // The number counts down while the piece is pulled out.
        let shown = Int((CGFloat(info.from) + CGFloat(info.to - info.from) * pulled).rounded())
        drawText("\(shown) %", size: 40, weight: .bold, color: .labelColor, y: 18)
        if dropAlpha > 0 {
            drawText("\u{2212}\(info.drop) %", size: 30, weight: .semibold,
                     color: NSColor.systemRed.withAlphaComponent(dropAlpha), y: 166 + 8 * dropAlpha)
        }
    }

    private func drawText(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, y: CGFloat) {
        let string = NSAttributedString(string: text, attributes: [
            .font: BatteryAnimation.roundedFont(size: size, weight: weight), .foregroundColor: color])
        string.draw(at: NSPoint(x: BatteryLayout.size.width / 2 - string.size().width / 2, y: y))
    }
}

// MARK: - Figure

enum Entrance: String, CaseIterable {
    case walk, cape, wire, ufo, fishing, skateboard, ninja, jetpack, magician, balloons, cannon, miner, surfer

    /// Name in the test menu.
    var title: String {
        switch self {
        case .walk: return "Gåtur"
        case .cape: return "Superhelt"
        case .wire: return "Wire-sving"
        case .ufo: return "Ufo"
        case .fishing: return "Fiskestang"
        case .skateboard: return "Skateboard"
        case .ninja: return "Ninja"
        case .jetpack: return "Faldskærm og jetpack"
        case .magician: return "Tryllekunstner"
        case .balloons: return "Balloner"
        case .cannon: return "Kanonkongen"
        case .miner: return "Minearbejder"
        case .surfer: return "Surfer"
        }
    }

    /// Seconds from the start: when the piece comes out, when the drop is shown, and the end.
    struct Timing {
        var pull: ClosedRange<Double>
        var drop: Double
        var end: Double
    }

    /// The first three share one script: arrive, grab the piece, leave.
    var arriveTime: Double? {
        switch self {
        case .walk: return 2.4
        case .cape: return 1.4
        case .wire: return 1.5
        default: return nil
        }
    }

    var timing: Timing {
        switch self {
        case .walk, .cape, .wire:
            let arrive = arriveTime ?? 0
            return Timing(pull: (arrive + 0.25)...(arrive + 0.6), drop: arrive + 1.3, end: arrive + 1.9)
        case .ufo: return Timing(pull: 1.5...2.6, drop: 3.2, end: 3.7)
        case .fishing: return Timing(pull: 2.05...2.75, drop: 3.5, end: 4.0)
        case .skateboard: return Timing(pull: 1.45...1.75, drop: 2.7, end: 3.2)
        case .ninja: return Timing(pull: 1.4...1.85, drop: 3.2, end: 3.7)
        case .jetpack: return Timing(pull: 1.8...2.2, drop: 3.1, end: 3.6)
        case .magician: return Timing(pull: 1.3...2.2, drop: 3.3, end: 3.8)
        case .balloons: return Timing(pull: 1.5...2.0, drop: 3.4, end: 3.9)
        case .cannon: return Timing(pull: 1.9...2.2, drop: 3.3, end: 3.8)
        case .miner: return Timing(pull: 2.3...2.7, drop: 3.7, end: 4.2)
        case .surfer: return Timing(pull: 1.65...2.0, drop: 3.2, end: 3.7)
        }
    }

    private static var last: Entrance?

    /// A random entrance that differs from the previous one.
    static func next() -> Entrance {
        let pick = allCases.filter { $0 != last }.randomElement() ?? .walk
        last = pick
        return pick
    }
}

struct Pose {
    var feet = NSPoint.zero
    var rotation: CGFloat = 0
    var squash: CGFloat = 1
    /// Distance walked so far. The legs follow it, so the feet do not slide.
    var walked: CGFloat?
    /// Length of the cape, or nil when there is none.
    var cape: CGFloat?
    var anchor: NSPoint?
}

final class StageView: NSView {
    static let grabTime = 0.7
    static let leaveTime = 1.2

    let entrance: Entrance
    let info: BatteryLayout
    /// Lower left corner of the glass panel, in this view's coordinates.
    let origin: NSPoint
    var time: Double = 0 { didSet { needsDisplay = true } }

    // The Claude Code mascot. Each cell is twice as tall as it is wide, as in the terminal.
    private let rows = [
        "..XXXXXXXXXXXX..",
        "..XXEXXXXXXEXX..",
        "XXXXXXXXXXXXXXXX",
        "..XXXXXXXXXXXX..",
    ]
    private let legColumns: [CGFloat] = [3, 5, 10, 12]
    let cell = NSSize(width: 3, height: 6)
    private let color = NSColor(srgbRed: 0.851, green: 0.467, blue: 0.341, alpha: 1)

    init(frame: NSRect, entrance: Entrance, info: BatteryLayout, origin: NSPoint) {
        self.entrance = entrance
        self.info = info
        self.origin = origin
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    var totalTime: Double { entrance.timing.end }

    /// How far the piece is out of the battery.
    var pulled: CGFloat { ease(entrance.timing.pull.lowerBound, entrance.timing.pull.upperBound) }

    var dropAlpha: CGFloat { ease(entrance.timing.drop, entrance.timing.drop + 0.4) }

    /// The figure stands beside the piece, on the side where there is room.
    var side: CGFloat { info.to > 80 ? -1 : 1 }

    var stand: NSPoint {
        NSPoint(x: origin.x + info.piece.midX + side * (info.piece.width / 2 + 24),
                y: origin.y + BatteryLayout.body.maxY)
    }

    func smooth(_ x: Double) -> CGFloat {
        let t = max(0, min(1, x))
        return CGFloat(t * t * (3 - 2 * t))
    }

    func mix(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }

    /// 0 before `from`, 1 after `to`, with a soft start and stop.
    func ease(_ from: Double, _ to: Double) -> CGFloat { smooth((time - from) / (to - from)) }

    /// Same as `ease`, but at a steady speed.
    func linear(_ from: Double, _ to: Double) -> CGFloat { CGFloat(max(0, min(1, (time - from) / (to - from)))) }

    // MARK: Movement

    private func pose(arrive: Double) -> Pose {
        if time < arrive { return arriving(time / arrive) }
        if time < arrive + Self.grabTime {
            // Crouch, then straighten up while pulling.
            let t = (time - arrive) / Self.grabTime
            var pose = Pose(feet: stand)
            pose.squash = 1 - 0.18 * CGFloat(sin(min(1, t / 0.75) * .pi))
            if entrance == .cape { pose.cape = 30 }
            return pose
        }
        return leaving(min(1, (time - arrive - Self.grabTime) / Self.leaveTime))
    }

    private func arriving(_ t: Double) -> Pose {
        var pose = Pose(feet: stand)
        switch entrance {
        case .walk:
            // Hops onto the far end of the battery and walks to the piece at a steady pace.
            let fromRight = info.to < 50
            let body = BatteryLayout.body
            let landing = origin.x + (fromRight ? body.maxX - 24 : body.minX + 24)
            let hop = 0.25
            if t < hop {
                let h = CGFloat(t / hop)
                pose.feet.x = mix(landing + (fromRight ? 150 : -150), landing, h)
                pose.feet.y = stand.y - 60 * (1 - h) + 4 * 50 * h * (1 - h)
            } else {
                let w = CGFloat((t - hop) / (1 - hop))
                pose.feet.x = mix(landing, stand.x, w)
                pose.walked = abs(pose.feet.x - landing)
                if stand.x < landing { pose.walked = -(pose.walked ?? 0) }
            }
        case .cape:
            // Flies up from the bottom of the screen, passes the battery and settles on it.
            let rise = smooth(t / 0.75)
            let settle = smooth((t - 0.72) / 0.28)
            pose.feet.x = stand.x + 70 * (1 - rise)
            pose.feet.y = mix(-90, stand.y + 34, rise) - 34 * settle
            pose.rotation = 0.25 * (1 - rise)
            pose.cape = mix(62, 30, settle)
        case .wire:
            pose = swing(smooth(t))
        default:
            break
        }
        return pose
    }

    private func leaving(_ t: Double) -> Pose {
        var pose = Pose(feet: stand)
        let c = CGFloat(t)
        switch entrance {
        case .walk:
            // Leaps off the battery and out past the right edge of the screen.
            pose.feet.x = mix(stand.x, bounds.maxX + 80, c)
            pose.feet.y = stand.y + 230 * c - 300 * c * c
            pose.rotation = -0.35 * c
        case .cape:
            let up = c * c
            pose.feet.y = mix(stand.y, bounds.maxY + 80, up)
            pose.feet.x = stand.x - 60 * up
            pose.rotation = 0.2 * up
            pose.cape = mix(30, 62, min(1, c * 2))
        case .wire:
            pose = swing(1 - smooth(t))
        default:
            break
        }
        return pose
    }

    /// Pendulum arc between the notch (0) and the battery (1). The wire is fixed to the
    /// top of the screen at the point that is equally far from both ends.
    private func swing(_ t: CGFloat) -> Pose {
        let half = cell.height * 2.5
        let start = NSPoint(x: bounds.midX, y: bounds.maxY)
        let end = NSPoint(x: stand.x, y: stand.y + half)
        let dx = max(1, end.x - start.x)
        let dy = start.y - end.y
        let radius = (dx * dx + dy * dy) / (2 * dx)
        let anchor = NSPoint(x: start.x + radius, y: start.y)
        let angle = mix(-.pi / 2, atan2(end.x - anchor.x, dy), t)

        var pose = Pose()
        pose.feet = NSPoint(x: anchor.x + radius * sin(angle), y: anchor.y - radius * cos(angle) - half)
        // Hangs along the wire, and stands upright when reaching the battery.
        pose.rotation = angle * 0.8 * (1 - smooth((Double(t) - 0.75) / 0.25))
        if t < 0.995 { pose.anchor = anchor }
        return pose
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        guard let arrive = entrance.arriveTime else {
            drawScene(ctx)
            return
        }
        let pose = pose(arrive: arrive)
        if let anchor = pose.anchor { drawWires(from: center(of: pose), to: anchor, rotation: pose.rotation) }
        drawFigure(ctx, pose)
        if pulled > 0 { drawPiece(ctx, center: center(of: pose), rotation: pose.rotation) }
    }

    func center(of pose: Pose) -> NSPoint {
        NSPoint(x: pose.feet.x, y: pose.feet.y + cell.height * 2.5)
    }

    /// Draws the figure. `extras` is drawn on top in the figure's own coordinates, with the feet at zero.
    func drawFigure(_ ctx: CGContext, _ pose: Pose, scale: CGFloat = 1, extras: () -> Void = {}) {
        let center = center(of: pose)
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: pose.rotation)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: 0, y: -cell.height * 2.5)
        ctx.scaleBy(x: 2 - pose.squash, y: pose.squash)
        if let length = pose.cape { drawCape(length: length) }
        drawBody(walked: pose.walked)
        extras()
        ctx.restoreGState()
    }

    /// The piece slides up out of the battery and then follows the figure's hand.
    func drawPiece(_ ctx: CGContext, center: NSPoint, rotation: CGFloat) {
        let size = info.piece.size
        let inBattery = origin.y + info.piece.midY - (stand.y + cell.height * 2.5)
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: rotation)
        ctx.translateBy(x: -side * (size.width / 2 + 24), y: mix(inBattery, 14, pulled))
        NSColor.systemRed.setFill()
        NSBezierPath(roundedRect: NSRect(x: -size.width / 2, y: -size.height / 2,
                                         width: size.width, height: size.height),
                     xRadius: 3, yRadius: 3).fill()
        ctx.restoreGState()
    }

    private func drawWires(from center: NSPoint, to anchor: NSPoint, rotation: CGFloat) {
        // One wire from each hip, meeting at the same hook.
        for hip in [-12, 12] as [CGFloat] {
            let wire = NSBezierPath()
            wire.move(to: NSPoint(x: center.x + hip * cos(rotation), y: center.y + hip * sin(rotation)))
            wire.line(to: anchor)
            wire.lineWidth = 3
            NSColor.black.withAlphaComponent(0.35).setStroke()
            wire.stroke()
            wire.lineWidth = 1.5
            NSColor(white: 0.85, alpha: 1).setStroke()
            wire.stroke()
        }
    }

    private func drawCape(length: CGFloat) {
        let top = cell.height * 4
        let wave = CGFloat(sin(time * 14)) * 5
        let hem = top - length
        let cape = NSBezierPath()
        cape.move(to: NSPoint(x: -17, y: top))
        cape.line(to: NSPoint(x: 17, y: top))
        cape.curve(to: NSPoint(x: 27 + wave, y: hem),
                   controlPoint1: NSPoint(x: 24, y: top - length * 0.3),
                   controlPoint2: NSPoint(x: 20 - wave, y: top - length * 0.7))
        cape.curve(to: NSPoint(x: -27 + wave, y: hem),
                   controlPoint1: NSPoint(x: 10, y: hem + 7 + wave),
                   controlPoint2: NSPoint(x: -10, y: hem - 7 + wave))
        cape.curve(to: NSPoint(x: -17, y: top),
                   controlPoint1: NSPoint(x: -20 - wave, y: top - length * 0.7),
                   controlPoint2: NSPoint(x: -24, y: top - length * 0.3))
        cape.close()
        NSColor(srgbRed: 0.78, green: 0.08, blue: 0.16, alpha: 1).setFill()
        cape.fill()
    }

    private func drawBody(walked: CGFloat?) {
        let left = -CGFloat(rows[0].count) * cell.width / 2
        let body = NSBezierPath()
        let eyes = NSBezierPath()
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() where ch != "." {
                let rect = NSRect(x: left + CGFloat(c) * cell.width, y: CGFloat(rows.count - r) * cell.height,
                                  width: cell.width, height: cell.height)
                (ch == "E" ? eyes : body).appendRect(rect)
            }
        }

        for (i, column) in legColumns.enumerated() {
            var offset: CGFloat = 0
            var lift: CGFloat = 0
            if let walked {
                // Half of each step the foot stays on the ground, the other half it swings forward.
                let reach: CGFloat = 3
                let raw = abs(walked) / (4 * reach) + (i % 2 == 0 ? 0 : 0.5)
                let step = raw - raw.rounded(.down)
                offset = step < 0.5 ? reach * (1 - 4 * step) : reach * (4 * step - 3)
                if walked < 0 { offset = -offset }
                lift = step < 0.5 ? 0 : 2.5 * sin((step - 0.5) * 2 * .pi)
            }
            body.appendRect(NSRect(x: left + column * cell.width + offset, y: lift,
                                   width: cell.width, height: cell.height + 1 - lift))
        }

        color.setFill()
        body.fill()
        NSColor(white: 0.08, alpha: 1).setFill()
        eyes.fill()
    }
}

// MARK: - Windows

/// Click anywhere on the popup to close it.
final class PopupRoot: NSView {
    var onClick: (() -> Void)?
    override func mouseDown(with event: NSEvent) { onClick?() }
}

final class PopupController {
    static let shared = PopupController()
    private var panel: NSPanel?
    private var stagePanel: NSPanel?
    private var timer: Timer?

    func show(from: Int, to: Int, drop: Int, entrance: Entrance? = nil) {
        close()
        guard let screen = NSScreen.main else { return }

        let scale = CGFloat(Settings.scale)
        let rect = Self.popupFrame(screen: screen.frame, visible: screen.visibleFrame, scale: scale)
        let info = BatteryLayout(from: from, to: to, drop: drop)

        let battery = BatteryPopupView(layout: info, scale: scale)
        let panel = makePanel(frame: rect, level: .floating)
        panel.hasShadow = true
        panel.contentView = glass(around: battery, cornerRadius: 32 * scale)
        panel.orderFrontRegardless()
        self.panel = panel

        // With Reduce Motion turned on, the result is shown without the figure.
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            battery.showsPiece = false
            battery.pulled = 1
            battery.dropAlpha = 1
            closeLater(panel)
            return
        }

        let stage = Self.makeStage(screen: screen.frame, popup: rect, scale: scale,
                                   entrance: entrance ?? .next(), info: info)
        // Above the menu bar, so the figure can come out of the notch. Clicks pass through.
        let stagePanel = makePanel(frame: screen.frame, level: .statusBar)
        stagePanel.ignoresMouseEvents = true
        let holder = NSView(frame: stage.frame)
        holder.addSubview(stage)
        stagePanel.contentView = holder
        stagePanel.orderFrontRegardless()
        self.stagePanel = stagePanel

        let start = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] t in
            stage.time = CACurrentMediaTime() - start
            battery.pulled = stage.pulled
            battery.dropAlpha = stage.dropAlpha
            if battery.showsPiece && stage.pulled > 0 { battery.showsPiece = false }
            if stage.time >= stage.totalTime {
                t.invalidate()
                stagePanel.orderOut(nil)
                self?.closeLater(panel)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Top right corner, with room for the figure above the popup at large sizes.
    static func popupFrame(screen: NSRect, visible: NSRect, scale: CGFloat) -> NSRect {
        let width = BatteryLayout.size.width * scale, height = BatteryLayout.size.height * scale
        let gap = max(16, 50 * scale - (screen.maxY - visible.maxY))
        return NSRect(x: visible.maxX - width - 16, y: visible.maxY - height - gap, width: width, height: height)
    }

    /// The stage covers the screen, and its bounds are scaled so the figure follows the popup's size.
    static func makeStage(screen: NSRect, popup: NSRect, scale: CGFloat, entrance: Entrance, info: BatteryLayout) -> StageView {
        let stage = StageView(frame: NSRect(origin: .zero, size: screen.size), entrance: entrance, info: info,
                              origin: NSPoint(x: (popup.minX - screen.minX) / scale, y: (popup.minY - screen.minY) / scale))
        stage.setBoundsSize(NSSize(width: screen.width / scale, height: screen.height / scale))
        return stage
    }

    func close() {
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel = nil
        stagePanel?.orderOut(nil)
        stagePanel = nil
    }

    /// Holds the result for a moment, then closes this popup but not a newer one.
    private func closeLater(_ shown: NSPanel) {
        DispatchQueue.main.asyncAfter(deadline: .now() + BatteryAnimation.holdDelay) { [weak self] in
            if self?.panel === shown { self?.close() }
        }
    }

    private func makePanel(frame: NSRect, level: NSWindow.Level) -> NSPanel {
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.level = level
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        return panel
    }

    /// Liquid Glass on macOS 26 and later; a system material before that.
    private func glass(around content: NSView, cornerRadius: CGFloat) -> NSView {
        let root = PopupRoot(frame: content.frame)
        root.onClick = { [weak self] in self?.close() }
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: root.bounds)
            glass.style = .regular
            glass.cornerRadius = cornerRadius
            glass.contentView = content
            root.addSubview(glass)
        } else {
            let material = NSVisualEffectView(frame: root.bounds)
            material.material = .hudWindow
            material.blendingMode = .behindWindow
            material.state = .active
            material.wantsLayer = true
            material.layer?.cornerRadius = cornerRadius
            material.layer?.masksToBounds = true
            material.addSubview(content)
            root.addSubview(material)
        }
        return root
    }
}
