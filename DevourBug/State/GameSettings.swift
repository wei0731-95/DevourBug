import Foundation
import Observation

/// 玩家設定。修改時自動存進 UserDefaults。
@Observable
final class GameSettings {
    var playerName: String { didSet { save("playerName", playerName) } }
    var musicVolume: Double { didSet { save("musicVolume", musicVolume) } }
    var sfxEnabled: Bool { didSet { save("sfxEnabled", sfxEnabled) } }
    var hapticsEnabled: Bool { didSet { save("hapticsEnabled", hapticsEnabled) } }
    var showDragHint: Bool { didSet { save("showDragHint", showDragHint) } }
    var hasSeenTutorial: Bool { didSet { save("hasSeenTutorial", hasSeenTutorial) } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        playerName = defaults.string(forKey: "playerName") ?? "小蟲玩家"
        musicVolume = defaults.object(forKey: "musicVolume") as? Double ?? 0.7
        sfxEnabled = defaults.object(forKey: "sfxEnabled") as? Bool ?? true
        hapticsEnabled = defaults.object(forKey: "hapticsEnabled") as? Bool ?? true
        showDragHint = defaults.object(forKey: "showDragHint") as? Bool ?? true
        hasSeenTutorial = defaults.bool(forKey: "hasSeenTutorial")
    }

    private func save(_ key: String, _ value: Any) { defaults.set(value, forKey: key) }
}

/// 開發用啟動參數（Scheme → Arguments），方便截圖與錄影。
enum DebugArgs {
    static var startDNA: Double { UserDefaults.standard.double(forKey: "startDNA") }
    static var startWings: Int { UserDefaults.standard.integer(forKey: "startWings") }
    static var timeScale: Double {
        let v = UserDefaults.standard.double(forKey: "timeScale")
        return v > 0 ? v : 1
    }
    static var huntDuration: Double { UserDefaults.standard.double(forKey: "huntDuration") }
    static var invincible: Bool { UserDefaults.standard.bool(forKey: "invincible") }
    static var nestLevel: Int { UserDefaults.standard.integer(forKey: "nestLevel") }
    /// 假裝離開了幾秒（測試離線收益用）。
    static var offlineSeconds: Double { UserDefaults.standard.double(forKey: "offlineSeconds") }
    /// 開 App 就直接進入狩獵（自動截圖用）。
    static var autoHunt: Bool { UserDefaults.standard.bool(forKey: "autoHunt") }
    /// 蟲巢放滿各種等級的蟲（截圖用）。
    static var demoNest: Bool { UserDefaults.standard.bool(forKey: "demoNest") }
    /// 自動駕駛：蟲會自己找食物吃（測試平衡、錄影用）。
    static var autoplay: Bool { UserDefaults.standard.bool(forKey: "autoplay") }
    /// 狩獵直接從第幾個型態開始（截圖用）。
    static var startForm: Int { UserDefaults.standard.integer(forKey: "startForm") }
}
