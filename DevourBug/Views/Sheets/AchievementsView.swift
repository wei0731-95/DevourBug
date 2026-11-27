import SwiftUI

struct AchievementsView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let unlocked = Achievement.all.filter { store.isUnlocked($0) }.count
        SheetScaffold(title: "成就", sprite: "trophy", color: Theme.gold) {
            VStack(spacing: 12) {
                HStack {
                    Text("已解鎖 \(unlocked) / \(Achievement.all.count)").font(Theme.font(18))
                    Spacer()
                    Text("DNA 收入 +\(unlocked * 5)%").font(Theme.font(15))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Theme.lime))
                }
                .foregroundStyle(Theme.ink)
                .padding(14).adCard(.white)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Achievement.all) { achievement in
                        let done = store.isUnlocked(achievement)
                        VStack(spacing: 4) {
                            SpriteImage(name: achievement.sprite)
                                .frame(width: 54, height: 54)
                                .saturation(done ? 1 : 0)
                                .opacity(done ? 1 : 0.35)
                                .overlay(alignment: .bottomTrailing) {
                                    if !done { Image("locked").resizable().frame(width: 22, height: 22) }
                                }
                            Text(achievement.title).font(Theme.font(15)).lineLimit(1).minimumScaleFactor(0.7)
                            Text(achievement.detail)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .multilineTextAlignment(.center)
                                .opacity(0.7)
                                .frame(height: 30)
                        }
                        .foregroundStyle(Theme.ink)
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .adCard(done ? Color(red: 1, green: 0.97, blue: 0.82) : .white.opacity(0.85), cornerRadius: 18)
                    }
                }
            }
        }
    }
}

/// 解鎖成就時從上方滑下來的通知。
struct AchievementToast: View {
    @Environment(GameStore.self) private var store
    @Environment(SoundManager.self) private var sound
    @State private var current: Achievement?

    var body: some View {
        ZStack {
            if let current {
                HStack(spacing: 10) {
                    SpriteImage(name: current.sprite).frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("成就解鎖！").font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundStyle(Theme.tangerine)
                        Text(current.title).font(Theme.font(18)).foregroundStyle(Theme.ink)
                    }
                    Spacer()
                    Text("+5%").font(Theme.font(15)).foregroundStyle(Theme.lime)
                }
                .padding(12)
                .adCard(.white, cornerRadius: 18)
                .padding(.horizontal, 20)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.45), value: current)
        .allowsHitTesting(false)
        .task(id: store.achievementQueue.count) {
            guard current == nil, !store.achievementQueue.isEmpty else { return }
            while !store.achievementQueue.isEmpty {
                current = store.achievementQueue.removeFirst()
                sound.play(.achievement)
                try? await Task.sleep(for: .seconds(2.2))
                current = nil
                try? await Task.sleep(for: .milliseconds(400))
            }
        }
    }
}
