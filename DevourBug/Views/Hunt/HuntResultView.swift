import SwiftUI

/// 狩獵結算：最終型態、戰力、獲得的 DNA（會跳數字），以及「再吃一次」。
struct HuntResultView: View {
    let result: HuntResult
    let outcome: GameStore.RecordOutcome?
    let onReplay: () -> Void
    let onExit: () -> Void

    @Environment(SoundManager.self) private var sound
    @State private var shownDNA: Double = 0
    @State private var appeared = false

    var body: some View {
        let form = Evolution.forms[result.form]
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 12) {
                    OutlinedText(result.ending == .timeUp ? "時間到！" : "被吃掉了！", size: 46,
                                 color: result.ending == .timeUp ? Theme.gold : Theme.cherry, width: 3)
                        .padding(.top, 70)

                    ZStack {
                        SunburstBackdrop(size: 420)
                        SpriteImage(name: form.sprite)
                            .frame(width: 150, height: 150)
                            .scaleEffect(appeared ? 1 : 0.2)
                            .rotationEffect(.degrees(appeared ? 0 : -30))
                    }
                    .frame(height: 200)

                    OutlinedText("最終型態：\(form.name)", size: 24)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        OutlinedText("戰力", size: 22, color: .white)
                        OutlinedText(result.finalPower.short, size: 52, color: Theme.gold, width: 3)
                    }

                    if let outcome {
                        HStack(spacing: 8) {
                            if outcome.isBest { ribbon("🏆 新紀錄！", Theme.cherry) }
                            if let rank = outcome.rank { ribbon("排行榜第 \(rank) 名", Theme.grape) }
                        }
                    }

                    HStack(spacing: 10) {
                        stat("吞噬", "\(result.eaten)", "collision")
                        stat("最高連吞", "\(result.bestCombo)", "fire")
                        stat("進化", "\(result.evolutions) 次", "sparkles")
                    }

                    HStack(spacing: 8) {
                        Image("dna").resizable().frame(width: 44, height: 44)
                        Text("+\(shownDNA.short)")
                            .font(Theme.font(38))
                            .foregroundStyle(Theme.ink)
                            .monospacedDigit()
                            .contentTransition(.numericText(value: shownDNA))
                    }
                    .padding(.horizontal, 22).padding(.vertical, 8)
                    .adCard(Theme.lime, cornerRadius: 22)

                    VStack(spacing: 12) {
                        Button(action: onReplay) {
                            Label("再吃一次！", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(AdButtonStyle(color: Theme.tangerine, fontSize: 26))
                        Button(action: onExit) {
                            Label("回到蟲巢", systemImage: "house.fill")
                        }
                        .buttonStyle(AdButtonStyle(color: Theme.sky))
                    }
                    .padding(.horizontal, 30)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.5)) { appeared = true }
        }
        .task {
            // DNA 數字一路往上跳
            let steps = 24
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(45))
                withAnimation(.snappy(duration: 0.1)) { shownDNA = result.dna * Double(i) / Double(steps) }
                if i % 3 == 0 { sound.play(.reward) }
            }
        }
    }

    private func ribbon(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(Theme.font(16))
            .foregroundStyle(.white)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Capsule().fill(color).overlay(Capsule().strokeBorder(.white, lineWidth: 2)))
            .phaseAnimator([1.0, 1.08]) { c, s in c.scaleEffect(s) } animation: { _ in .easeInOut(duration: 0.5) }
    }

    private func stat(_ title: String, _ value: String, _ sprite: String) -> some View {
        VStack(spacing: 2) {
            Image(sprite).resizable().frame(width: 30, height: 30)
            Text(value).font(Theme.font(20)).foregroundStyle(Theme.ink)
            Text(title).font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .adCard(.white, cornerRadius: 16)
    }
}
