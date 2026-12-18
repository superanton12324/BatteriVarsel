import AppKit

/// How the figure gets from the notch to the battery, and away past the right edge of the screen.
/// Things that move on the ground use the bottom edge of the menu bar as their road.
enum Travel {
    /// Swoops in a long curve, banking with the turns.
    case fly
    /// Drifts slowly, swaying a little.
    case float
    /// Walks along the menu bar and jumps down onto the battery.
    case walk
    /// Rolls along the menu bar and down a slope, without bouncing.
    case drive
    /// Slides along like a drive, rocking gently as on water or snow.
    case glide
    /// Springs along in hops.
    case bounce
    /// Bounces from one trampoline to the next.
    case trampolines
    /// Disappears in the notch and appears at the battery.
    case teleport
    /// One long dive from the notch.
    case dive
    /// Rides a straight rainbow that bends into an arch at the battery.
    case rainbow
    /// The scene moves by itself.
    case none

    /// Seconds to come out, to settle in place, and to leave.
    var times: (out: Double, hold: Double, exit: Double) {
        switch self {
        case .fly, .rainbow: return (2.2, 0.6, 1.8)
        case .float: return (2.8, 0.6, 2.2)
        case .walk: return (3.2, 0.5, 2.2)
        case .drive: return (2.4, 0.5, 1.6)
        case .glide: return (2.6, 0.5, 1.8)
        case .bounce, .trampolines: return (2.8, 0.6, 2.0)
        case .teleport: return (1.6, 0.4, 1.0)
        case .dive: return (1.8, 0, 0)
        case .none: return (0, 0, 0)
        }
    }
}

extension Entrance {
    var travel: Travel {
        switch self {
        case .wire: return .none
        case .rainbow: return .rainbow
        case .trampoline: return .trampolines
        case .rocket, .helicopter, .broom, .jetpack, .ufo, .cape, .paperPlane, .hangGlider, .astronaut, .bee, .fairy:
            return .fly
        case .balloons, .hotAirBalloon, .bubble, .ghost, .kite, .crane, .elevator, .climber, .fishing:
            return .float
        case .raceCar, .train, .bicycle, .pizza, .cannon:
            return .drive
        case .surfer, .skateboard, .sled, .snail, .pirate:
            return .glide
        case .pogo, .jackInBox:
            return .bounce
        case .teleport, .portal, .magician, .ninja:
            return .teleport
        case .diver:
            return .dive
        case .walk, .knight, .miner, .archer, .lasso, .golf, .magnet, .vacuum, .football, .slingshot, .sos:
            return .walk
        }
    }
}

extension ChargeScene {
    var travel: Travel {
        switch self {
        case .dynamo, .hamster: return .drive
        default: return .walk
        }
    }
}

extension StageView {
    /// The point the scene is built around. It is carried along the path.
    var travelAnchor: NSPoint { (self as? ChargeStage)?.spot ?? stand }

    private var notchMouth: NSPoint {
        notchRect.isEmpty ? pt(bounds.midX, bounds.maxY - 32) : pt(notchRect.midX, notchRect.minY)
    }

    /// The bottom edge of the menu bar, where things on the ground travel.
    private var road: CGFloat { notchMouth.y - 2 }

    private var exitPoint: NSPoint { pt(bounds.maxX + 200, travelAnchor.y + 160) }

    private func cubic(_ a: NSPoint, _ b: NSPoint, _ c: NSPoint, _ d: NSPoint, _ t: CGFloat) -> NSPoint {
        let u = 1 - t
        return pt(u * u * u * a.x + 3 * u * u * t * b.x + 3 * u * t * t * c.x + t * t * t * d.x,
                  u * u * u * a.y + 3 * u * u * t * b.y + 3 * u * t * t * c.y + t * t * t * d.y)
    }

    /// The angle of a left-to-right path at `t`, so a vehicle tilts with the slope.
    private func slope(_ curve: (CGFloat) -> NSPoint, _ t: CGFloat, limit: CGFloat = 0.5) -> CGFloat {
        let q = curve(min(1, t + 0.01)), r = curve(max(0, t - 0.01))
        let angle = atan2(q.y - r.y, max(0.01, q.x - r.x))
        return max(-limit, min(limit, angle))
    }

    /// Out of the notch it starts small, as if squeezing through.
    private func squeeze(_ u: CGFloat) -> CGFloat { mix(0.35, 1, smooth(Double(u) / 0.25)) }

    typealias Spot = (point: NSPoint, tilt: CGFloat, scale: CGFloat)

    // MARK: Paths

    /// Along the menu bar from the notch, then down to the battery:
    /// a small jump for walkers, a smooth slope for wheels.
    private func groundIn(_ u: CGFloat, jump: Bool) -> (spot: Spot, walked: CGFloat?) {
        let n = notchMouth, a = travelAnchor
        let edge = pt(a.x - 90, road)
        let flat = max(1, edge.x - n.x), down: CGFloat = jump ? 120 : 160
        let split = flat / (flat + down)
        if u < split {
            let x = mix(n.x, edge.x, u / split)
            return ((pt(x, road), 0, squeeze(u)), x - n.x)
        }
        let t = (u - split) / (1 - split)
        if jump {
            return ((along(edge, a, t, arc: 40), -0.1 * sin(t * .pi), 1), nil)
        }
        let curve = { self.cubic(edge, self.pt(edge.x + 50, edge.y), self.pt(a.x - 50, a.y), a, $0) }
        return ((curve(t), slope(curve, t), 1), nil)
    }

    private func place(leaving: Bool, _ u: CGFloat, style: Travel) -> (spot: Spot, walked: CGFloat?) {
        let a = travelAnchor, n = notchMouth, e = exitPoint
        switch style {
        case .fly, .rainbow:
            if leaving {
                let curve = { self.cubic(a, self.pt(a.x + 130, a.y), self.pt(e.x - 170, e.y - 100), e, $0) }
                let t = pow(u, 1.6)
                return ((curve(t), slope(curve, t, limit: 0.45) * 0.4, 1), nil)
            }
            let curve = { self.cubic(n, self.pt(n.x, n.y - 170), self.pt(a.x - 260, a.y + 30), a, $0) }
            let t = smooth(Double(u))
            return ((curve(t), slope(curve, t, limit: 0.45) * 0.4, squeeze(u)), nil)

        case .float:
            let bob = 8 * CGFloat(sin(clock * 2.2)) * sin(u * .pi)
            let sway = 0.08 * CGFloat(sin(clock * 1.7)) * sin(u * .pi)
            if leaving {
                let p = cubic(a, pt(a.x + 50, a.y + 60), pt(e.x - 120, e.y + 20), pt(e.x, e.y + 60), pow(u, 1.5))
                return ((pt(p.x, p.y + bob), sway, 1), nil)
            }
            let p = cubic(n, pt(n.x + 90, n.y - 120), pt(a.x - 170, a.y + 110), a, smooth(Double(u)))
            return ((pt(p.x, p.y + bob), sway, squeeze(u)), nil)

        case .walk, .dive:
            if leaving {
                let x = mix(a.x, bounds.maxX + 120, u)
                return ((pt(x, a.y), 0, 1), x - a.x)
            }
            return groundIn(u, jump: true)

        case .drive, .glide:
            let rock = style == .glide ? 0.06 * CGFloat(sin(clock * 3)) : 0
            let lift = style == .glide ? 3 * CGFloat(sin(clock * 3)) : 0
            if leaving {
                let x = mix(a.x, bounds.maxX + 160, pow(u, 1.7))
                return ((pt(x, a.y + lift), rock, 1), nil)
            }
            let spot = groundIn(smooth(Double(u)), jump: false).spot
            return ((pt(spot.point.x, spot.point.y + lift), spot.tilt + rock, spot.scale), nil)

        case .bounce:
            if leaving {
                let x = mix(a.x, bounds.maxX + 120, u)
                return ((pt(x, a.y + 50 * abs(sin(u * .pi * 3))), 0, squashAt(u, 3)), nil)
            }
            // Hops down from the notch to the battery, like down a flight of stairs.
            let base = along(pt(n.x, n.y - 40), a, smooth(Double(u)))
            let h = 40 * abs(sin(u * .pi * 5))
            return ((pt(base.x, base.y + h), 0, squeeze(u) * squashAt(u, 5)), nil)

        case .teleport, .trampolines, .none:
            return ((a, 0, 1), nil)
        }
    }

    /// Squashes a little each time a hop lands.
    private func squashAt(_ u: CGFloat, _ hops: CGFloat) -> CGFloat {
        let height = abs(sin(u * .pi * hops))
        return height < 0.15 ? 0.9 + height * 0.6 : 1
    }

    // MARK: Drawing

    func drawTravel(_ ctx: CGContext) {
        let style = travel
        switch style {
        case .rainbow: return drawRainbowTrip(ctx)
        case .teleport: return drawTeleportTrip(ctx)
        case .trampolines: return drawTrampolineTrip(ctx)
        case .dive: if clock < outTime { return drawDiveTrip(ctx) }
        default: break
        }
        if clock >= outTime && clock < playEnd { return drawStage(ctx) }
        let leaving = clock >= playEnd
        let u = leaving ? CGFloat((clock - playEnd) / exitTime) : CGFloat(min(1, clock / outTime))
        let (spot, walked) = place(leaving: leaving, u, style: style)
        travelWalk = walked
        carry(ctx, to: spot) { drawStage(ctx) }
        travelWalk = nil
    }

    /// Draws something built around the anchor as if the anchor were at `spot`.
    private func carry(_ ctx: CGContext, to spot: Spot, _ body: () -> Void) {
        let a = travelAnchor
        ctx.saveGState()
        ctx.translateBy(x: spot.point.x, y: spot.point.y)
        ctx.rotate(by: spot.tilt)
        ctx.scaleBy(x: spot.scale, y: spot.scale)
        ctx.translateBy(x: -a.x, y: -a.y)
        body()
        ctx.restoreGState()
    }

    /// Twinkling stars that follow the real clock, since the scene's time stands still on the trip.
    private func twinkle(around c: NSPoint, radius: CGFloat, strength: CGFloat) {
        guard strength > 0 else { return }
        for i in 0..<9 {
            let angle = CGFloat(clock) * 4 + CGFloat(i) * 2 * .pi / 9
            let glow = 0.5 + 0.5 * CGFloat(sin(clock * 11 + Double(i)))
            star(pt(c.x + cos(angle) * radius, c.y + 14 + sin(angle) * radius * 0.8), 3 + 4 * glow,
                 NSColor.systemYellow.withAlphaComponent(strength * (0.4 + 0.6 * glow)))
        }
    }

    // MARK: Teleport

    private func drawTeleportTrip(_ ctx: CGContext) {
        let a = travelAnchor, n = notchMouth
        if clock < outTime {
            // A flash at the notch, then the figure grows out of thin air at the battery.
            let u = clock / outTime
            twinkle(around: pt(n.x, n.y - 30), radius: 30, strength: 1 - smooth(u / 0.5))
            let grow = smooth((u - 0.45) / 0.55)
            twinkle(around: a, radius: 26 + 20 * (1 - grow), strength: min(1, CGFloat(u) * 2) * (1 - grow * 0.6))
            if grow > 0 { carry(ctx, to: (a, 0, grow)) { drawStage(ctx) } }
        } else if clock < playEnd {
            drawStage(ctx)
            twinkle(around: a, radius: 26, strength: 1 - smooth((clock - outTime) / holdTime))
        } else {
            // Shrinks away in a puff of stars, taking the piece along.
            let u = smooth((clock - playEnd) / exitTime)
            twinkle(around: a, radius: 26 + 16 * u, strength: 1 - u * 0.8)
            if u < 1 { carry(ctx, to: (a, 0, 1 - u)) { drawStage(ctx) } }
        }
    }

    // MARK: Dive

    /// A high dive out of the notch, turning head down and into the battery, where the scene splashes.
    private func drawDiveTrip(_ ctx: CGContext) {
        let u = CGFloat(clock / outTime)
        let surface = stand.y
        let t = smooth(Double(u))
        let feet = along(notchMouth, pt(home.x, surface + 60), t, arc: 90)
        ctx.saveGState()
        ctx.clip(to: NSRect(x: bounds.minX - 500, y: surface, width: bounds.width + 1000, height: bounds.height + 1000))
        drawFigure(ctx, Pose(feet: feet, rotation: .pi * t), scale: squeeze(u))
        ctx.restoreGState()
    }

    // MARK: Trampolines

    private func trampoline(at bed: NSPoint, dip: CGFloat, alpha: CGFloat) {
        guard alpha > 0 else { return }
        for dx in [-28, 28] as [CGFloat] {
            outlined(from: pt(bed.x + dx, bed.y - 14), to: pt(bed.x + dx * 1.15, bed.y), width: 3, color: gray(0.3, alpha))
        }
        let band = NSBezierPath()
        band.move(to: pt(bed.x - 36, bed.y))
        band.curve(to: pt(bed.x + 36, bed.y), controlPoint1: pt(bed.x - 12, bed.y - dip * 1.3),
                   controlPoint2: pt(bed.x + 12, bed.y - dip * 1.3))
        band.lineWidth = 4
        NSColor.systemBlue.withAlphaComponent(alpha).setStroke()
        band.stroke()
    }

    /// Bounces across a row of trampolines. Each one fades in just before it is needed.
    private func bounceAcross(_ ctx: CGContext, beds: [NSPoint], from start: NSPoint, u: CGFloat, carrying: Bool) {
        let legs = CGFloat(beds.count)
        let f = min(legs - 0.0001, u * legs)
        let leg = Int(f), t = f - CGFloat(leg)
        let from = leg == 0 ? start : beds[leg - 1], to = beds[leg]
        var feet = along(from, to, t, arc: 45)
        let dip = 12 * max(0, 1 - (1 - t) / 0.12, leg > 0 ? 1 - t / 0.12 : 0)
        feet.y -= dip
        for (i, bed) in beds.enumerated() {
            let touching = (i == leg && t > 0.88) || (i == leg - 1 && t < 0.12)
            trampoline(at: bed, dip: touching ? dip : 0, alpha: smooth(Double(u * legs - CGFloat(i)) + 1.2))
        }
        drawFigure(ctx, Pose(feet: feet, squash: dip > 4 ? 0.85 : 1))
        if carrying { piece(ctx, at: pt(feet.x - side * 30, feet.y + 22)) }
    }

    private func drawTrampolineTrip(_ ctx: CGContext) {
        let a = travelAnchor, n = notchMouth
        // The scene's own trampoline stands here.
        let last = pt(a.x + side * 80, a.y + 14)
        if clock < outTime {
            let beds = (1...4).map { i -> NSPoint in
                let f = CGFloat(i) / 4
                return pt(mix(n.x + 60, last.x, f), mix(road - 160, last.y, f * f))
            }
            bounceAcross(ctx, beds: beds, from: n, u: CGFloat(clock / outTime), carrying: false)
        } else if clock < playStart {
            // One last hop from the trampoline down to the battery.
            let t = CGFloat(smooth((clock - outTime) / holdTime))
            trampoline(at: last, dip: 0, alpha: 1)
            drawFigure(ctx, Pose(feet: along(last, a, t, arc: 60)))
        } else if clock < playEnd {
            drawStage(ctx)
        } else {
            let beds = (1...3).map { i in pt(a.x + CGFloat(i) * 140, a.y + 14) } + [pt(bounds.maxX + 120, a.y + 60)]
            bounceAcross(ctx, beds: beds, from: a, u: CGFloat((clock - playEnd) / exitTime), carrying: true)
        }
    }

    // MARK: Rainbow

    private var rainbowColors: [NSColor] { [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple] }

    /// The rainbow as a straight band under the figure (0) or as the arch the scene stands on (1).
    private func rainbowBand(bend: CGFloat, alpha: CGFloat = 0.85) {
        let a = travelAnchor, radius: CGFloat = 140, steps = 28
        let center = pt(a.x - radius, a.y)
        for (i, color) in rainbowColors.enumerated() {
            let r = radius - 4 - CGFloat(i) * 6
            let band = NSBezierPath()
            for k in 0...steps {
                let f = CGFloat(k) / CGFloat(steps)
                let flat = pt(a.x - 160 + 160 * f, a.y - 3 - CGFloat(i) * 6)
                let angle = .pi * (1 - f)
                let arch = pt(center.x + r * cos(angle), center.y + r * sin(angle))
                let p = pt(mix(flat.x, arch.x, bend), mix(flat.y, arch.y, bend))
                if k == 0 { band.move(to: p) } else { band.line(to: p) }
            }
            band.lineWidth = 6
            band.lineCapStyle = .round
            color.withAlphaComponent(alpha).setStroke()
            band.stroke()
        }
    }

    private func drawRainbowTrip(_ ctx: CGContext) {
        let a = travelAnchor
        let holding = pt(a.x - side * 30, a.y + 22)
        if clock < outTime {
            // Rides in on a straight rainbow.
            let spot = place(leaving: false, CGFloat(clock / outTime), style: .fly).spot
            carry(ctx, to: spot) {
                rainbowBand(bend: 0)
                drawFigure(ctx, Pose(feet: a))
            }
        } else if clock < playStart {
            // The rainbow bends into an arch under the figure.
            rainbowBand(bend: smooth((clock - outTime) / holdTime))
            drawFigure(ctx, Pose(feet: a))
        } else if clock < playEnd {
            drawStage(ctx)
        } else {
            // Straightens out again and rides off to the right with the piece.
            let u = CGFloat((clock - playEnd) / exitTime)
            let bend = 1 - smooth(Double(u) / 0.3)
            let spot: Spot = u < 0.3 ? (a, 0, 1) : place(leaving: true, (u - 0.3) / 0.7, style: .fly).spot
            carry(ctx, to: spot) {
                rainbowBand(bend: bend)
                drawFigure(ctx, Pose(feet: a))
                piece(ctx, at: holding)
            }
        }
    }
}
