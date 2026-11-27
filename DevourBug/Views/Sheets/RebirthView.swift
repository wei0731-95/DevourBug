import SwiftUI

/// 羽化（重生）：重置蟲巢與 DNA 強化，換取永久的蝶翼。
struct RebirthView: View {
    @Environment(GameStore.self) private var store
    @Environment(SoundManager.self) private var sound
    let onRebirth: (Int) -> Void
    @State private var confirming = false

    var body: some View {
        SheetScaffold(title: "羽化", sprite: "butterfly", color: Theme.grape) {
            VStack(spacing: 14) {
                Image("butterfly").resizable().scaledToFit().frame(width: 120, height: 120)
                    .phaseAnimator([0.0, 1.0]) { c, p in
                        c.scaleEffect(x: 1 - 0.25 * p, y: 1).offset(y: -6 * p)
                    } animation: { _ in .easeInOut(duration: 0.5) }

                Text("破繭而出，重新開始，變得更強！")
                    .font(Theme.font(18)).foregroundStyle(.white)

                VStack(alignment: .leading, spacing: 10) {
                    row("arrow.counterclockwise", "會重置", "DNA、蟲巢、DNA 強化")
                    row("lock.fill", "會保留", "蝶翼、天賦、成就、排行榜")
                    row("sparkles", "蝶翼加成", "每片蝶翼讓所有 DNA 收入 +10%（目前 \(store.lifetimeWings) 片）")
                    row("flag.checkered", "條件", "這一輪狩獵進化到「\(Evolution.forms[GameStore.rebirthForm].name)」")
                }
                .foregroundStyle(Theme.ink)
                .padding(16)
                .adCard(.white)

                HStack {
                    Text("這一輪最高型態").font(Theme.font(15))
                    Spacer()
                    Text(Evolution.forms[store.bestFormThisRun].name).font(Theme.font(17))
                }
                .foregroundStyle(Theme.ink)
                .padding(14).adCard(.white, cornerRadius: 16)

                VStack(spacing: 4) {
                    Text("現在羽化可以得到").font(Theme.font(16)).foregroundStyle(.white)
                    HStack {
                        Image("butterfly").resizable().frame(width: 40, height: 40)
                        OutlinedText("× \(store.pendingWings)", size: 40, color: Theme.gold, width: 3)
                    }
                    Text("（這一輪累積越多 DNA，蝶翼越多）").font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                }

                Button {
                    confirming = true
                } label: {
                    Label(store.canRebirth ? "羽化！" : "還不能羽化", systemImage: "sparkles")
                }
                .buttonStyle(AdButtonStyle(color: store.canRebirth ? Theme.gold : .gray, fontSize: 24))
                .disabled(!store.canRebirth)
            }
        }
        .alert("確定要羽化嗎？", isPresented: $confirming) {
            Button("羽化", role: .destructive) {
                let gained = store.pendingWings
                store.rebirth()
                sound.play(.rebirth)
                onRebirth(gained)
            }
            Button("再想想", role: .cancel) {}
        } message: {
            Text("蟲巢、DNA 與 DNA 強化會歸零，換來 \(store.pendingWings) 片蝶翼。")
        }
    }

    private func row(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.system(size: 16, weight: .bold)).frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(Theme.font(15))
                Text(detail).font(.system(size: 13, weight: .semibold, design: .rounded)).opacity(0.75)
            }
        }
    }
}

/// 羽化成功的全螢幕動畫（fullScreenCover）。
struct RebirthCeremony: View {
    let wings: Int
    let onClose: () -> Void
    @State private var stage = 0

    var body: some View {
        ZStack {
            RadialGradient(colors: [Theme.grape, .black], center: .center, startRadius: 10, endRadius: 500)
                .ignoresSafeArea()
            SunburstBackdrop(size: 700, color: .pink).opacity(stage >= 2 ? 1 : 0)
            VStack(spacing: 20) {
                ZStack {
                    Image("bug").resizable().scaledToFit()
                        .opacity(stage < 2 ? 1 : 0)
                        .scaleEffect(stage == 1 ? 0.6 : 1)
                        .rotationEffect(.degrees(stage == 1 ? 720 : 0))
                    Image("butterfly").resizable().scaledToFit()
                        .opacity(stage >= 2 ? 1 : 0)
                        .scaleEffect(stage >= 2 ? 1.1 : 0.2)
                }
                .frame(width: 200, height: 200)
                OutlinedText(stage >= 2 ? "羽化成功！" : "破繭中…", size: 44, color: Theme.gold, width: 3)
                if stage >= 2 {
                    OutlinedText("獲得 🦋 × \(wings)", size: 30)
                        .transition(.scale.combined(with: .opacity))
                    Text("所有 DNA 收入永久提升！").font(Theme.font(17)).foregroundStyle(.white)
                    Button("重新出發", action: onClose)
                        .buttonStyle(AdButtonStyle(color: Theme.lime))
                        .padding(.horizontal, 50)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .task {
            withAnimation(.easeIn(duration: 1.2)) { stage = 1 }
            try? await Task.sleep(for: .milliseconds(1300))
            withAnimation(.spring(duration: 0.7, bounce: 0.5)) { stage = 2 }
        }
    }
}
