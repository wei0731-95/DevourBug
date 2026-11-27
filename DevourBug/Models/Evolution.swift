import SwiftUI

/// 玩家的進化型態。狩獵時戰力跨過門檻就會當場進化；蟲巢裡 Lv n 的蟲就是第 n 個型態。
struct BugForm: Identifiable, Hashable {
    let id: Int
    let name: String
    let sprite: String
    /// 進化成這個型態需要的戰力。
    let threshold: Double
}

enum Evolution {
    /// 每個型態的戰力門檻是上一個的 3 倍。
    static let growth = 3.0

    static let forms: [BugForm] = {
        let list: [(String, String)] = [
            ("螞蟻", "ant"), ("蚊子", "mosquito"), ("瓢蟲", "lady_beetle"), ("蟋蟀", "cricket"),
            ("蜜蜂", "honeybee"), ("獨角仙", "beetle"), ("蜘蛛", "spider"), ("蠍子", "scorpion"),
            ("變異蜥蜴", "lizard"), ("巨蟒", "snake"), ("鱷魚", "crocodile"), ("暴龍", "t_rex"),
            ("神龍", "dragon"), ("機甲蟲", "robot"), ("星際吞噬者", "flying_saucer"), ("黑洞", "blackhole"),
        ]
        return list.enumerated().map { index, item in
            BugForm(id: index, name: item.0, sprite: item.1,
                 threshold: index == 0 ? 0 : 10 * pow(growth, Double(index)))
        }
    }()

    static var last: BugForm { forms[forms.count - 1] }

    /// 某戰力對應的型態。
    static func formIndex(for power: Double) -> Int {
        var index = 0
        for form in forms where power >= form.threshold { index = form.id }
        return index
    }

    /// 0...1：在目前型態裡成長了多少（對數尺度）。最後一個型態之後無限成長，用循環進度表示。
    static func progress(power: Double, form: Int) -> Double {
        let low = max(forms[form].threshold, 10)
        let high = form + 1 < forms.count ? forms[form + 1].threshold : low * growth
        if form + 1 >= forms.count {
            let cycles = log(power / low) / log(growth)
            return cycles - floor(cycles)
        }
        return max(0, min(1, log(max(power, 1) / low) / log(high / low)))
    }
}

/// 狩獵的地圖。每兩個型態換一張地圖，背景與獵物都會跟著換。
struct Biome: Identifiable {
    let id: Int
    let name: String
    let emoji: String
    /// 由小到大排列的獵物圖片。
    let prey: [String]
    let colors: [Color]
    let pattern: Pattern

    enum Pattern { case tiles, grass, nightMarket, road, city, earth, space, cyber }

    static let all: [Biome] = [
        Biome(id: 0, name: "老公寓廚房", emoji: "🍳",
              prey: ["microbe", "bread", "candy", "cookie", "rice_ball", "dumpling", "fly", "poultry_leg", "bubble_tea", "bento_box"],
              colors: [Color(red: 0.98, green: 0.93, blue: 0.82), Color(red: 0.93, green: 0.84, blue: 0.70)], pattern: .tiles),
        Biome(id: 1, name: "大安森林公園", emoji: "🌳",
              prey: ["worm", "leaf_fluttering_in_wind", "herb", "snail", "bug", "mushroom", "butterfly", "frog", "bird", "mouse"],
              colors: [Color(red: 0.55, green: 0.83, blue: 0.40), Color(red: 0.36, green: 0.68, blue: 0.30)], pattern: .grass),
        Biome(id: 2, name: "熱鬧夜市", emoji: "🏮",
              prey: ["hot_dog", "oden", "shaved_ice", "thong_sandal", "balloon", "teddy_bear", "cat", "dog", "old_woman", "person_walking"],
              colors: [Color(red: 0.35, green: 0.12, blue: 0.20), Color(red: 0.18, green: 0.06, blue: 0.14)], pattern: .nightMarket),
        Biome(id: 3, name: "台北街頭", emoji: "🛵",
              prey: ["person_running", "motor_scooter", "automobile", "taxi", "police_car", "delivery_truck", "bus"],
              colors: [Color(red: 0.42, green: 0.44, blue: 0.48), Color(red: 0.30, green: 0.31, blue: 0.35)], pattern: .road),
        Biome(id: 4, name: "信義區天際線", emoji: "🏙️",
              prey: ["house", "convenience_store", "office_building", "department_store", "cityscape", "taipei101"],
              colors: [Color(red: 0.16, green: 0.20, blue: 0.38), Color(red: 0.07, green: 0.09, blue: 0.20)], pattern: .city),
        Biome(id: 5, name: "整顆地球", emoji: "🌏",
              prey: ["cloud", "tornado", "spouting_whale", "volcano", "snow_capped_mountain", "globe_showing_asia_australia"],
              colors: [Color(red: 0.10, green: 0.42, blue: 0.75), Color(red: 0.04, green: 0.20, blue: 0.48)], pattern: .earth),
        Biome(id: 6, name: "太陽系", emoji: "🪐",
              prey: ["rocket", "satellite", "comet", "crescent_moon", "full_moon", "ringed_planet", "sun"],
              colors: [Color(red: 0.08, green: 0.05, blue: 0.20), Color(red: 0.01, green: 0.01, blue: 0.06)], pattern: .space),
        Biome(id: 7, name: "賽博宇宙", emoji: "🌐",
              prey: ["satellite_antenna", "mobile_phone", "desktop_computer", "battery", "joystick", "alien_monster", "robot", "milky_way"],
              colors: [Color(red: 0.14, green: 0.02, blue: 0.28), Color(red: 0.02, green: 0.0, blue: 0.10)], pattern: .cyber),
    ]

    static func forForm(_ form: Int) -> Biome { all[min(all.count - 1, form / 2)] }

    var isDark: Bool { id >= 2 }
}

/// 獵物的中文名稱（吃掉時顯示「吞下 機車！」）。
enum PreyNames {
    static let names: [String: String] = [
        "microbe": "細菌", "bread": "麵包屑", "candy": "糖果", "cookie": "餅乾", "rice_ball": "飯糰",
        "dumpling": "小籠包", "fly": "蒼蠅", "poultry_leg": "雞腿", "bubble_tea": "珍奶", "bento_box": "便當",
        "worm": "蚯蚓", "leaf_fluttering_in_wind": "落葉", "herb": "小草", "snail": "蝸牛", "bug": "毛毛蟲",
        "mushroom": "香菇", "butterfly": "蝴蝶", "frog": "青蛙", "bird": "麻雀", "mouse": "老鼠",
        "hot_dog": "大腸包小腸", "oden": "黑輪", "shaved_ice": "芒果冰", "thong_sandal": "藍白拖", "balloon": "氣球",
        "teddy_bear": "娃娃機的熊", "cat": "貓咪", "dog": "柴犬", "old_woman": "阿嬤", "person_walking": "路人",
        "person_running": "趕公車的人", "motor_scooter": "機車", "automobile": "轎車", "taxi": "小黃", "police_car": "警車",
        "delivery_truck": "垃圾車", "bus": "公車",
        "house": "透天厝", "convenience_store": "便利商店", "office_building": "辦公大樓", "department_store": "百貨公司",
        "cityscape": "整個街區", "taipei101": "台北 101",
        "cloud": "雲", "tornado": "龍捲風", "spouting_whale": "鯨魚", "volcano": "火山", "snow_capped_mountain": "玉山",
        "globe_showing_asia_australia": "地球",
        "rocket": "火箭", "satellite": "人造衛星", "comet": "彗星", "crescent_moon": "月牙", "full_moon": "月球",
        "ringed_planet": "土星", "sun": "太陽",
        "satellite_antenna": "訊號塔", "mobile_phone": "手機", "desktop_computer": "伺服器", "battery": "能量電池",
        "joystick": "遊戲搖桿", "alien_monster": "外星人", "robot": "機器人", "milky_way": "銀河",
    ]

    static func name(_ sprite: String) -> String { names[sprite] ?? sprite }
}
