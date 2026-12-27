import AppKit

// Entrances that come along the ground, or bring a tool.

extension StageView {
    // MARK: Pogo stick

    func drawPogo(_ ctx: CGContext) {
        var x = stand.x, bounce: CGFloat = 0
        if time < 1.3 {
            let t = linear(0, 1.3)
            x = mix(offRight - 60, stand.x, t)
            bounce = abs(sin(t * 3 * .pi)) * 70
        } else if time > 1.9 {
            let t = linear(1.9, 2.9)
            x = mix(stand.x, offRight, t)
            bounce = abs(sin(t * 3 * .pi)) * 90 + 60 * t
        }
        let feet = pt(x, stand.y + 30 + bounce)
        drawFigure(ctx, Pose(feet: feet, squash: bounce < 6 && isMoving && !onTrip ? 0.88 : 1)) {
            outlined(from: pt(0, 4), to: pt(0, -30), width: 3, color: gray(0.4))
            box(-11, -10, 22, 4, gray(0.25), radius: 2)
            let spring = NSBezierPath()
            spring.move(to: pt(0, -10))
            for k in 1...5 { spring.line(to: pt(k % 2 == 0 ? -4 : 4, -10 - CGFloat(k) * 3.5)) }
            spring.lineWidth = 2
            NSColor.systemRed.setStroke()
            spring.stroke()
        }
        carried(ctx, by: feet)
    }

    // MARK: Magnet

    func drawMagnet(_ ctx: CGContext) {
        let pose = walking(to: pt(stand.x + side * 50, stand.y))
        let m = pt(pose.feet.x - side * 44, pose.feet.y + 18)
        if time > 1.0 && time < 1.8 {
            for k in 0..<3 {
                let t = CGFloat((time * 2 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
                let p = pt(mix(m.x - side * 12, home.x, t), mix(m.y, home.y, t))
                ring(p, 4, 10, width: 1.5, rgb(0.6, 0.85, 1, 1 - t))
            }
        }
        drawFigure(ctx, pose) {
            let shoe = NSBezierPath()
            if side > 0 {
                shoe.appendArc(withCenter: pt(-side * 44, 18), radius: 13, startAngle: 90, endAngle: -90, clockwise: true)
            } else {
                shoe.appendArc(withCenter: pt(-side * 44, 18), radius: 13, startAngle: 90, endAngle: 270, clockwise: false)
            }
            shoe.lineWidth = 9
            NSColor.systemRed.setStroke()
            shoe.stroke()
            box(-side * 44 - (side > 0 ? 9 : 0), 27, 9, 9, gray(0.8))
            box(-side * 44 - (side > 0 ? 9 : 0), 0, 9, 9, gray(0.8))
            outlined(from: pt(-side * 22, 16), to: pt(-side * 30, 18), width: 3, color: gray(0.4))
        }
        if pulled > 0 { piece(ctx, at: lifted(to: pt(m.x - side * 20, m.y), lift: 0), rotation: wobble(20, 0.08)) }
    }

    // MARK: Vacuum cleaner

    func drawVacuum(_ ctx: CGContext) {
        let pose = walking(to: pt(stand.x + side * 30, stand.y))
        let nozzle = pt(pose.feet.x - side * 50, pose.feet.y + 2)
        if time > 1.1 && time < 1.8 {
            for i in 0..<6 {
                let t = CGFloat((time * 2.5 + Double(i) / 6).truncatingRemainder(dividingBy: 1))
                let angle = CGFloat(i) * 1.05 + t * 3
                circle(pt(nozzle.x - side * 30 * (1 - t) + cos(angle) * 6, nozzle.y + 10 * (1 - t) + sin(angle) * 6),
                       2, gray(0.85, 1 - t))
            }
        }
        if pulled > 0 && pulled < 1 {
            piece(ctx, at: lifted(to: nozzle, lift: 6), rotation: pulled * 6, scale: mix(1, 0.15, pulled))
        }
        drawFigure(ctx, pose) {
            box(side > 0 ? 20 : -50, 0, 30, 22, .systemRed, radius: 6)
            box(side * 22 + (side > 0 ? 6 : -24), 22, 18, 5, gray(0.3), radius: 2)
            let hose = NSBezierPath()
            hose.move(to: pt(side * 24, 14))
            hose.curve(to: pt(-side * 22, 16), controlPoint1: pt(side * 10, 40), controlPoint2: pt(-side * 10, 40))
            hose.lineWidth = 3
            gray(0.35).setStroke()
            hose.stroke()
            outlined(from: pt(-side * 22, 16), to: pt(-side * 48, 4), width: 3, color: gray(0.6))
            box(-side * 50 - 8, -2, 16, 6, gray(0.25), radius: 2)
        }
    }

    // MARK: Race car

    func drawRaceCar(_ ctx: CGContext) {
        let spot = pt(stand.x, stand.y + 12)
        let feet = route(from: pt(origin.x - 320, spot.y), to: pt(offRight, spot.y + 40), at: spot, arcOut: 60)
        if isMoving { speedLines(at: pt(feet.x - 10, feet.y + 8), direction: 1) }
        drawFigure(ctx, Pose(feet: feet, rotation: 0.2 * departure), scale: 0.85) {
            box(-48, -6, 96, 20, .systemRed, radius: 8)
            box(-52, 10, 12, 12, gray(0.15), radius: 2)
            polygon([pt(30, 14), pt(48, 4), pt(30, 4)], .systemRed)
            for x in [-30, 30] as [CGFloat] {
                circle(pt(x, -8), 10, gray(0.1))
                circle(pt(x, -8), 4, gray(0.75))
            }
            box(-6, 0, 12, 8, gray(1), radius: 4)
        }
        carried(ctx, by: feet, dy: 28)
    }

    // MARK: Train

    func drawTrain(_ ctx: CGContext) {
        let stop = home.x + 56
        let x = time < 1.9 ? mix(origin.x - 380, stop, arrival) : mix(stop, offRight + 140, departure)
        let y = stand.y
        for i in 0..<4 {
            let t = CGFloat((beat * 1.4 + Double(i) / 4).truncatingRemainder(dividingBy: 1))
            circle(pt(x + 16 - t * 40, y + 44 + t * 34), 5 + t * 9, gray(0.85, 0.7 * (1 - t)))
        }
        drawFigure(ctx, Pose(feet: pt(x - 12, y + 24)), scale: 0.65)
        box(x - 26, y + 6, 54, 22, .systemGreen, radius: 4)
        box(x - 26, y + 6, 26, 34, rgb(0.15, 0.55, 0.3), radius: 3)
        box(x - 22, y + 26, 18, 10, rgb(0.75, 0.9, 1, 0.5), radius: 2)
        box(x + 10, y + 28, 10, 14, gray(0.2))
        let wagon = x - 56
        outlined(from: pt(wagon + 22, y + 12), to: pt(x - 26, y + 12), width: 3, color: gray(0.3))
        box(wagon - 22, y + 6, 44, 18, .systemOrange, radius: 3)
        for wx in [x - 14, x + 14, wagon - 12, wagon + 12] {
            circle(pt(wx, y + 6), 7, gray(0.12))
            circle(pt(wx, y + 6), 2.5, gray(0.7))
        }
        if pulled > 0 { piece(ctx, at: lifted(to: pt(wagon, y + 26), lift: 16)) }
    }

    // MARK: Portal

    func drawPortal(_ ctx: CGContext) {
        let door = pt(stand.x + side * 70, stand.y + 32)
        let open = ease(0, 0.35) * (1 - ease(2.6, 2.9))
        guard open > 0 else { return }
        oval(door.x - 10 * open, door.y - 34 * open, 20 * open, 68 * open, rgb(0.05, 0.1, 0.2, 0.85))

        let x = time < 1.9 ? mix(door.x + side * 30, stand.x, ease(0.4, 1.3)) : mix(stand.x, door.x + side * 34, ease(1.9, 2.6))
        var pose = Pose(feet: pt(x, stand.y))
        if isMoving { pose.walked = x - door.x }
        // Only the part that has come through the portal is visible.
        ctx.saveGState()
        let visible = side > 0 ? NSRect(x: bounds.minX - 500, y: bounds.minY - 500, width: door.x - bounds.minX + 500, height: bounds.height + 1000)
                               : NSRect(x: door.x, y: bounds.minY - 500, width: bounds.maxX - door.x + 500, height: bounds.height + 1000)
        ctx.clip(to: visible)
        drawFigure(ctx, pose)
        carried(ctx, by: pose.feet)
        ctx.restoreGState()
        ring(door, 11 * open, 35 * open, width: 5, rgb(0.2, 0.75, 1))
        ring(door, 11 * open, 35 * open, width: 2, rgb(0.8, 0.97, 1))
    }

    // MARK: Cowboy

    func drawLasso(_ ctx: CGContext) {
        let pose = walking(to: pt(stand.x + side * 100, stand.y))
        let hand = pt(pose.feet.x - side * 22, pose.feet.y + 22)
        var loop: NSPoint?
        if time > 0.6 && time < 0.95 {
            loop = pt(pose.feet.x + cos(CGFloat(time) * 18) * 8, pose.feet.y + 50)
        } else if time >= 0.95 && time < 1.4 {
            loop = along(pt(pose.feet.x, pose.feet.y + 50), home, linear(0.95, 1.4), arc: 50)
        } else if time >= 1.4 && pulled < 1 {
            loop = lifted(to: hand, lift: 10)
        }
        if let loop {
            outlined(from: hand, to: loop, width: 1.5, color: rgb(0.85, 0.7, 0.45))
            ring(loop, 16, 7, width: 2, rgb(0.85, 0.7, 0.45))
        }
        drawFigure(ctx, pose) {
            box(-23, 29, 46, 4, rgb(0.55, 0.35, 0.18), radius: 2)
            box(-12, 32, 24, 11, rgb(0.55, 0.35, 0.18), radius: 4)
        }
        if pulled > 0 { piece(ctx, at: lifted(to: hand, lift: 10)) }
    }

    // MARK: Archer

    func drawArcher(_ ctx: CGContext) {
        let pose = walking(to: pt(stand.x + side * 120, stand.y))
        let hand = pt(pose.feet.x - side * 26, pose.feet.y + 18)
        let flight = linear(1.05, 1.4)
        if time > 1.05 {
            let tip = time < 1.4 ? along(hand, home, flight, arc: 14) : lifted(to: hand, lift: 0)
            if pulled < 1 {
                outlined(from: hand, to: tip, width: 1, color: gray(0.95))
                outlined(from: pt(tip.x + side * 26, tip.y), to: tip, width: 2, color: rgb(0.6, 0.4, 0.2))
            }
        }
        drawFigure(ctx, pose) {
            guard time > 0.7 && time < 1.9 else { return }
            let bow = NSBezierPath()
            bow.appendArc(withCenter: pt(-side * 14, 18), radius: 18,
                          startAngle: side > 0 ? 120 : -60, endAngle: side > 0 ? 240 : 60, clockwise: false)
            bow.lineWidth = 3
            rgb(0.55, 0.35, 0.18).setStroke()
            bow.stroke()
            // The string is drawn back until the arrow flies.
            let draw = time < 1.05 ? ease(0.7, 1.0) * 10 : 0
            let ends = -side * 14 - side * 9
            let string = NSBezierPath()
            string.move(to: pt(ends, 33.6))
            string.line(to: pt(ends + side * draw, 18))
            string.line(to: pt(ends, 2.4))
            string.lineWidth = 1
            gray(0.95).setStroke()
            string.stroke()
        }
        if pulled > 0 { piece(ctx, at: lifted(to: hand, lift: 0)) }
    }

    // MARK: High diver

    func drawDiver(_ ctx: CGContext) {
        let surface = stand.y
        ctx.saveGState()
        if time < 1.6 {
            ctx.clip(to: NSRect(x: bounds.minX - 500, y: surface, width: bounds.width + 1000, height: bounds.height + 1000))
        }
        if time < 1.05 {
            let t = linear(0, 1.05)
            drawFigure(ctx, Pose(feet: pt(home.x, mix(offTop, surface - 60, t * t) + 60), rotation: .pi))
        } else if time > 1.45 {
            let t = linear(1.45, 2.9)
            let feet = along(pt(home.x, surface - 40), pt(offRight, surface + 60), t, arc: 170)
            drawFigure(ctx, Pose(feet: feet, rotation: -side * t * 6.3))
            piece(ctx, at: pt(feet.x - side * 26, feet.y + 20), rotation: t * 4)
        }
        ctx.restoreGState()
        for (start, length) in [(1.0, 0.5), (1.45, 0.45)] {
            let splash = linear(start, start + length)
            guard splash > 0 && splash < 1 else { continue }
            for i in 0..<9 {
                let angle = .pi * (0.15 + 0.7 * CGFloat(i) / 8)
                let reach = 50 * splash
                circle(pt(home.x + cos(angle) * reach, surface + sin(angle) * reach * 1.4 - 60 * splash * splash),
                       4 * (1 - splash) + 1, rgb(0.45, 0.75, 1, 1 - splash))
            }
        }
    }

    // MARK: Slingshot

    func drawSlingshot(_ ctx: CGContext) {
        let base = pt(stand.x + side * 120, stand.y)
        let grow = ease(0, 0.35) * (1 - ease(2.2, 2.6))
        let fork = pt(base.x, base.y + 56 * grow)
        let pullBack = ease(0.75, 1.05) * (1 - ease(1.05, 1.12))
        let seat = pt(fork.x + side * 30 * pullBack, fork.y - 6 - 8 * pullBack)

        var feet = seat
        var rotation: CGFloat = 0
        if time < 0.75 {
            let t = linear(0.3, 0.75)
            feet = pt(seat.x, mix(offTop, seat.y, t * t))
        } else if time >= 1.1 && time < 1.4 {
            let t = linear(1.1, 1.4)
            feet = along(seat, stand, t, arc: 60)
            rotation = -side * t * 6.3
        } else if time >= 1.4 {
            feet = time < 1.9 ? stand : along(stand, pt(stand.x - side * 200, offTop), departure, arc: 80)
        }
        if grow > 0 {
            outlined(from: base, to: pt(base.x, base.y + 30 * grow), width: 6, color: rgb(0.55, 0.35, 0.18))
            for dx in [-14, 14] as [CGFloat] {
                outlined(from: pt(base.x, base.y + 30 * grow), to: pt(base.x + dx * grow, fork.y), width: 5,
                         color: rgb(0.55, 0.35, 0.18))
                if time < 1.12 {
                    outlined(from: pt(base.x + dx * grow, fork.y), to: pt(seat.x, seat.y + 4), width: 2, color: .systemRed)
                }
            }
        }
        if time > 0.3 { drawFigure(ctx, Pose(feet: feet, rotation: rotation)) }
        carried(ctx, by: feet)
    }

    // MARK: Sled

    func drawSled(_ ctx: CGContext) {
        for i in 0..<14 {
            let fall = CGFloat((beat * 0.35 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1))
            let x = origin.x - 140 + CGFloat(i * 47 % 520) + wobble(2, 6, phase: Double(i))
            circle(fixed(pt(x, origin.y + 330 - 330 * fall)), 2.5, gray(1, 0.9 * (1 - ease(2.6, 3.0))))
        }
        let spot = pt(stand.x, stand.y + 8)
        let feet = route(from: pt(origin.x - 300, stand.y + 170), to: pt(offRight, stand.y + 70), at: spot, arcOut: 80)
        let tilt: CGFloat = time < 1.3 ? -0.45 * (1 - arrival) : (time > 1.9 ? 0.25 * (1 - departure) : 0)
        drawFigure(ctx, Pose(feet: feet, rotation: tilt)) {
            box(-28, -4, 56, 8, .systemRed, radius: 3)
            let runner = NSBezierPath()
            runner.move(to: pt(-30, -8))
            runner.line(to: pt(28, -8))
            runner.curve(to: pt(36, 4), controlPoint1: pt(38, -8), controlPoint2: pt(40, 0))
            runner.lineWidth = 2.5
            gray(0.3).setStroke()
            runner.stroke()
            box(-24, 20, 48, 5, .systemBlue)
            box(14, 6, 6, 14, .systemBlue)
        }
        carried(ctx, by: feet, dy: 26)
    }

    // MARK: Rainbow

    func drawRainbow(_ ctx: CGContext) {
        let radius: CGFloat = 140
        let center = pt(stand.x - radius, stand.y)
        let shown = ease(0, 0.3) * (1 - ease(1.9, 2.4))
        let colors: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple]
        for (i, color) in colors.enumerated() {
            let band = NSBezierPath()
            band.appendArc(withCenter: center, radius: radius - 4 - CGFloat(i) * 6, startAngle: 0, endAngle: 180)
            band.lineWidth = 6
            color.withAlphaComponent(0.85 * shown).setStroke()
            band.stroke()
        }
        var pose = Pose(feet: stand)
        if time < 1.3 {
            let angle = .pi * (1 - ease(0.15, 1.3))
            pose.feet = pt(center.x + cos(angle) * radius, center.y + sin(angle) * radius)
            pose.rotation = (angle - .pi / 2) * (1 - ease(1.0, 1.3))
            if time < 0.15 { return }
        } else if time > 1.9 {
            let t = linear(1.9, 2.9)
            pose.feet = along(stand, pt(offRight, stand.y + 90), t, arc: 130)
            pose.rotation = -t * 6.3
        }
        drawFigure(ctx, pose)
        carried(ctx, by: pose.feet)
    }

    // MARK: Bicycle

    func drawBicycle(_ ctx: CGContext) {
        let spot = pt(stand.x, stand.y + 26)
        let feet = route(from: pt(origin.x - 320, spot.y), to: pt(offRight, spot.y + 60), at: spot, arcOut: 50)
        let turn = (feet.x + (travelRoll ?? 0)) / 12
        drawFigure(ctx, Pose(feet: feet, rotation: 0.3 * departure)) {
            for wx in [-22, 22] as [CGFloat] {
                ring(pt(wx, -14), 12, 12, width: 3, gray(0.15))
                outlined(from: pt(wx - 11 * cos(turn), -14 - 11 * sin(turn)), to: pt(wx + 11 * cos(turn), -14 + 11 * sin(turn)),
                         width: 1, color: gray(0.6))
            }
            let frame = NSBezierPath()
            frame.move(to: pt(-22, -14))
            frame.line(to: pt(0, -12))
            frame.line(to: pt(22, -14))
            frame.move(to: pt(0, -12))
            frame.line(to: pt(-4, 2))
            frame.move(to: pt(22, -14))
            frame.line(to: pt(18, 12))
            frame.lineWidth = 3
            NSColor.systemTeal.setStroke()
            frame.stroke()
            box(12, 10, 14, 3, gray(0.2))
        }
        carried(ctx, by: feet, dy: 30)
    }

    // MARK: Knight

    func drawKnight(_ ctx: CGContext) {
        let x = home.x - 64 + 380 * CGFloat(time - 1.4)
        var pose = Pose(feet: pt(x, stand.y))
        pose.walked = x
        let tip = pt(x + 66, stand.y + 20)
        drawFigure(ctx, pose) {
            box(-20, 22, 40, 14, gray(0.7), radius: 6)
            box(-12, 28, 24, 3, gray(0.15))
            polygon([pt(-4, 36), pt(4, 36), pt(-10, 50)], .systemRed)
            outlined(from: pt(8, 14), to: pt(60, 20), width: 4, color: gray(0.75))
            polygon([pt(60, 15), pt(70, 20), pt(60, 25)], gray(0.85))
            box(6, 6, 6, 18, rgb(0.85, 0.7, 0.2), radius: 2)
        }
        if time > 1.4 { piece(ctx, at: pt(mix(home.x, tip.x - 8, ease(1.4, 1.5)), mix(home.y, tip.y, ease(1.4, 1.5)))) }
    }

    // MARK: Jack-in-the-box

    func drawJackInBox(_ ctx: CGContext) {
        var at = stand
        if time < 0.5 {
            let t = linear(0, 0.5)
            at.y = mix(offTop, stand.y, t * t)
        } else if time > 2.3 {
            at = along(stand, pt(offRight, stand.y), linear(2.3, 2.9), arc: 60)
        }
        let pop = ease(0.6, 0.75) - 0.15 * sin(linear(0.75, 1.0) * .pi)
        let out = time < 1.9 ? max(0, pop) : 1 - ease(1.9, 2.15)
        let feet = pt(at.x, at.y + 26 + 46 * out)
        let lean = 0.35 * side * sin(linear(1.2, 1.9) * .pi)

        if out > 0.02 {
            let spring = NSBezierPath()
            spring.move(to: pt(at.x, at.y + 24))
            for k in 1...6 { spring.line(to: pt(at.x + (k % 2 == 0 ? -6 : 6), at.y + 24 + (feet.y - at.y - 24) * CGFloat(k) / 6)) }
            spring.lineWidth = 2
            gray(0.75).setStroke()
            spring.stroke()
            drawFigure(ctx, Pose(feet: feet, rotation: lean))
        }
        if time < 2.15 { carried(ctx, by: feet) }
        box(at.x - 22, at.y, 44, 30, .systemRed, radius: 3)
        box(at.x - 22, at.y + 12, 44, 5, .systemYellow)
        if out > 0.02 {
            box(at.x + side * 22 - (side > 0 ? 0 : 5), at.y + 28, 5, 40, .systemRed, radius: 2)
        } else {
            box(at.x - 24, at.y + 28, 48, 6, .systemRed, radius: 2)
        }
    }

    // MARK: Pirate ship

    func drawPirate(_ ctx: CGContext) {
        let feet = route(from: pt(origin.x - 340, stand.y + 12), to: pt(offRight + 80, stand.y + 12), at: pt(stand.x, stand.y + 12))
        let rock = wobble(4, 0.06)
        let ship = pt(feet.x + 14, feet.y)
        outlined(from: pt(ship.x + 22, ship.y), to: pt(ship.x + 22, ship.y + 70), width: 3, color: rgb(0.45, 0.28, 0.12))
        polygon([pt(ship.x + 24, ship.y + 66), pt(ship.x + 24, ship.y + 20), pt(ship.x + 56 + wobble(5, 3), ship.y + 30)], gray(0.97))
        box(ship.x + 22, ship.y + 70, 16, 10, gray(0.1))
        circle(pt(ship.x + 30, ship.y + 75), 2, gray(1))
        drawFigure(ctx, Pose(feet: feet, rotation: rock)) {
            box(-22, 29, 44, 5, gray(0.1), radius: 2)
            polygon([pt(-16, 33), pt(16, 33), pt(0, 46)], gray(0.1))
            circle(pt(0, 38), 2.5, gray(1))
            outlined(from: pt(-side * 22, 14), to: pt(-side * 30, 18), width: 2, color: gray(0.7))
        }
        let hull = NSBezierPath()
        hull.move(to: pt(ship.x - 58, ship.y + 12))
        hull.line(to: pt(ship.x + 58, ship.y + 12))
        hull.line(to: pt(ship.x + 42, ship.y - 10))
        hull.line(to: pt(ship.x - 44, ship.y - 10))
        hull.close()
        rgb(0.55, 0.33, 0.15).setFill()
        hull.fill()
        box(ship.x - 54, ship.y + 4, 108, 3, rgb(0.8, 0.6, 0.3))
        for i in 0..<8 {
            circle(pt(ship.x - 66 + CGFloat(i) * 19, ship.y - 10 + wobble(6, 2, phase: Double(i))), 7, rgb(0.3, 0.6, 1, 0.8))
        }
        carried(ctx, by: feet, dy: 26)
    }

    // MARK: Pizza delivery

    func drawPizza(_ ctx: CGContext) {
        let spot = pt(stand.x, stand.y + 18)
        let feet = route(from: pt(origin.x - 340, spot.y), to: pt(offRight + 40, spot.y), at: spot)
        let crate = pt(feet.x - 36, feet.y + 16)
        if pulled > 0 && pulled < 1 { piece(ctx, at: lifted(to: crate, lift: 30), scale: mix(1, 0.4, pulled)) }
        drawFigure(ctx, Pose(feet: feet)) {
            for wx in [-26, 26] as [CGFloat] {
                circle(pt(wx, -10), 9, gray(0.12))
                circle(pt(wx, -10), 3, gray(0.7))
            }
            box(-32, -8, 50, 11, .systemRed, radius: 5)
            outlined(from: pt(26, -10), to: pt(20, 26), width: 3, color: gray(0.4))
            box(14, 24, 14, 3, gray(0.2))
            let helmet = NSBezierPath()
            helmet.appendArc(withCenter: pt(0, 28), radius: 15, startAngle: 0, endAngle: 180)
            NSColor.systemRed.setFill()
            helmet.fill()
            let lid = time > 1.35 && time < 1.85 ? 6 : 0
            box(-48, 6, 24, 12, rgb(0.85, 0.65, 0.4), radius: 2)
            box(-48, 18 + CGFloat(lid), 24, 3, rgb(0.7, 0.5, 0.3))
        }
    }

    // MARK: Snail

    func drawSnail(_ ctx: CGContext) {
        let spot = pt(stand.x, stand.y + 30)
        let feet = time < 1.9 ? along(pt(offRight - 20, spot.y), spot, arrival)
                              : along(spot, pt(bounds.minX - 300, spot.y + 40), departure)
        if time > 1.9 { speedLines(at: pt(feet.x + 30, feet.y - 10), direction: -1, length: 70) }
        drawFigure(ctx, Pose(feet: feet)) {
            if time > 1.9 { oval(36, -26 + wobble(40, 2), 34 + wobble(30, 6), 14, .systemOrange) }
            box(-40, -30, 76, 12, rgb(0.62, 0.78, 0.45), radius: 6)
            outlined(from: pt(-36, -20), to: pt(-44, -2), width: 2, color: rgb(0.5, 0.65, 0.35))
            outlined(from: pt(-32, -20), to: pt(-36, -2), width: 2, color: rgb(0.5, 0.65, 0.35))
            circle(pt(-44, -2), 3, gray(0.15))
            circle(pt(-36, -2), 3, gray(0.15))
            circle(pt(12, -10), 20, rgb(0.8, 0.5, 0.25))
            let spiral = NSBezierPath()
            spiral.appendArc(withCenter: pt(12, -10), radius: 12, startAngle: 0, endAngle: 270)
            spiral.appendArc(withCenter: pt(12, -10), radius: 5, startAngle: 270, endAngle: 540)
            spiral.lineWidth = 2.5
            rgb(0.55, 0.32, 0.15).setStroke()
            spiral.stroke()
        }
        carried(ctx, by: feet, dy: 26)
    }

    // MARK: Football

    func drawFootball(_ ctx: CGContext) {
        let pose: Pose = {
            if time < 2.3 {
                var p = walking(to: stand)
                p.feet.y += 30 * max(0, sin(linear(1.85, 2.2) * .pi))
                return p
            }
            var p = Pose(feet: pt(stand.x + side * 380 * linear(2.3, 2.9), stand.y))
            p.walked = p.feet.x - stand.x
            return p
        }()
        let kick = time > 1.3 && time < 1.55 ? -side * 0.35 * sin(linear(1.3, 1.55) * .pi) : 0
        drawFigure(ctx, Pose(feet: pose.feet, rotation: kick, walked: pose.walked))
        let flight = linear(1.4, 2.4)
        if flight > 0 && flight < 1 {
            piece(ctx, at: along(home, pt(home.x - side * 500, offTop + 60), flight, arc: 160), rotation: flight * 12)
        }
    }

    // MARK: Golf

    func drawGolf(_ ctx: CGContext) {
        let pose = walking(to: stand)
        var swing: CGFloat = 0.3
        if time > 0.9 && time < 1.3 {
            swing = mix(0.3, 2.2, ease(0.9, 1.3))
        } else if time >= 1.3 && time < 1.9 {
            swing = mix(2.2, -1.4, ease(1.3, 1.45))
        }
        drawFigure(ctx, pose) {
            guard time > 0.8 && time < 2.0 else { return }
            let pivot = pt(0, 14)
            let tip = pt(pivot.x + side * 34 * sin(swing), pivot.y - 34 * cos(swing))
            outlined(from: pivot, to: tip, width: 2, color: gray(0.75))
            box(tip.x - 5, tip.y - 2, 10, 5, gray(0.3), radius: 2)
        }
        let flight = linear(1.4, 2.4)
        if flight > 0 && flight < 1 {
            piece(ctx, at: along(home, pt(home.x - side * 260, offTop + 40), flight, arc: 220), rotation: flight * 9)
        }
    }
}
