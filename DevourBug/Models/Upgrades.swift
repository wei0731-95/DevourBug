import Foundation

/// 商店裡的強化項目。DNA 強化在羽化時會重置；🦋 天賦是永久的。
struct UpgradeDef: Identifiable, Hashable {
    enum Currency { case dna, wings }

    let id: String
    let name: String
    let sprite: String
    let effect: String
    let baseCost: Double
    let costGrowth: Double
    let maxLevel: Int
    let currency: Currency

    func cost(at level: Int) -> Double {
        let raw = baseCost * pow(costGrowth, Double(level))
        return currency == .wings ? raw.rounded(.up) : raw
    }
}

extension UpgradeDef {
    // MARK: DNA 強化

    static let jaws = UpgradeDef(id: "jaws", name: "鋒利口器", sprite: "collision", effect: "每吃一口成長 +8%",
                                 baseCost: 40, costGrowth: 2.3, maxLevel: 10, currency: .dna)
    static let legs = UpgradeDef(id: "legs", name: "敏捷步足", sprite: "high_voltage", effect: "移動速度 +10%",
                                 baseCost: 60, costGrowth: 2.1, maxLevel: 8, currency: .dna)
    static let time = UpgradeDef(id: "time", name: "延長狩獵", sprite: "stopwatch", effect: "狩獵時間 +5 秒",
                                 baseCost: 120, costGrowth: 2.5, maxLevel: 6, currency: .dna)
    static let shell = UpgradeDef(id: "shell", name: "堅硬甲殼", sprite: "shield", effect: "愛心 +1",
                                  baseCost: 600, costGrowth: 9, maxLevel: 2, currency: .dna)
    static let antenna = UpgradeDef(id: "antenna", name: "吸附觸角", sprite: "magnet", effect: "吞噬範圍 +12%",
                                    baseCost: 250, costGrowth: 2.6, maxLevel: 5, currency: .dna)
    static let pheromone = UpgradeDef(id: "pheromone", name: "費洛蒙", sprite: "chart_increasing", effect: "蟲巢產量 +30%",
                                      baseCost: 80, costGrowth: 1.9, maxLevel: 40, currency: .dna)
    static let expand = UpgradeDef(id: "expand", name: "巢穴擴建", sprite: "nest_with_eggs", effect: "蟲巢多 4 格",
                                   baseCost: 1_500, costGrowth: 20, maxLevel: 2, currency: .dna)
    static let hatchery = UpgradeDef(id: "hatchery", name: "孵化室", sprite: "hatching_chick", effect: "免費蟲卵快 3 秒",
                                     baseCost: 300, costGrowth: 3.2, maxLevel: 4, currency: .dna)

    static let dnaUpgrades: [UpgradeDef] = [jaws, legs, time, antenna, shell, pheromone, expand, hatchery]

    // MARK: 🦋 天賦（羽化也不會消失）

    static let strong = UpgradeDef(id: "strong", name: "天生強壯", sprite: "fire", effect: "狩獵起始戰力 ×1.5",
                                   baseCost: 1, costGrowth: 1.6, maxLevel: 10, currency: .wings)
    static let memory = UpgradeDef(id: "memory", name: "遠古記憶", sprite: "dna", effect: "狩獵直接從高一階型態開始",
                                   baseCost: 3, costGrowth: 2.4, maxLevel: 3, currency: .wings)
    static let greedy = UpgradeDef(id: "greedy", name: "貪吃基因", sprite: "gem_stone", effect: "狩獵獲得的 DNA ×1.5",
                                   baseCost: 1, costGrowth: 1.6, maxLevel: 10, currency: .wings)
    static let hibernate = UpgradeDef(id: "hibernate", name: "冬眠", sprite: "crescent_moon", effect: "離線收益 +25%、上限 +2 小時",
                                      baseCost: 2, costGrowth: 3, maxLevel: 2, currency: .wings)
    static let luck = UpgradeDef(id: "luck", name: "幸運星", sprite: "glowing_star", effect: "道具出現頻率 +30%",
                                 baseCost: 2, costGrowth: 2, maxLevel: 3, currency: .wings)

    static let talents: [UpgradeDef] = [strong, memory, greedy, hibernate, luck]
}

/// 成就。每解鎖一個，所有 DNA 收入永久 +5%。
struct Achievement: Identifiable, Hashable {
    enum Condition: Hashable {
        case hunts(Int), eaten(Int), combo(Int), form(Int), ate([String]), power(Double)
        case merges(Int), nestLevel(Int), rebirths(Int), totalDNA(Double), flawless
    }

    static let bonus = 0.05

    let id: String
    let title: String
    let detail: String
    let sprite: String
    let condition: Condition

    static let all: [Achievement] = [
        Achievement(id: "hunt1", title: "第一口", detail: "完成第一次狩獵", sprite: "ant", condition: .hunts(1)),
        Achievement(id: "eat100", title: "小吃貨", detail: "累積吞噬 100 個", sprite: "cookie", condition: .eaten(100)),
        Achievement(id: "eat1000", title: "大胃王", detail: "累積吞噬 1,000 個", sprite: "bento_box", condition: .eaten(1_000)),
        Achievement(id: "eat10000", title: "無底洞", detail: "累積吞噬 10,000 個", sprite: "milky_way", condition: .eaten(10_000)),
        Achievement(id: "combo10", title: "連吞 10 口", detail: "一次連吞 10 個", sprite: "fire", condition: .combo(10)),
        Achievement(id: "combo30", title: "停不下來", detail: "一次連吞 30 個", sprite: "high_voltage", condition: .combo(30)),
        Achievement(id: "park", title: "走出廚房", detail: "進化成瓢蟲，來到公園", sprite: "lady_beetle", condition: .form(2)),
        Achievement(id: "street", title: "闖進台北街頭", detail: "進化成蜘蛛", sprite: "spider", condition: .form(6)),
        Achievement(id: "human", title: "這不是恐怖片", detail: "吞下一位路人", sprite: "person_walking",
                    condition: .ate(["person_walking", "old_woman", "person_running"])),
        Achievement(id: "scooter", title: "機車瀑布", detail: "吞下一台機車", sprite: "motor_scooter", condition: .ate(["motor_scooter"])),
        Achievement(id: "t101", title: "101 吞下肚", detail: "吞下台北 101", sprite: "taipei101", condition: .ate(["taipei101"])),
        Achievement(id: "earth", title: "地球沒了", detail: "吞下整顆地球", sprite: "globe_showing_asia_australia",
                    condition: .ate(["globe_showing_asia_australia"])),
        Achievement(id: "sun", title: "太陽也不放過", detail: "吞下太陽", sprite: "sun", condition: .ate(["sun"])),
        Achievement(id: "blackhole", title: "我就是黑洞", detail: "進化成最終型態：黑洞", sprite: "blackhole", condition: .form(15)),
        Achievement(id: "power1m", title: "百萬戰力", detail: "單場戰力達到 1M", sprite: "chart_increasing", condition: .power(1e6)),
        Achievement(id: "power1b", title: "十億戰力", detail: "單場戰力達到 1B", sprite: "crown", condition: .power(1e9)),
        Achievement(id: "merge10", title: "合成新手", detail: "合成 10 次", sprite: "egg", condition: .merges(10)),
        Achievement(id: "merge200", title: "合成大師", detail: "合成 200 次", sprite: "hatching_chick", condition: .merges(200)),
        Achievement(id: "nest6", title: "蟲巢之王", detail: "蟲巢裡養出 Lv6", sprite: "beetle", condition: .nestLevel(6)),
        Achievement(id: "nest10", title: "怪獸飼養員", detail: "蟲巢裡養出 Lv10", sprite: "snake", condition: .nestLevel(10)),
        Achievement(id: "flawless", title: "毫髮無傷", detail: "一場狩獵沒受傷又進化 3 次", sprite: "shield", condition: .flawless),
        Achievement(id: "rebirth1", title: "破繭而出", detail: "第一次羽化", sprite: "butterfly", condition: .rebirths(1)),
        Achievement(id: "rebirth5", title: "千變萬化", detail: "羽化 5 次", sprite: "sparkles", condition: .rebirths(5)),
        Achievement(id: "dna1m", title: "基因銀行", detail: "累積獲得 1M DNA", sprite: "dna", condition: .totalDNA(1e6)),
    ]
}
