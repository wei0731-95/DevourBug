import SwiftUI

/// 蟲巢合成盤：把同等級的蟲拖在一起，合成下一個物種。
struct NestBoard: View {
    @Environment(GameStore.self) private var store
    @Environment(GameSettings.self) private var settings
    @Environment(SoundManager.self) private var sound

    @State private var dragging: Int?
    @State private var dragOffset: CGSize = .zero
    @State private var hoverTarget: Int?
    @State private var mergeTick = 0

    private let columns = 4
    private let spacing: CGFloat = 8

    var body: some View {
        let rows = Int(ceil(Double(store.slotCount) / Double(columns)))
        GeometryReader { geo in
            let cell = (geo.size.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
            ZStack(alignment: .topLeading) {
                ForEach(0..<store.slotCount, id: \.self) { index in
                    slotBackground(index: index)
                        .frame(width: cell, height: cell)
                        .position(center(of: index, cell: cell))
                }
                ForEach(0..<store.slotCount, id: \.self) { index in
                    if store.nest.indices.contains(index), store.nest[index] > 0 {
                        CreatureCell(level: store.nest[index], slot: index,
                                     isDragging: dragging == index,
                                     isPartner: isPartner(index))
                            .frame(width: cell, height: cell)
                            .position(center(of: index, cell: cell))
                            .offset(dragging == index ? dragOffset : .zero)
                            .zIndex(dragging == index ? 10 : 1)
                            .gesture(dragGesture(index: index, cell: cell))
                    }
                }
            }
            .coordinateSpace(.named("board"))
        }
        .aspectRatio(CGFloat(columns) / CGFloat(rows), contentMode: .fit)
        .sensoryFeedback(.impact(weight: .heavy), trigger: mergeTick) { _, _ in settings.hapticsEnabled }
    }

    private func slotBackground(index: Int) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color(red: 0.38, green: 0.24, blue: 0.14))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.25), lineWidth: 2))
            .overlay {
                if hoverTarget == index && dragging != nil && dragging != index {
                    RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.gold, lineWidth: 4)
                }
            }
    }

    private func isPartner(_ index: Int) -> Bool {
        guard let dragging, dragging != index, store.nest.indices.contains(dragging) else { return false }
        return store.nest[index] == store.nest[dragging] && store.nest[index] < GameStore.maxLevel
    }

    private func center(of index: Int, cell: CGFloat) -> CGPoint {
        let col = index % columns, row = index / columns
        return CGPoint(x: CGFloat(col) * (cell + spacing) + cell / 2,
                       y: CGFloat(row) * (cell + spacing) + cell / 2)
    }

    private func slot(at point: CGPoint, cell: CGFloat) -> Int? {
        let col = Int(point.x / (cell + spacing)), row = Int(point.y / (cell + spacing))
        guard point.x >= 0, point.y >= 0, col < columns else { return nil }
        let index = row * columns + col
        return index < store.slotCount ? index : nil
    }

    private func dragGesture(index: Int, cell: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named("board"))
            .onChanged { value in
                if dragging == nil { sound.play(.button) }
                dragging = index
                dragOffset = value.translation
                hoverTarget = slot(at: value.location, cell: cell)
            }
            .onEnded { value in
                let target = slot(at: value.location, cell: cell)
                var merged = false
                if let target {
                    let result = store.move(from: index, to: target)
                    if case .merged(let level) = result {
                        merged = true
                        mergeTick += 1
                        sound.play(.merge(level: level))
                    }
                }
                if merged || target == nil || target == index {
                    withAnimation(.spring(duration: 0.3)) { dragOffset = .zero }
                } else {
                    dragOffset = .zero
                }
                dragging = nil
                hoverTarget = nil
            }
    }
}

/// 一格裡的蟲：會呼吸般上下晃動，剛合成或剛孵化時會彈一下。
struct CreatureCell: View {
    @Environment(GameStore.self) private var store
    let level: Int
    let slot: Int
    let isDragging: Bool
    let isPartner: Bool

    var body: some View {
        let form = Evolution.forms[min(level, Evolution.forms.count) - 1]
        ZStack {
            if isPartner {
                RoundedRectangle(cornerRadius: 16).fill(Theme.gold.opacity(0.45))
                    .phaseAnimator([0.6, 1.0]) { c, o in c.opacity(o) } animation: { _ in .easeInOut(duration: 0.4) }
            }
            SpriteImage(name: form.sprite)
                .padding(10)
                .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: 3)
                .phaseAnimator([0.0, 1.0]) { content, phase in
                    content.offset(y: -3 * phase).scaleEffect(x: 1 + 0.03 * phase, y: 1 - 0.03 * phase, anchor: .bottom)
                } animation: { _ in .easeInOut(duration: 0.7 + Double(slot % 3) * 0.1) }
                .keyframeAnimator(initialValue: 1.0, trigger: popTrigger) { content, s in
                    content.scaleEffect(s)
                } keyframes: { _ in
                    CubicKeyframe(1.45, duration: 0.12)
                    SpringKeyframe(1.0, duration: 0.35, spring: .bouncy)
                }
            Text("Lv\(level)")
                .font(Theme.font(12))
                .foregroundStyle(.white)
                .padding(.horizontal, 6).padding(.vertical, 1)
                .background(Capsule().fill(levelColor).overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 1.5)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(3)
        }
        .scaleEffect(isDragging ? 1.18 : 1)
        .animation(.spring(duration: 0.2), value: isDragging)
        .contentShape(Rectangle())
        .accessibilityLabel("Lv\(level) \(form.name)")
    }

    /// 合成或孵化到這一格時改變，觸發彈跳動畫。
    private var popTrigger: String {
        var key = ""
        if let merge = store.lastMerge, merge.slot == slot { key += merge.id.uuidString }
        if let spawned = store.spawnedSlot, spawned.slot == slot { key += spawned.id.uuidString }
        return key
    }

    private var levelColor: Color {
        let colors: [Color] = [.gray, Theme.lime, Theme.sky, Theme.grape, Theme.tangerine, Theme.cherry]
        return colors[min(colors.count - 1, (level - 1) / 3)]
    }
}
