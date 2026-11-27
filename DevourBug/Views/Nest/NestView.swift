import SwiftUI

/// 首頁：蟲巢（放置＋合成）。從這裡出發去狩獵。
struct NestView: View {
    @Environment(GameStore.self) private var store
    @Environment(GameSettings.self) private var settings
    @Environment(SoundManager.self) private var sound

    enum Sheet: String, Identifiable {
        case shop, rebirth, achievements, leaderboard, settings
        var id: String { rawValue }
    }

    @State private var sheet: Sheet?
    @State private var showHunt = false
    @State private var rebirthResult: RebirthResult?
    @State private var buyTick = 0
    @State private var deniedTick = 0

    var body: some View {
        ZStack {
            NestBackground()

            VStack(spacing: 10) {
                topBar
                title
                NestBoard()
                    .padding(10)
                    .adCard(Color(red: 0.55, green: 0.36, blue: 0.22), cornerRadius: 24)
                eggRow
                Spacer(minLength: 0)
                EvolutionStrip()
                Spacer(minLength: 0)
                huntButton
                bottomBar
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)

            if let form = store.newSpecies {
                NewSpeciesOverlay(form: form) { store.newSpecies = nil }
                    .transition(.opacity.combined(with: .scale(scale: 1.2)))
                    .zIndex(5)
            }
        }
        .animation(.spring(duration: 0.4), value: store.newSpecies)
        .task {
            if DebugArgs.autoHunt {
                try? await Task.sleep(for: .milliseconds(600))
                showHunt = true
            }
        }
        .onChange(of: store.newSpecies) { _, form in
            if form != nil { sound.play(.newSpecies) }
        }
        .sensoryFeedback(.success, trigger: buyTick) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.error, trigger: deniedTick) { _, _ in settings.hapticsEnabled }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .shop: ShopView()
            case .rebirth:
                RebirthView { gained in
                    self.sheet = nil
                    rebirthResult = RebirthResult(wings: gained)
                }
            case .achievements: AchievementsView()
            case .leaderboard: LeaderboardView()
            case .settings: SettingsView()
            }
        }
        .fullScreenCover(isPresented: $showHunt, onDismiss: { sound.setNestMusic() }) {
            HuntContainer()
        }
        .fullScreenCover(item: $rebirthResult) { result in
            RebirthCeremony(wings: result.wings) { rebirthResult = nil }
        }
    }

    // MARK: 區塊

    private var topBar: some View {
        HStack(spacing: 8) {
            CurrencyPill(sprite: "dna", value: store.dna.short,
                         subtitle: "+\(NumberFormat.short(store.productionPerSecond, fraction: true))/秒")
                .animation(.snappy, value: store.dna.short)
            CurrencyPill(sprite: "butterfly", value: "\(store.wings)")
            Spacer()
            Button { sheet = .settings; sound.play(.button) } label: { Image(systemName: "gearshape.fill") }
                .buttonStyle(RoundButtonStyle())
                .accessibilityLabel("設定")
        }
        .padding(.top, 4)
    }

    private var title: some View {
        OutlinedText("吞噬吧！小蟲", size: 34, color: Theme.gold, width: 2.5)
            .phaseAnimator([0.0, 1.0]) { content, phase in
                content.rotationEffect(.degrees(phase * 2 - 1)).scaleEffect(1 + phase * 0.03)
            } animation: { _ in .easeInOut(duration: 1.1) }
    }

    private var eggRow: some View {
        HStack(spacing: 10) {
            Button {
                if store.buyEgg() {
                    sound.play(.buy)
                    buyTick += 1
                } else {
                    sound.play(.denied)
                    deniedTick += 1
                }
            } label: {
                HStack(spacing: 6) {
                    Image("egg").resizable().scaledToFit().frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: -2) {
                        Text("買 Lv\(store.eggLevel) 蟲卵").font(Theme.font(17))
                        HStack(spacing: 2) {
                            Image("dna").resizable().frame(width: 16, height: 16)
                            Text(store.eggPrice.short).font(Theme.font(15)).monospacedDigit()
                        }
                    }
                }
            }
            .buttonStyle(AdButtonStyle(color: store.dna >= store.eggPrice && store.hasEmptySlot ? Theme.tangerine : .gray, fontSize: 17))

            VStack(spacing: 6) {
                Button {
                    let merged = store.autoMerge()
                    sound.play(merged > 0 ? .merge(level: store.maxNestLevel) : .denied)
                } label: {
                    Label("自動合成", systemImage: "wand.and.stars").font(Theme.font(14))
                }
                .buttonStyle(AdButtonStyle(color: Theme.grape, fullWidth: true, fontSize: 14))

                freeEggBar
            }
            .frame(width: 130)
        }
    }

    private var freeEggBar: some View {
        HStack(spacing: 4) {
            Image("wrapped_gift").resizable().frame(width: 20, height: 20)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.black.opacity(0.25))
                    Capsule().fill(Theme.gold).frame(width: geo.size.width * store.freeEggProgress)
                }
            }
            .frame(height: 9)
        }
        .padding(.horizontal, 6)
        .accessibilityLabel("免費蟲卵進度")
    }

    private var huntButton: some View {
        let config = store.huntConfig
        let form = Evolution.forms[config.startForm]
        return Button {
            sound.play(.go)
            showHunt = true
        } label: {
            HStack(spacing: 10) {
                SpriteImage(name: form.sprite).frame(width: 48, height: 48)
                    .padding(4)
                    .background(Circle().fill(.white.opacity(0.35)))
                VStack(alignment: .leading, spacing: 0) {
                    Text("開始狩獵！").font(Theme.font(28))
                    Text("起始型態：\(form.name)・戰力 \(config.startPower.short)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .opacity(0.95)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right.2").font(.system(size: 22, weight: .black))
            }
        }
        .buttonStyle(AdButtonStyle(color: Theme.cherry))
        .phaseAnimator([1.0, 1.035]) { content, scale in
            content.scaleEffect(scale)
        } animation: { _ in .easeInOut(duration: 0.6) }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            barButton("強化", sprite: "shopping_cart", badge: hasAffordableUpgrade, sheet: .shop)
            barButton("羽化", sprite: "butterfly", badge: store.canRebirth, sheet: .rebirth)
            barButton("成就", sprite: "trophy", badge: false, sheet: .achievements)
            barButton("排行榜", sprite: "crown", badge: false, sheet: .leaderboard)
        }
        .padding(.vertical, 8)
        .adCard(.white, cornerRadius: 22)
    }

    private func barButton(_ title: String, sprite: String, badge: Bool, sheet: Sheet) -> some View {
        Button {
            sound.play(.button)
            self.sheet = sheet
        } label: {
            VStack(spacing: 2) {
                Image(sprite).resizable().scaledToFit().frame(width: 36, height: 36)
                    .overlay(alignment: .topTrailing) {
                        if badge {
                            Circle().fill(Theme.cherry).frame(width: 13, height: 13)
                                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                                .offset(x: 4, y: -2)
                        }
                    }
                Text(title).font(Theme.font(13)).foregroundStyle(Theme.ink)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var hasAffordableUpgrade: Bool {
        (UpgradeDef.dnaUpgrades + UpgradeDef.talents).contains { store.canBuy($0) }
    }
}

/// 羽化結果，用來開啟全螢幕的羽化動畫。
struct RebirthResult: Identifiable {
    let id = UUID()
    let wings: Int
}

/// 蟲巢背景：泥土色漸層加上葉子紋理。
struct NestBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.55, green: 0.85, blue: 0.45), Color(red: 0.20, green: 0.55, blue: 0.30)],
                           startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                var seed: UInt64 = 42
                func rnd() -> Double {
                    seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                    return Double(seed >> 33) / Double(1 << 31)
                }
                for _ in 0..<70 {
                    let p = CGPoint(x: rnd() * size.width, y: rnd() * size.height)
                    let r = 6 + rnd() * 18
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: r * 1.8, height: r)),
                             with: .color(.white.opacity(0.08)))
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// 合成出新的最高等級時跳出：「新物種！」
struct NewSpeciesOverlay: View {
    let form: BugForm
    let onClose: () -> Void
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            SunburstBackdrop(size: 600)
            VStack(spacing: 14) {
                OutlinedText("新物種！", size: 44, color: Theme.gold, width: 3)
                SpriteImage(name: form.sprite)
                    .frame(width: 170, height: 170)
                    .scaleEffect(appeared ? 1 : 0.2)
                    .rotationEffect(.degrees(appeared ? 0 : 40))
                OutlinedText("Lv\(form.id + 1)　\(form.name)", size: 30)
                Text("每秒產生 \(NumberFormat.short(GameStore.production(level: form.id + 1), fraction: true)) DNA")
                    .font(Theme.font(16)).foregroundStyle(.white.opacity(0.9))
                Text("點一下繼續").font(Theme.font(14)).foregroundStyle(.white.opacity(0.6)).padding(.top, 20)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onClose)
        .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.55)) { appeared = true } }
    }
}

/// 進化之路：16 個型態，狩獵中到達過的才會顯示，其他是剪影。
struct EvolutionStrip: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let best = max(store.stats.bestForm, max(store.stats.maxNestLevel, store.maxNestLevel) - 1)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("進化之路").font(Theme.font(16))
                Text("\(best + 1) / \(Evolution.forms.count)").font(Theme.font(14)).opacity(0.6)
                Spacer()
                if best + 1 < Evolution.forms.count {
                    Text("下一個：\(Evolution.forms[best + 1].name)・戰力 \(Evolution.forms[best + 1].threshold.short)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .opacity(0.7)
                }
            }
            .foregroundStyle(Theme.ink)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Evolution.forms) { form in
                            let reached = form.id <= best
                            SpriteImage(name: form.sprite)
                                .frame(width: 40, height: 40)
                                .brightness(reached ? 0 : -1)
                                .opacity(reached ? 1 : 0.35)
                                .padding(4)
                                .background(Circle().fill(form.id == best ? Theme.gold.opacity(0.6) : .clear))
                                .id(form.id)
                        }
                    }
                }
                .onAppear { proxy.scrollTo(max(0, best - 2), anchor: .leading) }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .adCard(.white.opacity(0.9), cornerRadius: 18)
    }
}
