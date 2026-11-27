import SwiftUI
import Observation

/// 一場狩獵開始前，由 GameStore 依照蟲巢、強化、天賦算出來的設定。
struct HuntConfig {
    var startForm: Int
    var startPower: Double
    var duration: Double
    var hearts: Int
    var speed: Double
    var eatRate: Double
    var reach: Double
    var dnaMultiplier: Double
    var luck: Double
    var invincible = false
}

/// 場上的一隻生物（或一個物品）。
struct Critter: Identifiable {
    let id: Int
    let sprite: String
    var power: Double
    var pos: CGPoint
    var vel: CGVector
    var turnIn: Double
    var hunter: Bool
    var age: Double = 0
    var facingRight = false
}

struct PowerUp: Identifiable {
    enum Kind: CaseIterable {
        case double, magnet, clock, shield
        var sprite: String {
            switch self {
            case .double: "gem_stone"
            case .magnet: "magnet"
            case .clock: "stopwatch"
            case .shield: "shield"
            }
        }
        var label: String {
            switch self {
            case .double: "×2"
            case .magnet: "吸吸"
            case .clock: "+5秒"
            case .shield: "無敵"
            }
        }
    }
    let id: Int
    let kind: Kind
    let pos: CGPoint
    var age: Double = 0
    static let life = 9.0
}

struct Particle {
    var pos: CGPoint
    var vel: CGVector
    var life: Double
    let maxLife: Double
    let color: Color
    let size: CGFloat
}

struct Floater: Identifiable {
    let id: Int
    let text: String
    var pos: CGPoint
    var age: Double = 0
    let color: Color
    let size: CGFloat
}

/// 一場「吞噬狩獵」的完整狀態與規則。
///
/// - 會影響 HUD 的數值（戰力、愛心、時間、連吞）是可觀察的。
/// - 每一幀都會變動的場上物件（生物、粒子、飄字）標成 `@ObservationIgnored`，
///   交給 `TimelineView` + `Canvas` 每一幀直接讀取繪製，避免 SwiftUI 每秒重算 60 次整個畫面。
@Observable
final class HuntSession {
    enum Phase: Equatable { case countdown, playing, evolving, finished }

    enum Banner: Equatable {
        case countdown(Int)
        case go
        case evolve(Int)
        case biome(Int)
        case text(String)
    }

    let config: HuntConfig
    /// HUD 佔掉的上方高度，生物與玩家不會跑進去。
    static let topInset: Double = 215

    private(set) var phase: Phase = .countdown
    private(set) var power: Double
    private(set) var formIndex: Int
    private(set) var hearts: Int
    private(set) var timeLeft: Double
    private(set) var combo = 0
    private(set) var bestCombo = 0
    private(set) var eatenCount = 0
    private(set) var evolutions = 0
    private(set) var magnetLeft = 0.0
    private(set) var shieldLeft = 0.0
    private(set) var banner: Banner?
    private(set) var result: HuntResult?
    var isPaused = false

    /// 觸發觸覺回饋用的計數器。
    private(set) var eatTick = 0
    private(set) var hurtTick = 0
    private(set) var evolveTick = 0

    // MARK: 每幀變動、不觀察的場上狀態
    @ObservationIgnored var arena: CGSize = CGSize(width: 390, height: 800)
    @ObservationIgnored private(set) var critters: [Critter] = []
    @ObservationIgnored private(set) var powerUps: [PowerUp] = []
    @ObservationIgnored private(set) var particles: [Particle] = []
    @ObservationIgnored private(set) var floaters: [Floater] = []
    @ObservationIgnored private(set) var playerPos: CGPoint = .zero
    @ObservationIgnored private(set) var facingRight = false
    @ObservationIgnored private(set) var invulnerable = 0.0
    @ObservationIgnored private(set) var shake = 0.0
    @ObservationIgnored private(set) var flash = 0.0
    @ObservationIgnored private(set) var isMoving = false
    /// 畫面縮放：半徑 = scale × √戰力。進化時會平滑縮小，造成「鏡頭拉遠」的效果。
    @ObservationIgnored private(set) var scale: Double = 1
    @ObservationIgnored private(set) var elapsed = 0.0

    @ObservationIgnored weak var sound: SoundManager?
    @ObservationIgnored private var target: CGPoint = .zero
    @ObservationIgnored private var dragAnchor: (touch: CGPoint, player: CGPoint)?
    @ObservationIgnored private var nextID = 0
    @ObservationIgnored private var spawnTimer = 0.0
    @ObservationIgnored private var powerUpTimer = 8.0
    @ObservationIgnored private var comboTimer = 0.0
    @ObservationIgnored private var phaseTimer = 3.0
    @ObservationIgnored private var bannerTimer = 0.0
    @ObservationIgnored private var pendingBiomeBanner: Int?
    @ObservationIgnored private var lastCountdown = 4
    @ObservationIgnored private var tookDamage = false
    @ObservationIgnored private var eatenSprites: Set<String> = []
    @ObservationIgnored private var started = false

    init(config: HuntConfig) {
        self.config = config
        power = config.startPower
        formIndex = config.startForm
        hearts = config.hearts
        timeLeft = config.duration
    }

    // MARK: 衍生數值

    var form: BugForm { Evolution.forms[formIndex] }
    var biome: Biome { Biome.forForm(formIndex) }
    var nextForm: BugForm? { formIndex + 1 < Evolution.forms.count ? Evolution.forms[formIndex + 1] : nil }
    var formProgress: Double { Evolution.progress(power: power, form: formIndex) }
    var comboMultiplier: Double { 1 + Double(min(combo, 40)) * 0.02 }
    var playerRadius: CGFloat { radius(for: power) }

    func radius(for power: Double) -> CGFloat { CGFloat(scale * sqrt(power)) }

    /// 依目前型態成長進度決定的「目標」玩家半徑：每個型態從 24 長到 46。
    private var targetPlayerRadius: Double { 24 + 22 * formProgress }

    // MARK: 開始

    func setArena(_ size: CGSize) {
        arena = size
        guard !started, size.width > 0 else { return }
        started = true
        playerPos = CGPoint(x: size.width / 2, y: size.height * 0.55)
        target = playerPos
        scale = targetPlayerRadius / sqrt(power)
        for _ in 0..<18 { spawnCritter(inside: true) }
    }

    // MARK: 操作（拖曳移動）

    func dragChanged(_ location: CGPoint) {
        guard phase == .playing || phase == .countdown else { return }
        if dragAnchor == nil { dragAnchor = (location, playerPos) }
        guard let anchor = dragAnchor else { return }
        // 相對拖曳：手指不必壓在蟲身上，也不會擋住牠
        target = CGPoint(x: anchor.player.x + (location.x - anchor.touch.x) * 1.35,
                         y: anchor.player.y + (location.y - anchor.touch.y) * 1.35)
        target = clampToArena(target)
    }

    /// 讓玩家整隻留在畫面內，頭上的數字也不會被 HUD 擋住。
    private func clampToArena(_ point: CGPoint) -> CGPoint {
        let r = Double(playerRadius)
        return CGPoint(x: min(max(point.x, r * 0.8), arena.width - r * 0.8),
                       y: min(max(point.y, Self.topInset + r * 0.5), arena.height - r * 0.8))
    }

    func dragEnded() {
        dragAnchor = nil
        target = playerPos
    }

    // MARK: 主迴圈（Task.sleep 約 60 fps）

    func run() async {
        let clock = ContinuousClock()
        var last = clock.now
        while !Task.isCancelled && phase != .finished {
            try? await Task.sleep(for: .milliseconds(16))
            let now = clock.now
            let delta = now - last
            last = now
            let dt = min(0.05, Double(delta.components.seconds) + Double(delta.components.attoseconds) / 1e18)
            if !isPaused { tick(dt * DebugArgs.timeScale) }
        }
    }

    func tick(_ dt: Double) {
        guard started else { return }
        elapsed += dt
        updateEffects(dt)

        switch phase {
        case .countdown:
            phaseTimer -= dt
            let n = Int(ceil(phaseTimer))
            if n != lastCountdown && n > 0 {
                lastCountdown = n
                showBanner(.countdown(n), duration: 0.9)
                sound?.play(.countdown)
            }
            movePlayer(dt)
            if phaseTimer <= 0 {
                phase = .playing
                showBanner(.go, duration: 0.8)
                sound?.play(.go)
            }
        case .playing:
            timeLeft -= dt
            if timeLeft <= 0 {
                timeLeft = 0
                finish(.timeUp)
                return
            }
            if DebugArgs.autoplay { autopilot() }
            movePlayer(dt)
            updateCritters(dt)
            updatePowerUps(dt)
            checkCollisions()
            spawn(dt)
            comboTimer -= dt
            if comboTimer <= 0 && combo > 0 { combo = 0 }
            magnetLeft = max(0, magnetLeft - dt)
            shieldLeft = max(0, shieldLeft - dt)
            invulnerable = max(0, invulnerable - dt)
            sound?.setHuntMusic(form: formIndex, timeLeft: timeLeft)
        case .evolving:
            phaseTimer -= dt
            if phaseTimer <= 0 {
                phase = .playing
                if let biome = pendingBiomeBanner {
                    pendingBiomeBanner = nil
                    showBanner(.biome(biome), duration: 1.6)
                    sound?.play(.newBiome)
                }
            }
        case .finished:
            break
        }

        // 縮放平滑跟隨，進化時就會看到整個世界「拉遠」
        let targetScale = targetPlayerRadius / sqrt(power)
        scale += (targetScale - scale) * min(1, dt * (phase == .evolving ? 2.5 : 5))

        if bannerTimer > 0 {
            bannerTimer -= dt
            if bannerTimer <= 0 { banner = nil }
        }
    }

    private func movePlayer(_ dt: Double) {
        let dx = target.x - playerPos.x
        let dy = target.y - playerPos.y
        let distance = hypot(dx, dy)
        let step = config.speed * dt
        isMoving = distance > 2
        if distance <= step {
            playerPos = target
        } else {
            playerPos.x += dx / distance * step
            playerPos.y += dy / distance * step
        }
        if abs(dx) > 3 { facingRight = dx > 0 }
    }

    private func updateCritters(_ dt: Double) {
        let pr = Double(playerRadius)
        for index in critters.indices {
            var c = critters[index]
            c.age += dt
            c.turnIn -= dt
            let toPlayer = CGVector(dx: playerPos.x - c.pos.x, dy: playerPos.y - c.pos.y)
            let distance = max(1, hypot(toPlayer.dx, toPlayer.dy))
            let isEdible = c.power <= power
            let baseSpeed = hypot(c.vel.dx, c.vel.dy)

            if !isEdible && c.hunter && distance < 220 && shieldLeft <= 0 && elapsed > 6 {
                // 比你大的掠食者會追你
                let speed = config.speed * 0.36
                c.vel = CGVector(dx: toPlayer.dx / distance * speed, dy: toPlayer.dy / distance * speed)
            } else if isEdible && magnetLeft > 0 && distance < 220 + pr {
                let speed = 260.0
                c.vel = CGVector(dx: toPlayer.dx / distance * speed, dy: toPlayer.dy / distance * speed)
            } else if isEdible && distance < 110 + pr {
                // 小獵物會逃，但跑得比你慢
                let speed = max(baseSpeed, config.speed * 0.35)
                c.vel = CGVector(dx: -toPlayer.dx / distance * speed, dy: -toPlayer.dy / distance * speed)
            } else if c.turnIn <= 0 {
                c.turnIn = Double.random(in: 1.2...3)
                let angle = Double.random(in: 0..<(2 * .pi))
                let speed = Double.random(in: 30...75)
                c.vel = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
            }

            c.pos.x += c.vel.dx * dt
            c.pos.y += c.vel.dy * dt
            // 留在場內
            let r = Double(radius(for: c.power))
            let margin = c.age < 2 ? 200.0 : 0
            if c.pos.x < r - margin && c.vel.dx < 0 { c.vel.dx = abs(c.vel.dx) }
            if c.pos.x > arena.width - r + margin && c.vel.dx > 0 { c.vel.dx = -abs(c.vel.dx) }
            if c.pos.y < Self.topInset + r * 0.5 - margin && c.vel.dy < 0 { c.vel.dy = abs(c.vel.dy) }
            if c.pos.y > arena.height - r + margin && c.vel.dy > 0 { c.vel.dy = -abs(c.vel.dy) }
            // 進場之後就不能再逃出畫面（被逼到牆角就跑不掉了）
            if c.age > 2.5 {
                c.pos.x = min(max(c.pos.x, r * 0.6), arena.width - r * 0.6)
                c.pos.y = min(max(c.pos.y, Self.topInset + r * 0.6), arena.height - r * 0.6)
            }
            if abs(c.vel.dx) > 4 { c.facingRight = c.vel.dx > 0 }
            critters[index] = c
        }
        // 太小（看不見）的就移除，讓新的獵物補上
        critters.removeAll { radius(for: $0.power) < 5 }
    }

    private func updatePowerUps(_ dt: Double) {
        for index in powerUps.indices { powerUps[index].age += dt }
        powerUps.removeAll { $0.age > PowerUp.life }
        powerUpTimer -= dt * config.luck
        if powerUpTimer <= 0 {
            powerUpTimer = Double.random(in: 8...13)
            let kind: PowerUp.Kind = [.double, .magnet, .magnet, .clock, .clock, .shield].randomElement()!
            let pos = CGPoint(x: Double.random(in: 50...(arena.width - 50)),
                              y: Double.random(in: (Self.topInset + 40)...(arena.height - 80)))
            nextID += 1
            powerUps.append(PowerUp(id: nextID, kind: kind, pos: pos))
            sound?.play(.powerUpSpawn)
        }
    }

    private func updateEffects(_ dt: Double) {
        for index in particles.indices {
            particles[index].life -= dt
            particles[index].pos.x += particles[index].vel.dx * dt
            particles[index].pos.y += particles[index].vel.dy * dt
            particles[index].vel.dx *= 0.93
            particles[index].vel.dy = particles[index].vel.dy * 0.93 + 120 * dt
        }
        particles.removeAll { $0.life <= 0 }
        for index in floaters.indices {
            floaters[index].age += dt
            floaters[index].pos.y -= 55 * dt
        }
        floaters.removeAll { $0.age > 1.0 }
        shake = max(0, shake - dt)
        flash = max(0, flash - dt * 2)
    }

    /// 除錯用自動駕駛：朝「又大又近」的獵物前進，避開附近的掠食者。
    private func autopilot() {
        var best: (score: Double, point: CGPoint)?
        let visible = CGRect(x: 0, y: Self.topInset, width: arena.width, height: arena.height - Self.topInset)
        for c in critters where c.power <= power && visible.contains(c.pos) {
            let d = max(20, hypot(c.pos.x - playerPos.x, c.pos.y - playerPos.y))
            let score = sqrt(c.power) / d
            if best == nil || score > best!.score { best = (score, c.pos) }
        }
        var goal = best?.point ?? CGPoint(x: arena.width / 2, y: arena.height / 2)
        for c in critters where c.power > power {
            let dx = playerPos.x - c.pos.x, dy = playerPos.y - c.pos.y
            let d = max(1, hypot(dx, dy))
            let danger = Double(radius(for: c.power) + playerRadius) + (c.hunter ? 80 : 25)
            if d < danger {
                goal.x += dx / d * 120
                goal.y += dy / d * 120
            }
        }
        target = clampToArena(goal)
    }

    // MARK: 碰撞：吃掉 or 受傷

    private func checkCollisions() {
        let pr = Double(playerRadius)
        var eatenIDs: [Int] = []
        for c in critters {
            let r = Double(radius(for: c.power))
            let distance = hypot(c.pos.x - playerPos.x, c.pos.y - playerPos.y)
            if c.power <= power {
                if distance < (pr + r) * 0.9 * config.reach {
                    eatenIDs.append(c.id)
                    eat(c)
                }
            } else if distance < (pr + r) * 0.55 {
                if hurt(by: c), let i = critters.firstIndex(where: { $0.id == c.id }) {
                    // 咬完一口就吃飽了，不再追你
                    critters[i].hunter = false
                    let dx = c.pos.x - playerPos.x, dy = c.pos.y - playerPos.y
                    let d = max(1, hypot(dx, dy))
                    critters[i].vel = CGVector(dx: dx / d * 90, dy: dy / d * 90)
                    critters[i].turnIn = 3
                }
            }
        }
        if !eatenIDs.isEmpty { critters.removeAll { eatenIDs.contains($0.id) } }

        for p in powerUps where hypot(p.pos.x - playerPos.x, p.pos.y - playerPos.y) < pr + 26 {
            collect(p)
        }
    }

    private func eat(_ c: Critter) {
        let gain = c.power * config.eatRate
        let previousForm = formIndex
        power += gain
        combo += 1
        bestCombo = max(bestCombo, combo)
        comboTimer = 1.5
        eatenCount += 1
        eatTick += 1
        eatenSprites.insert(c.sprite)

        let big = c.power > power * 0.35
        addFloater("+\(NumberFormat.short(gain, fraction: true))", at: c.pos, color: big ? .yellow : .white, size: big ? 30 : 22)
        if combo > 1 && combo % 5 == 0 {
            addFloater("連吞 ×\(combo)！", at: CGPoint(x: playerPos.x, y: playerPos.y - 70), color: .orange, size: 30)
        }
        burst(at: c.pos, color: biome.isDark ? .cyan : .orange, count: big ? 16 : 9, speed: big ? 260 : 170)
        sound?.play(.eat(combo: combo, big: big))

        let newForm = min(Evolution.forms.count - 1, Evolution.formIndex(for: power))
        if newForm > previousForm { evolve(to: newForm, from: previousForm) }
    }

    private func evolve(to newForm: Int, from oldForm: Int) {
        formIndex = newForm
        evolutions += newForm - oldForm
        evolveTick += 1
        phase = .evolving
        phaseTimer = 1.1
        flash = 1
        showBanner(.evolve(newForm), duration: 1.1)
        if Biome.forForm(newForm).id != Biome.forForm(oldForm).id { pendingBiomeBanner = Biome.forForm(newForm).id }
        burst(at: playerPos, color: .yellow, count: 40, speed: 380)
        burst(at: playerPos, color: .white, count: 20, speed: 220)
        sound?.play(.evolve)
    }

    @discardableResult
    private func hurt(by c: Critter) -> Bool {
        guard invulnerable <= 0, shieldLeft <= 0, !config.invincible else { return false }
        hearts -= 1
        tookDamage = true
        hurtTick += 1
        invulnerable = 2.0
        shake = 0.35
        combo = 0
        addFloater("好痛！", at: CGPoint(x: playerPos.x, y: playerPos.y - 50), color: .red, size: 28)
        burst(at: playerPos, color: .red, count: 14, speed: 220)
        sound?.play(.hurt)
        // 被撞開
        let dx = playerPos.x - c.pos.x, dy = playerPos.y - c.pos.y
        let d = max(1, hypot(dx, dy))
        playerPos = clampToArena(CGPoint(x: playerPos.x + dx / d * 70, y: playerPos.y + dy / d * 70))
        target = playerPos
        dragAnchor = nil
        if hearts <= 0 { finish(.eaten) }
        return true
    }

    private func collect(_ p: PowerUp) {
        powerUps.removeAll { $0.id == p.id }
        switch p.kind {
        case .double:
            let previousForm = formIndex
            power *= 2
            addFloater("戰力 ×2！", at: CGPoint(x: playerPos.x, y: playerPos.y - 60), color: .green, size: 34)
            let newForm = min(Evolution.forms.count - 1, Evolution.formIndex(for: power))
            if newForm > previousForm { evolve(to: newForm, from: previousForm) }
        case .magnet:
            magnetLeft = 6
            addFloater("🧲 吸吸吸！", at: CGPoint(x: playerPos.x, y: playerPos.y - 60), color: .cyan, size: 28)
        case .clock:
            timeLeft += 5
            addFloater("⏱ +5 秒", at: CGPoint(x: playerPos.x, y: playerPos.y - 60), color: .white, size: 28)
        case .shield:
            shieldLeft = 6
            addFloater("🛡 無敵！", at: CGPoint(x: playerPos.x, y: playerPos.y - 60), color: .yellow, size: 28)
        }
        burst(at: p.pos, color: .green, count: 18, speed: 240)
        sound?.play(.powerUp)
    }

    // MARK: 生成

    private var targetCount: Int { 20 + min(6, formIndex / 2) }

    private func spawn(_ dt: Double) {
        spawnTimer -= dt
        if critters.count < targetCount && spawnTimer <= 0 {
            spawnTimer = 0.15
            spawnCritter(inside: false)
        }
    }

    private func spawnCritter(inside: Bool) {
        let biome = self.biome
        // 掠食者數量有上限，開場前幾秒也不出現，讓玩家先吃個痛快
        let threats = critters.filter { $0.power > power }.count
        let maxThreats = elapsed < 4 || inside ? 0 : min(4, 2 + formIndex / 4)
        let edible = threats >= maxThreats || Double.random(in: 0...1) < 0.8
        let ratio: Double
        let sprite: String
        if edible {
            let lo = log(0.08), hi = log(0.8)
            let t = Double.random(in: 0...1)
            ratio = exp(lo + (hi - lo) * t)
            let usable = biome.prey.count - 1
            sprite = biome.prey[min(usable - 1, Int(t * Double(usable)))]
        } else {
            ratio = exp(Double.random(in: log(1.3)...log(3.2)))
            let next = Biome.all.indices.contains(biome.id + 1) ? Biome.all[biome.id + 1] : nil
            if let next, ratio > 2.6 {
                sprite = next.prey[Int.random(in: 0...1)]   // 預告下一張地圖的生物
            } else {
                sprite = biome.prey[biome.prey.count - 1]
            }
        }
        let p = power * ratio
        let r = Double(radius(for: p))
        var pos: CGPoint
        var attempts = 0
        repeat {
            attempts += 1
            if inside {
                pos = CGPoint(x: Double.random(in: 30...(arena.width - 30)), y: Double.random(in: Self.topInset...(arena.height - 40)))
            } else {
                switch Int.random(in: 0..<4) {
                case 0: pos = CGPoint(x: -r, y: Double.random(in: Self.topInset...arena.height))
                case 1: pos = CGPoint(x: arena.width + r, y: Double.random(in: Self.topInset...arena.height))
                case 2: pos = CGPoint(x: Double.random(in: 0...arena.width), y: arena.height + r)
                default: pos = CGPoint(x: Double.random(in: 0...arena.width), y: Self.topInset - 60 - r)
                }
            }
        } while hypot(pos.x - playerPos.x, pos.y - playerPos.y) < 150 + r && attempts < 10

        let toCenter = CGVector(dx: arena.width / 2 - pos.x, dy: arena.height / 2 - pos.y)
        let d = max(1, hypot(toCenter.dx, toCenter.dy))
        let speed = Double.random(in: 35...80)
        let jitter = Double.random(in: -0.6...0.6)
        let angle = atan2(toCenter.dy / d, toCenter.dx / d) + jitter
        nextID += 1
        critters.append(Critter(id: nextID, sprite: sprite, power: p, pos: pos,
                                vel: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                                turnIn: Double.random(in: 1.5...3.5),
                                hunter: !edible && Double.random(in: 0...1) < 0.3,
                                age: inside ? 1 : 0))
    }

    // MARK: 特效

    private func burst(at point: CGPoint, color: Color, count: Int, speed: Double) {
        guard particles.count < 400 else { return }
        for _ in 0..<count {
            let angle = Double.random(in: 0..<(2 * .pi))
            let v = Double.random(in: speed * 0.4...speed)
            let life = Double.random(in: 0.35...0.8)
            particles.append(Particle(pos: point, vel: CGVector(dx: cos(angle) * v, dy: sin(angle) * v - 60),
                                      life: life, maxLife: life, color: color, size: CGFloat.random(in: 3...7)))
        }
    }

    private func addFloater(_ text: String, at point: CGPoint, color: Color, size: CGFloat) {
        nextID += 1
        floaters.append(Floater(id: nextID, text: text, pos: point, color: color, size: size))
        if floaters.count > 14 { floaters.removeFirst() }
    }

    private func showBanner(_ banner: Banner, duration: Double) {
        self.banner = banner
        bannerTimer = duration
    }

    // MARK: 結束

    private func finish(_ ending: HuntResult.Ending) {
        guard phase != .finished else { return }
        phase = .finished
        banner = nil
        let grown = max(0, power - config.startPower)
        let dna = (grown * 0.15 + Double(eatenCount) * 2) * config.dnaMultiplier * (1 + Double(min(bestCombo, 40)) * 0.02)
        result = HuntResult(ending: ending, startPower: config.startPower, finalPower: power, form: formIndex,
                            eaten: eatenCount, bestCombo: bestCombo, evolutions: evolutions,
                            flawless: !tookDamage, eatenSprites: eatenSprites, dna: dna.rounded(.down))
        sound?.play(ending == .timeUp ? .timeUp : .gameOver)
    }

    /// 暫停選單裡「放棄這場」。
    func giveUp() { finish(.timeUp) }
}
