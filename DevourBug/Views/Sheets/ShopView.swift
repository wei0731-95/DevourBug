import SwiftUI

/// 強化商店：DNA 強化（羽化會重置）與 🦋 天賦（永久）。
struct ShopView: View {
    @Environment(GameStore.self) private var store
    @Environment(SoundManager.self) private var sound
    @Environment(GameSettings.self) private var settings
    @State private var tab = 0
    @State private var boughtTick = 0

    var body: some View {
        SheetScaffold(title: "強化", sprite: "shopping_cart", color: Theme.tangerine) {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    CurrencyPill(sprite: "dna", value: store.dna.short)
                    CurrencyPill(sprite: "butterfly", value: "\(store.wings)")
                    Spacer()
                }
                Picker("種類", selection: $tab) {
                    Text("🧬 DNA 強化").tag(0)
                    Text("🦋 永久天賦").tag(1)
                }
                .pickerStyle(.segmented)

                Text(tab == 0 ? "用 DNA 購買，羽化後會重置。" : "用羽化得到的蝶翼購買，永遠不會消失。")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(tab == 0 ? UpgradeDef.dnaUpgrades : UpgradeDef.talents) { upgrade in
                    UpgradeRow(upgrade: upgrade) {
                        store.buy(upgrade)
                        sound.play(.buy)
                        boughtTick += 1
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: boughtTick) { _, _ in settings.hapticsEnabled }
    }
}

struct UpgradeRow: View {
    @Environment(GameStore.self) private var store
    let upgrade: UpgradeDef
    let onBuy: () -> Void

    var body: some View {
        let level = store.level(upgrade)
        let maxed = level >= upgrade.maxLevel
        let cost = upgrade.cost(at: level)
        HStack(spacing: 12) {
            Image(upgrade.sprite).resizable().scaledToFit().frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(upgrade.name).font(Theme.font(18))
                    Text("Lv \(level)/\(upgrade.maxLevel)")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Capsule().fill(Theme.ink.opacity(0.1)))
                }
                Text(upgrade.effect).font(.system(size: 13, weight: .semibold, design: .rounded)).opacity(0.75)
                // 等級格子
                HStack(spacing: 2) {
                    ForEach(0..<min(upgrade.maxLevel, 10), id: \.self) { i in
                        Capsule().fill(i < level ? Theme.lime : Theme.ink.opacity(0.12)).frame(height: 5)
                    }
                }
            }
            .foregroundStyle(Theme.ink)
            Spacer(minLength: 4)
            Button(action: onBuy) {
                if maxed {
                    Text("MAX").font(Theme.font(15))
                } else {
                    HStack(spacing: 3) {
                        Image(upgrade.currency == .dna ? "dna" : "butterfly").resizable().frame(width: 18, height: 18)
                        Text(cost.short).font(Theme.font(15)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    }
                }
            }
            .buttonStyle(AdButtonStyle(color: maxed ? .gray : (store.canBuy(upgrade) ? Theme.lime : .gray),
                                       fullWidth: false, fontSize: 15))
            .disabled(!store.canBuy(upgrade))
            .frame(width: 112)
        }
        .padding(12)
        .adCard(.white, cornerRadius: 18)
    }
}
