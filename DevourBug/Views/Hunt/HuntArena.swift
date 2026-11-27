import SwiftUI

/// 狩獵場：用 TimelineView + Canvas 每一幀把所有生物、粒子、飄字畫出來。
struct HuntArena: View {
    let session: HuntSession

    var body: some View {
        TimelineView(.animation(paused: session.isPaused || session.phase == .finished)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                if session.shake > 0 {
                    let amount = session.shake * 26
                    ctx.translateBy(x: sin(t * 90) * amount, y: cos(t * 77) * amount)
                }
                BiomePainter.draw(session.biome, in: ctx, size: size, time: t, parallax: session.playerPos)
                drawPowerUps(ctx, t: t)
                drawCritters(ctx, t: t)
                drawPlayer(ctx, t: t)
                drawParticles(ctx)
                drawFloaters(ctx)
                if session.flash > 0 {
                    ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(session.flash * 0.85)))
                }
            } symbols: {
                Taipei101View().frame(width: 120, height: 120).tag("taipei101")
                BlackHoleView().frame(width: 120, height: 120).tag("blackhole")
            }
        }
    }

    // MARK: 畫圖工具

    private func drawSprite(_ name: String, in ctx: GraphicsContext, at center: CGPoint, radius: CGFloat,
                            flip: Bool, squash: CGFloat = 1, rotation: Double = 0, opacity: Double = 1) {
        var c = ctx
        c.opacity = opacity
        c.translateBy(x: center.x, y: center.y)
        if rotation != 0 { c.rotate(by: .radians(rotation)) }
        c.scaleBy(x: flip ? -1 : 1, y: squash)
        let rect = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
        if name == "taipei101" || name == "blackhole" {
            if let symbol = c.resolveSymbol(id: name) { c.draw(symbol, in: rect) }
        } else {
            c.draw(Image(name), in: rect)
        }
    }

    private func drawLabel(_ text: String, in ctx: GraphicsContext, at point: CGPoint, size: CGFloat,
                           color: Color, opacity: Double = 1, heavyOutline: Bool = false) {
        var c = ctx
        c.opacity = opacity
        let base = Text(text).font(.system(size: size, weight: .black, design: .rounded))
        let outline = c.resolve(base.foregroundStyle(Theme.ink))
        let fill = c.resolve(base.foregroundStyle(color))
        let w = max(1.5, size * 0.09)
        let offsets: [(CGFloat, CGFloat)] = heavyOutline
            ? [(-w, 0), (w, 0), (0, -w), (0, w), (-w * 0.7, -w * 0.7), (w * 0.7, w * 0.7), (-w * 0.7, w * 0.7), (w * 0.7, -w * 0.7)]
            : [(-w, 0), (w, 0), (0, -w), (0, w)]
        for (dx, dy) in offsets { c.draw(outline, at: CGPoint(x: point.x + dx, y: point.y + dy)) }
        c.draw(fill, at: point)
    }

    // MARK: 圖層

    private func drawCritters(_ ctx: GraphicsContext, t: Double) {
        let sorted = session.critters.sorted { $0.power < $1.power }
        let playerPower = session.power
        for c in sorted {
            let r = session.radius(for: c.power)
            let edible = c.power <= playerPower
            let pop = min(1, c.age / 0.3)
            let bob = sin(t * 6 + Double(c.id)) * 2
            let center = CGPoint(x: c.pos.x, y: c.pos.y + bob)

            // 影子
            ctx.fill(Path(ellipseIn: CGRect(x: c.pos.x - r * 0.8, y: c.pos.y + r * 0.6, width: r * 1.6, height: r * 0.45)),
                     with: .color(.black.opacity(0.18)))
            // 危險的掠食者有紅色光環
            if !edible {
                let pulse = 0.5 + 0.5 * sin(t * 8)
                ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r * 1.05, y: center.y - r * 1.05, width: r * 2.1, height: r * 2.1)),
                           with: .color(Theme.cherry.opacity(0.35 + 0.35 * pulse)), lineWidth: 3)
            }
            drawSprite(c.sprite, in: ctx, at: center, radius: r * pop, flip: c.facingRight)
            if r > 9 {
                drawLabel(c.power.short, in: ctx, at: CGPoint(x: center.x, y: center.y - r - 9),
                          size: min(22, max(12, r * 0.45)),
                          color: edible ? Color(red: 0.55, green: 1, blue: 0.45) : Color(red: 1, green: 0.4, blue: 0.4))
            }
        }
    }

    private func drawPlayer(_ ctx: GraphicsContext, t: Double) {
        let p = session.playerPos
        let r = session.playerRadius
        // 被打到後閃爍
        if session.invulnerable > 0 && Int(t * 14) % 2 == 0 { return }

        if session.magnetLeft > 0 {
            let reach = r + 220
            var ring = Path()
            ring.addEllipse(in: CGRect(x: p.x - reach, y: p.y - reach, width: reach * 2, height: reach * 2))
            ctx.stroke(ring, with: .color(.cyan.opacity(0.35)), style: StrokeStyle(lineWidth: 3, dash: [10, 8], dashPhase: t * 40))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.9, y: p.y + r * 0.6, width: r * 1.8, height: r * 0.5)),
                 with: .color(.black.opacity(0.25)))
        // 光暈
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 1.25, y: p.y - r * 1.25, width: r * 2.5, height: r * 2.5)),
                 with: .radialGradient(Gradient(colors: [Theme.gold.opacity(0.45), .clear]),
                                       center: p, startRadius: r * 0.5, endRadius: r * 1.25))
        let squash = session.isMoving ? 1 + 0.07 * sin(t * 18) : 1 + 0.03 * sin(t * 5)
        let spin = session.form.sprite == "blackhole" ? t * 2 : 0
        drawSprite(session.form.sprite, in: ctx, at: p, radius: r, flip: session.facingRight, squash: squash, rotation: spin)

        if session.shieldLeft > 0 {
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 1.4, y: p.y - r * 1.4, width: r * 2.8, height: r * 2.8)),
                     with: .color(Theme.sky.opacity(0.22)))
            ctx.stroke(Path(ellipseIn: CGRect(x: p.x - r * 1.4, y: p.y - r * 1.4, width: r * 2.8, height: r * 2.8)),
                       with: .color(.white.opacity(0.8)), lineWidth: 2)
        }
        drawLabel(session.power.short, in: ctx, at: CGPoint(x: p.x, y: p.y - r - 16), size: 26,
                  color: Theme.gold, heavyOutline: true)
    }

    private func drawPowerUps(_ ctx: GraphicsContext, t: Double) {
        for p in session.powerUps {
            let fade = p.age > PowerUp.life - 2 ? (Int(t * 10) % 2 == 0 ? 0.3 : 1) : 1
            let bob = sin(t * 4 + Double(p.id)) * 5
            let center = CGPoint(x: p.pos.x, y: p.pos.y + bob)
            let glow = 30 + 4 * sin(t * 6)
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - glow, y: center.y - glow, width: glow * 2, height: glow * 2)),
                     with: .radialGradient(Gradient(colors: [.white.opacity(0.85 * fade), .clear]),
                                           center: center, startRadius: 4, endRadius: glow))
            drawSprite(p.kind.sprite, in: ctx, at: center, radius: 20, flip: false, opacity: fade)
            drawLabel(p.kind.label, in: ctx, at: CGPoint(x: center.x, y: center.y + 30), size: 15,
                      color: .white, opacity: fade)
        }
    }

    private func drawParticles(_ ctx: GraphicsContext) {
        for p in session.particles {
            let a = p.life / p.maxLife
            let s = p.size * CGFloat(0.5 + a * 0.5)
            ctx.fill(Path(ellipseIn: CGRect(x: p.pos.x - s, y: p.pos.y - s, width: s * 2, height: s * 2)),
                     with: .color(p.color.opacity(a)))
        }
    }

    private func drawFloaters(_ ctx: GraphicsContext) {
        for f in session.floaters {
            let pop = f.age < 0.12 ? 0.6 + f.age / 0.12 * 0.6 : (f.age < 0.25 ? 1.2 - (f.age - 0.12) / 0.13 * 0.2 : 1)
            let opacity = f.age > 0.7 ? max(0, 1 - (f.age - 0.7) / 0.3) : 1
            drawLabel(f.text, in: ctx, at: f.pos, size: f.size * pop, color: f.color, opacity: opacity, heavyOutline: true)
        }
    }
}

/// 每張地圖的背景，全部用 Canvas 畫。
enum BiomePainter {
    static func draw(_ biome: Biome, in ctx: GraphicsContext, size: CGSize, time t: Double, parallax: CGPoint) {
        let rect = CGRect(origin: .zero, size: size)
        ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: biome.colors), startPoint: .zero,
                                                   endPoint: CGPoint(x: 0, y: size.height)))
        let ox = -parallax.x * 0.12, oy = -parallax.y * 0.12

        switch biome.pattern {
        case .tiles:
            let s: CGFloat = 64
            for (x, y, i, j) in grid(size, s, ox, oy) where (i + j) % 2 == 0 {
                ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(Color(red: 0.88, green: 0.78, blue: 0.62).opacity(0.55)))
            }
        case .grass:
            for (x, y, i, j) in grid(size, 46, ox, oy) {
                let h = hash(i, j)
                var blade = Path()
                let bx = x + h * 30, by = y + hash(j, i) * 30
                blade.move(to: CGPoint(x: bx - 4, y: by))
                blade.addLine(to: CGPoint(x: bx, y: by - 10))
                blade.addLine(to: CGPoint(x: bx + 4, y: by))
                ctx.stroke(blade, with: .color(Color(red: 0.2, green: 0.5, blue: 0.2).opacity(0.5)), lineWidth: 2)
                if h > 0.86 {
                    ctx.fill(Path(ellipseIn: CGRect(x: bx + 10, y: by - 6, width: 9, height: 9)),
                             with: .color(h > 0.93 ? .white : .yellow))
                }
            }
        case .nightMarket:
            for row in 0..<5 {
                let y = 150 + CGFloat(row) * 170 + oy
                var wire = Path()
                wire.move(to: CGPoint(x: -20, y: y))
                wire.addQuadCurve(to: CGPoint(x: size.width + 20, y: y), control: CGPoint(x: size.width / 2, y: y + 30))
                ctx.stroke(wire, with: .color(.black.opacity(0.5)), lineWidth: 1.5)
                for k in 0..<7 {
                    let fx = CGFloat(k) / 6
                    let x = -20 + (size.width + 40) * fx
                    let sag = 30 * 4 * fx * (1 - fx) * 0.5
                    let sway = sin(t * 2 + Double(k + row)) * 3
                    let center = CGPoint(x: x + sway, y: y + sag + 14)
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - 26, y: center.y - 26, width: 52, height: 52)),
                             with: .radialGradient(Gradient(colors: [.orange.opacity(0.45), .clear]), center: center, startRadius: 2, endRadius: 26))
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - 9, y: center.y - 11, width: 18, height: 22)), with: .color(.red))
                    ctx.fill(Path(CGRect(x: center.x - 5, y: center.y - 13, width: 10, height: 3)), with: .color(.yellow))
                }
            }
        case .road:
            let laneSpacing: CGFloat = 120
            var x = (ox).truncatingRemainder(dividingBy: laneSpacing)
            while x < size.width {
                var y = (oy + t * 120).truncatingRemainder(dividingBy: 60) - 60
                while y < size.height {
                    ctx.fill(Path(CGRect(x: x + laneSpacing / 2 - 3, y: y, width: 6, height: 32)), with: .color(.white.opacity(0.7)))
                    y += 60
                }
                x += laneSpacing
            }
            let zebraY = size.height * 0.35 + oy
            for k in 0..<12 {
                ctx.fill(Path(CGRect(x: CGFloat(k) * 40 + ox.truncatingRemainder(dividingBy: 40), y: zebraY, width: 22, height: 70)),
                         with: .color(.white.opacity(0.55)))
            }
        case .city:
            for (x, y, i, j) in grid(size, 110, ox, oy) {
                let block = CGRect(x: x + 12, y: y + 12, width: 86, height: 86)
                ctx.fill(Path(roundedRect: block, cornerRadius: 6), with: .color(.black.opacity(0.35)))
                for wx in 0..<4 {
                    for wy in 0..<4 {
                        let on = hash(i * 7 + wx, j * 5 + wy + Int(t * 0.5)) > 0.55
                        guard on else { continue }
                        ctx.fill(Path(CGRect(x: block.minX + 8 + CGFloat(wx) * 19, y: block.minY + 8 + CGFloat(wy) * 19, width: 10, height: 10)),
                                 with: .color(Color.yellow.opacity(0.7)))
                    }
                }
            }
        case .earth:
            stars(ctx, size: size, t: t, ox: ox, oy: oy, count: 40)
            for k in 0..<6 {
                let cx = (CGFloat(k) * 170 + ox * 2 + t * 18).truncatingRemainder(dividingBy: size.width + 200) - 100
                let cy = CGFloat(k % 3) * 260 + 160 + oy
                ctx.fill(Path(ellipseIn: CGRect(x: cx, y: cy, width: 140, height: 46)), with: .color(.white.opacity(0.22)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: -size.width * 0.3, y: size.height * 0.78 + oy, width: size.width * 1.6, height: size.height)),
                     with: .color(Color(red: 0.2, green: 0.6, blue: 0.35).opacity(0.55)))
        case .space:
            stars(ctx, size: size, t: t, ox: ox, oy: oy, count: 90)
            let neb = CGPoint(x: size.width * 0.75 + ox, y: size.height * 0.3 + oy)
            ctx.fill(Path(ellipseIn: CGRect(x: neb.x - 220, y: neb.y - 220, width: 440, height: 440)),
                     with: .radialGradient(Gradient(colors: [Theme.grape.opacity(0.35), .clear]), center: neb, startRadius: 10, endRadius: 220))
        case .cyber:
            let s: CGFloat = 54
            let shift = CGFloat((t * 30).truncatingRemainder(dividingBy: Double(s)))
            var x = ox.truncatingRemainder(dividingBy: s)
            while x < size.width {
                ctx.stroke(Path { p in p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height)) },
                           with: .color(.cyan.opacity(0.25)), lineWidth: 1)
                x += s
            }
            var y = (oy + shift).truncatingRemainder(dividingBy: s)
            while y < size.height {
                ctx.stroke(Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y)) },
                           with: .color(Color.pink.opacity(0.25)), lineWidth: 1)
                y += s
            }
            for (gx, gy, i, j) in grid(size, s, ox, oy + shift) where hash(i, j + Int(t * 2)) > 0.93 {
                ctx.fill(Path(CGRect(x: gx + 2, y: gy + 2, width: s - 4, height: s - 4)), with: .color(.cyan.opacity(0.18)))
            }
            stars(ctx, size: size, t: t, ox: ox, oy: oy, count: 30)
        }
    }

    private static func grid(_ size: CGSize, _ s: CGFloat, _ ox: CGFloat, _ oy: CGFloat) -> [(CGFloat, CGFloat, Int, Int)] {
        var cells: [(CGFloat, CGFloat, Int, Int)] = []
        let startI = Int(floor(-ox / s)) - 1, startJ = Int(floor(-oy / s)) - 1
        let countI = Int(size.width / s) + 3, countJ = Int(size.height / s) + 3
        for i in startI..<(startI + countI) {
            for j in startJ..<(startJ + countJ) {
                cells.append((CGFloat(i) * s + ox, CGFloat(j) * s + oy, i, j))
            }
        }
        return cells
    }

    private static func stars(_ ctx: GraphicsContext, size: CGSize, t: Double, ox: CGFloat, oy: CGFloat, count: Int) {
        for k in 0..<count {
            let x = (hash(k, 1) * (size.width + 100) + ox * 0.5).truncatingRemainder(dividingBy: size.width + 100)
            let y = (hash(k, 2) * (size.height + 100) + oy * 0.5).truncatingRemainder(dividingBy: size.height + 100)
            let twinkle = 0.4 + 0.6 * abs(sin(t * 1.5 + Double(k)))
            let r = 1 + hash(k, 3) * 2
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(twinkle)))
        }
    }

    /// 固定的偽亂數：同一格每一幀算出來都一樣，背景才不會閃。
    private static func hash(_ a: Int, _ b: Int) -> CGFloat {
        var h = UInt64(bitPattern: Int64(a &* 73_856_093 ^ b &* 19_349_663))
        h = (h ^ (h >> 33)) &* 0xff51afd7ed558ccd
        h = (h ^ (h >> 33)) &* 0xc4ceb9fe1a85ec53
        h ^= h >> 33
        return CGFloat(h % 10_000) / 10_000
    }
}
