import AppKit

// When the charger goes in, the figure comes out of the notch and charges the battery in its own way.
// Schedule: out of the notch until 0.85 s, set up, charge from 1.3 to 2.6 s, home from 2.75 s.

enum ChargeScene: String, CaseIterable {
    case plug, dynamo, lightning, solar, hamster, crank, windmill, drink, pump, newPiece

    var title: String {
        switch self {
        case .plug: return "Stikket i"
        case .dynamo: return "Dynamo-cykel"
        case .lightning: return "Lynafleder"
        case .solar: return "Solcelle"
        case .hamster: return "Hamsterhjul"
        case .crank: return "Håndsving"
        case .windmill: return "Vindmølle"
        case .drink: return "Energidrik"
        case .pump: return "Pumpe"
        case .newPiece: return "Nyt stykke"
        }
    }

    static func next() -> ChargeScene {
        ShuffleBag.next("chargeScenes", from: Array(allCases)) ?? .plug
    }
}

final class ChargeStage: StageView {
    let scene: ChargeScene

    init(frame: NSRect, scene: ChargeScene, info: BatteryLayout, origin: NSPoint) {
        self.scene = scene
        super.init(frame: frame, entrance: .walk, info: info, origin: origin)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var travel: Travel { scene.travel }
    override var settled: Double { 0.9 }
    override var grabbed: Double { 2.7 }
    override var dropAt: Double { 2.7 }
    override var tail: Double { 0.5 }
    override var pace: Double { 0.75 }
    /// Drives the light that runs through the charge.
    override var pulled: CGFloat { ease(1.3, 2.6) }
    override var dropAlpha: CGFloat { ease(0.2, 0.7) }

    private var charging: Bool { time > 1.2 && time < 2.7 }
    private var battery: NSRect { BatteryLayout.body.offsetBy(dx: origin.x, dy: origin.y) }
    private var top: CGFloat { battery.maxY }
    private var nub: NSPoint { pt(battery.maxX + 8.5, battery.midY) }
    private var fillEnd: NSPoint { pt(origin.x + BatteryLayout.inner.minX + info.fillWidth, battery.midY) }
    /// Where the figure stands: on the battery, near the plus end.
    var spot: NSPoint { pt(origin.x + 284, top) }

    /// Flickers on and off while charging.
    private var flash: Bool { charging && sin(time * 26) > 0 }

    override func drawStage(_ ctx: CGContext) {
        let f = spot
        switch scene {
        case .plug:
            let hand = pt(f.x + 24, f.y + 14)
            let plugged = pt(nub.x + 12, nub.y)
            let plug = along(hand, plugged, ease(0.9, 1.3), arc: 18)
            // The cable comes all the way from the notch, where the figure lives.
            let cable = NSBezierPath()
            cable.move(to: fixed(notchCenter))
            cable.curve(to: pt(plug.x + 7, plug.y), controlPoint1: fixed(pt(notchCenter.x, notchCenter.y - 260)),
                        controlPoint2: pt(plug.x + 120, plug.y + 30))
            cable.lineWidth = 3
            gray(0.25).setStroke()
            cable.stroke()
            box(plug.x - 7, plug.y - 6, 14, 12, gray(0.92), radius: 3)
            box(plug.x - 12, plug.y - 4, 5, 2, gray(0.6))
            box(plug.x - 12, plug.y + 2, 5, 2, gray(0.6))
            var pose = Pose(feet: f)
            pose.look = 1
            drawFigure(ctx, pose)
            if charging { sparkles(around: nub, radius: 14, count: 5) }

        case .dynamo:
            let wheels = [f.x - 15, f.x + 15]
            for wx in wheels { wheel(at: pt(wx, top + 9), radius: 9, spin: CGFloat(beat) * (charging ? 14 : 4)) }
            outlined(from: pt(wheels[0], top + 9), to: pt(f.x, top + 16), width: 2.5, color: rgb(0.2, 0.55, 0.95))
            outlined(from: pt(f.x, top + 16), to: pt(wheels[1], top + 9), width: 2.5, color: rgb(0.2, 0.55, 0.95))
            var pose = Pose(feet: pt(f.x, top + 16))
            pose.walked = CGFloat(beat) * (charging ? 90 : 25)
            drawFigure(ctx, pose)
            if flash { bolt(at: pt(f.x - 40, top + 30), size: 13) }

        case .lightning:
            let rodTop = pt(f.x + 22, top + 72)
            outlined(from: pt(f.x + 22, top + 8), to: rodTop, width: 3, color: gray(0.55))
            for (dx, dy, r) in [(-16, 0, 12), (0, 6, 15), (16, 0, 12)] as [(CGFloat, CGFloat, CGFloat)] {
                circle(pt(rodTop.x + dx, rodTop.y + 38 + dy), r, gray(0.55))
            }
            if flash {
                polygon([pt(rodTop.x + 4, rodTop.y + 32), pt(rodTop.x - 8, rodTop.y + 16), pt(rodTop.x + 2, rodTop.y + 16),
                         pt(rodTop.x - 4, rodTop.y), pt(rodTop.x + 10, rodTop.y + 20), pt(rodTop.x, rodTop.y + 20)],
                        .systemYellow)
            }
            var pose = Pose(feet: f)
            pose.squash = flash ? 0.88 : 1
            pose.eyesClosed = flash
            drawFigure(ctx, pose)

        case .solar:
            let sun = fixed(pt(origin.x + 36, origin.y + 196))
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4 + CGFloat(beat)
                outlined(from: pt(sun.x + 17 * cos(a), sun.y + 17 * sin(a)), to: pt(sun.x + 25 * cos(a), sun.y + 25 * sin(a)),
                         width: 3, color: .systemYellow)
            }
            circle(sun, 13, .systemYellow)
            let panel = [pt(f.x - 26, top + 46), pt(f.x + 24, top + 54), pt(f.x + 20, top + 66), pt(f.x - 30, top + 58)]
            if charging {
                for i in 0..<3 {
                    let t = CGFloat((time * 1.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1))
                    circle(along(sun, pt(f.x - 2, top + 58), t), 3, rgb(1, 0.85, 0.2, 1 - t * 0.5))
                }
            }
            outlined(from: pt(f.x - 2, top + 26), to: pt(f.x - 2, top + 50), width: 3, color: gray(0.5))
            polygon(panel, rgb(0.12, 0.22, 0.55))
            outlined(from: along(panel[0], panel[1], 0.5), to: along(panel[3], panel[2], 0.5), width: 1, color: rgb(0.6, 0.75, 1))
            drawFigure(ctx, Pose(feet: f))

        case .hamster:
            let center = pt(f.x - 4, top + 30)
            outlined(from: pt(center.x - 18, top), to: center, width: 3, color: gray(0.6))
            outlined(from: pt(center.x + 18, top), to: center, width: 3, color: gray(0.6))
            wheel(at: center, radius: 30, spin: -CGFloat(beat) * (charging ? 6 : 2))
            var pose = Pose(feet: pt(center.x, center.y - 28))
            pose.walked = CGFloat(beat) * (charging ? 130 : 40)
            drawFigure(ctx, pose)
            if flash { bolt(at: pt(center.x - 44, center.y + 10), size: 12) }

        case .crank:
            let generator = NSRect(x: f.x - 6, y: top, width: 26, height: 20)
            box(generator.minX, generator.minY, generator.width, generator.height, gray(0.5), radius: 4)
            bolt(at: pt(generator.midX, generator.midY), size: 7)
            let axle = pt(generator.maxX + 4, generator.midY)
            let a = CGFloat(beat) * (charging ? 10 : 2)
            let knob = pt(axle.x + 12 * cos(a), axle.y + 12 * sin(a))
            outlined(from: axle, to: knob, width: 3, color: gray(0.35))
            circle(knob, 4, .systemRed)
            var pose = Pose(feet: pt(generator.minX - 26, top))
            pose.squash = 1 - (charging ? 0.06 * CGFloat(sin(a)) : 0)
            pose.look = 1
            drawFigure(ctx, pose)

        case .windmill:
            let hub = pt(f.x + 20, top + 54)
            outlined(from: pt(f.x + 20, top + 12), to: hub, width: 2.5, color: gray(0.55))
            let spin = CGFloat(beat) * (charging ? 16 : 3)
            let colors: [NSColor] = [.systemRed, .systemBlue, .systemYellow, .systemGreen]
            for (i, color) in colors.enumerated() {
                let a = spin + CGFloat(i) * .pi / 2
                polygon([hub, pt(hub.x + 18 * cos(a), hub.y + 18 * sin(a)),
                         pt(hub.x + 12 * cos(a + 0.7), hub.y + 12 * sin(a + 0.7))], color)
            }
            circle(hub, 2.5, gray(0.95))
            if charging { speedLines(at: pt(hub.x - 30, hub.y), direction: 1, length: 30) }
            drawFigure(ctx, Pose(feet: f))

        case .drink:
            let tilt = ease(0.9, 1.3) - ease(2.5, 2.7)
            let can = pt(f.x - 30, top + 40)
            if charging {
                outlined(from: pt(can.x - 9, can.y - 4), to: pt(can.x - 9, top + 2), width: 4, color: rgb(1, 0.85, 0.2))
                sparkles(around: pt(can.x - 9, top + 4), radius: 12, count: 4)
            }
            ctx.saveGState()
            ctx.translateBy(x: can.x, y: can.y)
            ctx.rotate(by: 1.6 * tilt)
            box(-8, -12, 16, 24, rgb(0.15, 0.75, 0.35), radius: 3)
            box(-8, 8, 16, 4, gray(0.8), radius: 2)
            bolt(at: pt(0, -2), size: 7)
            ctx.restoreGState()
            var pose = Pose(feet: f)
            pose.look = -1
            drawFigure(ctx, pose)

        case .pump:
            let push = charging ? (1 + CGFloat(sin(time * 11))) / 2 : 0
            let barrel = NSRect(x: f.x - 42, y: top, width: 10, height: 30)
            // On the way the hose hangs loose; it is fixed to the battery once the pump is in place.
            let end = carryTransform == nil ? pt(nub.x + 4, nub.y) : pt(barrel.midX + 34, top - 22)
            let hose = NSBezierPath()
            hose.move(to: pt(barrel.midX, top + 2))
            hose.curve(to: end, controlPoint1: pt(barrel.midX + 20, top - 30),
                       controlPoint2: pt(end.x + 36, end.y - 10))
            hose.lineWidth = 3
            gray(0.2).setStroke()
            hose.stroke()
            box(barrel.minX, barrel.minY, barrel.width, barrel.height, .systemRed, radius: 3)
            let handle = barrel.maxY + 16 - 12 * push
            outlined(from: pt(barrel.midX, barrel.maxY), to: pt(barrel.midX, handle), width: 2.5, color: gray(0.6))
            box(barrel.midX - 12, handle, 24, 5, gray(0.25), radius: 2)
            var pose = Pose(feet: pt(f.x - 14, top))
            pose.squash = 1 - 0.12 * push
            pose.look = -1
            drawFigure(ctx, pose)

        case .newPiece:
            let size = NSSize(width: 12, height: BatteryLayout.inner.height)
            let held = pt(f.x - 30, f.y + 50)
            let inside = pt(fillEnd.x + size.width / 2, battery.midY)
            let place = ease(1.2, 1.9)
            let c = along(held, inside, place, arc: 30)
            let fade = 1 - ease(2.1, 2.5)
            if fade > 0 {
                box(c.x - size.width / 2, c.y - size.height / 2, size.width, size.height,
                    NSColor.systemGreen.withAlphaComponent(fade), radius: 3)
            }
            if place >= 1 && fade > 0 { sparkles(around: inside, radius: 22, count: 6) }
            var pose = Pose(feet: f)
            pose.look = -1
            drawFigure(ctx, pose)
        }
    }

    private func wheel(at c: NSPoint, radius: CGFloat, spin: CGFloat) {
        ring(c, radius, radius, width: 2.5, gray(0.2))
        for i in 0..<4 {
            let a = spin + CGFloat(i) * .pi / 4
            outlined(from: pt(c.x - radius * cos(a), c.y - radius * sin(a)),
                     to: pt(c.x + radius * cos(a), c.y + radius * sin(a)), width: 1, color: gray(0.45))
        }
    }
}

extension StageView {
    /// At 5 % the figure comes out of the notch waving an SOS sign, and still takes its piece.
    func drawSOS(_ ctx: CGContext) {
        let feet = route(from: pt(stand.x - side * 30, stand.y + 40), to: pt(stand.x - side * 30, stand.y + 60),
                         arcIn: 20, arcOut: 20)
        var pose = Pose(feet: feet)
        pose.squash = isMoving ? 1 : 1 - 0.05 * CGFloat(sin(time * 16))
        pose.look = -side
        drawFigure(ctx, pose)
        carried(ctx, by: feet)

        let wave = 0.3 * CGFloat(sin(time * 9))
        let hand = pt(feet.x + side * 22, feet.y + 14)
        ctx.saveGState()
        ctx.translateBy(x: hand.x, y: hand.y)
        ctx.rotate(by: wave)
        outlined(from: .zero, to: pt(0, 34), width: 3, color: rgb(0.55, 0.35, 0.2))
        box(-25, 30, 50, 26, .white, radius: 5)
        ring(pt(0, 43), 23, 11, width: 2, .systemRed)
        label("SOS", at: pt(0, 43), size: 15, color: .systemRed, weight: .black)
        ctx.restoreGState()
    }
}
