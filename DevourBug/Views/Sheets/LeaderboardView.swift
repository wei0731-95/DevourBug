import SwiftUI

/// 排行榜：單場最高戰力前 10 名，以及累積統計。
struct LeaderboardView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        SheetScaffold(title: "排行榜", sprite: "crown", color: Theme.grape) {
            VStack(spacing: 12) {
                statsCard
                if store.records.isEmpty {
                    VStack(spacing: 8) {
                        Image("ant").resizable().frame(width: 70, height: 70)
                        Text("還沒有紀錄，快去狩獵吧！").font(Theme.font(17))
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(30).frame(maxWidth: .infinity).adCard(.white)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(store.records.prefix(10).enumerated()), id: \.element.id) { index, record in
                            row(rank: index + 1, record: record)
                            if index < min(9, store.records.count - 1) { Divider() }
                        }
                    }
                    .padding(.vertical, 6)
                    .adCard(.white)
                }
            }
        }
    }

    private var statsCard: some View {
        let s = store.stats
        return VStack(spacing: 10) {
            HStack {
                stat("狩獵次數", "\(s.hunts)")
                stat("累積吞噬", "\(s.eaten)")
                stat("最高連吞", "\(s.bestCombo)")
            }
            HStack {
                stat("合成次數", "\(s.merges)")
                stat("羽化次數", "\(s.rebirths)")
                stat("遊玩時間", NumberFormat.duration(s.playSeconds))
            }
        }
        .padding(14)
        .adCard(.white)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(Theme.font(18)).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.system(size: 11, weight: .bold, design: .rounded)).opacity(0.6)
        }
        .foregroundStyle(Theme.ink)
        .frame(maxWidth: .infinity)
    }

    private func row(rank: Int, record: HuntRecord) -> some View {
        HStack(spacing: 10) {
            Text(rank <= 3 ? ["🥇", "🥈", "🥉"][rank - 1] : "\(rank)")
                .font(Theme.font(rank <= 3 ? 26 : 18))
                .frame(width: 36)
            SpriteImage(name: Evolution.forms[record.form].sprite).frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 0) {
                Text(record.name).font(Theme.font(16)).lineLimit(1)
                Text("\(Evolution.forms[record.form].name)・吞了 \(record.eaten) 個・\(record.date.formatted(.dateTime.month().day()))")
                    .font(.system(size: 11, weight: .semibold, design: .rounded)).opacity(0.6)
            }
            Spacer()
            Text(record.power.short).font(Theme.font(20)).monospacedDigit()
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12).padding(.vertical, 8)
    }
}
