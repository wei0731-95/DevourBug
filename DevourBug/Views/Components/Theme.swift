import SwiftUI

enum Theme {
    static let ink = Color(red: 0.12, green: 0.10, blue: 0.18)
    static let lime = Color(red: 0.45, green: 0.88, blue: 0.25)
    static let grape = Color(red: 0.55, green: 0.30, blue: 0.95)
    static let tangerine = Color(red: 1.0, green: 0.55, blue: 0.15)
    static let sky = Color(red: 0.25, green: 0.65, blue: 1.0)
    static let cherry = Color(red: 0.95, green: 0.25, blue: 0.35)
    static let gold = Color(red: 1.0, green: 0.82, blue: 0.15)

    static func font(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }
}

/// 手遊廣告風格：白字、粗黑邊。
struct OutlinedText: View {
    let text: String
    var size: CGFloat = 24
    var color: Color = .white
    var stroke: Color = Theme.ink
    var width: CGFloat = 2

    init(_ text: String, size: CGFloat = 24, color: Color = .white, stroke: Color = Theme.ink, width: CGFloat = 2) {
        self.text = text
        self.size = size
        self.color = color
        self.stroke = stroke
        self.width = width
    }

    var body: some View {
        let label = Text(text).font(Theme.font(size))
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * .pi
                label.foregroundStyle(stroke)
                    .offset(x: cos(angle) * width, y: sin(angle) * width)
            }
            label.foregroundStyle(color)
        }
        .offset(y: 0)
        .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: width + 1)
    }
}

/// 有厚度、按下會下沉、上半部有亮面的「廣告按鈕」。
struct AdButtonStyle: ButtonStyle {
    var color: Color = Theme.lime
    var fullWidth = true
    var fontSize: CGFloat = 22

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(Theme.font(fontSize))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 0, x: 0, y: 2)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(color).brightness(-0.3)
                        .offset(y: pressed ? 2 : 6)
                    RoundedRectangle(cornerRadius: 20)
                        .fill(LinearGradient(colors: [color.opacity(0.85), color], startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.white.opacity(0.28))
                        .padding(.horizontal, 6).padding(.top, 4)
                        .mask(VStack(spacing: 0) { Rectangle(); Color.clear })
                    RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.ink.opacity(0.85), lineWidth: 2.5)
                }
            }
            .offset(y: pressed ? 4 : 0)
            .animation(.spring(duration: 0.15), value: pressed)
    }
}

/// 小的圓形圖示按鈕。
struct RoundButtonStyle: ButtonStyle {
    var color: Color = .white
    var size: CGFloat = 46
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.4, weight: .black))
            .foregroundStyle(Theme.ink)
            .frame(width: size, height: size)
            .background(Circle().fill(color).overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2.5)))
            .shadow(color: .black.opacity(0.3), radius: 0, x: 0, y: 3)
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(duration: 0.15), value: configuration.isPressed)
    }
}

/// 顯示一張遊戲圖片：Fluent Emoji 素材，或程式繪製的 101、黑洞。
struct SpriteImage: View {
    let name: String

    var body: some View {
        switch name {
        case "taipei101": Taipei101View()
        case "blackhole": BlackHoleView()
        default: Image(name).resizable().scaledToFit()
        }
    }
}

/// 程式繪製的台北 101（Fluent Emoji 沒有這個）。
struct Taipei101View: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let green = LinearGradient(colors: [Color(red: 0.45, green: 0.85, blue: 0.75), Color(red: 0.15, green: 0.5, blue: 0.5)],
                                       startPoint: .leading, endPoint: .trailing)
            ZStack {
                // 天線
                Rectangle().fill(Color.gray).frame(width: w * 0.03, height: h * 0.16)
                    .position(x: w / 2, y: h * 0.08)
                // 八節「竹節」
                ForEach(0..<8, id: \.self) { i in
                    let segH = h * 0.075
                    let y = h * 0.2 + Double(i) * segH
                    Path { p in
                        p.move(to: CGPoint(x: w * 0.36, y: y))
                        p.addLine(to: CGPoint(x: w * 0.64, y: y))
                        p.addLine(to: CGPoint(x: w * 0.6, y: y + segH))
                        p.addLine(to: CGPoint(x: w * 0.4, y: y + segH))
                        p.closeSubpath()
                    }
                    .fill(green)
                    .overlay(
                        Path { p in
                            p.move(to: CGPoint(x: w * 0.36, y: y))
                            p.addLine(to: CGPoint(x: w * 0.64, y: y))
                        }.stroke(.white.opacity(0.7), lineWidth: max(1, w * 0.012))
                    )
                }
                // 底座
                Path { p in
                    p.move(to: CGPoint(x: w * 0.4, y: h * 0.8))
                    p.addLine(to: CGPoint(x: w * 0.6, y: h * 0.8))
                    p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.98))
                    p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.98))
                    p.closeSubpath()
                }
                .fill(green)
                Circle().fill(Theme.gold).frame(width: w * 0.08).position(x: w / 2, y: h * 0.23)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// 程式繪製的黑洞（最終型態）。
struct BlackHoleView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: [.purple, .cyan, .pink, .orange, .purple], center: .center))
                .blur(radius: 3)
                .scaleEffect(0.95)
            Circle()
                .fill(RadialGradient(colors: [.black, .black, .purple.opacity(0.6)], center: .center, startRadius: 0, endRadius: 60))
                .scaleEffect(0.62)
            Circle().strokeBorder(.white.opacity(0.8), lineWidth: 1.5).scaleEffect(0.62)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// 旋轉的放射光芒，放在新物種、結算畫面後面。
struct Sunburst: View {
    var color: Color = Theme.gold
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = max(size.width, size.height)
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: .radians(t * 0.4))
                for i in 0..<14 {
                    let a = Double(i) / 14 * 2 * .pi
                    var p = Path()
                    p.move(to: .zero)
                    p.addLine(to: CGPoint(x: cos(a - 0.1) * radius, y: sin(a - 0.1) * radius))
                    p.addLine(to: CGPoint(x: cos(a + 0.1) * radius, y: sin(a + 0.1) * radius))
                    p.closeSubpath()
                    ctx.fill(p, with: .color(color.opacity(0.35)))
                }
            }
            .mask(RadialGradient(colors: [.white, .clear], center: .center, startRadius: 10, endRadius: 200))
        }
        .allowsHitTesting(false)
    }
}

/// 數值膠囊（DNA、蝶翼）。
struct CurrencyPill: View {
    let sprite: String
    let value: String
    var subtitle: String?
    var color: Color = .white

    var body: some View {
        HStack(spacing: 6) {
            Image(sprite).resizable().scaledToFit().frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: -2) {
                Text(value)
                    .font(Theme.font(20))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                if let subtitle {
                    Text(subtitle).font(.system(size: 11, weight: .heavy, design: .rounded)).opacity(0.7)
                }
            }
            .foregroundStyle(Theme.ink)
        }
        .padding(.leading, 4).padding(.trailing, 14).padding(.vertical, 3)
        .background(Capsule().fill(color).overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2.5)))
        .shadow(color: .black.opacity(0.25), radius: 0, x: 0, y: 3)
    }
}

extension View {
    /// 廣告風格的卡片底：白底、粗黑框、下方陰影。
    func adCard(_ color: Color = .white, cornerRadius: CGFloat = 22) -> some View {
        background(
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(color)
                .overlay(RoundedRectangle(cornerRadius: cornerRadius).strokeBorder(Theme.ink, lineWidth: 3))
                .shadow(color: .black.opacity(0.3), radius: 0, x: 0, y: 5)
        )
    }
}

/// 不會撐大版面的放射光芒：自己只佔父層給的大小，光芒用 overlay 畫出去。
struct SunburstBackdrop: View {
    var size: CGFloat
    var color: Color = Theme.gold
    var body: some View {
        Color.clear
            .overlay { Sunburst(color: color).frame(width: size, height: size) }
            .allowsHitTesting(false)
    }
}
