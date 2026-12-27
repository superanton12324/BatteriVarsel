import AppKit

/// How the figure gets from the notch to the battery, and away past the right edge of the screen.
/// Each way of travelling moves like the real thing. Things on the ground use the bottom edge
/// of the menu bar as their road.
enum Travel {
    /// Swoops in a long curve, banking with the turns, like a broom or a superhero.
    case fly
    /// Flies level with the nose tipped down, stops above the battery and comes straight down.
    /// Leaves by climbing straight up and then flying off.
    case hover
    /// Goes up out of sight and lands standing on its flame. Takes off straight up.
    case rocket
    /// Sinks slowly under the canopy, swinging, while the wind carries it along.
    case parachute
    /// A long, shallow glide that rises and sinks a little, with the nose along the path.
    case glider
    /// Wings: a bee zigzags and a fairy bobs up and down.
    case flutter
    /// Weightless: a straight line and a slow tumble that stops on arrival.
    case drift
    /// Drifts slowly, swaying a little.
    case float
    /// Hangs from a cable: slides along under the menu bar, then is lowered straight down.
    case cable
    /// Walks along the menu bar and abseils down in hops. Climbs back up hand over hand.
    case rappel
    /// Walks along the menu bar and jumps down onto the battery.
    case walk
    /// Rolls along the menu bar and down a slope, without bouncing.
    case drive
    /// Slides along like a drive, rocking gently as on water or snow.
    case glide
    /// Creeps along in slow surges.
    case crawl
    /// Springs along in hops.
    case bounce
    /// Bounces from one trampoline to the next.
    case trampolines
    /// Vanishes in the notch and appears at the battery as the scene itself shows.
    case appear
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
        case .hover: return (3.4, 0.7, 2.6)
        case .rocket: return (2.8, 0.3, 1.8)
        case .parachute: return (3.6, 0.3, 0)
        case .glider: return (3.2, 0.6, 2.2)
        case .flutter: return (2.8, 0.6, 2.0)
        case .drift: return (3.4, 0.5, 2.8)
        case .float: return (2.8, 0.6, 2.2)
        case .cable: return (3.0, 0.4, 1.6)
        case .rappel: return (4.0, 0.4, 3.0)
        case .walk: return (3.2, 0.5, 2.2)
        case .drive: return (2.4, 0.5, 1.6)
        case .glide: return (2.6, 0.5, 1.8)
        case .crawl: return (4.6, 0.9, 0)
        case .bounce, .trampolines: return (2.8, 0.6, 2.0)
        case .appear: return (0.9, 0, 0)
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
        case .broom, .cape: return .fly
        case .helicopter, .ufo: return .hover
        case .rocket: return .rocket
        case .jetpack: return .parachute
        case .paperPlane, .hangGlider: return .glider
        case .bee, .fairy: return .flutter
        case .astronaut: return .drift
        case .balloons, .hotAirBalloon, .bubble, .ghost, .kite, .crane: return .float
        case .elevator: return .cable
        case .climber: return .rappel
        case .raceCar, .train, .bicycle, .pizza, .cannon: return .drive
        case .surfer, .skateboard, .sled, .pirate: return .glide
        case .snail: return .crawl
        case .pogo, .jackInBox: return .bounce
        case .teleport, .portal, .magician, .ninja, .slingshot: return .appear
        case .diver: return .dive
        case .walk, .knight, .miner, .archer, .lasso, .golf, .magnet, .vacuum, .football, .fishing, .sos:
            return .walk
        }
    }

    /// Scenes whose own ending is the natural way out: the jetpack blasts off, the ball is kicked away,
    /// the skateboarder flips off, the snail fires its rocket.
    var leavesByItself: Bool {
        [.diver, .jetpack, .cannon, .football, .golf, .skateboard, .surfer, .snail, .jackInBox].contains(self)
    }

    /// The scene time to travel in with, where the usual one would catch the scene in the middle of a move.
    var tripStart: Double? {
        switch self {
        case .jetpack: return 1.5      // the canopy is still open
        case .cannon: return 0.85      // sitting in the barrel, before the fuse is lit
        case .fishing: return 1.12     // before the cast
        case .miner: return 0.95       // before the first swing
        case .ufo: return 1.12         // before the beam
        case .jackInBox: return 0.55   // the lid is still shut
        default: return nil
        }
    }

    /// The scene time to leave with, once the scene's own move is done.
    var tripEnd: Double? {
        switch self {
        case .miner: return 2.95       // the chunks are gathered up
        case .ufo: return 2.78         // the beam is off
        default: return nil
        }
    }

    /// The way the scene's vehicle points, so it can turn to face where it is going.
    var facing: CGFloat { [.helicopter, .paperPlane, .bee, .snail].contains(self) ? -1 : 1 }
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

    var notchMouth: NSPoint {
        notchRect.isEmpty ? pt(bounds.midX, bounds.maxY - 32) : pt(notchRect.midX, notchRect.minY)
    }

    /// The bottom edge of the menu bar, where things on the ground travel.
    private var road: CGFloat { notchMouth.y - 2 }

    private var exitPoint: NSPoint { pt(bounds.maxX + 200, travelAnchor.y + 160) }

    /// 1 when the battery is to the right of the notch.
    private var heading: CGFloat { travelAnchor.x >= notchMouth.x ? 1 : -1 }

    /// A vehicle that points left is mirrored while it travels right.
    private var facing: CGFloat { (self as? ChargeStage) == nil ? entrance.facing : 1 }
    private var arrivalFlip: CGFloat { facing < 0 ? -heading : 1 }
    private var exitFlip: CGFloat { facing < 0 ? -1 : 1 }

    /// From one way to the other, by squeezing through zero as a turn seen from the side.
    private func turning(_ from: CGFloat, _ to: CGFloat, _ t: CGFloat) -> CGFloat {
        guard from != to else { return from }
        let c = from * cos(.pi * smooth(Double(t)))
        return c < 0 ? min(-0.04, c) : max(0.04, c)
    }

    private func cubic(_ a: NSPoint, _ b: NSPoint, _ c: NSPoint, _ d: NSPoint, _ t: CGFloat) -> NSPoint {
        let u = 1 - t
        return pt(u * u * u * a.x + 3 * u * u * t * b.x + 3 * u * t * t * c.x + t * t * t * d.x,
                  u * u * u * a.y + 3 * u * u * t * b.y + 3 * u * t * t * c.y + t * t * t * d.y)
    }

    /// The angle of a left-to-right path at `t`, so a vehicle tilts with the slope.
    private func slope(_ curve: (CGFloat) -> NSPoint, _ t: CGFloat, limit: CGFloat = 0.5) -> CGFloat {
        let q = curve(min(1, t + 0.01)), r = curve(max(0, t - 0.01))
        let angle = atan2(q.y - r.y, max(0.01, abs(q.x - r.x)))
        return max(-limit, min(limit, angle))
    }

    /// Out of the notch it starts small, as if squeezing through.
    private func squeeze(_ u: CGFloat) -> CGFloat { mix(0.35, 1, smooth(Double(u) / 0.25)) }

    /// A soft start and a soft stop.
    private func soft(_ u: CGFloat) -> CGFloat { smooth(Double(u)) }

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
            let t = soft(u)
            return ((curve(t), slope(curve, t, limit: 0.45) * 0.4, squeeze(u)), nil)

        case .hover:
            return (hover(leaving: leaving, u), nil)

        case .rocket:
            if leaving {
                // Straight up, then it leans over to the right as rockets do once they are high.
                return ((pt(a.x + 320 * u * u * u, a.y + 720 * u * u), -0.5 * u * u, 1), nil)
            }
            if u < 0.22 {
                let t = u / 0.22
                return ((pt(n.x, mix(n.y - 60, offTop, t * t)), 0, squeeze(u)), nil)
            }
            // Comes down over the battery and brakes on its flame until it stands still.
            let t = (u - 0.22) / 0.78
            return ((pt(a.x, mix(offTop, a.y, 1 - (1 - t) * (1 - t))), 0, 1), nil)

        case .parachute:
            let down = 0.75 * u + 0.25 * soft(u)
            let base = pt(mix(n.x, a.x, soft(u)), mix(n.y - 40, a.y, down))
            // Swings under the canopy, which hangs about 70 above the feet.
            let swing = 0.14 * CGFloat(sin(beat * 2.4)) * (1 - smooth(Double(u - 0.6) / 0.4))
            return ((pt(base.x + 70 * sin(swing), base.y + 70 * (1 - cos(swing))), swing, squeeze(u)), nil)

        case .glider:
            if leaving {
                let soaring = entrance == .hangGlider
                let curve = { (t: CGFloat) -> NSPoint in
                    // The hang glider finds rising air; the paper plane is thrown once more.
                    self.pt(self.mix(a.x, self.bounds.maxX + 220, t), a.y + (soaring ? 110 * t : 50 * sin(t * .pi)))
                }
                let t = pow(u, 1.25)
                return ((curve(t), slope(curve, t, limit: 0.35), 1), nil)
            }
            let start = pt(n.x, n.y - 30)
            let curve = { (t: CGFloat) -> NSPoint in
                self.pt(self.mix(start.x, a.x, t), self.mix(start.y, a.y, t) + 24 * sin(t * 2 * .pi) * (1 - t))
            }
            let t = 0.75 * u + 0.25 * soft(u)
            return ((curve(t), slope(curve, t, limit: 0.35), squeeze(u)), nil)

        case .flutter:
            let bee = entrance == .bee
            let t = leaving ? pow(u, 1.4) : soft(u)
            let p = leaving ? cubic(a, pt(a.x + 60, a.y + 50), pt(e.x - 150, e.y), e, t)
                            : cubic(n, pt(n.x + 80, n.y - 100), pt(a.x - 140, a.y + 60), a, t)
            // Full wing work on the way, calming down to a landing.
            let calm = leaving ? min(1, u * 4) : 1 - smooth(Double(u - 0.8) / 0.2)
            let dx = bee ? 18 * sin(t * .pi * 4) + 3 * CGFloat(sin(beat * 23)) : 0
            let dy = bee ? 16 * sin(t * .pi * 7) + 3 * CGFloat(cos(beat * 19)) : 14 * sin(t * .pi * 5)
            let sway = bee ? 0.06 * CGFloat(sin(beat * 9)) : 0.1 * cos(t * .pi * 5)
            return ((pt(p.x + dx * calm, p.y + dy * calm), sway * calm, leaving ? 1 : squeeze(u)), nil)

        case .drift:
            if leaving {
                let t = pow(u, 1.5)
                return ((along(a, pt(bounds.maxX + 220, a.y + 110), t), -1.4 * t, 1), nil)
            }
            let t = soft(u)
            return ((along(pt(n.x, n.y - 50), a, t), 2.2 * (1 - t), squeeze(u)), nil)

        case .float:
            // A hot-air balloon's basket hangs level; balloons and bubbles sway.
            let swaying: CGFloat = entrance == .hotAirBalloon ? 0 : 0.08
            let bob = 8 * CGFloat(sin(beat * 2.2)) * sin(u * .pi)
            let sway = swaying * CGFloat(sin(beat * 1.7)) * sin(u * .pi)
            if leaving {
                let p = cubic(a, pt(a.x + 50, a.y + 60), pt(e.x - 120, e.y + 20), pt(e.x, e.y + 60), pow(u, 1.5))
                return ((pt(p.x, p.y + bob), sway, 1), nil)
            }
            let p = cubic(n, pt(n.x + 90, n.y - 120), pt(a.x - 170, a.y + 110), a, soft(u))
            return ((pt(p.x, p.y + bob), sway, squeeze(u)), nil)

        case .cable:
            let high = max(a.y, n.y - 75)
            if leaving {
                return ((pt(a.x, mix(a.y, offTop + 100, pow(u, 1.6))), 0, 1), nil)
            }
            if u < 0.6 {
                let f = u / 0.6
                // The car lags a little behind the cable as it starts and stops.
                return ((pt(mix(n.x, a.x, soft(f)), high), 0.05 * heading * 4 * f * (1 - f), squeeze(u)), nil)
            }
            return ((pt(a.x, mix(high, a.y, soft((u - 0.6) / 0.4))), 0, 1), nil)

        case .rappel:
            let drop = max(1, road - a.y)
            if leaving {
                if u < 0.5 {
                    // Hand over hand: a pull, then a short rest.
                    let g = u / 0.5, pulls: CGFloat = 5
                    let k = min(pulls - 1, floor(g * pulls)), f = g * pulls - k
                    return ((pt(a.x, a.y + drop * (k + smooth(Double(f) / 0.7)) / pulls), 0, 1), nil)
                }
                let x = mix(a.x, bounds.maxX + 120, (u - 0.5) / 0.5)
                return ((pt(x, road), 0, 1), x - a.x)
            }
            let split: CGFloat = 0.55
            if u < split {
                let x = mix(n.x, a.x, u / split)
                return ((pt(x, road), 0, squeeze(u)), x - n.x)
            }
            // Three hops down the rope, kicking out from the wall each time.
            let g = (u - split) / (1 - split), hops: CGFloat = 3
            let k = min(hops - 1, floor(g * hops)), f = g * hops - k
            let y = road - drop * (k + smooth(Double(f))) / hops
            return ((pt(a.x - side * 14 * sin(f * .pi), y), 0, 1), nil)

        case .walk, .dive:
            if leaving {
                let x = mix(a.x, bounds.maxX + 120, u)
                return ((pt(x, a.y), 0, 1), x - a.x)
            }
            return groundIn(u, jump: true)

        case .drive, .glide:
            let rock = style == .glide ? 0.06 * CGFloat(sin(beat * 3)) : 0
            let lift = style == .glide ? 3 * CGFloat(sin(beat * 3)) : 0
            if leaving {
                let x = mix(a.x, bounds.maxX + 160, pow(u, 1.7))
                return ((pt(x, a.y + lift), rock, 1), nil)
            }
            let spot = groundIn(soft(u), jump: false).spot
            return ((pt(spot.point.x, spot.point.y + lift), spot.tilt + rock, spot.scale), nil)

        case .crawl:
            // Surges forward and rests, but never slides back.
            let p = max(0, min(1, u + 0.022 * sin(u * .pi * 14)))
            return (groundIn(p, jump: false).spot, nil)

        case .bounce:
            if leaving {
                let x = mix(a.x, bounds.maxX + 120, u)
                return ((pt(x, a.y + 50 * abs(sin(u * .pi * 3))), 0, squashAt(u, 3)), nil)
            }
            // Hops down from the notch to the battery, like down a flight of stairs.
            let base = along(pt(n.x, n.y - 40), a, soft(u))
            let h = 40 * abs(sin(u * .pi * 5))
            return ((pt(base.x, base.y + h), 0, squeeze(u) * squashAt(u, 5)), nil)

        case .appear, .trampolines, .none:
            return ((a, 0, 1), nil)
        }
    }

    /// A helicopter or a ufo: level flight, a stop, and straight down. Out again straight up.
    private func hover(leaving: Bool, _ u: CGFloat) -> Spot {
        let a = travelAnchor, n = notchMouth
        let tips = entrance == .helicopter
        let cruise = a.y + 28
        if leaving {
            if u < 0.35 { return (pt(a.x, mix(a.y, cruise, soft(u / 0.35))), 0, 1) }
            let h = (u - 0.35) / 0.65
            // Nose down to pick up speed.
            return (pt(mix(a.x, bounds.maxX + 260, h * h), cruise + 40 * h), tips ? -0.22 * min(1, h * 3) : 0, 1)
        }
        let start = pt(n.x, n.y - 100)
        if u < 0.62 {
            let f = u / 0.62
            let p = pt(mix(start.x, a.x, soft(f)), mix(start.y, cruise, soft(f / 0.35)))
            // Tipped forward while it speeds up, level again as it slows to a hover.
            return (p, tips ? -0.2 * heading * 4 * f * (1 - f) : 0, squeeze(u))
        }
        return (pt(a.x, mix(cruise, a.y, soft((u - 0.62) / 0.38))), 0, 1)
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
        case .appear: return drawAppear(ctx)
        case .trampolines: return drawTrampolineTrip(ctx)
        case .dive: if clock < outTime { return drawDiveTrip(ctx) }
        default: break
        }
        let a = travelAnchor
        if clock >= outTime && clock < playEnd {
            // A vehicle that came in facing the other way turns round on the spot.
            let turn = clock < playStart ? turning(arrivalFlip, 1, CGFloat((clock - outTime) / max(0.01, holdTime))) : 1
            guard turn != 1 else { return drawStage(ctx) }
            tripFlip = turn
            carry(ctx, to: (a, 0, 1)) { drawStage(ctx) }
            tripFlip = 1
            return
        }
        let leaving = clock >= playEnd
        let u = leaving ? CGFloat((clock - playEnd) / exitTime) : CGFloat(min(1, clock / outTime))
        let (spot, walked) = place(leaving: leaving, u, style: style)
        travelWalk = walked
        travelRoll = spot.point.x - a.x
        tripFlip = leaving ? turning(1, exitFlip, min(1, u / 0.3)) : arrivalFlip
        carry(ctx, to: spot) { drawStage(ctx) }
        travelWalk = nil
        travelRoll = nil
        tripFlip = 1
    }

    /// Draws something built around the anchor as if the anchor were at `spot`.
    private func carry(_ ctx: CGContext, to spot: Spot, _ body: () -> Void) {
        let a = travelAnchor
        let t = CGAffineTransform(translationX: spot.point.x, y: spot.point.y)
            .rotated(by: spot.tilt)
            .scaledBy(x: spot.scale * tripFlip, y: spot.scale)
            .translatedBy(x: -a.x, y: -a.y)
        ctx.saveGState()
        ctx.concatenate(t)
        carryTransform = t
        body()
        carryTransform = nil
        ctx.restoreGState()
    }

    /// Twinkling stars that follow the real clock.
    private func twinkle(around c: NSPoint, radius: CGFloat, strength: CGFloat) {
        guard strength > 0 else { return }
        for i in 0..<9 {
            let angle = CGFloat(clock) * 4 + CGFloat(i) * 2 * .pi / 9
            let glow = 0.5 + 0.5 * CGFloat(sin(clock * 11 + Double(i)))
            star(pt(c.x + cos(angle) * radius, c.y + 14 + sin(angle) * radius * 0.8), 3 + 4 * glow,
                 NSColor.systemYellow.withAlphaComponent(strength * (0.4 + 0.6 * glow)))
        }
    }

    // MARK: Appear

    /// The figure looks out of the notch and vanishes in its own way. The scene then shows it arriving.
    private func drawAppear(_ ctx: CGContext) {
        guard clock < outTime else { return drawStage(ctx) }
        let n = notchMouth
        let u = CGFloat(clock / outTime)
        let feet = pt(n.x, n.y - 40)
        let out = smooth(Double(u) / 0.3), gone = smooth(Double(u - 0.4) / 0.45)
        let size = mix(0.35, 1, out)
        switch entrance {
        case .slingshot:
            // Jumps up out of sight, to drop into the slingshot from above.
            let up = smooth(Double(u - 0.35) / 0.6)
            drawFigure(ctx, Pose(feet: pt(feet.x, mix(feet.y, offTop, up * up)), squash: up > 0 ? 1.1 : 1), scale: size)
        case .teleport:
            // Beamed away, as it will be beamed in.
            let beam = sin(u * .pi)
            box(feet.x - 28, feet.y - 4, 56, 80, rgb(0.5, 0.85, 1, 0.25 * beam), radius: 8)
            twinkle(around: feet, radius: 26, strength: beam)
            ctx.saveGState()
            ctx.setAlpha(1 - gone)
            drawFigure(ctx, Pose(feet: feet, squash: mix(1, 1.4, gone)), scale: size)
            ctx.restoreGState()
        case .portal:
            // Steps into a portal under the notch.
            let open = sin(u * .pi)
            drawFigure(ctx, Pose(feet: feet), scale: size * (1 - gone))
            ring(pt(feet.x, feet.y + 16), 26 * open, 30 * open, width: 5, rgb(0.2, 0.75, 1))
            ring(pt(feet.x, feet.y + 16), 26 * open, 30 * open, width: 2, rgb(0.8, 0.97, 1))
        default:
            // The magician goes in a purple puff, the ninja in a cloud of smoke.
            let color = entrance == .magician ? NSColor.systemPurple : NSColor(white: 0.75, alpha: 1)
            ctx.saveGState()
            ctx.setAlpha(1 - gone)
            drawFigure(ctx, Pose(feet: feet), scale: size)
            ctx.restoreGState()
            smoke(at: pt(feet.x, feet.y + 16), smooth(Double(u - 0.3) / 0.7), color: color)
        }
    }

    // MARK: Dive

    /// A high dive out of the notch, turning head down and into the battery, where the scene splashes.
    private func drawDiveTrip(_ ctx: CGContext) {
        let u = CGFloat(clock / outTime)
        let surface = stand.y
        let t = soft(u)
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
