# 吞噬吧！小蟲 Devour Bug 🐜→🌏→🕳️

> 「一隻廚房裡的小螞蟻，能不能吃下整個宇宙？」
> 手遊廣告裡那種「越吃越大、當場進化」的遊戲，這次做成真的可以玩的版本。

一款用 **SwiftUI + Observation** 製作的增量型（incremental）吞噬進化遊戲：

- **狩獵**：拖曳移動，吃掉數字比你小的生物，戰力一路變大、當場進化，地圖從台灣老公寓的廚房一路變成賽博宇宙。
- **蟲巢**：把兩隻同等級的蟲拖在一起合成新物種，蟲巢會持續產生 DNA，離線也會累積。
- **羽化**：重置進度換取永久加成的蝶翼，越玩越強。

<p align="center">
  <img src="docs/screenshots/01-nest.png" width="180">
  <img src="docs/screenshots/05-hunt-nightmarket.png" width="180">
  <img src="docs/screenshots/12-evolve.png" width="180">
  <img src="docs/screenshots/11-hunt-blackhole.png" width="180">
</p>

## 特色

| | |
| --- | --- |
| 🔢 **比數字吞噬** | 每隻生物頭上都有戰力數字：綠色可以吃、紅色要躲，碰到會少一顆愛心 |
| ✨ **當場進化** | 戰力跨過門檻就進化，16 個型態：螞蟻 → 蚊子 → 瓢蟲 → … → 暴龍 → 神龍 → 機甲蟲 → 星際吞噬者 → 黑洞 |
| 🗺️ **8 張地圖** | 老公寓廚房 → 大安森林公園 → 熱鬧夜市 → 台北街頭 → 信義區天際線 → 整顆地球 → 太陽系 → 賽博宇宙 |
| 🇹🇼 **台灣味獵物** | 雞腿、珍奶、便當、大腸包小腸、藍白拖、阿嬤、機車、垃圾車、台北 101、玉山… |
| 🎥 **鏡頭拉遠** | 畫面半徑 = 縮放 × √戰力，進化時縮放平滑變小，整個世界「拉遠」，玩家回到小隻 |
| 🧬 **合成蟲巢** | 拖曳合成，蟲巢裡最高等級的蟲就是下次狩獵的起始型態 |
| 💤 **放置＋離線收益** | 蟲巢每秒產生 DNA，離開 App 也會累積（有上限） |
| 🦋 **羽化重生** | 重置 DNA、蟲巢與強化，換取永久的蝶翼與天賦 |
| 🎵 **越進化越熱鬧的音樂** | 音樂由程式即時合成，進化越高開啟的聲部越多，最後 10 秒加速 |
| 🏆 **成就與排行榜** | 24 個成就（每個 +5% DNA）、單場最高戰力前 10 名 |

## 作業需求對照

| 需求 | 實作位置 |
| --- | --- |
| Observation 管理遊戲狀態（`@Observable`） | `State/GameStore.swift`、`State/HuntSession.swift`、`State/GameSettings.swift`、`Audio/SoundManager.swift` |
| 使用 environment 存取 Observable object | `App/DevourBugApp.swift` 用 `.environment(store)` 注入，各畫面用 `@Environment(GameStore.self)` 取用 |
| sheet / fullScreenCover | 狩獵、羽化動畫、新手教學用 `fullScreenCover`；強化、羽化、成就、排行榜、設定、離線收益用 `sheet` |
| Replay | 結算畫面「再吃一次！」、暫停選單「重新開始」→ `HuntContainer.startNewSession()`；「羽化」是整局重來的 meta replay |
| Timer / TimelineView / Task.sleep | 狩獵迴圈 `Task.sleep`（約 60 fps）＋ `ContinuousClock`；蟲巢放置收益迴圈 `Task.sleep(0.2 秒)`；狩獵畫面 `TimelineView(.animation)` + `Canvas` |
| 音樂或音效 | `Audio/SynthCore.swift` 用 `AVAudioSourceNode` 即時合成原創配樂（4 個聲部）與 19 種音效，App 內沒有任何音訊檔 |
| 加分：動畫 | `keyframeAnimator`、`phaseAnimator`、`PhaseAnimator`、`contentTransition(.numericText)`、Canvas 粒子、畫面震動、`sensoryFeedback` |
| 加分：設定頁 | `Views/Sheets/SettingsView.swift` |
| 加分：教學頁 | `Views/Sheets/TutorialView.swift`（6 頁 PhaseAnimator 動畫示範） |
| 加分：成績記錄 | `Views/Sheets/LeaderboardView.swift`（Codable 存在 UserDefaults） |

## 執行

需求：Xcode 26 以上、iOS 17 以上。

```bash
open DevourBug.xcodeproj
```

專案由 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 產生，修改 `project.yml` 後執行 `xcodegen generate`。

### 除錯用啟動參數

在 Scheme → Run → Arguments 加入，方便測試、截圖、錄影：

| 參數 | 作用 |
| --- | --- |
| `-autoplay YES` | 自動駕駛：蟲自己找食物吃、閃掠食者（用來測平衡與錄影） |
| `-invincible YES` | 狩獵不會受傷 |
| `-startForm 8` | 狩獵直接從第 8 個型態開始（0–15） |
| `-autoHunt YES` | 開 App 直接進入狩獵 |
| `-huntDuration 10` | 狩獵只有 10 秒 |
| `-timeScale 0.5` | 遊戲時間放慢 |
| `-demoNest YES` | 蟲巢放滿各等級的蟲 |
| `-startDNA 5000`、`-startWings 10` | 初始 DNA／蝶翼 |
| `-offlineSeconds 7200` | 模擬離開 2 小時，測試離線收益 |
| `-hasSeenTutorial YES` | 略過新手教學 |

## 專案結構

```
DevourBug/
├── App/            App 進入點：建立並注入 @Observable 物件、離線收益、scenePhase
├── Models/         型態與地圖（Evolution）、強化與成就（Upgrades）、數字格式
├── State/          GameStore（長期進度、蟲巢、羽化）、HuntSession（一場狩獵）、GameSettings
├── Audio/          SynthCore（即時合成器）、Song（原創配樂）、SoundManager
└── Views/
    ├── Nest/       首頁蟲巢、合成盤
    ├── Hunt/       狩獵畫面（Canvas）、HUD、結算
    ├── Sheets/     強化、羽化、成就、排行榜、設定、教學
    └── Components/ 廣告風格按鈕、描邊文字、程式繪製的台北 101 與黑洞
```

## 素材授權

- 圖片：[Microsoft Fluent Emoji](https://github.com/microsoft/fluentui-emoji)（MIT License，見 `ThirdParty/FluentEmoji-LICENSE.txt`）
- 台北 101、黑洞：程式繪製
- 音樂與音效：程式即時合成（原創）
