import Foundation
import Observation

/// 一場狩獵的紀錄（排行榜的一筆）。
struct HuntRecord: Codable, Identifiable, Hashable {
    var id = UUID()
    let name: String
    let power: Double
    let form: Int
    let eaten: Int
    let dna: Double
    let date: Date
}

/// 一場狩獵結束後交給 GameStore 的結果。
struct HuntResult {
    enum Ending { case timeUp, eaten }
    let ending: Ending
    let startPower: Double
    let finalPower: Double
    let form: Int
    let eaten: Int
    let bestCombo: Int
    let evolutions: Int
    let flawless: Bool
    let eatenSprites: Set<String>
    let dna: Double
}

/// 跨場次的統計。
struct Stats: Codable {
    var hunts = 0
    var eaten = 0
    var bestCombo = 0
    var bestPower = 0.0
    var bestForm = 0
    var merges = 0
    var maxNestLevel = 0
    var rebirths = 0
    var eatenSprites: Set<String> = []
    var flawless = false
    var playSeconds = 0.0
}

/// 整個遊戲的長期狀態：DNA、蟲巢、強化、成就、排行榜。
/// 是 App 最核心的 @Observable 物件，從 App 層透過 environment 分享給每個畫面。
@Observable
final class GameStore {
    // MARK: 存檔資料
    private(set) var dna: Double = 0
    /// 這一輪（羽化之前）累積獲得的 DNA，決定羽化能拿幾片蝶翼。
    private(set) var runDNA: Double = 0
    private(set) var totalDNA: Double = 0
    private(set) var wings = 0
    private(set) var lifetimeWings = 0
    /// 蟲巢格子，0 代表空格，其他數字是蟲的等級。
    private(set) var nest: [Int] = []
    private(set) var eggsBought: [Int: Int] = [:]
    private(set) var levels: [String: Int] = [:]
    private(set) var achievements: Set<String> = []
    private(set) var stats = Stats()
    private(set) var records: [HuntRecord] = []
    private(set) var bestFormThisRun = 0
    private(set) var freeEggProgress = 0.0

    // MARK: 畫面用的暫時狀態
    struct MergeEvent: Equatable { let slot: Int; let level: Int; let id = UUID() }
    var lastMerge: MergeEvent?
    var newSpecies: BugForm?
    var achievementQueue: [Achievement] = []
    struct OfflineReward: Identifiable { let id = UUID(); let seconds: Double; let amount: Double }
    var offlineReward: OfflineReward?
    var spawnedSlot: (slot: Int, id: UUID)?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey = "devourbug.save.v1"
    @ObservationIgnored private var lastActive = Date()
    @ObservationIgnored private var saveTimer = 0.0
    /// App 在背景時不跑迴圈，回到前景再用離線收益一次補上。
    @ObservationIgnored private var isActive = false

    static let maxLevel = 15
    static let baseSlots = 12

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
        if nest.isEmpty { nest = Self.freshNest(slots: slotCount) }
        if DebugArgs.startDNA > 0 { dna = max(dna, DebugArgs.startDNA) }
        if DebugArgs.startWings > 0 { wings = max(wings, DebugArgs.startWings); lifetimeWings = max(lifetimeWings, wings) }
        if DebugArgs.nestLevel > 0 { nest[0] = DebugArgs.nestLevel }
        if DebugArgs.demoNest { nest = [9, 8, 8, 7, 6, 6, 5, 4, 3, 3, 2, 1] + Array(repeating: 0, count: max(0, slotCount - 12)) }
        normalizeNest()
    }

    private static func freshNest(slots: Int) -> [Int] {
        var nest = Array(repeating: 0, count: slots)
        nest[5] = 1
        nest[6] = 1
        return nest
    }

    // MARK: 數值

    func level(_ upgrade: UpgradeDef) -> Int { levels[upgrade.id, default: 0] }

    var slotCount: Int { Self.baseSlots + 4 * level(.expand) }
    var maxNestLevel: Int { nest.max() ?? 0 }

    /// 成就與蝶翼帶來的全體 DNA 倍率。
    var globalMultiplier: Double {
        (1 + 0.1 * Double(lifetimeWings)) * (1 + Achievement.bonus * Double(achievements.count))
    }

    static func production(level: Int) -> Double { level > 0 ? 0.3 * pow(3, Double(level - 1)) : 0 }

    var productionPerSecond: Double {
        nest.reduce(0) { $0 + Self.production(level: $1) } * globalMultiplier * (1 + 0.3 * Double(level(.pheromone)))
    }

    /// 商店能買的蟲卵等級：比蟲巢最高等級低 2 級。
    var eggLevel: Int { max(1, min(Self.maxLevel - 2, maxNestLevel - 2)) }
    var eggPrice: Double { 8 * pow(2.6, Double(eggLevel - 1)) * pow(1.12, Double(eggsBought[eggLevel, default: 0])) }
    var freeEggInterval: Double { max(8, 20 - 3 * Double(level(.hatchery))) }
    var freeEggLevel: Int { max(1, maxNestLevel - 3) }
    var hasEmptySlot: Bool { nest.contains(0) }

    var offlineRate: Double { 0.5 + 0.25 * Double(level(.hibernate)) }
    var offlineCap: Double { (2 + 2 * Double(level(.hibernate))) * 3600 }

    // MARK: 狩獵設定

    var huntConfig: HuntConfig {
        var form = min(Evolution.forms.count - 2, max(0, maxNestLevel - 1) + level(.memory))
        if DebugArgs.startForm > 0 { form = min(Evolution.forms.count - 1, DebugArgs.startForm) }
        let power = max(10, Evolution.forms[form].threshold) * pow(1.5, Double(level(.strong)))
        return HuntConfig(
            startForm: Evolution.formIndex(for: power),
            startPower: power,
            duration: DebugArgs.huntDuration > 0 ? DebugArgs.huntDuration : 50 + 5 * Double(level(.time)),
            hearts: 3 + level(.shell),
            speed: 330 * (1 + 0.1 * Double(level(.legs))),
            eatRate: 0.16 * (1 + 0.08 * Double(level(.jaws))),
            reach: 1 + 0.12 * Double(level(.antenna)),
            dnaMultiplier: globalMultiplier * pow(1.5, Double(level(.greedy))),
            luck: 1 + 0.3 * Double(level(.luck)),
            invincible: DebugArgs.invincible)
    }

    // MARK: 羽化

    static let rebirthForm = 6
    var canRebirth: Bool { bestFormThisRun >= Self.rebirthForm && pendingWings > 0 }
    var pendingWings: Int { Int(floor(sqrt(runDNA / 2_000))) }

    func rebirth() {
        let gained = pendingWings
        guard gained > 0 else { return }
        wings += gained
        lifetimeWings += gained
        stats.rebirths += 1
        dna = 0
        runDNA = 0
        bestFormThisRun = 0
        eggsBought = [:]
        for upgrade in UpgradeDef.dnaUpgrades { levels[upgrade.id] = nil }
        nest = Self.freshNest(slots: slotCount)
        freeEggProgress = 0
        checkAchievements()
        save()
    }

    // MARK: 主迴圈（Task.sleep）

    /// 蟲巢的放置收益：每 0.2 秒結算一次，並處理免費蟲卵與自動存檔。
    func run() async {
        let clock = ContinuousClock()
        var last = clock.now
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(200))
            let now = clock.now
            let elapsed = now - last
            last = now
            let dt = min(1, Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18)
            tick(dt * DebugArgs.timeScale)
        }
    }

    func tick(_ dt: Double) {
        guard isActive else { return }
        earn(productionPerSecond * dt)
        stats.playSeconds += dt
        if hasEmptySlot {
            freeEggProgress += dt / freeEggInterval
            if freeEggProgress >= 1 {
                freeEggProgress = 0
                place(level: freeEggLevel)
            }
        }
        saveTimer += dt
        if saveTimer > 10 { saveTimer = 0; save() }
        lastActive = .now
    }

    private func earn(_ amount: Double) {
        guard amount > 0 else { return }
        dna += amount
        runDNA += amount
        totalDNA += amount
    }

    // MARK: 蟲巢操作

    @discardableResult
    func buyEgg() -> Bool {
        guard hasEmptySlot, dna >= eggPrice else { return false }
        dna -= eggPrice
        let level = eggLevel
        eggsBought[level, default: 0] += 1
        place(level: level)
        return true
    }

    private func place(level: Int) {
        guard let index = nest.firstIndex(of: 0) else { return }
        nest[index] = level
        spawnedSlot = (index, UUID())
    }

    enum MoveResult { case none, moved, swapped, merged(Int) }

    /// 把 from 格的蟲拖到 to 格：空格→移動、同等級→合成、不同等級→交換。
    @discardableResult
    func move(from: Int, to: Int) -> MoveResult {
        guard from != to, nest.indices.contains(from), nest.indices.contains(to), nest[from] > 0 else { return .none }
        let a = nest[from], b = nest[to]
        if b == 0 {
            nest[to] = a; nest[from] = 0
            return .moved
        }
        if a == b && a < Self.maxLevel {
            let newLevel = a + 1
            let previousMax = max(stats.maxNestLevel, maxNestLevel)
            nest[to] = newLevel
            nest[from] = 0
            stats.merges += 1
            lastMerge = MergeEvent(slot: to, level: newLevel)
            if newLevel > previousMax {
                stats.maxNestLevel = newLevel
                newSpecies = Evolution.forms[newLevel - 1]
            }
            checkAchievements()
            return .merged(newLevel)
        }
        nest[to] = a; nest[from] = b
        return .swapped
    }

    /// 自動合成：把所有能合的蟲兩兩合起來（方便放置玩家）。
    func autoMerge() -> Int {
        var count = 0
        var merged = true
        while merged {
            merged = false
            for level in 1..<Self.maxLevel {
                let slots = nest.indices.filter { nest[$0] == level }
                if slots.count >= 2 {
                    if case .merged = move(from: slots[1], to: slots[0]) { count += 1; merged = true }
                    break
                }
            }
        }
        return count
    }

    // MARK: 商店

    func canBuy(_ upgrade: UpgradeDef) -> Bool {
        let lv = level(upgrade)
        guard lv < upgrade.maxLevel else { return false }
        let cost = upgrade.cost(at: lv)
        return upgrade.currency == .dna ? dna >= cost : Double(wings) >= cost
    }

    func buy(_ upgrade: UpgradeDef) {
        guard canBuy(upgrade) else { return }
        let cost = upgrade.cost(at: level(upgrade))
        if upgrade.currency == .dna { dna -= cost } else { wings -= Int(cost) }
        levels[upgrade.id, default: 0] += 1
        if upgrade.id == UpgradeDef.expand.id { normalizeNest() }
        save()
    }

    private func normalizeNest() {
        if nest.count < slotCount { nest += Array(repeating: 0, count: slotCount - nest.count) }
    }

    // MARK: 狩獵結果

    struct RecordOutcome { let isBest: Bool; let rank: Int? }

    @discardableResult
    func record(_ result: HuntResult, playerName: String) -> RecordOutcome {
        let previousBest = stats.bestPower
        earn(result.dna)
        stats.hunts += 1
        stats.eaten += result.eaten
        stats.bestCombo = max(stats.bestCombo, result.bestCombo)
        stats.bestPower = max(stats.bestPower, result.finalPower)
        stats.bestForm = max(stats.bestForm, result.form)
        stats.eatenSprites.formUnion(result.eatenSprites)
        if result.flawless && result.evolutions >= 3 { stats.flawless = true }
        bestFormThisRun = max(bestFormThisRun, result.form)

        let entry = HuntRecord(name: playerName, power: result.finalPower, form: result.form,
                               eaten: result.eaten, dna: result.dna, date: .now)
        records.append(entry)
        records.sort { $0.power > $1.power }
        if records.count > 30 { records.removeLast(records.count - 30) }
        let rank = records.prefix(10).firstIndex(of: entry).map { $0 + 1 }
        checkAchievements()
        save()
        return RecordOutcome(isBest: result.finalPower > previousBest, rank: rank)
    }

    // MARK: 成就

    func isUnlocked(_ achievement: Achievement) -> Bool { achievements.contains(achievement.id) }

    func checkAchievements() {
        for achievement in Achievement.all where !achievements.contains(achievement.id) {
            if satisfied(achievement.condition) {
                achievements.insert(achievement.id)
                achievementQueue.append(achievement)
            }
        }
    }

    private func satisfied(_ condition: Achievement.Condition) -> Bool {
        switch condition {
        case .hunts(let n): stats.hunts >= n
        case .eaten(let n): stats.eaten >= n
        case .combo(let n): stats.bestCombo >= n
        case .form(let n): stats.bestForm >= n
        case .ate(let sprites): !stats.eatenSprites.isDisjoint(with: sprites)
        case .power(let p): stats.bestPower >= p
        case .merges(let n): stats.merges >= n
        case .nestLevel(let n): max(stats.maxNestLevel, maxNestLevel) >= n
        case .rebirths(let n): stats.rebirths >= n
        case .totalDNA(let x): totalDNA >= x
        case .flawless: stats.flawless
        }
    }

    // MARK: 離線收益

    /// App 回到前景時呼叫：依離開的時間發放收益（有上限、只拿一部分）。
    func applyOfflineEarnings(now: Date = .now) {
        var away = now.timeIntervalSince(lastActive)
        if DebugArgs.offlineSeconds > 0 && !isActive { away = DebugArgs.offlineSeconds }
        lastActive = now
        isActive = true
        guard away > 60 else { return }
        let seconds = min(away, offlineCap)
        let amount = productionPerSecond * seconds * offlineRate
        guard amount >= 1 else { return }
        earn(amount)
        offlineReward = OfflineReward(seconds: away, amount: amount)
        save()
    }

    func markInactive() {
        isActive = false
        lastActive = .now
        save()
    }

    // MARK: 重置

    func resetAll() {
        dna = 0; runDNA = 0; totalDNA = 0; wings = 0; lifetimeWings = 0
        eggsBought = [:]; levels = [:]; achievements = []; stats = Stats(); records = []
        bestFormThisRun = 0; freeEggProgress = 0
        nest = Self.freshNest(slots: slotCount)
        save()
    }

    // MARK: 存檔（Codable → UserDefaults）

    private struct Snapshot: Codable {
        var dna: Double
        var runDNA: Double
        var totalDNA: Double
        var wings: Int
        var lifetimeWings: Int
        var nest: [Int]
        var eggsBought: [Int: Int]
        var levels: [String: Int]
        var achievements: Set<String>
        var stats: Stats
        var records: [HuntRecord]
        var bestFormThisRun: Int
        var lastActive: Date
    }

    func save() {
        let snapshot = Snapshot(dna: dna, runDNA: runDNA, totalDNA: totalDNA, wings: wings, lifetimeWings: lifetimeWings,
                                nest: nest, eggsBought: eggsBought, levels: levels, achievements: achievements,
                                stats: stats, records: records, bestFormThisRun: bestFormThisRun, lastActive: lastActive)
        if let data = try? JSONEncoder().encode(snapshot) { defaults.set(data, forKey: storageKey) }
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        dna = s.dna; runDNA = s.runDNA; totalDNA = s.totalDNA; wings = s.wings; lifetimeWings = s.lifetimeWings
        nest = s.nest; eggsBought = s.eggsBought; levels = s.levels; achievements = s.achievements
        stats = s.stats; records = s.records; bestFormThisRun = s.bestFormThisRun; lastActive = s.lastActive
    }
}
