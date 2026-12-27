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
    /// Strength of the light in the bottom of the glass, from 0 to 1.
    var sheen: CGFloat = 0
    /// Shows "Oplader" and a light that runs through the charge, instead of a lost piece.
    var charging = false

    init(layout: BatteryLayout, scale: CGFloat = 1) {
        layoutInfo = layout
        super.init(frame: NSRect(x: 0, y: 0, width: BatteryLayout.size.width * scale,
                                 height: BatteryLayout.size.height * scale))
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// The app is never in front when the popup shows, so the first click has to count.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        // Everything is drawn at normal size and scaled to the size of the view.
        let zoom = bounds.width / BatteryLayout.size.width
        NSGraphicsContext.current?.cgContext.scaleBy(x: zoom, y: zoom)

        let info = layoutInfo
        let body = BatteryLayout.body
        let inner = BatteryLayout.inner

        if sheen > 0 { drawSheen() }

        if sheen > 0 {
            if tube == nil { tube = makeImage(drawTube) }
            if let tube { NSGraphicsContext.current?.cgContext.draw(tube, in: NSRect(origin: .zero, size: BatteryLayout.size)) }
        } else {
            let outline = NSBezierPath(roundedRect: body.insetBy(dx: 3, dy: 3), xRadius: 18, yRadius: 18)
            outline.lineWidth = 5
            NSColor.secondaryLabelColor.setStroke()
            outline.stroke()
            NSColor.secondaryLabelColor.setFill()
            NSBezierPath(roundedRect: NSRect(x: body.maxX + 4, y: body.midY - 10, width: 8, height: 20),
                         xRadius: 3, yRadius: 3).fill()

            if info.fillWidth > 2 {
                chargeColor.setFill()
                let radius = min(10, info.fillWidth / 2)
                NSBezierPath(roundedRect: NSRect(x: inner.minX, y: inner.minY, width: info.fillWidth, height: inner.height),
                             xRadius: radius, yRadius: radius).fill()
            }
        }

        if charging { drawChargeLight() }

        if showsPiece && !charging {
            NSColor.systemRed.setFill()
            NSBezierPath(roundedRect: info.piece, xRadius: 3, yRadius: 3).fill()
        }

        // The number counts down while the piece is pulled out.
        let shown = Int((CGFloat(info.from) + CGFloat(info.to - info.from) * pulled).rounded())
        drawText("\(shown) %", size: 40, weight: .bold, color: .labelColor, y: 18)
        if charging && dropAlpha > 0 {
            drawText("\u{26A1}\u{FE0E} Oplader", size: 26, weight: .semibold,
                     color: NSColor.systemGreen.withAlphaComponent(dropAlpha), y: 168 + 6 * dropAlpha)
        } else if dropAlpha > 0 {
            drawText("\u{2212}\(info.drop) %", size: 30, weight: .semibold,
                     color: NSColor.systemRed.withAlphaComponent(dropAlpha), y: 166 + 8 * dropAlpha)
        }
    }

    /// A band of light that runs through the charge while it fills up.
    private func drawChargeLight() {
        let inner = BatteryLayout.inner, width = layoutInfo.fillWidth
        guard pulled > 0, pulled < 1, width > 2 else { return }
        let charge = NSRect(x: inner.minX, y: inner.minY, width: width, height: inner.height)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: charge, xRadius: min(12, width / 2), yRadius: min(12, width / 2)).addClip()
        let x = charge.minX - 50 + (width + 100) * pulled
        NSGradient(colors: [.white.withAlphaComponent(0), .white.withAlphaComponent(0.7), .white.withAlphaComponent(0)])?
            .draw(in: NSRect(x: x - 30, y: charge.minY, width: 60, height: charge.height), angle: 0)
        NSGraphicsContext.restoreGraphicsState()
    }

    private var chargeColor: NSColor {
        layoutInfo.to > 20 ? .systemGreen : layoutInfo.to > 10 ? .systemYellow : .systemRed
    }

    /// Light gathers along the bottom edge of the glass, with a touch of the battery's color.
    /// It flares up and leans toward the piece while the piece is pulled out.
    private func drawSheen() {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let card = NSRect(origin: .zero, size: BatteryLayout.size)
        let flare = sin(.pi * min(1, max(0, pulled)))
        let strength = sheen * (1 + 0.5 * flare)
        let poolX = card.midX + (layoutInfo.piece.midX - card.midX) * 0.8 * flare

        ctx.saveGState()
        ctx.addPath(Self.cardShape(inset: 0))
        ctx.clip()

        // A wide, flat pool of light that rises from the bottom edge.
        ctx.saveGState()
        ctx.translateBy(x: poolX, y: -6)
        ctx.scaleBy(x: 1, y: 0.36)
        ctx.drawRadialGradient(gradient([(0.34 * strength, 0), (0.13 * strength, 0.5), (0, 1)]),
                               startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 185, options: [])
        ctx.restoreGState()

        // The edge is too slow to draw 60 times a second, so it is drawn once and reused.
        if edge == nil { edge = makeImage(drawEdge) }
        if let edge {
            ctx.setAlpha(strength / Self.maxStrength)
            ctx.draw(edge, in: card)
        }
        ctx.restoreGState()
    }

    private static let maxStrength: CGFloat = 1.5
    private var edge: CGImage?
    private var tube: CGImage?

    /// Called when macOS switches between light and dark while the popup is open.
    var onAppearanceChange: (() -> Void)?
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        edge = nil
        tube = nil
        needsDisplay = true
        onAppearanceChange?()
    }

    private static func cardShape(inset: CGFloat) -> CGPath {
        CGPath(roundedRect: NSRect(origin: .zero, size: BatteryLayout.size).insetBy(dx: inset, dy: inset),
               cornerWidth: 32 - inset, cornerHeight: 32 - inset, transform: nil)
    }

    private func gradient(_ stops: [(alpha: CGFloat, location: CGFloat)]) -> CGGradient {
        let light = NSColor.white.blended(withFraction: 0.3, of: chargeColor) ?? .white
        return CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                          colors: stops.map { light.withAlphaComponent($0.alpha).cgColor } as CFArray,
                          locations: stops.map { $0.location })!
    }

    private func makeImage(_ draw: (CGContext) -> Void) -> CGImage? {
        let pixels = bounds.width / BatteryLayout.size.width * (window?.backingScaleFactor ?? 2)
        guard let ctx = CGContext(data: nil, width: Int(BatteryLayout.size.width * pixels),
                                  height: Int(BatteryLayout.size.height * pixels), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.scaleBy(x: pixels, y: pixels)
        draw(ctx)
        return ctx.makeImage()
    }

    /// The edge of the card at full strength: a soft glow at the bottom and a bright lens rim all the way round.
    private func drawEdge(_ ctx: CGContext) {
        let card = NSRect(origin: .zero, size: BatteryLayout.size)
        // Each narrower stroke replaces the one below it, so faint layers don't add up to grain.
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.setBlendMode(.copy)
        for width in stride(from: CGFloat(18), to: 1.5, by: -0.75) {
            let full = 0.34 * pow(1 - width / 18, 1.6) * Self.maxStrength
            stroke(ctx, card, radius: 32, inset: 0, width: width, gradient([(full, 0), (full * 0.35, 0.16), (full * 0.22, 1)]),
                   from: .zero, to: CGPoint(x: 0, y: card.height))
        }
        ctx.endTransparencyLayer()
        ctx.restoreGState()
        drawRim(ctx, card, radius: 32, width: 1.5, strength: 1)
    }

    /// A lens rim: white light that is brightest in two opposite corners, where it also splits into colors.
    private func drawRim(_ ctx: CGContext, _ rect: NSRect, radius: CGFloat, width: CGFloat, strength: CGFloat) {
        let start = CGPoint(x: rect.minX, y: rect.maxY), end = CGPoint(x: rect.maxX, y: rect.minY)
        func corners(_ color: NSColor, _ peak: CGFloat, _ middle: CGFloat) -> CGGradient {
            let alphas = [peak, middle, middle, peak].map { color.withAlphaComponent($0 * strength).cgColor }
            return CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: alphas as CFArray,
                              locations: [0.04, 0.34, 0.66, 0.96])!
        }
        let cyan = NSColor(srgbRed: 0.25, green: 0.85, blue: 1, alpha: 1)
        let violet = NSColor(srgbRed: 0.6, green: 0.35, blue: 1, alpha: 1)
        let warm = NSColor(srgbRed: 1, green: 0.5, blue: 0.3, alpha: 1)
        stroke(ctx, rect, radius: radius, inset: width * 2.4, width: width * 1.2, corners(warm, 0.35, 0), from: start, to: end)
        stroke(ctx, rect, radius: radius, inset: width * 1.6, width: width * 1.2, corners(violet, 0.4, 0), from: start, to: end)
        stroke(ctx, rect, radius: radius, inset: width * 0.8, width: width * 1.2, corners(cyan, 0.6, 0.06), from: start, to: end)
        stroke(ctx, rect, radius: radius, inset: 0, width: width, corners(.white, 0.95, 0.4), from: start, to: end)
    }

    private func stroke(_ ctx: CGContext, _ rect: NSRect, radius: CGFloat, inset: CGFloat, width: CGFloat,
                        _ gradient: CGGradient, from: CGPoint, to: CGPoint) {
        let middle = inset + width / 2
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: rect.insetBy(dx: middle, dy: middle),
                           cornerWidth: radius - middle, cornerHeight: radius - middle, transform: nil))
        ctx.setLineWidth(width)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        ctx.drawLinearGradient(gradient, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    /// The battery as a glass tube with the charge lying inside it.
    private func drawTube(_ ctx: CGContext) {
        let body = BatteryLayout.body, inner = BatteryLayout.inner
        func fill(_ rect: NSRect, _ radius: CGFloat, _ stops: [(NSColor, CGFloat)]) {
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
            ctx.clip()
            let colors = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: stops.map { $0.0.cgColor } as CFArray,
                                    locations: stops.map { $0.1 })!
            ctx.drawLinearGradient(colors, start: CGPoint(x: 0, y: rect.minY), end: CGPoint(x: 0, y: rect.maxY), options: [])
            ctx.restoreGState()
        }
        let white = { (alpha: CGFloat) in NSColor.white.withAlphaComponent(alpha) }
        // A faint dark line outside the glass keeps the shape visible on a white background.
        let shade = [(NSColor.black.withAlphaComponent(0.28), CGFloat(0)), (NSColor.black.withAlphaComponent(0.16), CGFloat(1))]

        let cap = NSRect(x: body.maxX + 4, y: body.midY - 11, width: 9, height: 22)
        for (rect, radius) in [(body, CGFloat(22)), (cap, CGFloat(4))] {
            fill(rect.insetBy(dx: -1, dy: -1), radius + 1, shade)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
            ctx.setBlendMode(.clear)
            ctx.fillPath()
            ctx.restoreGState()
            fill(rect, radius, [(white(0.3), 0), (white(0.1), 0.3), (white(0.08), 0.75), (white(0.22), 1)])
        }
        drawRim(ctx, cap, radius: 4, width: 1, strength: 0.9)

        if layoutInfo.fillWidth > 2 {
            let charge = NSRect(x: inner.minX, y: inner.minY, width: layoutInfo.fillWidth, height: inner.height)
            let radius = min(12, charge.width / 2)
            let light = chargeColor.blended(withFraction: 0.35, of: .white) ?? chargeColor
            let deep = chargeColor.blended(withFraction: 0.14, of: .black) ?? chargeColor
            fill(charge, radius, [(light, 0), (chargeColor, 0.3), (deep, 0.8), (chargeColor, 1)])
            if charge.width > 16 {
                // Light from above on the surface of the charge.
                fill(NSRect(x: charge.minX + 5, y: charge.maxY - 14, width: charge.width - 10, height: 10), 5,
                     [(white(0), 0), (white(0.26), 1)])
            }
        }
        drawRim(ctx, body, radius: 22, width: 1.5, strength: 1)
    }

    private func drawText(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, y: CGFloat) {
        let string = NSAttributedString(string: text, attributes: [
            .font: BatteryAnimation.roundedFont(size: size, weight: weight), .foregroundColor: color])
        // On clear glass anything can be behind the text, so it gets a soft halo in the opposite tone.
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        if sheen > 0 {
            let halo = NSShadow()
            halo.shadowBlurRadius = 10
            halo.shadowColor = NSColor.textBackgroundColor.withAlphaComponent(0.6)
            halo.set()
        }
        string.draw(at: NSPoint(x: BatteryLayout.size.width / 2 - string.size().width / 2, y: y))
    }
}

// MARK: - System glass setting

enum GlassLook {
    /// The slider in System Settings: 0 is the clearest glass, 1 the most frosted. Nil if it was never moved.
    static var systemTint: Double? {
        let global = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)
        return (global?["NSGlassTintAmount"] as? NSNumber)?.doubleValue
    }

    /// The amount in use: the app's own slider, or the one in System Settings.
    static var tint: Double { Settings.glassTint ?? systemTint ?? 0 }

    /// The glass is Apple's, but the light on it is ours, so it has to follow along: full on clear glass,
    /// weaker on frosted glass, and off when the system asks for plain surfaces.
    static var sheen: CGFloat {
        guard #available(macOS 26.0, *), !wantsPlainSurfaces else { return 0 }
        return 1 - 0.4 * CGFloat(min(1, max(0, tint)))
    }

    private static var wantsPlainSurfaces: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
            || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }

    /// NSGlassEffectView follows System Settings by itself and has no amount to set. For the app's own slider
    /// we change the values in its glass filter. If a macOS update renames them, the popup keeps the system look.
    static func applyOwnTint(to view: NSView) {
        guard let tint = Settings.glassTint, !wantsPlainSurfaces, let layer = view.layer else { return }
        setTint(tint, in: layer)
    }

    private static func setTint(_ tint: Double, in layer: CALayer) {
        if let filters = layer.filters as? [NSObject], filters.contains(where: { "\($0)" == "glassBackground" }) {
            layer.filters = filters.map { filter in
                let keys = filter.responds(to: NSSelectorFromString("inputKeys")) ? filter.value(forKey: "inputKeys") as? [String] : nil
                guard "\(filter)" == "glassBackground", let keys, let copy = filter.copy() as? NSObject else { return filter }
                let values = ["inputBlurFillNormalOpacity": tint, "inputBlurFillBlurRadius": min(8, tint * 16),
                              "inputBlurRadius": 4 + 6 * min(1, tint * 2)]
                for (key, value) in values where keys.contains(key) { copy.setValue(value, forKey: key) }
                return copy
            }
        }
        layer.sublayers?.forEach { setTint(tint, in: $0) }
    }
}

// MARK: - Figure

enum Entrance: String, CaseIterable {
    case walk, cape, wire, ufo, fishing, skateboard, ninja, jetpack, magician, balloons, cannon, miner, surfer
    case rocket
    case helicopter
    case pogo
    case trampoline
    case broom
    case magnet
    case vacuum
    case crane
    case climber
    case raceCar
    case train
    case kite
    case hotAirBalloon
    case teleport
    case portal
    case lasso
    case archer
    case diver
    case slingshot
    case bubble
    case paperPlane
    case sled
    case rainbow
    case hangGlider
    case bicycle
    case ghost
    case knight
    case fairy
    case jackInBox
    case elevator
    case bee
    case pirate
    case astronaut
    case pizza
    case snail
    case football
    case golf
    /// Shown at 5 % and below, never picked at random.
    case sos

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
        case .rocket: return "Raket"
        case .helicopter: return "Helikopter"
        case .pogo: return "Pogostok"
        case .trampoline: return "Trampolin"
        case .broom: return "Heksekost"
        case .magnet: return "Magnet"
        case .vacuum: return "Støvsuger"
        case .crane: return "Kran"
        case .climber: return "Klatrer"
        case .raceCar: return "Racerbil"
        case .train: return "Tog"
        case .kite: return "Drage"
        case .hotAirBalloon: return "Luftballon"
        case .teleport: return "Teleport"
        case .portal: return "Portal"
        case .lasso: return "Cowboy"
        case .archer: return "Bueskytte"
        case .diver: return "Udspringer"
        case .slingshot: return "Slangebøsse"
        case .bubble: return "Sæbeboble"
        case .paperPlane: return "Papirfly"
        case .sled: return "Kælk"
        case .rainbow: return "Regnbue"
        case .hangGlider: return "Hangglider"
        case .bicycle: return "Cykel"
        case .ghost: return "Spøgelse"
        case .knight: return "Ridder"
        case .fairy: return "Fe"
        case .jackInBox: return "Trold i æske"
        case .elevator: return "Elevator"
        case .bee: return "Humlebi"
        case .pirate: return "Pirat"
        case .astronaut: return "Astronaut"
        case .pizza: return "Pizzabud"
        case .snail: return "Snegl"
        case .football: return "Fodbold"
        case .golf: return "Golf"
        case .sos: return "SOS"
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
        // The extra entrances share one schedule (see ExtraKit.swift).
        default: return Timing(pull: 1.4...1.8, drop: 3.0, end: 3.5)
        }
    }

    /// A random entrance that differs from the previous one.
    static func next() -> Entrance {
        ShuffleBag.next("entrances", from: allCases.filter { $0 != .sos }) ?? .walk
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
    /// Where the eyes look, from -1 (left) to 1 (right).
    var look: CGFloat = 0
    var eyesClosed = false
}

class StageView: NSView {
    static let grabTime = 0.7
    static let leaveTime = 1.2

    let entrance: Entrance
    let info: BatteryLayout
    /// Lower left corner of the glass panel, in this view's coordinates.
    let origin: NSPoint
    var time: Double = 0 { didSet { needsDisplay = true } }
    /// Real seconds since the popup opened. The scene's own `time` is worked out from it.
    var clock: Double = 0 { didSet { time = sceneTime(clock) } }
    /// The notch, or where it would be, in this view's coordinates. The figure lives in there.
    var notchRect = NSRect.zero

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

    var totalTime: Double { travel == .none ? naturalEnd / pace : exitEnd + tail }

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

    // MARK: Notch

    // The figure leaves the notch and travels to the battery in a way that fits its scene
    // (see Travel.swift), plays the scene's own grab at a calm pace, and leaves past the right edge.

    var travel: Travel { type(of: self) == StageView.self ? entrance.travel : .none }

    /// Scene times: in place and ready, and done grabbing.
    var settled: Double {
        if travel == .appear { return 0 }
        if let start = entrance.tripStart { return start }
        return travel == .dive ? 1.0 : entrance.timing.pull.lowerBound - 0.1
    }
    /// A scene that leaves on its own plays to its end.
    var grabbed: Double {
        if travel == .dive { return 2.95 }
        if leavesByItself { return entrance.timing.end }
        return entrance.tripEnd ?? entrance.timing.pull.upperBound + 0.08
    }
    var leavesByItself: Bool { travel != .none && (travel == .appear || entrance.leavesByItself) }
    var dropAt: Double { entrance.timing.drop }
    var tail: Double { max(0, entrance.timing.end - max(grabbed, entrance.timing.drop)) }
    /// How fast the scene's own part plays. Below 1 is calmer.
    var pace: Double { 0.6 }
    /// The scene's length when it does not travel.
    var naturalEnd: Double { entrance.timing.end }

    var outTime: Double { travel.times.out }
    var holdTime: Double { travel.times.hold }
    var exitTime: Double { leavesByItself ? 0 : travel.times.exit }
    /// Distance walked on the trip, so the legs move while the scene stands still.
    var travelWalk: CGFloat?
    /// Distance rolled on the trip, so wheels turn.
    var travelRoll: CGFloat?
    /// -1 while the scene is drawn mirrored, so a vehicle faces the way it travels.
    var tripFlip: CGFloat = 1
    /// Maps the scene's own coordinates to the screen while it is carried along a trip.
    var carryTransform: CGAffineTransform?
    var playStart: Double { outTime + holdTime }
    var playEnd: Double { playStart + (grabbed - settled) / pace }
    var exitEnd: Double { playEnd + exitTime }

    func sceneTime(_ clock: Double) -> Double {
        guard travel != .none else { return clock * pace }
        if clock < playStart { return settled }
        if clock < playEnd { return settled + (clock - playStart) * pace }
        if clock < exitEnd { return grabbed }
        return max(grabbed, dropAt) + clock - exitEnd
    }

    /// How far the notch opens, like a door, while the figure comes out.
    var doorOpen: CGFloat {
        guard travel != .none else { return 0 }
        let t = clock / (outTime * 0.4)
        return CGFloat(max(0, min(1, t * 5, (1 - t) * 3)))
    }

    var notchCenter: NSPoint {
        if notchRect.isEmpty { return NSPoint(x: bounds.midX, y: bounds.maxY - 16) }
        return NSPoint(x: notchRect.midX, y: notchRect.midY)
    }

    func drawNotchDoor(_ ctx: CGContext) {
        let open = doorOpen
        guard open > 0 else { return }
        let notch = notchRect.isEmpty ? NSRect(x: bounds.midX - 95, y: bounds.maxY - 32, width: 190, height: 32) : notchRect
        let width = notch.width + 44 * open, height = notch.height + 10 * open
        let door = NSRect(x: notch.midX - width / 2, y: notch.maxY - height, width: width, height: height + 20)
        if entrance == .sos {
            // At 5 % the notch glows red.
            let glow = 0.5 + 0.5 * CGFloat(sin(time * 10))
            NSColor.systemRed.withAlphaComponent(0.55 * open * glow).setFill()
            NSBezierPath(roundedRect: door.insetBy(dx: -5, dy: -5), xRadius: height * 0.5, yRadius: height * 0.5).fill()
        }
        NSColor.black.setFill()
        NSBezierPath(roundedRect: door, xRadius: height * 0.45, yRadius: height * 0.45).fill()
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        if travel == .none {
            drawStage(ctx)
        } else if clock < exitEnd {
            drawTravel(ctx)
        }
        drawNotchDoor(ctx)
    }

    /// The scene itself. Subclasses draw their own.
    func drawStage(_ ctx: CGContext) {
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
        drawBody(walked: pose.walked, look: pose.look, eyesClosed: pose.eyesClosed)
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

    private func drawBody(walked: CGFloat?, look: CGFloat, eyesClosed: Bool) {
        let left = -CGFloat(rows[0].count) * cell.width / 2
        let body = NSBezierPath()
        let eyes = NSBezierPath()
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() where ch != "." {
                let rect = NSRect(x: left + CGFloat(c) * cell.width, y: CGFloat(rows.count - r) * cell.height,
                                  width: cell.width, height: cell.height)
                body.appendRect(rect)
                guard ch == "E" else { continue }
                // The eyes slide a little toward where the figure looks.
                var eye = rect.offsetBy(dx: max(-1, min(1, look)) * cell.width * 0.67, dy: 0)
                if eyesClosed { eye = NSRect(x: eye.minX, y: eye.midY - 0.75, width: eye.width, height: 1.5) }
                eyes.appendRect(eye)
            }
        }

        for (i, column) in legColumns.enumerated() {
            var offset: CGFloat = 0
            var lift: CGFloat = 0
            if let walked = walked ?? travelWalk {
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
    // Closes on release, so the glass has time to react to the press.
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
    }
}

final class PopupController {
    static let shared = PopupController()
    private var panel: NSPanel?
    private var stagePanel: NSPanel?
    private var timer: Timer?

    var isShowing: Bool { panel != nil }

    /// The battery fell. At 5 % and below the figure brings an SOS sign.
    func show(from: Int, to: Int, drop: Int, entrance: Entrance? = nil) {
        let entrance = entrance ?? (to <= 5 ? .sos : .next())
        present(BatteryLayout(from: from, to: to, drop: drop), charging: false) { frame, info, origin in
            StageView(frame: frame, entrance: entrance, info: info, origin: origin)
        }
    }

    /// The charger was plugged in.
    func showCharging(percent: Int, scene: ChargeScene? = nil) {
        let scene = scene ?? .next()
        present(BatteryLayout(from: percent, to: percent, drop: 0), charging: true) { frame, info, origin in
            ChargeStage(frame: frame, scene: scene, info: info, origin: origin)
        }
    }

    private func present(_ info: BatteryLayout, charging: Bool,
                         makeStage: (NSRect, BatteryLayout, NSPoint) -> StageView) {
        close()
        NotchWatcher.shared.stopPeek()
        guard let screen = NSScreen.main else { return }

        let scale = CGFloat(Settings.scale)
        let rect = Self.popupFrame(screen: screen.frame, visible: screen.visibleFrame, scale: scale)

        let battery = BatteryPopupView(layout: info, scale: scale)
        battery.sheen = GlassLook.sheen
        battery.charging = charging
        let panel = makePanel(frame: rect, level: .floating)
        panel.hasShadow = true
        panel.contentView = glass(around: battery, cornerRadius: 32 * scale)
        appear(panel, at: rect)
        // The glass layers exist only after the first pass, and macOS rebuilds them when the appearance changes.
        if let content = panel.contentView {
            CATransaction.flush()
            GlassLook.applyOwnTint(to: content)
            battery.onAppearanceChange = { [weak content] in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    if let content { GlassLook.applyOwnTint(to: content) }
                }
            }
        }
        self.panel = panel

        // With Reduce Motion turned on, the result is shown without the figure.
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            battery.showsPiece = false
            battery.pulled = 1
            battery.dropAlpha = 1
            closeLater(panel)
            return
        }

        let stage = makeStage(NSRect(origin: .zero, size: screen.frame.size), info,
                              NSPoint(x: (rect.minX - screen.frame.minX) / scale, y: (rect.minY - screen.frame.minY) / scale))
        stage.setBoundsSize(NSSize(width: screen.frame.width / scale, height: screen.frame.height / scale))
        stage.notchRect = Notch.rect(on: screen, in: screen.frame, scale: scale)
        // Above the menu bar, so the figure can come out of the notch. Clicks pass through.
        let stagePanel = makePanel(frame: screen.frame, level: .statusBar)
        stagePanel.ignoresMouseEvents = true
        let holder = NSView(frame: stage.frame)
        holder.addSubview(stage)
        stagePanel.contentView = holder
        stagePanel.orderFrontRegardless()
        self.stagePanel = stagePanel

        let start = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / PowerSaving.framesPerSecond, repeats: true) { [weak self] t in
            stage.clock = CACurrentMediaTime() - start
            battery.pulled = stage.pulled
            battery.dropAlpha = stage.dropAlpha
            if battery.showsPiece && stage.pulled > 0 { battery.showsPiece = false }
            if stage.clock >= stage.totalTime {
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
        stage.notchRect = NSRect(x: screen.width / scale / 2 - 95, y: screen.height / scale - 32, width: 190, height: 32)
        return stage
    }

    /// Fades in while gliding a little way down from the menu bar.
    private func appear(_ panel: NSPanel, at rect: NSRect) {
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.alphaValue = 0
        if !still { panel.setFrame(rect.offsetBy(dx: 0, dy: 14), display: false) }
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.35
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
            panel.animator().alphaValue = 1
            if !still { panel.animator().setFrame(rect, display: true) }
        }
    }

    func close(animated: Bool = false) {
        timer?.invalidate()
        timer = nil
        if animated, let leaving = panel {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.25
                leaving.animator().alphaValue = 0
            }, completionHandler: { leaving.orderOut(nil) })
        } else {
            panel?.orderOut(nil)
        }
        panel = nil
        stagePanel?.orderOut(nil)
        stagePanel = nil
    }

    /// Holds the result for a moment, then closes this popup but not a newer one.
    private func closeLater(_ shown: NSPanel) {
        DispatchQueue.main.asyncAfter(deadline: .now() + BatteryAnimation.holdDelay) { [weak self] in
            if self?.panel === shown { self?.close(animated: true) }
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
        root.onClick = { [weak self] in self?.close(animated: true) }
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: root.bounds)
            glass.style = .clear
            glass.cornerRadius = cornerRadius
            glass.contentView = content
            // Clicking closes the popup, so the glass should answer the press like other controls.
            if #available(macOS 27.0, *) { glass.effectIsInteractive = true }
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
