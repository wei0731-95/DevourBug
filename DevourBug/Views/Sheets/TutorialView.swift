import SwiftUI

/// 新手教學：每一頁都有 PhaseAnimator 做的小動畫示範。
struct TutorialView: View {
    let onFinish: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(SoundManager.self) private var sound
    @State private var page = 0

    private let pages: [(title: String, body: String, color: Color)] = [
        ("吃掉比你小的", "按住畫面拖曳移動。\n綠色數字比你小，撞上去就能吃掉，戰力會一路變大！", Theme.lime),
        ("躲開比你大的", "紅色數字比你強，被撞到會少一顆愛心。\n等你長大，牠們就變成你的食物了。", Theme.cherry),
        ("吞噬進化", "戰力越過門檻就會當場進化：\n螞蟻 → 蚊子 → … → 暴龍 → 黑洞！\n地圖也會從廚房一路變成宇宙。", Theme.gold),
        ("蟲巢合成", "把兩隻一樣的蟲拖在一起，合成更高級的物種。\n蟲巢最高等級的蟲，就是下次狩獵的起始型態。", Theme.tangerine),
        ("放置也能賺", "蟲巢裡的蟲每秒都在產生 DNA，關掉 App 也會累積。\n用 DNA 買蟲卵、買強化。", Theme.sky),
        ("羽化重生", "進化到蜘蛛之後就能羽化：\n重置進度，換取永久加成的蝶翼，越玩越強！", Theme.grape),
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [pages[page].color, pages[page].color.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .animation(.easeInOut, value: page)
            VStack(spacing: 18) {
                HStack {
                    Text("\(page + 1) / \(pages.count)").font(Theme.font(16)).foregroundStyle(.white)
                    Spacer()
                    Button("略過") { close() }.font(Theme.font(16)).foregroundStyle(.white)
                }
                .padding(.horizontal, 24)

                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        VStack(spacing: 20) {
                            demo(for: index)
                                .frame(height: 260)
                                .frame(maxWidth: .infinity)
                                .adCard(.white.opacity(0.92), cornerRadius: 28)
                                .padding(.horizontal, 24)
                            OutlinedText(pages[index].title, size: 36, width: 3)
                            Text(pages[index].body)
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: 1)
                                .padding(.horizontal, 28)
                            Spacer()
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button(page == pages.count - 1 ? "開始吞噬！" : "下一頁") {
                    sound.play(.button)
                    if page == pages.count - 1 { close() } else { withAnimation { page += 1 } }
                }
                .buttonStyle(AdButtonStyle(color: page == pages.count - 1 ? Theme.cherry : Theme.ink.opacity(0.8)))
                .padding(.horizontal, 30)
                .padding(.bottom, 10)
            }
            .padding(.top, 10)
        }
    }

    private func close() {
        onFinish()
        dismiss()
    }

    @ViewBuilder
    private func demo(for index: Int) -> some View {
        switch index {
        case 0: EatDemo()
        case 1: DodgeDemo()
        case 2: EvolveDemo()
        case 3: MergeDemo()
        case 4: IdleDemo()
        default: RebirthDemo()
        }
    }
}

// MARK: - 示範動畫

private struct NumberTag: View {
    let text: String
    let color: Color
    var body: some View { OutlinedText(text, size: 18, color: color) }
}

private struct EatDemo: View {
    var body: some View {
        PhaseAnimator([0, 1, 2]) { phase in
            ZStack {
                VStack(spacing: 0) {
                    NumberTag(text: "3", color: Theme.lime)
                    Image("bread").resizable().frame(width: 50, height: 50)
                }
                .offset(x: 70)
                .opacity(phase == 2 ? 0 : 1)
                .scaleEffect(phase == 2 ? 0.2 : 1)

                VStack(spacing: 0) {
                    NumberTag(text: phase == 2 ? "13" : "10", color: Theme.gold)
                    Image("ant").resizable().frame(width: phase == 2 ? 78 : 64, height: phase == 2 ? 78 : 64)
                }
                .offset(x: phase == 0 ? -80 : 50)

                if phase == 2 {
                    OutlinedText("+3", size: 30, color: .white).offset(x: 50, y: -70)
                }
            }
        } animation: { phase in
            phase == 0 ? .easeInOut(duration: 0.4) : .spring(duration: 0.8)
        }
    }
}

private struct DodgeDemo: View {
    var body: some View {
        PhaseAnimator([0, 1, 2]) { phase in
            ZStack {
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { i in
                        Image("red_heart").resizable().frame(width: 28, height: 28)
                            .saturation(phase == 2 && i == 2 ? 0 : 1)
                            .opacity(phase == 2 && i == 2 ? 0.4 : 1)
                    }
                }
                .offset(y: -95)
                VStack(spacing: 0) {
                    NumberTag(text: "50", color: Theme.cherry)
                    Image("spider").resizable().frame(width: 100, height: 100)
                }
                .offset(x: 60)
                VStack(spacing: 0) {
                    NumberTag(text: "10", color: Theme.gold)
                    Image("ant").resizable().frame(width: 60, height: 60)
                }
                .offset(x: phase == 1 ? 10 : -90, y: phase == 2 ? 40 : 20)
                .rotationEffect(.degrees(phase == 2 ? -20 : 0))
            }
        } animation: { _ in .spring(duration: 0.7) }
    }
}

private struct EvolveDemo: View {
    var body: some View {
        PhaseAnimator([0, 1, 2, 3]) { phase in
            ZStack {
                if phase >= 2 { SunburstBackdrop(size: 260) }
                Image(phase >= 2 ? "mosquito" : "ant").resizable()
                    .frame(width: 120, height: 120)
                    .scaleEffect(phase == 1 ? 1.3 : (phase == 2 ? 0.9 : 1))
                    .brightness(phase == 1 ? 0.6 : 0)
                OutlinedText(phase >= 2 ? "進化！蚊子" : "戰力 30", size: 26, color: Theme.gold)
                    .offset(y: 95)
            }
        } animation: { phase in phase == 1 ? .easeIn(duration: 0.5) : .spring(duration: 0.6) }
    }
}

private struct MergeDemo: View {
    var body: some View {
        PhaseAnimator([0, 1, 2]) { phase in
            ZStack {
                Image("ant").resizable().frame(width: 70, height: 70)
                    .offset(x: phase == 0 ? -70 : 0).opacity(phase == 2 ? 0 : 1)
                Image("ant").resizable().frame(width: 70, height: 70)
                    .offset(x: phase == 0 ? 70 : 0).opacity(phase == 2 ? 0 : 1)
                Image("mosquito").resizable().frame(width: 110, height: 110)
                    .scaleEffect(phase == 2 ? 1 : 0.1).opacity(phase == 2 ? 1 : 0)
                OutlinedText(phase == 2 ? "Lv2 蚊子" : "Lv1 + Lv1", size: 22, color: Theme.tangerine).offset(y: 90)
            }
        } animation: { _ in .spring(duration: 0.7, bounce: 0.45) }
    }
}

private struct IdleDemo: View {
    var body: some View {
        PhaseAnimator([0, 1]) { phase in
            ZStack {
                Image("nest_with_eggs").resizable().frame(width: 110, height: 110)
                ForEach(0..<3, id: \.self) { i in
                    Image("dna").resizable().frame(width: 34, height: 34)
                        .offset(x: CGFloat(i - 1) * 50, y: phase == 1 ? -90 : -20)
                        .opacity(phase == 1 ? 0 : 1)
                }
                OutlinedText("+0.9/秒", size: 24, color: Theme.lime).offset(y: 85)
            }
        } animation: { phase in phase == 1 ? .easeOut(duration: 1.2) : .linear(duration: 0.01) }
    }
}

private struct RebirthDemo: View {
    var body: some View {
        PhaseAnimator([0, 1, 2]) { phase in
            ZStack {
                if phase == 2 { SunburstBackdrop(size: 260, color: .pink) }
                Image(phase == 2 ? "butterfly" : "bug").resizable()
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(phase == 1 ? 360 : 0))
                    .scaleEffect(phase == 1 ? 0.6 : 1)
                OutlinedText(phase == 2 ? "+🦋 永久加成" : "羽化中…", size: 24, color: Theme.gold).offset(y: 90)
            }
        } animation: { _ in .spring(duration: 0.8) }
    }
}
