# #237 開發有趣的 SwiftUI 小遊戲：吞噬吧！小蟲 —— 把「廣告上那種遊戲」做成真的

> 你一定看過這種手遊廣告：一隻小蟲在地上亂吃，數字越滾越大，突然「進化！」變成蜘蛛、變成恐龍，最後連地球都吞下去。
> 但下載之後……完全不是那回事。
>
> 所以我決定自己做一個「廣告演什麼，就真的玩得到什麼」的版本。

**Pitch 影片**：（貼上 YouTube 連結）

**GitHub**：（貼上 GitHub 連結）

![首頁蟲巢](screenshots/01-nest.png)

---

## 一、遊戲介紹

《吞噬吧！小蟲》是一款 **增量型（incremental）吞噬進化遊戲**，由兩個互相帶動的循環組成：

### 🐜 主動：吞噬狩獵（約 50 秒一場）

- **按住畫面拖曳**，小蟲會跟著手指的方向移動（相對拖曳，手指不會擋住蟲）。
- 每隻生物頭上都有一個 **戰力數字**：
  - **綠色**＝比你小，撞上去就吃掉，戰力增加。
  - **紅色**＝比你大，被撞到少一顆愛心，有些還會追著你跑。
- 戰力跨過門檻就 **當場進化**，畫面閃光、鏡頭拉遠、整個世界變小。
- 連續吞噬會累積 **連吞**，結算時 DNA 加成。
- 場上會隨機出現道具：💎 戰力 ×2、🧲 吸附、⏱️ +5 秒、🛡️ 無敵。

### 🧬 放置：蟲巢合成

- 用 DNA 買蟲卵，**把兩隻同等級的蟲拖在一起**，合成更高級的物種。
- 蟲巢裡的蟲每秒都會產生 DNA，**關掉 App 也會累積**（離線收益）。
- **蟲巢裡最高等級的蟲，就是下一場狩獵的起始型態**。
  → 合成越高級，狩獵開局就越強；狩獵賺越多 DNA，就能買更多蟲卵。兩個循環互相推動。

### 🦋 長期：羽化重生

- 進化到「蜘蛛」之後就能 **羽化**：DNA、蟲巢、DNA 強化全部歸零，換取永久的 **蝶翼**。
- 每片蝶翼讓所有 DNA 收入 +10%，還能購買永久 **天賦**（起始戰力 ×1.5、直接從高一階開始……）。

---

## 二、從老公寓廚房，吃到賽博宇宙

我想讓這款遊戲有很強的 **台灣味**，所以 8 張地圖從我們最熟悉的地方開始：

| 地圖 | 型態 | 會吃到的東西 |
| --- | --- | --- |
| 🍳 老公寓廚房 | 螞蟻、蚊子 | 麵包屑、飯糰、小籠包、雞腿、**珍奶**、**便當** |
| 🌳 大安森林公園 | 瓢蟲、蟋蟀 | 落葉、蝸牛、毛毛蟲、蝴蝶、青蛙、麻雀 |
| 🏮 熱鬧夜市 | 蜜蜂、獨角仙 | **大腸包小腸**、黑輪、芒果冰、**藍白拖**、娃娃機的熊、**阿嬤** |
| 🛵 台北街頭 | 蜘蛛、蠍子 | 趕公車的人、**機車**、小黃、警車、**垃圾車**、公車 |
| 🏙️ 信義區天際線 | 變異蜥蜴、巨蟒 | 透天厝、便利商店、百貨公司、**台北 101** |
| 🌏 整顆地球 | 鱷魚、暴龍 | 龍捲風、鯨魚、火山、**玉山**、**地球** |
| 🪐 太陽系 | 神龍、機甲蟲 | 火箭、人造衛星、月球、土星、**太陽** |
| 🌐 賽博宇宙 | 星際吞噬者、**黑洞** | 訊號塔、伺服器、外星人、**銀河** |

| 廚房 | 夜市 | 台北街頭 | 信義區 |
| --- | --- | --- | --- |
| ![](screenshots/03-hunt-kitchen.png) | ![](screenshots/05-hunt-nightmarket.png) | ![](screenshots/06-hunt-street.png) | ![](screenshots/07-hunt-city.png) |

| 地球 | 太陽系 | 賽博宇宙 | 黑洞 |
| --- | --- | --- | --- |
| ![](screenshots/08-hunt-earth.png) | ![](screenshots/09-hunt-space.png) | ![](screenshots/10-hunt-cyber.png) | ![](screenshots/11-hunt-blackhole.png) |

到了黑洞之後是 **無盡模式**：戰力會繼續 K → M → B → T → aa → ab… 一路往上漲，這也是增量遊戲最上癮的地方。

---

## 三、創新與獨特的地方

1. **把「廣告詐騙」做成真的**：比數字吞噬、當場進化、吃下地球，這些手遊廣告最吸睛的畫面，在這款遊戲裡都是真的玩得到的玩法。
2. **主動＋放置雙循環**：狩獵和蟲巢不是兩個分開的小遊戲，「蟲巢最高等級＝狩獵起始型態」這條規則把它們綁在一起。
3. **鏡頭拉遠的進化感**：不是單純換一張圖，而是整個世界縮小，玩家重新變回「小隻」，對應下一張地圖更大的獵物。
4. **越進化、音樂越熱鬧**：配樂是程式即時合成的 4 聲部原創曲，型態越高開啟的聲部越多；最後 10 秒自動加速，製造緊張感。
5. **台灣在地元素**：從珍奶、便當、藍白拖到機車和 101，吃的東西本身就是笑點。
6. **自動駕駛測試**：我寫了一個 `-autoplay` 模式，讓 AI 自己玩來測試平衡，也拿來錄 Pitch 影片（後面會說）。

---

## 四、用 Observation 管理遊戲狀態

整個遊戲有四個 `@Observable` 物件：

| 物件 | 負責 | 生命週期 |
| --- | --- | --- |
| `GameStore` | DNA、蟲巢、強化、成就、排行榜、羽化、離線收益、存檔 | 整個 App |
| `HuntSession` | 一場狩獵：戰力、型態、愛心、時間、場上生物 | 一場狩獵 |
| `GameSettings` | 暱稱、音量、音效、震動 | 整個 App |
| `SoundManager` | 合成器與音樂聲部 | 整個 App |

### 1. 在 App 層建立，透過 environment 分享

```swift
@main
struct DevourBugApp: App {
    @State private var store = GameStore()
    @State private var settings = GameSettings()
    @State private var sound = SoundManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(settings)
                .environment(sound)
        }
    }
}
```

任何畫面都可以直接取用，不用一層一層傳：

```swift
struct NestBoard: View {
    @Environment(GameStore.self) private var store
    ...
}
```

### 2. 每一幀都在變的資料：`@ObservationIgnored` + `TimelineView` + `Canvas`

狩獵畫面上同時有 20 多隻生物、上百顆粒子，如果每一隻都是可觀察的屬性，SwiftUI 每秒要重算 60 次整個畫面。

我的做法是把資料分成兩種：

- **HUD 要顯示的數值**（戰力、愛心、時間、連吞）→ 一般的 observable 屬性，SwiftUI 自動更新。
- **每一幀都會動的場上物件**（生物位置、粒子、飄字）→ 標成 `@ObservationIgnored`，交給 `TimelineView(.animation)` 每一幀用 `Canvas` 直接畫。

```swift
@Observable
final class HuntSession {
    private(set) var power: Double          // HUD 會顯示，可觀察
    private(set) var hearts: Int
    private(set) var timeLeft: Double

    @ObservationIgnored private(set) var critters: [Critter] = []   // 每幀變動，不觀察
    @ObservationIgnored private(set) var particles: [Particle] = []
    ...
}
```

```swift
TimelineView(.animation(paused: session.isPaused)) { timeline in
    Canvas { ctx, size in
        BiomePainter.draw(session.biome, in: ctx, size: size, ...)
        drawCritters(ctx, t: t)
        drawPlayer(ctx, t: t)
        drawParticles(ctx)
    } symbols: {
        Taipei101View().tag("taipei101")   // Fluent Emoji 沒有 101，用程式畫
        BlackHoleView().tag("blackhole")
    }
}
```

### 3. 遊戲主迴圈：`Task.sleep` + `ContinuousClock`

```swift
func run() async {
    let clock = ContinuousClock()
    var last = clock.now
    while !Task.isCancelled && phase != .finished {
        try? await Task.sleep(for: .milliseconds(16))
        let now = clock.now
        let delta = now - last
        last = now
        let dt = min(0.05, Double(delta.components.seconds) + Double(delta.components.attoseconds) / 1e18)
        if !isPaused { tick(dt) }
    }
}
```

在 View 上用 `.task { await session.run() }` 啟動，畫面關掉時 Task 自動取消，不用自己管理 Timer。用實際經過的時間 `dt` 計算移動，就算掉幀，遊戲速度也一樣。

蟲巢的放置收益也是同樣的寫法，只是每 0.2 秒結算一次。

### 4. 「鏡頭拉遠」只用一行公式

每個物件在畫面上的半徑 = `scale × √戰力`。

```swift
/// 依目前型態成長進度決定的目標玩家半徑：每個型態從 24 長到 46。
private var targetPlayerRadius: Double { 24 + 22 * formProgress }

// 每一幀讓 scale 平滑地追上目標
let targetScale = targetPlayerRadius / sqrt(power)
scale += (targetScale - scale) * min(1, dt * 5)
```

同一個型態裡，玩家會慢慢長大；一進化，`formProgress` 歸零，目標半徑從 46 掉回 24，`scale` 平滑變小，**整個世界跟著縮小**，就是鏡頭拉遠的效果。

### 5. 合成：在命名座標空間裡拖曳

```swift
DragGesture(minimumDistance: 4, coordinateSpace: .named("board"))
    .onChanged { value in
        dragging = index
        dragOffset = value.translation
        hoverTarget = slot(at: value.location, cell: cell)
    }
    .onEnded { value in
        if let target = slot(at: value.location, cell: cell),
           case .merged(let level) = store.move(from: index, to: target) {
            sound.play(.merge(level: level))
        }
        ...
    }
```

`GameStore.move(from:to:)` 決定是移動、交換還是合成。合成出新的最高等級時，會設定 `store.newSpecies`，首頁觀察到之後就跳出「新物種！」的全螢幕動畫。

### 6. 離線收益：`scenePhase`

```swift
.onChange(of: scenePhase) { _, phase in
    switch phase {
    case .active: store.applyOfflineEarnings()
    case .background: store.markInactive()
    default: break
    }
}
```

離開時記下時間，回來時計算經過了多久，乘上每秒產量與離線比例（預設 50%，上限 2 小時，可以用天賦提升），再用 sheet 顯示「歡迎回來！」。

![離線收益](screenshots/20-offline.png)

---

## 五、sheet、fullScreenCover 與 Replay

| 畫面 | 呈現方式 |
| --- | --- |
| 狩獵 | `fullScreenCover`（沉浸式） |
| 羽化成功動畫 | `fullScreenCover(item:)` |
| 新手教學 | `fullScreenCover`（第一次開啟自動顯示） |
| 強化商店、羽化、成就、排行榜、設定 | `sheet(item:)`，用一個 enum 管理 |
| 離線收益 | `sheet(item:)` + `.presentationDetents([.medium])` |

**Replay**：結算畫面的「再吃一次！」和暫停選單的「重新開始」，都會呼叫 `HuntContainer.startNewSession()`，用最新的蟲巢與強化建立一個新的 `HuntSession`，再用 `.id(round)` 讓 SwiftUI 重建整個狩獵畫面。「羽化」則是整局遊戲的 Replay。

| 結算 | 強化商店 | 羽化 | 羽化成功 |
| --- | --- | --- | --- |
| ![](screenshots/13-result.png) | ![](screenshots/15-shop.png) | ![](screenshots/16b-rebirth.png) | ![](screenshots/17-rebirth-ceremony.png) |

---

## 六、音樂與音效：全部用程式合成

App 裡 **沒有任何音訊檔**。我用 `AVAudioEngine` + `AVAudioSourceNode` 寫了一個小合成器，在音訊執行緒上即時算出每一個樣本：

- 原創主題曲：A 小調、120 BPM、4 小節循環（Am – F – C – G）。
- 4 個聲部：① 大鼓＋貝斯 ② 主旋律 ③ 小鼓＋鈸 ④ 琶音。
- **蟲巢只開 2 個聲部**，比較慢、比較小聲；**狩獵時型態越高，開越多聲部**；最後 10 秒 tempo ×1.22。
- 19 種音效：吞噬（連吞越多音越高）、進化琶音、受傷、合成、羽化……

```swift
func setHuntMusic(form: Int, timeLeft: Double) {
    let layers = min(4, 2 + form / 3)
    let fast = timeLeft < 10
    core.setMusicParameters(gain: 0.8, tempo: fast ? 1.22 : 1.0, layers: layers)
}
```

合成器會在音訊執行緒與主執行緒之間共用，所以寫成 `nonisolated final class SynthCore: @unchecked Sendable`，所有狀態用 `NSLock` 保護，讓它在 Swift 6 的嚴格並行檢查下也能編譯。

---

## 七、加分項目

- **動畫**：`keyframeAnimator`（合成彈跳）、`phaseAnimator`（呼吸、脈動按鈕）、`PhaseAnimator`（教學示範）、`contentTransition(.numericText)`（數字跳動）、Canvas 粒子與飄字、受傷畫面震動、進化閃光、旋轉放射光芒、`sensoryFeedback` 震動回饋。
- **設定頁**：暱稱（顯示在排行榜）、音樂音量、音效、震動、操作提示、重看教學、清除進度。
- **教學頁**：6 頁，每頁都有 `PhaseAnimator` 動畫示範。
- **成績記錄**：單場最高戰力前 10 名、累積統計、24 個成就。

| 新手教學 | 成就 | 排行榜 | 設定 |
| --- | --- | --- | --- |
| ![](screenshots/02-tutorial.png) | ![](screenshots/18-achievements.png) | ![](screenshots/19-leaderboard.png) | ![](screenshots/21-settings.png) |

---

## 八、開發過程中踩到的坑

1. **Canvas 裡的生物全部隱形**：生物剛出生時有「彈出」動畫，大小 × `age / 0.3`，但倒數階段沒有更新 `age`，所以大家都是 0 倍大。只看到數字飄在空中，非常靈異。
2. **一個光芒特效把整個畫面撐爆**：放射光芒的 frame 設 600×600，放在 ZStack 裡就把整個首頁撐得比螢幕還寬。解法是 `Color.clear.overlay { Sunburst() }`，`overlay` 的內容不影響版面大小。
3. **自己的 `struct Form` 撞名 SwiftUI 的 `Form`**，改成 `BugForm`。
4. **獵物逃出畫面，AI 卡在牆角**：小獵物會逃離玩家，結果一路逃到畫面外。我寫的自動駕駛一直追，就卡在角落。修正：生物進場後就不能離開畫面（被逼到牆角就跑不掉了）。
5. **平衡**：第一版開局 4 秒就被吃掉。最後把掠食者數量設上限、前 4 秒不出現、咬完一口就「吃飽了」不再追，難度才合理。

**自動駕駛**是這次最有用的工具：`-autoplay YES` 會讓 AI 朝「又大又近」的獵物前進、閃開掠食者。我用它連拍幾十張截圖來檢查平衡和進化動畫，Pitch 影片裡的遊玩畫面也是它玩的。

---

## 九、素材與授權

- 圖片：[Microsoft Fluent Emoji](https://github.com/microsoft/fluentui-emoji)（MIT License）
- 台北 101、黑洞：SwiftUI 程式繪製
- 音樂與音效：程式即時合成（原創）

---

## 十、作業需求對照

| 需求 | 做法 |
| --- | --- |
| Observation 管理遊戲狀態 | `GameStore`、`HuntSession`、`GameSettings`、`SoundManager` 都是 `@Observable` |
| environment 存取 Observable object | App 層 `.environment(store)`，畫面用 `@Environment(GameStore.self)` |
| sheet / fullScreenCover | 狩獵、教學、羽化動畫用 fullScreenCover；商店、成就、排行榜、設定、離線收益用 sheet |
| Replay | 「再吃一次！」「重新開始」重建 HuntSession；羽化是整局重來 |
| Timer / TimelineView / Task.sleep | 狩獵與放置迴圈用 `Task.sleep`；畫面用 `TimelineView` + `Canvas` |
| 音樂或音效 | `AVAudioSourceNode` 即時合成的 4 聲部配樂與 19 種音效 |
| 加分：動畫、設定、教學、成績記錄 | 全部完成 |

---

GitHub：（貼上 GitHub 連結）

如果你也被手遊廣告騙過，歡迎來吃吃看 🐜
