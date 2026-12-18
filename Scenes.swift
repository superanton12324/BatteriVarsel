import AppKit

// The entrances with their own props. Each one is drawn directly from the time.

extension StageView {
    /// Centre of the piece while it is still in the battery.
    var home: NSPoint {
        NSPoint(x: origin.x + info.piece.midX, y: origin.y + info.piece.midY)
    }

    private var cardTop: CGFloat { origin.y + BatteryLayout.size.height }

    func drawScene(_ ctx: CGContext) {
        switch entrance {
        case .ufo: drawUfo(ctx)
        case .fishing: drawFishing(ctx)
        case .skateboard: drawSkateboard(ctx)
        case .ninja: drawNinja(ctx)
        case .jetpack: drawJetpack(ctx)
        case .magician: drawMagician(ctx)
        case .balloons: drawBalloons(ctx)
        case .cannon: drawCannon(ctx)
        case .miner: drawMiner(ctx)
        case .surfer: drawSurfer(ctx)
        case .walk, .cape, .wire: break
        case .sos: drawSOS(ctx)
        case .rocket: drawRocket(ctx)
        case .helicopter: drawHelicopter(ctx)
        case .pogo: drawPogo(ctx)
        case .trampoline: drawTrampoline(ctx)
        case .broom: drawBroom(ctx)
        case .magnet: drawMagnet(ctx)
        case .vacuum: drawVacuum(ctx)
        case .crane: drawCrane(ctx)
        case .climber: drawClimber(ctx)
        case .raceCar: drawRaceCar(ctx)
        case .train: drawTrain(ctx)
        case .kite: drawKite(ctx)
        case .hotAirBalloon: drawHotAirBalloon(ctx)
        case .teleport: drawTeleport(ctx)
        case .portal: drawPortal(ctx)
        case .lasso: drawLasso(ctx)
        case .archer: drawArcher(ctx)
        case .diver: drawDiver(ctx)
        case .slingshot: drawSlingshot(ctx)
        case .bubble: drawBubble(ctx)
        case .paperPlane: drawPaperPlane(ctx)
        case .sled: drawSled(ctx)
        case .rainbow: drawRainbow(ctx)
        case .hangGlider: drawHangGlider(ctx)
        case .bicycle: drawBicycle(ctx)
        case .ghost: drawGhost(ctx)
        case .knight: drawKnight(ctx)
        case .fairy: drawFairy(ctx)
        case .jackInBox: drawJackInBox(ctx)
        case .elevator: drawElevator(ctx)
        case .bee: drawBee(ctx)
        case .pirate: drawPirate(ctx)
        case .astronaut: drawAstronaut(ctx)
        case .pizza: drawPizza(ctx)
        case .snail: drawSnail(ctx)
        case .football: drawFootball(ctx)
        case .golf: drawGolf(ctx)
        }
    }

    // MARK: Ufo

    private func drawUfo(_ ctx: CGContext) {
        let fly = ease(0, 1.1)
        let away = pow(linear(2.8, 3.6), 2)
        let hover = NSPoint(x: home.x, y: stand.y + 84)
        let ufo = NSPoint(x: mix(mix(hover.x - 500, hover.x, fly), bounds.maxX + 120, away),
                          y: mix(mix(bounds.maxY + 90, hover.y, fly), bounds.maxY + 40, away) + CGFloat(sin(time * 5)) * 2)

        let beam = ease(1.15, 1.4) * (1 - ease(2.55, 2.75))
        if beam > 0 {
            let cone = NSBezierPath()
            let floor = origin.y + BatteryLayout.body.minY
            cone.move(to: NSPoint(x: ufo.x - 14, y: ufo.y))
            cone.line(to: NSPoint(x: ufo.x + 14, y: ufo.y))
            cone.line(to: NSPoint(x: ufo.x + 34, y: floor))
            cone.line(to: NSPoint(x: ufo.x - 34, y: floor))
            cone.close()
            NSColor.systemYellow.withAlphaComponent(0.35 * beam).setFill()
            cone.fill()
        }

        // The piece shrinks on the way up, so it fits inside.
        if pulled > 0 && pulled < 1 {
            piece(ctx, at: NSPoint(x: home.x, y: mix(home.y, ufo.y, pulled)),
                  rotation: 0.3 * CGFloat(sin(Double(pulled) * 9)), scale: mix(1, 0.3, pulled))
        }

        let dome = NSBezierPath()
        dome.appendArc(withCenter: NSPoint(x: ufo.x, y: ufo.y + 4), radius: 27, startAngle: 0, endAngle: 180)
        dome.close()
        NSColor(srgbRed: 0.65, green: 0.85, blue: 1, alpha: 0.35).setFill()
        dome.fill()
        drawFigure(ctx, Pose(feet: NSPoint(x: ufo.x, y: ufo.y - 2)), scale: 0.72)
        NSColor(srgbRed: 0.45, green: 0.68, blue: 0.9, alpha: 1).setStroke()
        dome.lineWidth = 2
        dome.stroke()

        fill(NSBezierPath(ovalIn: NSRect(x: ufo.x - 48, y: ufo.y - 10, width: 96, height: 20)), white: 0.5)
        fill(NSBezierPath(ovalIn: NSRect(x: ufo.x - 40, y: ufo.y - 2, width: 80, height: 10)), white: 0.68)
        NSColor.systemYellow.setFill()
        for x in [-30, 0, 30] as [CGFloat] {
            NSBezierPath(ovalIn: NSRect(x: ufo.x + x - 3, y: ufo.y - 7, width: 6, height: 6)).fill()
        }
    }

    // MARK: Fishing rod

    private func drawFishing(_ ctx: CGContext) {
        let spot = home.x + side * 80
        let edge = bounds.maxX + 50
        let arrive = ease(0, 1.1), leave = linear(2.95, 3.9)
        var pose = Pose(feet: NSPoint(x: mix(mix(edge, spot, arrive), edge + 110, leave), y: cardTop))
        if leave > 0 { pose.walked = pose.feet.x - spot } else if arrive < 1 { pose.walked = pose.feet.x - edge }

        // Two quick tugs before the piece comes loose.
        let tug = time > 1.65 && time < 2.05 ? CGFloat(abs(sin((time - 1.65) / 0.4 * 2 * .pi))) * 6 : 0
        let tip = NSPoint(x: pose.feet.x - side * 80, y: cardTop + 44 - tug)
        let hand = NSPoint(x: pose.feet.x - side * 22, y: cardTop + 13)
        let half = info.piece.height / 2
        let lineEnd = pulled > 0 ? mix(home.y + half, tip.y - 12, pulled)
                                 : mix(tip.y - 12, home.y + half, ease(1.15, 1.65))

        outlined(from: tip, to: NSPoint(x: tip.x, y: lineEnd), width: 1.2, color: NSColor(white: 0.9, alpha: 1))
        if pulled > 0 {
            piece(ctx, at: NSPoint(x: tip.x, y: lineEnd - half))
        } else {
            fill(NSBezierPath(ovalIn: NSRect(x: tip.x - 3, y: lineEnd - 3, width: 6, height: 6)), white: 0.75)
        }

        let rod = NSBezierPath()
        rod.move(to: hand)
        rod.curve(to: tip, controlPoint1: NSPoint(x: hand.x - side * 18, y: hand.y + 22),
                  controlPoint2: NSPoint(x: tip.x + side * 18, y: tip.y + tug))
        rod.lineWidth = 3.5
        rod.lineCapStyle = .round
        NSColor(srgbRed: 0.55, green: 0.35, blue: 0.16, alpha: 1).setStroke()
        rod.stroke()
        drawFigure(ctx, pose)
    }

    // MARK: Skateboard

    private func drawSkateboard(_ ctx: CGContext) {
        let body = BatteryLayout.body
        let landing = origin.x + body.minX + 14
        let takeoff = max(home.x + 10, origin.x + body.maxX - 20)
        let deck: CGFloat = 11
        var pose = Pose(feet: NSPoint(x: 0, y: stand.y + deck))

        if time < 0.9 {
            // Drops in from above the screen.
            let t = linear(0, 0.9)
            pose.feet.x = mix(landing - 190, landing, t)
            pose.feet.y = mix(bounds.maxY + 50, stand.y + deck, t * t)
            pose.rotation = -0.45 * (1 - t)
        } else if time < 2.1 {
            pose.feet.x = time < 1.5 ? mix(landing, home.x, linear(0.9, 1.5)) : mix(home.x, takeoff, linear(1.5, 2.1))
        } else {
            // One full flip on the way out to the right.
            let t = linear(2.1, 3.0)
            pose.feet.x = mix(takeoff, bounds.maxX + 90, t)
            pose.feet.y += 85 * sin(t * .pi * 0.8)
            pose.rotation = -2 * .pi * t
        }

        drawFigure(ctx, pose) {
            NSColor(srgbRed: 0.36, green: 0.3, blue: 0.78, alpha: 1).setFill()
            NSBezierPath(roundedRect: NSRect(x: -31, y: -5, width: 62, height: 5), xRadius: 2.5, yRadius: 2.5).fill()
            for x in [-19, 19] as [CGFloat] {
                fill(NSBezierPath(ovalIn: NSRect(x: x - 4, y: -deck, width: 8, height: 8)), white: 0.15)
            }
        }

        if pulled > 0 {
            // Ends up flat above the head and follows the flip.
            let middle = center(of: pose)
            let over: CGFloat = 23
            let held = NSPoint(x: middle.x - over * sin(pose.rotation), y: middle.y + over * cos(pose.rotation))
            piece(ctx, at: NSPoint(x: mix(home.x, held.x, pulled), y: mix(home.y, held.y, pulled)),
                  rotation: pulled * .pi / 2 + pose.rotation)
        }
    }

    // MARK: Ninja

    private func drawNinja(_ ctx: CGContext) {
        var pose = Pose(feet: stand)
        if time < 0.55 {
            pose.feet.y = mix(bounds.maxY + 40, stand.y, pow(linear(0, 0.55), 2))
        } else if time < 0.8 {
            pose.squash = 1 - 0.25 * sin(linear(0.55, 0.8) * .pi)
        } else if time < 1.4 {
            pose.feet.y += 48 * sin(linear(0.95, 1.4) * .pi)
        } else if time < 1.6 {
            pose.squash = 1 - 0.3 * sin(linear(1.4, 1.6) * .pi)
        } else {
            let kick = sin(linear(1.85, 2.35) * .pi)
            pose.feet.x -= side * 12 * kick
            pose.feet.y += 26 * kick
            pose.rotation = -side * 0.9 * kick
        }

        // The stomp pops the piece loose, and the kick sends it out over the top of the screen.
        let kicked = linear(2.05, 2.6)
        if pulled > 0 && kicked < 1 {
            piece(ctx, at: NSPoint(x: home.x - side * 380 * kicked,
                                   y: mix(mix(home.y, stand.y + 36, pulled), bounds.maxY + 60, kicked)),
                  rotation: side * (pulled * .pi + kicked * 12))
        }

        if time < 2.95 {
            drawFigure(ctx, pose) {
                let top = cell.height * 5
                fill(NSBezierPath(rect: NSRect(x: -18, y: top - 5, width: 36, height: 5)), white: 0.13)
                let flutter = CGFloat(sin(time * 16)) * 2
                for (y, length) in [(top - 4, 13), (top - 9, 10)] as [(CGFloat, CGFloat)] {
                    let tail = NSBezierPath()
                    tail.move(to: NSPoint(x: side * 18, y: top - 3))
                    tail.line(to: NSPoint(x: side * (18 + length), y: y + flutter))
                    tail.lineWidth = 3
                    NSColor(white: 0.13, alpha: 1).setStroke()
                    tail.stroke()
                }
            }
        }

        let smoke = linear(2.8, 3.4)
        if smoke > 0 && smoke < 1 {
            for i in 0..<9 {
                let angle = CGFloat(i) * 0.7
                let reach = i == 0 ? 0 : 34 * smoke
                let radius = 17 * (1 - smoke * 0.35)
                let puff = NSRect(x: stand.x + cos(angle) * reach - radius,
                                  y: stand.y + 15 + sin(angle) * reach * 0.7 - radius,
                                  width: radius * 2, height: radius * 2)
                NSColor(white: 0.72, alpha: min(1, smoke * 8) * (1 - smoke)).setFill()
                NSBezierPath(ovalIn: puff).fill()
            }
        }
    }

    // MARK: Parachute and jetpack

    private func drawJetpack(_ ctx: CGContext) {
        let fall = linear(0, 1.5)
        let blast = pow(linear(2.6, 3.4), 2)
        var pose = Pose(feet: stand)
        pose.feet.y = mix(mix(bounds.maxY + 10, stand.y, 1 - (1 - fall) * (1 - fall)), bounds.maxY + 120, blast)
        pose.feet.x += CGFloat(sin(time * 4)) * 22 * (1 - fall)
        pose.rotation = CGFloat(cos(time * 4)) * 0.12 * (1 - fall)
        if time > 2.3 { pose.feet.x += CGFloat(sin(time * 70)) }
        if pulled > 0 && pulled < 1 { pose.squash = 1 - 0.18 * sin(pulled * .pi) }

        let chute = 1 - ease(1.5, 1.85)
        if chute > 0 {
            let base = NSPoint(x: pose.feet.x, y: pose.feet.y + mix(50, 72, chute))
            for x in [-38, -13, 13, 38] as [CGFloat] {
                outlined(from: NSPoint(x: pose.feet.x + (x < 0 ? -14 : 14), y: pose.feet.y + 24),
                         to: NSPoint(x: base.x + x, y: base.y), width: 1.2, color: NSColor(white: 0.9, alpha: chute))
            }
            // Three nested half ovals make the stripes.
            for (i, width) in ([80, 50, 20] as [CGFloat]).enumerated() {
                let stripe = NSBezierPath()
                stripe.appendArc(withCenter: .zero, radius: 1, startAngle: 0, endAngle: 180)
                stripe.close()
                var shape = AffineTransform(translationByX: base.x, byY: base.y)
                shape.scale(x: width / 2, y: 40)
                stripe.transform(using: shape)
                (i == 1 ? NSColor.white : NSColor.systemBlue).withAlphaComponent(chute).setFill()
                stripe.fill()
            }
        }

        drawFigure(ctx, pose) {
            let x = side * 29
            if time > 2.3 {
                let length = 13 + CGFloat(sin(time * 60)) * 4 + 22 * blast
                for (scale, color) in [(1, NSColor.systemOrange), (0.55, NSColor.systemYellow)] as [(CGFloat, NSColor)] {
                    let flame = NSBezierPath()
                    flame.move(to: NSPoint(x: x - 6 * scale, y: 5))
                    flame.line(to: NSPoint(x: x + 6 * scale, y: 5))
                    flame.line(to: NSPoint(x: x, y: 5 - length * scale))
                    flame.close()
                    color.setFill()
                    flame.fill()
                }
            }
            fill(NSBezierPath(roundedRect: NSRect(x: x - 6, y: 5, width: 12, height: 22), xRadius: 4, yRadius: 4), white: 0.4)
        }
        if pulled > 0 { drawPiece(ctx, center: center(of: pose), rotation: pose.rotation) }
    }

    // MARK: Shared parts

    func piece(_ ctx: CGContext, at point: NSPoint, rotation: CGFloat = 0, scale: CGFloat = 1) {
        let size = info.piece.size
        ctx.saveGState()
        ctx.translateBy(x: point.x, y: point.y)
        ctx.rotate(by: rotation)
        ctx.scaleBy(x: scale, y: scale)
        NSColor.systemRed.setFill()
        NSBezierPath(roundedRect: NSRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height),
                     xRadius: 3, yRadius: 3).fill()
        ctx.restoreGState()
    }

    func fill(_ path: NSBezierPath, white: CGFloat) {
        NSColor(white: white, alpha: 1).setFill()
        path.fill()
    }

    /// A light line with a dark edge, so it can be seen on any wallpaper.
    func outlined(from a: NSPoint, to b: NSPoint, width: CGFloat, color: NSColor) {
        let line = NSBezierPath()
        line.move(to: a)
        line.line(to: b)
        line.lineWidth = width + 1.5
        NSColor.black.withAlphaComponent(0.35 * color.alphaComponent).setStroke()
        line.stroke()
        line.lineWidth = width
        color.setStroke()
        line.stroke()
    }
}
