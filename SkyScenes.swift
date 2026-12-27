import AppKit

// Entrances that come through the air.

extension StageView {
    // MARK: Rocket

    func drawRocket(_ ctx: CGContext) {
        let spot = pt(stand.x, stand.y + 46)
        let feet = route(from: pt(stand.x + side * 90, -160), to: pt(stand.x - side * 60, offTop + 80), at: spot)
        let thrust: CGFloat = isMoving ? 1 : 0.3
        drawFigure(ctx, Pose(feet: feet)) {
            let flicker = wobble(40, 4)
            oval(-8, -60 - 18 * thrust - flicker, 16, 24 * thrust + 12 + flicker, .systemOrange)
            oval(-4, -54 - 9 * thrust, 8, 12 * thrust + 8, .systemYellow)
            polygon([pt(-10, -46), pt(-20, -50), pt(-10, -28)], .systemRed)
            polygon([pt(10, -46), pt(20, -50), pt(10, -28)], .systemRed)
            box(-11, -47, 22, 46, gray(0.35), radius: 8)
            box(-10, -46, 20, 44, gray(0.93), radius: 7)
            circle(pt(0, -22), 4.5, .systemBlue)
        }
        carried(ctx, by: feet)
    }

    // MARK: Helicopter

    func drawHelicopter(_ ctx: CGContext) {
        let feet = route(from: pt(offRight, stand.y + 160), to: pt(offRight, offTop), at: pt(stand.x, stand.y + 4), arcIn: 40)
        let heli = pt(feet.x, feet.y + 70)
        outlined(from: pt(feet.x, feet.y + 30), to: pt(heli.x, heli.y - 16), width: 1.5, color: gray(0.9))
        drawFigure(ctx, Pose(feet: feet, rotation: isMoving ? wobble(3, 0.1) : 0))
        carried(ctx, by: feet)

        box(heli.x + 24, heli.y, 44, 7, .systemBlue, radius: 3)
        let tail = 14 * abs(CGFloat(cos(beat * 35)))
        box(heli.x + 64, heli.y + 3 - tail / 2, 3, tail, gray(0.3))
        outlined(from: pt(heli.x - 22, heli.y - 20), to: pt(heli.x + 22, heli.y - 20), width: 3, color: gray(0.35))
        oval(heli.x - 32, heli.y - 16, 64, 32, .systemBlue)
        oval(heli.x - 26, heli.y - 4, 22, 14, rgb(0.75, 0.9, 1))
        box(heli.x - 2, heli.y + 14, 4, 8, gray(0.3))
        let blade = 58 * abs(CGFloat(cos(beat * 30)))
        outlined(from: pt(heli.x - blade, heli.y + 22), to: pt(heli.x + blade, heli.y + 22), width: 3, color: gray(0.25))
    }

    // MARK: Trampoline

    func drawTrampoline(_ ctx: CGContext) {
        let bed = pt(stand.x + side * 80, stand.y + 14)
        var feet = stand, spin: CGFloat = 0
        if time < 0.8 {
            let t = linear(0, 0.8)
            feet = pt(bed.x, mix(offTop, bed.y, t * t))
        } else if time < 1.3 {
            feet = along(bed, stand, linear(0.8, 1.3), arc: 80)
        } else if time >= 2.25 {
            let t = linear(2.25, 2.9)
            feet = pt(bed.x, mix(bed.y, offTop, t))
            spin = t * 6.3
        } else if time >= 1.9 {
            feet = along(stand, bed, linear(1.9, 2.25), arc: 50)
        }
        let dip = 12 * max(0, 1 - abs(time - 0.8) / 0.12, 1 - abs(time - 2.25) / 0.12)
        if dip > 0 && abs(feet.x - bed.x) < 2 { feet.y -= dip }

        for dx in [-28, 28] as [CGFloat] {
            outlined(from: pt(bed.x + dx, stand.y), to: pt(bed.x + dx * 1.15, bed.y), width: 3, color: gray(0.3))
        }
        let band = NSBezierPath()
        band.move(to: pt(bed.x - 36, bed.y))
        band.curve(to: pt(bed.x + 36, bed.y), controlPoint1: pt(bed.x - 12, bed.y - dip * 1.3),
                   controlPoint2: pt(bed.x + 12, bed.y - dip * 1.3))
        band.lineWidth = 4
        NSColor.systemBlue.setStroke()
        band.stroke()
        drawFigure(ctx, Pose(feet: feet, rotation: side * spin, squash: dip > 4 ? 0.85 : 1))
        carried(ctx, by: feet)
    }

    // MARK: Witch's broom

    func drawBroom(_ ctx: CGContext) {
        var feet = route(from: pt(origin.x - 340, stand.y + 220), to: pt(offRight, offTop - 40),
                         at: pt(stand.x, stand.y + 10), arcIn: -60, arcOut: 40)
        feet.y += wobble(6, 3)
        drawFigure(ctx, Pose(feet: feet, rotation: time > 1.9 ? 0.15 : 0)) {
            outlined(from: pt(-40, 4), to: pt(36, 4), width: 3, color: .systemBrown)
            polygon([pt(-40, 9), pt(-62, 17), pt(-64, -8), pt(-40, -1)], rgb(0.85, 0.65, 0.25))
            box(-22, 28, 44, 4, gray(0.1))
            polygon([pt(-14, 31), pt(14, 31), pt(5, 62)], gray(0.1))
            box(-12, 33, 24, 4, .systemPurple)
        }
        carried(ctx, by: feet, dy: 28)
    }

    // MARK: Crane

    func drawCrane(_ ctx: CGContext) {
        let low = stand.y + 34
        let y = time < 1.9 ? mix(offTop, low, arrival) : mix(low, offTop, departure)
        let feet = pt(home.x + wobble(2, 3), y)
        outlined(from: pt(feet.x, offTop + 400), to: pt(feet.x, feet.y + 2), width: 2, color: gray(0.85))
        box(feet.x - 18, feet.y - 8, 36, 8, .systemYellow, radius: 2)
        drawFigure(ctx, Pose(feet: feet))
        let hook = NSBezierPath()
        hook.move(to: pt(feet.x, feet.y - 8))
        hook.line(to: pt(feet.x, feet.y - 18))
        hook.appendArc(withCenter: pt(feet.x + 6, feet.y - 18), radius: 6, startAngle: 180, endAngle: 360, clockwise: false)
        hook.lineWidth = 3
        gray(0.3).setStroke()
        hook.stroke()
        if pulled > 0 { piece(ctx, at: lifted(to: pt(feet.x + 6, feet.y - 24 - info.piece.height / 2), lift: 0)) }
    }

    // MARK: Climber

    func drawClimber(_ ctx: CGContext) {
        let ropeX = stand.x + side * 16
        let y = time < 1.9 ? mix(offTop, stand.y, arrival) : mix(stand.y, offTop, departure)
        let feet = pt(stand.x + (isMoving ? wobble(14, 2) : 0), y)
        outlined(from: pt(ropeX, offTop + 400), to: pt(ropeX, stand.y + 2), width: 3, color: rgb(0.8, 0.65, 0.4))
        drawFigure(ctx, Pose(feet: feet))
        let grip = isMoving ? wobble(14, 5) : 0
        box(ropeX - 3, feet.y + 24 + grip, 6, 6, rgb(0.85, 0.47, 0.34))
        box(ropeX - 3, feet.y + 36 - grip, 6, 6, rgb(0.85, 0.47, 0.34))
        carried(ctx, by: feet)
    }

    // MARK: Kite

    func drawKite(_ ctx: CGContext) {
        let feet = route(from: pt(origin.x - 320, stand.y + 40), to: pt(offRight, offTop), arcIn: 70)
        let kite = pt(feet.x - 60 + wobble(2.5, 10), feet.y + 135 + wobble(3, 6))
        let tail = NSBezierPath()
        tail.move(to: pt(kite.x, kite.y - 34))
        tail.curve(to: pt(kite.x - 10, kite.y - 110), controlPoint1: pt(kite.x + 20 + wobble(5, 8), kite.y - 60),
                   controlPoint2: pt(kite.x - 25, kite.y - 80))
        tail.lineWidth = 1.5
        gray(0.9).setStroke()
        tail.stroke()
        for k in 1...3 {
            let at = pt(kite.x + wobble(5, 6, phase: Double(k)), kite.y - 34 - CGFloat(k) * 22)
            polygon([pt(at.x - 6, at.y + 4), pt(at.x + 6, at.y - 4), pt(at.x + 6, at.y + 4), pt(at.x - 6, at.y - 4)],
                    k % 2 == 0 ? .systemYellow : .systemRed)
        }
        outlined(from: pt(feet.x, feet.y + 28), to: pt(kite.x, kite.y - 4), width: 1, color: gray(0.9))
        polygon([pt(kite.x, kite.y + 32), pt(kite.x + 24, kite.y), pt(kite.x, kite.y - 34)], .systemRed)
        polygon([pt(kite.x, kite.y + 32), pt(kite.x - 24, kite.y), pt(kite.x, kite.y - 34)], .systemYellow)
        drawFigure(ctx, Pose(feet: feet, rotation: isMoving ? wobble(2, 0.12) : 0))
        carried(ctx, by: feet)
    }

    // MARK: Hot-air balloon

    func drawHotAirBalloon(_ ctx: CGContext) {
        var feet = route(from: pt(stand.x - 220, offTop + 40), to: pt(stand.x + 160, offTop + 220), at: pt(stand.x, stand.y + 4))
        feet.y += isMoving ? wobble(3, 3) : 0
        let c = pt(feet.x, feet.y + 110)
        for dx in [-18, 18] as [CGFloat] {
            outlined(from: pt(c.x + dx * 0.8, c.y - 60), to: pt(feet.x + dx, feet.y + 16), width: 1, color: gray(0.75))
        }
        polygon([pt(c.x - 40, c.y - 20), pt(c.x + 40, c.y - 20), pt(c.x + 14, c.y - 60), pt(c.x - 14, c.y - 60)], .systemRed)
        oval(c.x - 46, c.y - 46, 92, 92, .systemRed)
        oval(c.x - 26, c.y - 46, 52, 92, .systemYellow)
        oval(c.x - 9, c.y - 46, 18, 92, .systemRed)
        if isMoving { oval(c.x - 5, c.y - 74 + wobble(30, 2), 10, 16, .systemOrange) }
        drawFigure(ctx, Pose(feet: feet))
        box(feet.x - 21, feet.y - 2, 42, 20, rgb(0.62, 0.42, 0.22), radius: 3)
        box(feet.x - 21, feet.y + 12, 42, 3, rgb(0.48, 0.3, 0.15))
        carried(ctx, by: feet, dy: 32)
    }

    // MARK: Paper plane

    func drawPaperPlane(_ ctx: CGContext) {
        let feet = route(from: pt(offRight, stand.y + 190), to: pt(offRight + 60, offTop), at: pt(stand.x, stand.y + 12),
                         arcIn: -80, arcOut: 60)
        let facing: CGFloat = time < 1.9 ? -1 : 1
        drawFigure(ctx, Pose(feet: feet, rotation: time > 1.9 ? 0.2 : 0)) {
            polygon([pt(facing * 48, 2), pt(-facing * 38, 12), pt(-facing * 22, -2)], gray(0.98))
            polygon([pt(facing * 48, 2), pt(-facing * 22, -2), pt(-facing * 32, -12)], gray(0.82))
        }
        carried(ctx, by: feet)
    }

    // MARK: Hang glider

    func drawHangGlider(_ ctx: CGContext) {
        let feet = route(from: pt(offRight, offTop - 40), to: pt(stand.x - 300, offTop), at: pt(stand.x, stand.y + 4),
                         arcIn: -50, arcOut: -30)
        drawFigure(ctx, Pose(feet: feet, rotation: isMoving ? -0.08 : 0)) {
            outlined(from: pt(0, 30), to: pt(0, 50), width: 2, color: gray(0.3))
            outlined(from: pt(-20, 22), to: pt(20, 22), width: 2, color: gray(0.3))
            polygon([pt(-74, 50), pt(74, 50), pt(0, 70)], .systemTeal)
            polygon([pt(-74, 50), pt(0, 50), pt(0, 70)], rgb(0.2, 0.55, 0.65))
        }
        carried(ctx, by: feet, dy: 14)
    }

    // MARK: Fairy

    func drawFairy(_ ctx: CGContext) {
        var feet = route(from: pt(offRight, offTop - 80), to: pt(offRight, offTop), at: pt(stand.x, stand.y + 26),
                         arcIn: -30, arcOut: -60)
        feet.y += wobble(4, 4)
        let middle = pt(feet.x, feet.y + 20)
        let flap = 0.55 + 0.45 * abs(CGFloat(sin(beat * 28)))
        for dir in [-1, 1] as [CGFloat] {
            oval(middle.x + (dir < 0 ? -40 : 4), middle.y, 36, 26 * flap, rgb(0.7, 0.92, 1, 0.7))
            oval(middle.x + (dir < 0 ? -30 : 6), middle.y - 14 * flap, 24, 16 * flap, rgb(0.85, 0.75, 1, 0.7))
        }
        sparkles(around: middle, radius: 40, count: 6)
        drawFigure(ctx, Pose(feet: feet)) {
            outlined(from: pt(-side * 20, 16), to: pt(-side * 36, 36), width: 2, color: gray(1))
            star(pt(-side * 37, 38), 7, .systemYellow)
        }
        if pulled > 0 {
            let at = lifted(to: pt(feet.x - side * 36, feet.y + 58), lift: 10)
            sparkles(around: at, radius: 22, count: 5)
            piece(ctx, at: at, rotation: wobble(4, 0.2))
        }
    }

    // MARK: Bumblebee

    func drawBee(_ ctx: CGContext) {
        var feet = route(from: pt(offRight, stand.y + 60), to: pt(stand.x - 260, offTop), at: pt(stand.x, stand.y + 24))
        if isMoving { feet.y += wobble(9, 10) }
        let facing: CGFloat = time < 1.9 ? -1 : 1
        drawFigure(ctx, Pose(feet: feet)) {
            let flap = abs(CGFloat(sin(beat * 40)))
            oval(-18, 0, 20, 10 + 12 * flap, rgb(0.85, 0.95, 1, 0.75))
            oval(0, 0, 20, 10 + 12 * flap, rgb(0.85, 0.95, 1, 0.75))
            polygon([pt(-facing * 30, -12), pt(-facing * 42, -10), pt(-facing * 30, -6)], gray(0.15))
            ctx.saveGState()
            let body = NSBezierPath(ovalIn: NSRect(x: -32, y: -24, width: 64, height: 28))
            NSColor.systemYellow.setFill()
            body.fill()
            body.addClip()
            for x in [-14, 2, 18] as [CGFloat] { box(x * facing - 4, -24, 8, 28, gray(0.12)) }
            ctx.restoreGState()
            circle(pt(facing * 34, -10), 9, gray(0.12))
        }
        carried(ctx, by: feet, dy: 30)
    }

    // MARK: Astronaut

    func drawAstronaut(_ ctx: CGContext) {
        let feet = route(from: pt(stand.x - 260, offTop), to: pt(offRight, offTop + 60), at: pt(stand.x, stand.y + 6))
        for i in 0..<9 {
            let p = fixed(pt(origin.x - 120 + CGFloat(i * 53 % 470), origin.y + 240 + CGFloat(i * 37 % 160)))
            star(p, 3 + 2 * CGFloat(sin(beat * 5 + Double(i))), gray(1, 0.8 * (1 - ease(2.6, 3.0))))
        }
        let drift = (1 - ease(0.9, 1.3)) * CGFloat(sin(time * 2)) * 0.7
        let rotation = time < 1.9 ? drift : departure * 2.5
        drawFigure(ctx, Pose(feet: feet, rotation: rotation)) {
            box(side * 24, 8, 8, 20, gray(0.75), radius: 2)
            if time > 1.9 { oval(side * 24, -10 + wobble(40, 2), 8, 18, .systemOrange) }
            oval(-30, 0, 60, 46, rgb(0.7, 0.88, 1, 0.22))
            ring(pt(0, 23), 30, 23, width: 2.5, gray(1, 0.9))
            oval(-20, 30, 12, 8, gray(1, 0.7))
        }
        carried(ctx, by: feet)
    }

    // MARK: Soap bubble

    func drawBubble(_ ctx: CGContext) {
        let spot = pt(stand.x, stand.y + 4)
        var feet = time < 1.9 ? along(pt(stand.x + side * 60, -80), spot, arrival)
                              : along(spot, pt(stand.x - side * 80, offTop), departure)
        if isMoving { feet.x += wobble(3, 12) }
        let middle = pt(feet.x, feet.y + 16)
        drawFigure(ctx, Pose(feet: feet))
        carried(ctx, by: feet, dx: -side * 18, dy: 30)

        let size = time < 1.3 ? 1 : ease(1.8, 1.95)
        if size > 0 {
            let r = 40 * size
            circle(middle, r, rgb(0.75, 0.9, 1, 0.16))
            ring(middle, r, r, width: 2, gray(1, 0.75))
            oval(middle.x - r * 0.6, middle.y + r * 0.3, r * 0.35, r * 0.25, gray(1, 0.6))
        }
        let pop = linear(1.3, 1.5)
        if pop > 0 && pop < 1 {
            for i in 0..<8 {
                let angle = CGFloat(i) * .pi / 4
                circle(pt(middle.x + cos(angle) * (40 + 30 * pop), middle.y + sin(angle) * (40 + 30 * pop)),
                       3 * (1 - pop), gray(1, 0.9))
            }
        }
    }

    // MARK: Ghost

    func drawGhost(_ ctx: CGContext) {
        var feet = route(from: pt(offRight, stand.y + 120), to: pt(stand.x - 220, offTop), at: pt(stand.x, stand.y + 12),
                         arcIn: 40)
        feet.y += wobble(4, 6)
        let fade = 1 - 0.6 * ease(2.4, 2.9)
        ctx.saveGState()
        ctx.setAlpha(fade)
        drawFigure(ctx, Pose(feet: feet, rotation: wobble(3, 0.08))) {
            let sheet = NSBezierPath()
            sheet.move(to: pt(-28, -4))
            sheet.line(to: pt(-28, 30))
            sheet.curve(to: pt(28, 30), controlPoint1: pt(-28, 62), controlPoint2: pt(28, 62))
            sheet.line(to: pt(28, -4))
            let swing = wobble(8, 4)
            for k in 0..<4 {
                let x = 28 - CGFloat(k + 1) * 14
                sheet.curve(to: pt(x, -4), controlPoint1: pt(x + 10, -12 + swing), controlPoint2: pt(x + 4, 4 - swing))
            }
            sheet.close()
            gray(0.98, 0.92).setFill()
            sheet.fill()
            oval(-12, 24, 8, 12, gray(0.1))
            oval(4, 24, 8, 12, gray(0.1))
            oval(-5, 12, 10, 8, gray(0.1))
        }
        carried(ctx, by: feet, spin: wobble(5, 0.4))
        ctx.restoreGState()
    }

    // MARK: Elevator

    func drawElevator(_ ctx: CGContext) {
        let y = time < 1.9 ? mix(-120, stand.y, arrival) : mix(stand.y, offTop, departure)
        let feet = pt(stand.x, y)
        let car = NSRect(x: feet.x - 26, y: feet.y - 6, width: 52, height: 66)
        // The cable shows once the car is up, so it doesn't cross the popup on the way.
        if car.minY >= stand.y - 8 {
            outlined(from: pt(car.midX, offTop + 400), to: pt(car.midX, car.maxY), width: 2, color: gray(0.85))
        }
        box(car.minX, car.minY, car.width, car.height, rgb(0.75, 0.88, 1, 0.18))
        drawFigure(ctx, Pose(feet: feet))
        // The door is open while the figure reaches out for the piece.
        let open = ease(1.2, 1.35) * (1 - ease(1.8, 1.9))
        box(car.minX, car.minY, car.width, 6, gray(0.55))
        box(car.minX, car.maxY - 6, car.width, 6, gray(0.55))
        box(car.minX, car.minY, 3, car.height, gray(0.6))
        box(car.maxX - 3, car.minY, 3, car.height, gray(0.6))
        box(side < 0 ? car.minX + 3 : car.maxX - 3 - 23 * (1 - open), car.minY + 6, 23 * (1 - open), car.height - 12,
            rgb(0.8, 0.92, 1, 0.35))
        carried(ctx, by: feet)
    }

    // MARK: Teleport

    func drawTeleport(_ ctx: CGContext) {
        let shown = ease(0.3, 1.1) * (1 - ease(2.0, 2.7))
        let beam = sin(linear(0, 1.3) * .pi) + sin(linear(1.9, 2.9) * .pi)
        if beam > 0 {
            box(stand.x - 28, stand.y, 56, 120, rgb(0.5, 0.85, 1, 0.22 * beam), radius: 8)
            for i in 0..<10 {
                let rise = (time * 0.9 + Double(i) * 0.1).truncatingRemainder(dividingBy: 1)
                let x = stand.x - 22 + CGFloat(i * 17 % 44)
                star(pt(x, stand.y + 120 * CGFloat(rise)), 3, rgb(0.8, 0.95, 1, beam * (1 - CGFloat(rise))))
            }
        }
        ctx.saveGState()
        ctx.setAlpha(shown)
        drawFigure(ctx, Pose(feet: stand, squash: mix(1.4, 1, shown)))
        carried(ctx, by: stand)
        ctx.restoreGState()
    }
}
