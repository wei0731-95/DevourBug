import SwiftUI

struct SettingsView: View {
    @Environment(GameSettings.self) private var settings
    @Environment(GameStore.self) private var store
    @Environment(SoundManager.self) private var sound
    @State private var showTutorial = false
    @State private var confirmReset = false

    var body: some View {
        @Bindable var settings = settings
        SheetScaffold(title: "設定", sprite: "gear", color: Theme.sky) {
            VStack(spacing: 12) {
                card {
                    Text("玩家暱稱").font(Theme.font(16))
                    TextField("暱稱", text: $settings.playerName)
                        .font(Theme.font(18))
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.ink.opacity(0.06)))
                    Text("會顯示在排行榜上").font(.system(size: 12, weight: .semibold, design: .rounded)).opacity(0.6)
                }
                card {
                    HStack {
                        Image(systemName: "music.note")
                        Text("音樂音量").font(Theme.font(16))
                        Spacer()
                        Text("\(Int(settings.musicVolume * 100))%").font(Theme.font(15)).monospacedDigit()
                    }
                    Slider(value: $settings.musicVolume, in: 0...1).tint(Theme.grape)
                    Toggle(isOn: $settings.sfxEnabled) { Label("音效", systemImage: "speaker.wave.2.fill").font(Theme.font(16)) }
                    Toggle(isOn: $settings.hapticsEnabled) { Label("震動回饋", systemImage: "iphone.radiowaves.left.and.right").font(Theme.font(16)) }
                    Toggle(isOn: $settings.showDragHint) { Label("狩獵操作提示", systemImage: "hand.draw.fill").font(Theme.font(16)) }
                }
                .tint(Theme.lime)

                Button {
                    sound.play(.button)
                    showTutorial = true
                } label: { Label("重看新手教學", systemImage: "book.fill") }
                .buttonStyle(AdButtonStyle(color: Theme.grape, fontSize: 18))

                Button { confirmReset = true } label: { Label("清除所有進度", systemImage: "trash.fill") }
                    .buttonStyle(AdButtonStyle(color: Theme.cherry, fontSize: 18))

                card {
                    Text("關於").font(Theme.font(16))
                    Text("音樂與音效全部由程式即時合成。\n圖片素材：Microsoft Fluent Emoji（MIT 授權）。\n台北 101 與黑洞由程式繪製。")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .opacity(0.75)
                }
            }
        }
        .fullScreenCover(isPresented: $showTutorial) { TutorialView {} }
        .alert("確定要清除所有進度？", isPresented: $confirmReset) {
            Button("清除", role: .destructive) { store.resetAll() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("DNA、蟲巢、蝶翼、成就、排行榜都會消失，無法復原。")
        }
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .foregroundStyle(Theme.ink)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .adCard(.white)
    }
}

/// 離線收益（回到 App 時跳出）。
struct OfflineRewardView: View {
    let reward: GameStore.OfflineReward
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    @Environment(SoundManager.self) private var sound

    var body: some View {
        VStack(spacing: 14) {
            OutlinedText("歡迎回來！", size: 36, color: Theme.gold, width: 3)
            Image("nest_with_eggs").resizable().scaledToFit().frame(width: 100, height: 100)
            Text("你離開了 \(NumberFormat.duration(reward.seconds))，\n蟲巢裡的蟲幫你賺了：")
                .font(Theme.font(17)).multilineTextAlignment(.center).foregroundStyle(.white)
            HStack {
                Image("dna").resizable().frame(width: 40, height: 40)
                OutlinedText("+\(reward.amount.short)", size: 40, color: Theme.lime, width: 3)
            }
            Text("離線收益 \(Int(store.offlineRate * 100))%・上限 \(Int(store.offlineCap / 3600)) 小時")
                .font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.8))
            Button("收下！") {
                sound.play(.buy)
                dismiss()
            }
            .buttonStyle(AdButtonStyle(color: Theme.tangerine))
            .padding(.horizontal, 40)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Theme.grape, Theme.sky], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}
