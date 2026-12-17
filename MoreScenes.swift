import AppKit

// Magician, balloons, cannon, miner and surfer.

extension StageView {
    // MARK: Magician

    func drawMagician(_ ctx: CGContext) {
        let feet = NSPoint(x: home.x + side * 92, y: stand.y)
        let hat = NSPoint(x: home.x + side * 40, y: stand.y)
        let waving = time > 0.8 && time < 2.3

        if time > 0.35 && time < 3.15 {
            drawFigure(ctx, Pose(feet: feet)) {
                let top = cell.height * 5
                fill(NSBezierPath(rect: NSRect(x: -17, y: top, width: 34, height: 4)), white: 0.13)
                fill(NSBezierPath(rect: NSRect(x: -11, y: top + 4, width: 22, height: 18)), white: 0.13)
                NSColor.systemPurple.setFill()
                NSRect(x: -11, y: top + 4, width: 22, height: 4).fill()
                let swing = waving ? CGFloat(sin(time * 9)) * 7 : 0
                outlined(from: NSPoint(x: -side * 21, y: 15), to: NSPoint(x: -side * 44, y: 30 + swing),
                         width: 2.5, color: NSColor(white: 0.95, alpha: 1))
            }
        }

        // Sparks circle the piece on its way into the hat.
        let mouth = NSPoint(x: hat.x, y: hat.y + 22)
        if time > 0.9 && time < 2.2 {
            let y = mix(home.y, mouth.y + 14, pulled)
            NSColor.systemYellow.setFill()
            for i in 0..<5 {
                let angle = CGFloat(time) * 6 + CGFloat(i) * 1.26
                NSBezierPath(ovalIn: NSRect(x: home.x + cos(angle) * 24 - 2.5, y: y + sin(angle) * 20 - 2.5,
                                            width: 5, height: 5)).fill()
            }
        }
        if pulled > 0 && pulled < 1 {
            piece(ctx, at: NSPoint(x: mix(home.x, mouth.x, pulled * pulled),
                                   y: mix(home.y, mouth.y, pulled) + 75 * sin(pulled * .pi)),
                  rotation: pulled * 9, scale: mix(1, 0.2, pulled))
        }
        if time > 0.6 && time < 3.15 {
            fill(NSBezierPath(rect: NSRect(x: hat.x - 13, y: hat.y, width: 26, height: 20)), white: 0.13)
            fill(NSBezierPath(rect: NSRect(x: hat.x - 20, y: hat.y + 20, width: 40, height: 4)), white: 0.13)
        }

        let flight = linear(2.3, 3.1)
        if flight > 0 && flight < 1 {
            let dove = NSPoint(x: mouth.x + side * 180 * flight, y: mouth.y + 6 + 110 * flight)
            let flap = CGFloat(sin(time * 22)) * 9
            NSColor(white: 0.97, alpha: 1).setFill()
            NSBezierPath(ovalIn: NSRect(x: dove.x - 12, y: dove.y - 6, width: 24, height: 12)).fill()
            NSBezierPath(ovalIn: NSRect(x: dove.x + side * 10 - 5, y: dove.y + 1, width: 10, height: 10)).fill()
            let wing = NSBezierPath()
            wing.move(to: NSPoint(x: dove.x - 6, y: dove.y))
            wing.line(to: NSPoint(x: dove.x - side * 8, y: dove.y + 12 + flap))
            wing.line(to: NSPoint(x: dove.x + 6, y: dove.y + 2))
            wing.close()
            wing.fill()
        }

        puff(at: NSPoint(x: feet.x, y: feet.y + 16), linear(0.1, 0.8))
        puff(at: NSPoint(x: feet.x, y: feet.y + 16), linear(2.9, 3.6))
    }

    private func puff(at point: NSPoint, _ progress: CGFloat, color: NSColor = .systemPurple) {
        guard progress > 0 && progress < 1 else { return }
        color.withAlphaComponent(0.6 * (1 - progress)).setFill()
        for i in 0..<9 {
            let angle = CGFloat(i) * 0.7
            let reach = i == 0 ? 0 : 36 * progress
            let radius = 16 * (1 - progress * 0.4)
            NSBezierPath(ovalIn: NSRect(x: point.x + cos(angle) * reach - radius,
                                        y: point.y + sin(angle) * reach * 0.75 - radius,
                                        width: radius * 2, height: radius * 2)).fill()
        }
    }

    // MARK: Balloons

    func drawBalloons(_ ctx: CGContext) {
        let arrive = ease(0, 1.3)
        let away = pow(linear(2.0, 3.6), 2)
        let feet = NSPoint(x: mix(stand.x - 260, stand.x, arrive) + away * 190,
                           y: mix(stand.y - 200, stand.y, arrive) + CGFloat(sin(time * 4)) * 3
                               + away * (bounds.maxY - stand.y + 170))
        let head = NSPoint(x: feet.x, y: feet.y + 30)
        let balloons: [(NSColor, CGFloat, CGFloat)] = [(.systemRed, -28, 66), (.systemBlue, 0, 82), (.systemOrange, 28, 62)]
        for (i, (color, dx, dy)) in balloons.enumerated() {
            let sway = CGFloat(sin(time * 3 + Double(i))) * 4
            let centre = NSPoint(x: head.x + dx + sway, y: head.y + dy)
            outlined(from: head, to: NSPoint(x: centre.x, y: centre.y - 18), width: 1, color: NSColor(white: 0.9, alpha: 1))
            color.setFill()
            NSBezierPath(ovalIn: NSRect(x: centre.x - 14, y: centre.y - 18, width: 28, height: 36)).fill()
        }
        drawFigure(ctx, Pose(feet: feet))
        if pulled > 0 {
            piece(ctx, at: NSPoint(x: mix(home.x, feet.x - side * 30, pulled), y: mix(home.y, feet.y + 22, pulled)))
        }
    }

    // MARK: Cannon

    func drawCannon(_ ctx: CGContext) {
        let roll = ease(0, 0.8), leave = ease(2.9, 3.6)
        let recoil = time > 1.3 && time < 1.6 ? sin(linear(1.3, 1.6) * .pi) * 10 : 0
        let spot = home.x + side * 150
        let gun = NSPoint(x: spot + side * (220 * (1 - roll) + recoil + 320 * leave), y: stand.y + 18)
        let tilt: CGFloat = 0.45
        let muzzle = NSPoint(x: gun.x - side * 42 * cos(tilt), y: gun.y + 42 * sin(tilt))
        let grab = NSPoint(x: home.x + side * 30, y: home.y + 22)

        if time < 1.3 && time > 0.2 {
            drawFigure(ctx, Pose(feet: NSPoint(x: muzzle.x, y: muzzle.y - 8)), scale: 0.8)
        }

        var figure = Pose(feet: grab)
        if time >= 1.3 {
            let inbound = linear(1.3, 1.9), outbound = linear(1.9, 2.8)
            if time < 1.9 {
                figure.feet = NSPoint(x: mix(muzzle.x, grab.x, inbound),
                                      y: mix(muzzle.y, grab.y, inbound) + 70 * sin(inbound * .pi))
            } else {
                figure.feet = NSPoint(x: grab.x - side * 560 * outbound, y: grab.y + 320 * outbound - 90 * outbound * outbound)
            }
            figure.rotation = side * CGFloat(time - 1.3) * 11
            if pulled > 0 {
                let held = ease(1.9, 2.05)
                let hand = center(of: figure)
                piece(ctx, at: NSPoint(x: mix(home.x, hand.x - side * 30, held), y: mix(home.y, hand.y, held)),
                      rotation: outbound * 4)
            }
            drawFigure(ctx, figure)
        }

        ctx.saveGState()
        ctx.translateBy(x: gun.x, y: gun.y)
        ctx.scaleBy(x: -side, y: 1)
        ctx.rotate(by: tilt)
        fill(NSBezierPath(roundedRect: NSRect(x: -20, y: -15, width: 62, height: 30), xRadius: 8, yRadius: 8), white: 0.25)
        fill(NSBezierPath(rect: NSRect(x: 38, y: -18, width: 8, height: 36)), white: 0.15)
        ctx.restoreGState()
        let wheel = NSBezierPath(ovalIn: NSRect(x: gun.x - 14, y: gun.y - 28, width: 28, height: 28))
        NSColor.systemBrown.setFill()
        wheel.fill()
        fill(NSBezierPath(ovalIn: NSRect(x: gun.x - 4, y: gun.y - 18, width: 8, height: 8)), white: 0.15)

        if time > 0.9 && time < 1.3 {
            let radius = 4 + CGFloat(sin(time * 50)) * 1.5
            NSColor.systemOrange.setFill()
            NSBezierPath(ovalIn: NSRect(x: gun.x + side * 22 - radius, y: gun.y + 12 - radius,
                                        width: radius * 2, height: radius * 2)).fill()
        }
        puff(at: muzzle, linear(1.3, 1.9), color: NSColor(white: 0.75, alpha: 1))
    }

    // MARK: Miner

    func drawMiner(_ ctx: CGContext) {
        let arrive = linear(0, 0.9), leave = linear(2.95, 3.95)
        let edge = stand.x + side * 280
        var pose = Pose(feet: NSPoint(x: mix(edge, stand.x, arrive) + side * 330 * leave, y: stand.y))
        if leave > 0 { pose.walked = pose.feet.x - stand.x } else if arrive < 1 { pose.walked = pose.feet.x - edge }

        let period = 0.43
        let swinging = time > 1.0 && time < 2.3
        let phase = swinging ? (time - 1.0).truncatingRemainder(dividingBy: period) / period : 0
        let hits = time < 1.0 ? 0 : min(3, Int((time - 1.0) / period + 0.35))
        let size = info.piece.size
        // A crack for each hit, until the piece breaks.
        if pulled == 0 {
            for k in 0..<min(hits, 3) {
                let y = home.y - size.height / 3 + CGFloat(k) * size.height / 3
                let crack = NSBezierPath()
                crack.move(to: NSPoint(x: home.x - size.width / 2, y: y + 6))
                crack.line(to: NSPoint(x: home.x, y: y - 2))
                crack.line(to: NSPoint(x: home.x + size.width / 2, y: y + 7))
                crack.lineWidth = 2
                NSColor(white: 0.08, alpha: 1).setStroke()
                crack.stroke()
            }
        }

        drawFigure(ctx, pose) {
            let top = cell.height * 5
            let helmet = NSBezierPath()
            helmet.appendArc(withCenter: NSPoint(x: 0, y: top - 2), radius: 17, startAngle: 0, endAngle: 180)
            helmet.close()
            NSColor.systemYellow.setFill()
            helmet.fill()
            NSRect(x: -21, y: top - 4, width: 42, height: 4).fill()
            fill(NSBezierPath(ovalIn: NSRect(x: -side * 12 - 4, y: top + 4, width: 8, height: 8)), white: 1)

            guard time > 0.9 && time < 2.3 else { return }
            let raised = phase < 0.55 ? phase / 0.55 : (1 - phase) / 0.45
            let angle = 0.15 + CGFloat(raised) * 1.5
            let hand = NSPoint(x: -side * 22, y: 16)
            let tip = NSPoint(x: hand.x - side * 30 * cos(angle), y: hand.y + 30 * sin(angle))
            outlined(from: hand, to: tip, width: 3, color: .systemBrown)
            let across = NSPoint(x: side * 11 * sin(angle), y: 11 * cos(angle))
            outlined(from: NSPoint(x: tip.x + across.x, y: tip.y + across.y),
                     to: NSPoint(x: tip.x - across.x, y: tip.y - across.y), width: 3.5, color: NSColor(white: 0.75, alpha: 1))
        }

        guard pulled > 0 else { return }
        // The three chunks fly up and are gathered in the arms.
        let scatter = linear(2.3, 2.8), gather = ease(2.7, 3.0)
        NSColor.systemRed.setFill()
        for (k, dx) in ([-1, 0, 1] as [CGFloat]).enumerated() {
            let loose = NSPoint(x: home.x + dx * 34 * scatter,
                                y: home.y + dx * size.height / 3 + (44 + CGFloat(k) * 10) * sin(scatter * .pi) + 26 * scatter)
            let held = NSPoint(x: pose.feet.x - side * 28, y: pose.feet.y + 8 + CGFloat(k) * 12)
            let width = max(8, size.width)
            NSBezierPath(roundedRect: NSRect(x: mix(loose.x, held.x, gather) - width / 2,
                                             y: mix(loose.y, held.y, gather) - 5, width: width, height: 11),
                         xRadius: 3, yRadius: 3).fill()
        }
    }

    // MARK: Surfer

    func drawSurfer(_ ctx: CGContext) {
        let meet = 1.6
        let x = time < meet ? mix(origin.x - 280, home.x, linear(0, meet)) : mix(home.x, bounds.maxX + 180, linear(meet, 3.2))
        let base = stand.y
        let wave = NSBezierPath()
        wave.move(to: NSPoint(x: x - 170, y: base))
        wave.curve(to: NSPoint(x: x - 10, y: base + 34), controlPoint1: NSPoint(x: x - 90, y: base + 3),
                   controlPoint2: NSPoint(x: x - 50, y: base + 8))
        wave.curve(to: NSPoint(x: x + 52, y: base + 28), controlPoint1: NSPoint(x: x + 14, y: base + 58),
                   controlPoint2: NSPoint(x: x + 46, y: base + 54))
        wave.curve(to: NSPoint(x: x + 24, y: base + 22), controlPoint1: NSPoint(x: x + 44, y: base + 40),
                   controlPoint2: NSPoint(x: x + 28, y: base + 36))
        wave.curve(to: NSPoint(x: x + 62, y: base), controlPoint1: NSPoint(x: x + 24, y: base + 8),
                   controlPoint2: NSPoint(x: x + 40, y: base + 1))
        wave.close()
        NSColor.systemBlue.setFill()
        wave.fill()
        NSColor(srgbRed: 0.75, green: 0.89, blue: 1, alpha: 1).setFill()
        for (i, (dx, dy)) in ([(40, 58), (56, 40), (-30, 34), (64, 20)] as [(CGFloat, CGFloat)]).enumerated() {
            let bob = CGFloat(sin(time * 12 + Double(i))) * 4
            NSBezierPath(ovalIn: NSRect(x: x + dx - 3, y: base + dy + bob - 3, width: 6, height: 6)).fill()
        }

        var pose = Pose(feet: NSPoint(x: x - 8, y: base + 26 + CGFloat(sin(time * 7)) * 3))
        pose.rotation = CGFloat(sin(time * 5)) * 0.14
        drawFigure(ctx, pose) {
            NSColor.systemOrange.setFill()
            NSBezierPath(ovalIn: NSRect(x: -34, y: -7, width: 68, height: 9)).fill()
        }
        if pulled > 0 {
            piece(ctx, at: NSPoint(x: mix(home.x, pose.feet.x - 34, pulled), y: mix(home.y, pose.feet.y + 30, pulled)),
                  rotation: pulled * 0.4)
        }
    }
}
