import AppKit

// The figure lives in the notch. When the pointer goes up there, it peeks out.

enum Notch {
    /// The notch in screen coordinates, or nil when the screen has none.
    static func hardware(on screen: NSScreen) -> NSRect? {
        let height = screen.safeAreaInsets.top
        guard height > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea else { return nil }
        let frame = screen.frame
        return NSRect(x: frame.minX + left.width, y: frame.maxY - height,
                      width: frame.width - left.width - right.width, height: height)
    }

    /// The notch, or a stand-in at the top centre of screens without one.
    static func screenRect(on screen: NSScreen) -> NSRect {
        if let notch = hardware(on: screen) { return notch }
        let menuBar = max(24, screen.frame.maxY - screen.visibleFrame.maxY)
        return NSRect(x: screen.frame.midX - 95, y: screen.frame.maxY - menuBar, width: 190, height: menuBar)
    }

    /// The same, in a view that covers `area` and is drawn at `scale`.
    static func rect(on screen: NSScreen, in area: NSRect, scale: CGFloat) -> NSRect {
        let notch = screenRect(on: screen)
        return NSRect(x: (notch.minX - area.minX) / scale, y: (notch.minY - area.minY) / scale,
                      width: notch.width / scale, height: notch.height / scale)
    }
}

enum PeekKind: String, CaseIterable {
    case upsideDown, hanging, binoculars, bungee, hideAndSeek, periscope, sleepy, heart, flashlight, sign

    var title: String {
        switch self {
        case .upsideDown: return "Hovedet nedad"
        case .hanging: return "Hænger i armene"
        case .binoculars: return "Kikkert"
        case .bungee: return "Elastik"
        case .hideAndSeek: return "Gemmeleg"
        case .periscope: return "Periskop"
        case .sleepy: return "Søvnig"
        case .heart: return "Hjerte"
        case .flashlight: return "Lommelygte"
        case .sign: return "Hej-skilt"
        }
    }

    static func next() -> PeekKind {
        ShuffleBag.next("peeks", from: Array(allCases)) ?? .upsideDown
    }
}

/// Watches the notch and plays a peek when the pointer arrives.
final class NotchWatcher {
    static let shared = NotchWatcher()
    private var trigger: NSPanel?
    private var panel: NSPanel?
    private var timer: Timer?
    private var lastEnd = Date.distantPast

    func start() {
        place()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in self?.place() }
    }

    private var notchScreen: NSScreen? { NSScreen.screens.first { Notch.hardware(on: $0) != nil } }

    /// A see-through window over the notch notices the pointer. Only screens with a notch get one,
    /// since elsewhere it would sit on top of the menu bar.
    private func place() {
        trigger?.orderOut(nil)
        trigger = nil
        guard let screen = notchScreen, let notch = Notch.hardware(on: screen) else { return }
        let panel = NSPanel(contentRect: notch, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        let view = HoverView(frame: NSRect(origin: .zero, size: notch.size))
        view.onEnter = { [weak self] in self?.peek() }
        panel.contentView = view
        panel.orderFrontRegardless()
        trigger = panel
    }

    /// Plays one peek. A peek from the test menu skips the short pause between peeks.
    func peek(_ kind: PeekKind? = nil) {
        guard panel == nil, !PopupController.shared.isShowing else { return }
        guard kind != nil || Date().timeIntervalSince(lastEnd) > 1.5 else { return }
        guard let screen = notchScreen ?? NSScreen.main else { return }

        let scale = CGFloat(Settings.scale)
        let notch = Notch.screenRect(on: screen)
        let size = NSSize(width: 460 * scale, height: 260 * scale)
        let frame = NSRect(x: notch.midX - size.width / 2, y: screen.frame.maxY - size.height,
                           width: size.width, height: size.height)

        let stage = PeekStage(frame: NSRect(origin: .zero, size: size), kind: kind ?? .next())
        stage.setBoundsSize(NSSize(width: 460, height: 260))
        stage.notchRect = Notch.rect(on: screen, in: frame, scale: scale)

        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.contentView = stage
        panel.orderFrontRegardless()
        self.panel = panel

        let start = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / PowerSaving.framesPerSecond, repeats: true) { [weak self] _ in
            let mouse = NSEvent.mouseLocation
            stage.mouse = NSPoint(x: (mouse.x - frame.minX) / scale, y: (mouse.y - frame.minY) / scale)
            stage.clock = CACurrentMediaTime() - start
            if stage.clock >= stage.totalTime { self?.stopPeek() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stopPeek() {
        guard panel != nil else { return }
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel = nil
        lastEnd = Date()
    }
}

/// Reports when the pointer enters. It is filled with an almost clear color so macOS sends it the pointer.
final class HoverView: NSView {
    var onEnter: (() -> Void)?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { onEnter?() }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0, alpha: 0.01).setFill()
        bounds.fill()
    }
}

/// The figure peeking out under the notch. It comes out for about two seconds and goes back.
final class PeekStage: StageView {
    let kind: PeekKind
    /// The pointer, in this view's coordinates. The figure looks at it.
    var mouse: NSPoint?

    init(frame: NSRect, kind: PeekKind) {
        self.kind = kind
        super.init(frame: frame, entrance: .walk, info: BatteryLayout(from: 50, to: 45, drop: 5), origin: .zero)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var naturalEnd: Double { 2.8 }
    override var travel: Travel { .none }
    override var pace: Double { 0.7 }
    override var doorOpen: CGFloat { 0.6 * out }

    /// 0 while tucked, 1 while all the way out.
    var out: CGFloat {
        if kind == .hideAndSeek { return max(firstPeek, secondPeek) }
        return ease(0, 0.45) - ease(2.2, 2.7)
    }

    private var firstPeek: CGFloat { ease(0, 0.3) - ease(0.9, 1.2) }
    private var secondPeek: CGFloat { ease(1.4, 1.7) - ease(2.3, 2.6) }

    private var bottom: CGFloat { notchRect.minY }
    private var tucked: CGFloat { notchRect.minY + 18 }

    func lookAt(_ x: CGFloat) -> CGFloat {
        guard let mouse else { return CGFloat(sin(time * 2.4)) }
        return max(-1, min(1, (mouse.x - x) / 60))
    }

    /// A pose from the centre of the body. Upside down, the eyes look the other way.
    func pose(x: CGFloat, centerY: CGFloat, upsideDown: Bool, sway: CGFloat = 0) -> Pose {
        var pose = Pose(feet: pt(x, centerY - cell.height * 2.5))
        pose.rotation = (upsideDown ? .pi : 0) + sway
        pose.look = upsideDown ? -lookAt(x) : lookAt(x)
        return pose
    }

    override func drawStage(_ ctx: CGContext) {
        let x = notchRect.midX
        switch kind {
        case .upsideDown:
            drawFigure(ctx, pose(x: x, centerY: mix(tucked, bottom - 22, out), upsideDown: true,
                                 sway: 0.08 * wobble(3, 1)))

        case .hanging:
            hang(ctx, x: x, drop: 40) {}

        case .binoculars:
            var p = pose(x: x, centerY: mix(tucked, bottom - 22, out), upsideDown: true, sway: 0.25 * wobble(2.2, 1))
            p.look = 0
            drawFigure(ctx, p) {
                for eye in [-10.5, 10.5] as [CGFloat] {
                    self.circle(self.pt(eye, 21), 6, self.gray(0.12))
                    self.circle(self.pt(eye, 21), 3, self.rgb(0.35, 0.6, 0.95))
                }
                self.box(-5, 19, 10, 4, self.gray(0.12))
            }

        case .bungee:
            let t = max(0, time - 0.3)
            let spring = 26 * CGFloat(exp(-2.6 * t) * cos(11 * t))
            let center = mix(tucked, bottom - 60 + spring, out)
            outlined(from: pt(x, bottom + 6), to: pt(x, center + 15), width: 2, color: gray(0.2))
            let arm = 1.0 + 0.6 * CGFloat(sin(time * 13))
            drawFigure(ctx, pose(x: x, centerY: center, upsideDown: false)) {
                self.outlined(from: self.pt(22, 16), to: self.pt(22 + 12 * cos(arm), 16 + 12 * sin(arm)),
                              width: 4, color: self.skin)
            }

        case .hideAndSeek:
            for (dx, amount) in [(notchRect.minX + 28, firstPeek), (notchRect.maxX - 28, secondPeek)] where amount > 0 {
                drawFigure(ctx, pose(x: dx, centerY: mix(tucked, bottom - 16, amount), upsideDown: true,
                                     sway: (dx < x ? -0.3 : 0.3) * amount))
            }

        case .periscope:
            let end = mix(bottom + 12, bottom - 62, out)
            box(x - 4, end, 8, bottom + 12 - end, gray(0.45))
            // The head turns from side to side.
            let facing = smooth((sin(time * 2.6) + 1) / 2) * 2 - 1
            let head = NSRect(x: x - 11 + 9 * facing, y: end - 4, width: 22, height: 14)
            box(head.minX, head.minY, head.width, head.height, gray(0.45), radius: 3)
            let lens = pt(facing > 0 ? head.maxX : head.minX, head.midY)
            circle(lens, 4.5, gray(0.15))
            circle(lens, 2.5, rgb(0.4, 0.75, 1, 0.6 + 0.4 * CGFloat(sin(time * 7))))

        case .sleepy:
            let center = mix(tucked, bottom - 20, ease(0, 0.9) - ease(2.2, 2.7))
            var p = pose(x: x, centerY: center, upsideDown: true, sway: 0.05 * wobble(1.5, 1))
            p.eyesClosed = !(time > 1.2 && time < 1.55)
            p.look = 0
            drawFigure(ctx, p)
            for i in 0..<3 {
                let age = (time * 0.9 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let a = CGFloat(age)
                label("z", at: pt(x + 26 + 26 * a, center - 14 - 22 * a), size: 9 + 9 * a,
                      color: NSColor.white.withAlphaComponent(out * (1 - a)))
            }

        case .heart:
            hang(ctx, x: x, drop: 42) {
                let beat = 1 + 0.18 * CGFloat(max(0, sin(self.time * 9)))
                if self.out > 0.5 { self.heart(at: self.pt(0, -12), size: 9 * beat) }
            }

        case .flashlight:
            let center = mix(tucked, bottom - 20, out)
            let angle = -CGFloat.pi / 2 + 0.7 * CGFloat(sin(time * 2))
            let tip = pt(x, center - 15)
            let reach: CGFloat = 150
            polygon([tip, pt(tip.x + reach * cos(angle - 0.28), tip.y + reach * sin(angle - 0.28)),
                     pt(tip.x + reach * cos(angle + 0.28), tip.y + reach * sin(angle + 0.28))],
                    rgb(1, 0.92, 0.5, 0.3 * out))
            drawFigure(ctx, pose(x: x, centerY: center, upsideDown: true)) {
                self.box(-4, -8, 8, 12, self.gray(0.25), radius: 2)
            }

        case .sign:
            let top = mix(bottom + 44, bottom - 22, out)
            for dx in [-24, 24] as [CGFloat] {
                outlined(from: pt(x - 40 + dx, bottom + 4), to: pt(x - 40 + dx, top), width: 1.5, color: gray(0.85))
            }
            box(x - 76, top - 30, 72, 30, gray(0.97), radius: 6)
            label("Hej!", at: pt(x - 40, top - 15), size: 17, color: gray(0.1), weight: .heavy)
            let peek = ease(0.6, 0.9) - ease(2.0, 2.4)
            drawFigure(ctx, pose(x: x + 30, centerY: mix(tucked, bottom - 18, peek), upsideDown: true))
        }
    }

    /// Hangs from the edge of the notch by both arms, with the legs swinging.
    private func hang(_ ctx: CGContext, x: CGFloat, drop: CGFloat, holding: @escaping () -> Void) {
        let center = mix(tucked, bottom - drop, out)
        var p = pose(x: x, centerY: center, upsideDown: false, sway: 0.1 * wobble(4, 1))
        p.feet.y = center - cell.height * 2.5
        let reach = bottom + 6 - p.feet.y - 22
        drawFigure(ctx, p) {
            self.box(-18, 20, 4, reach, self.skin)
            self.box(14, 20, 4, reach, self.skin)
            holding()
        }
    }
}

extension StageView {
    var skin: NSColor { rgb(0.851, 0.467, 0.341) }

    func label(_ text: String, at center: NSPoint, size: CGFloat, color: NSColor,
               weight: NSFont.Weight = .bold, rotation: CGFloat = 0) {
        let string = NSAttributedString(string: text, attributes: [
            .font: BatteryAnimation.roundedFont(size: size, weight: weight), .foregroundColor: color])
        let measured = string.size()
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: rotation)
        string.draw(at: NSPoint(x: -measured.width / 2, y: -measured.height / 2))
        ctx.restoreGState()
    }

    func heart(at c: NSPoint, size: CGFloat, color: NSColor = .systemRed) {
        let r = size * 0.55
        circle(pt(c.x - r * 0.9, c.y + r * 0.4), r, color)
        circle(pt(c.x + r * 0.9, c.y + r * 0.4), r, color)
        polygon([pt(c.x - r * 1.85, c.y + r * 0.2), pt(c.x + r * 1.85, c.y + r * 0.2), pt(c.x, c.y - size * 1.3)], color)
    }

    func bolt(at c: NSPoint, size: CGFloat, color: NSColor = .systemYellow) {
        let s = size / 10
        polygon([pt(c.x + 2 * s, c.y + 10 * s), pt(c.x - 5 * s, c.y - 1 * s), pt(c.x, c.y - 1 * s),
                 pt(c.x - 2 * s, c.y - 10 * s), pt(c.x + 5 * s, c.y + 2 * s), pt(c.x, c.y + 2 * s)], color)
    }
}
