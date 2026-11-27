import SwiftUI

/// 用 fullScreenCover 開啟的狩獵畫面。負責建立 HuntSession，以及「再吃一次」(Replay)。
struct HuntContainer: View {
    @Environment(GameStore.self) private var store
    @Environment(SoundManager.self) private var sound
    @Environment(\.dismiss) private var dismiss
    @State private var session: HuntSession?
    @State private var round = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session {
                HuntView(session: session, onReplay: startNewSession, onExit: { dismiss() })
                    .id(round)
            }
        }
        .onAppear { if session == nil { startNewSession() } }
    }

    private func startNewSession() {
        let new = HuntSession(config: store.huntConfig)
        new.sound = sound
        session = new
        round += 1
    }
}

struct HuntView: View {
    let session: HuntSession
    let onReplay: () -> Void
    let onExit: () -> Void

    @Environment(GameStore.self) private var store
    @Environment(GameSettings.self) private var settings
    @Environment(SoundManager.self) private var sound
    @State private var outcome: GameStore.RecordOutcome?

    var body: some View {
        ZStack {
            GeometryReader { geo in
                HuntArena(session: session)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { session.dragChanged($0.location) }
                            .onEnded { _ in session.dragEnded() }
                    )
                    .onAppear { session.setArena(geo.size) }
                    .onChange(of: geo.size) { _, size in session.setArena(size) }
            }
            .ignoresSafeArea()

            HuntHUD(session: session)

            BannerView(banner: session.banner)
                .allowsHitTesting(false)

            if session.phase == .countdown && settings.showDragHint {
                DragHint().allowsHitTesting(false)
            }

            if session.isPaused {
                PauseOverlay(
                    onResume: { session.isPaused = false },
                    onRestart: onReplay,
                    onGiveUp: { session.isPaused = false; session.giveUp() })
            }

            if let result = session.result {
                HuntResultView(result: result, outcome: outcome, onReplay: onReplay, onExit: onExit)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: session.result != nil)
        .statusBarHidden()
        .task { await session.run() }
        .onAppear { sound.setHuntMusic(form: session.formIndex, timeLeft: session.timeLeft) }
        .onChange(of: session.result != nil) { _, finished in
            guard finished, let result = session.result, outcome == nil else { return }
            outcome = store.record(result, playerName: settings.playerName)
            settings.showDragHint = false
        }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.6), trigger: session.eatTick) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.error, trigger: session.hurtTick) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.success, trigger: session.evolveTick) { _, _ in settings.hapticsEnabled }
    }
}

// MARK: - HUD

struct HuntHUD: View {
    let session: HuntSession

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Button { session.isPaused = true } label: { Image(systemName: "pause.fill") }
                    .buttonStyle(RoundButtonStyle(size: 42))
                    .disabled(session.phase == .finished)
                    .accessibilityLabel("暫停")

                HStack(spacing: 0) {
                    ForEach(0..<session.config.hearts, id: \.self) { i in
                        Image("red_heart").resizable().scaledToFit().frame(width: 28, height: 28)
                            .saturation(i < session.hearts ? 1 : 0)
                            .opacity(i < session.hearts ? 1 : 0.4)
                            .scaleEffect(i < session.hearts ? 1 : 0.8)
                    }
                }
                .animation(.spring(duration: 0.3), value: session.hearts)

                Spacer()

                timer
            }

            powerPanel

            HStack {
                buffs
                Spacer()
                if session.combo >= 3 {
                    OutlinedText("連吞 ×\(session.combo)", size: 24, color: Theme.tangerine)
                        .id(session.combo)
                        .transition(.scale(scale: 1.6).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.25), value: session.combo)
            .frame(height: 34)

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private var timer: some View {
        let low = session.timeLeft < 10
        return HStack(spacing: 4) {
            Image("stopwatch").resizable().frame(width: 26, height: 26)
            Text("\(Int(ceil(session.timeLeft)))")
                .font(Theme.font(22))
                .monospacedDigit()
                .foregroundStyle(low ? Theme.cherry : Theme.ink)
        }
        .padding(.leading, 6).padding(.trailing, 12).padding(.vertical, 4)
        .background(Capsule().fill(.white).overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2.5)))
        .scaleEffect(low && Int(session.timeLeft * 2) % 2 == 0 ? 1.1 : 1)
    }

    private var powerPanel: some View {
        HStack(spacing: 10) {
            SpriteImage(name: session.form.sprite)
                .frame(width: 46, height: 46)
                .id(session.formIndex)
                .transition(.scale.combined(with: .opacity))
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(session.form.name).font(Theme.font(15)).foregroundStyle(Theme.ink.opacity(0.75))
                    Text(session.power.short)
                        .font(Theme.font(26))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: session.power))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.ink.opacity(0.15))
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.lime, Theme.gold], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(8, geo.size.width * session.formProgress))
                    }
                }
                .frame(height: 10)
                if let next = session.nextForm {
                    Text("下一階：\(next.name)（\(next.threshold.short)）")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                } else {
                    Text("無盡吞噬中…").font(.system(size: 11, weight: .heavy, design: .rounded)).foregroundStyle(Theme.grape)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .adCard(.white.opacity(0.95), cornerRadius: 20)
        .animation(.snappy, value: session.power)
        .animation(.spring(duration: 0.4), value: session.formIndex)
    }

    private var buffs: some View {
        HStack(spacing: 6) {
            if session.magnetLeft > 0 { buffChip("magnet", session.magnetLeft) }
            if session.shieldLeft > 0 { buffChip("shield", session.shieldLeft) }
        }
    }

    private func buffChip(_ sprite: String, _ seconds: Double) -> some View {
        HStack(spacing: 3) {
            Image(sprite).resizable().frame(width: 22, height: 22)
            Text("\(Int(ceil(seconds)))").font(Theme.font(15)).monospacedDigit()
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(Capsule().fill(.white).overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2)))
    }
}

// MARK: - Banner

struct BannerView: View {
    let banner: HuntSession.Banner?

    var body: some View {
        ZStack {
            switch banner {
            case .countdown(let n):
                OutlinedText("\(n)", size: 120, color: .white, width: 5)
                    .id("c\(n)")
                    .transition(.scale(scale: 2).combined(with: .opacity))
            case .go:
                OutlinedText("開吃！", size: 80, color: Theme.gold, width: 5)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            case .evolve(let index):
                let form = Evolution.forms[index]
                ZStack {
                    SunburstBackdrop(size: 700)
                    VStack(spacing: 4) {
                        OutlinedText("進化！", size: 66, color: Theme.gold, width: 4)
                        SpriteImage(name: form.sprite).frame(width: 130, height: 130)
                            .shadow(color: .white, radius: 20)
                        OutlinedText(form.name, size: 38)
                    }
                }
                .transition(.scale(scale: 0.4).combined(with: .opacity))
            case .biome(let id):
                let biome = Biome.all[id]
                VStack(spacing: 6) {
                    OutlinedText("新地圖", size: 22, color: .white)
                    OutlinedText("\(biome.emoji) \(biome.name)", size: 40, color: Theme.lime, width: 3)
                }
                .padding(.vertical, 18).frame(maxWidth: .infinity)
                .background(Theme.ink.opacity(0.65))
                .transition(.move(edge: .leading).combined(with: .opacity))
            case .text(let s):
                OutlinedText(s, size: 44)
            case nil:
                EmptyView()
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.4), value: banner)
    }
}

/// 第一次狩獵時的操作提示。
struct DragHint: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 54))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 0, x: 0, y: 3)
                .phaseAnimator([-60.0, 60.0]) { c, x in c.offset(x: x) } animation: { _ in .easeInOut(duration: 0.8) }
            OutlinedText("按住畫面拖曳移動", size: 24)
            OutlinedText("吃掉綠色數字、躲開紅色數字！", size: 18, color: Theme.lime)
        }
        .padding(.top, 380)
    }
}

// MARK: - Pause

struct PauseOverlay: View {
    let onResume: () -> Void
    let onRestart: () -> Void
    let onGiveUp: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 16) {
                OutlinedText("暫停中", size: 40)
                Button("繼續吞噬", action: onResume).buttonStyle(AdButtonStyle(color: Theme.lime))
                Button("重新開始", action: onRestart).buttonStyle(AdButtonStyle(color: Theme.sky))
                Button("結束這場（照樣結算）", action: onGiveUp).buttonStyle(AdButtonStyle(color: Theme.cherry, fontSize: 18))
            }
            .padding(24)
            .adCard(Color(red: 0.98, green: 0.95, blue: 0.85), cornerRadius: 28)
            .padding(30)
        }
    }
}
