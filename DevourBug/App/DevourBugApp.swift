import SwiftUI

@main
struct DevourBugApp: App {
    // 三個 @Observable 物件在 App 層建立一次，透過 environment 分享給整個 App。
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

/// 負責 App 層級的事：放置收益迴圈、離線收益、音訊設定、第一次開啟的教學。
struct RootView: View {
    @Environment(GameStore.self) private var store
    @Environment(GameSettings.self) private var settings
    @Environment(SoundManager.self) private var sound
    @Environment(\.scenePhase) private var scenePhase
    @State private var showTutorial = false

    var body: some View {
        @Bindable var store = store
        NestView()
            .task { await store.run() }
            .onAppear {
                syncAudio()
                store.applyOfflineEarnings()
                if !settings.hasSeenTutorial { showTutorial = true }
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    sound.start()
                    store.applyOfflineEarnings()
                case .background:
                    store.markInactive()
                default:
                    break
                }
            }
            .onChange(of: settings.musicVolume) { syncAudio() }
            .onChange(of: settings.sfxEnabled) { syncAudio() }
            .fullScreenCover(isPresented: $showTutorial) {
                TutorialView { settings.hasSeenTutorial = true }
            }
            .sheet(item: $store.offlineReward) { reward in
                OfflineRewardView(reward: reward)
                    .presentationDetents([.medium])
            }
            .overlay(alignment: .top) { AchievementToast() }
    }

    private func syncAudio() {
        sound.apply(musicVolume: settings.musicVolume, sfxEnabled: settings.sfxEnabled)
    }
}
