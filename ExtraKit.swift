import AppKit

// Tools for the extra entrances. They share one schedule: arrive until 1.3 s,
// take the piece between 1.4 and 1.8 s, and leave between 1.9 and 2.9 s.

extension StageView {
    var arrival: CGFloat { ease(0, 1.3) }
    var departure: CGFloat { pow(linear(1.9, 2.9), 2) }
    var isMoving: Bool { onTrip || time < 1.3 || time > 1.9 }
    /// True while the figure is on its way from the notch, or away past the edge.
    var onTrip: Bool {
        switch travel {
        case .none, .appear: return false
        default: return clock < outTime || clock >= playEnd
        }
    }
    /// A clock that never stands still, for rotors, wings, flames and wheels.
    var beat: Double { clock * pace }
    var offTop: CGFloat { bounds.maxY + 120 }
    var offRight: CGFloat { bounds.maxX + 120 }

    func pt(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }

    /// A point on the screen, in the scene's own coordinates while the scene is carried on a trip.
    /// What is drawn there stays put, like the sun or a cable from the notch.
    func fixed(_ p: NSPoint) -> NSPoint {
        guard let t = carryTransform else { return p }
        return p.applying(t.inverted())
    }

    func wobble(_ speed: Double, _ size: CGFloat, phase: Double = 0) -> CGFloat {
        CGFloat(sin(beat * speed + phase)) * size
    }

    func along(_ a: NSPoint, _ b: NSPoint, _ t: CGFloat, arc: CGFloat = 0) -> NSPoint {
        pt(mix(a.x, b.x, t), mix(a.y, b.y, t) + arc * sin(t * .pi))
    }

    /// In from `start` to `spot`, then out to `end`.
    func route(from start: NSPoint, to end: NSPoint, at spot: NSPoint? = nil,
               arcIn: CGFloat = 0, arcOut: CGFloat = 0) -> NSPoint {
        let spot = spot ?? stand
        return time < 1.9 ? along(start, spot, arrival, arc: arcIn) : along(spot, end, departure, arc: arcOut)
    }

    /// Walks in from the side away from the piece, and back out the same way.
    func walking(to spot: NSPoint, distance: CGFloat = 300) -> Pose {
        let arrive = linear(0, 1.0), leave = linear(2.0, 2.9)
        let edge = spot.x + side * distance
        var pose = Pose(feet: pt(mix(edge, spot.x, arrive) + side * (distance + 60) * leave, spot.y))
        if leave > 0 {
            pose.walked = pose.feet.x - spot.x
        } else if arrive < 1 {
            pose.walked = pose.feet.x - edge
        }
        return pose
    }

    /// Where the piece is on its way from the battery to `hand`.
    func lifted(to hand: NSPoint, lift: CGFloat = 20) -> NSPoint {
        pt(mix(home.x, hand.x, pulled), mix(home.y, hand.y, pulled) + lift * sin(pulled * .pi))
    }

    /// The piece rises into the hand of the figure standing at `feet`.
    func carried(_ ctx: CGContext, by feet: NSPoint, dx: CGFloat? = nil, dy: CGFloat = 22, spin: CGFloat = 0) {
        guard pulled > 0 else { return }
        piece(ctx, at: lifted(to: pt(feet.x + (dx ?? -side * 30), feet.y + dy)), rotation: spin * pulled)
    }

    // MARK: Shapes

    func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }

    func gray(_ white: CGFloat, _ alpha: CGFloat = 1) -> NSColor { NSColor(white: white, alpha: alpha) }

    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor) {
        color.setFill()
        NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).fill()
    }

    func circle(_ c: NSPoint, _ r: CGFloat, _ color: NSColor) { oval(c.x - r, c.y - r, r * 2, r * 2, color) }

    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor, radius: CGFloat = 0) {
        color.setFill()
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: radius, yRadius: radius).fill()
    }

    func polygon(_ points: [NSPoint], _ color: NSColor) {
        guard let first = points.first else { return }
        let path = NSBezierPath()
        path.move(to: first)
        points.dropFirst().forEach { path.line(to: $0) }
        path.close()
        color.setFill()
        path.fill()
    }

    func ring(_ c: NSPoint, _ rx: CGFloat, _ ry: CGFloat, width: CGFloat, _ color: NSColor) {
        let path = NSBezierPath(ovalIn: NSRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2))
        path.lineWidth = width
        color.setStroke()
        path.stroke()
    }

    func star(_ c: NSPoint, _ r: CGFloat, _ color: NSColor) {
        let points = (0..<10).map { i -> NSPoint in
            let angle = CGFloat(i) * .pi / 5 + .pi / 2
            let reach = i % 2 == 0 ? r : r * 0.45
            return pt(c.x + cos(angle) * reach, c.y + sin(angle) * reach)
        }
        polygon(points, color)
    }

    /// Sparkles that twinkle around a point.
    func sparkles(around c: NSPoint, radius: CGFloat, count: Int = 8, color: NSColor = .systemYellow) {
        for i in 0..<count {
            let angle = CGFloat(beat) * 3 + CGFloat(i) * 2 * .pi / CGFloat(count)
            let twinkle = 0.5 + 0.5 * CGFloat(sin(beat * 9 + Double(i)))
            star(pt(c.x + cos(angle) * radius, c.y + sin(angle) * radius * 0.8), 3 + 3 * twinkle,
                 color.withAlphaComponent(0.4 + 0.6 * twinkle))
        }
    }

    /// A cloud of smoke that spreads and fades while `progress` runs from 0 to 1.
    func smoke(at c: NSPoint, _ progress: CGFloat, color: NSColor = NSColor(white: 0.8, alpha: 1)) {
        guard progress > 0 && progress < 1 else { return }
        for i in 0..<7 {
            let angle = CGFloat(i) * 0.9
            let reach = i == 0 ? 0 : 28 * progress
            circle(pt(c.x + cos(angle) * reach, c.y + sin(angle) * reach * 0.7), 12 * (1 - 0.4 * progress),
                   color.withAlphaComponent(0.6 * (1 - progress)))
        }
    }

    /// Speed lines behind something that moves in `direction` (1 is right).
    func speedLines(at c: NSPoint, direction: CGFloat, length: CGFloat = 40) {
        for (i, dy) in ([-12, 0, 12] as [CGFloat]).enumerated() {
            let start = c.x - direction * (30 + CGFloat(i % 2) * 10)
            outlined(from: pt(start, c.y + dy), to: pt(start - direction * length, c.y + dy),
                     width: 2, color: gray(1, 0.7))
        }
    }
}
