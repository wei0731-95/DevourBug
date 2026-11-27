/// 原創的遊戲主題曲（A 小調、120 BPM、4 小節循環），用程式產生音符。
///
/// 聲部：
/// 0. 大鼓＋貝斯　1. 主旋律　2. 小鼓＋鈸　3. 琶音
/// 狩獵時越進化，開啟的聲部越多，音樂就越熱鬧。
nonisolated enum Song {
    static let stepDuration = 0.125   // 十六分音符

    static let steps: [[MusicNote]] = {
        var steps = Array(repeating: [MusicNote](), count: 64)

        // 和弦進行 Am – F – C – G
        let roots = [45, 41, 48, 43]
        let chords: [[Int]] = [[81, 84, 88, 84], [77, 81, 84, 81], [84, 88, 91, 88], [79, 83, 86, 83]]

        // 主旋律（step: midi）
        let melody: [[Int: Int]] = [
            [0: 69, 2: 72, 4: 76, 6: 81, 8: 79, 10: 76, 12: 72, 14: 74],
            [0: 77, 3: 81, 6: 84, 8: 81, 10: 79, 12: 77, 14: 76],
            [0: 76, 2: 79, 4: 84, 6: 79, 8: 76, 10: 79, 12: 81, 14: 79],
            [0: 74, 3: 79, 6: 83, 8: 86, 12: 83],
        ]

        for bar in 0..<4 {
            let base = bar * 16
            let root = roots[bar]
            // 大鼓與貝斯
            for s in [0, 8] { steps[base + s].append(MusicNote(midi: 0, instrument: .kick, layer: 0)) }
            steps[base + 10].append(MusicNote(midi: 0, instrument: .kick, layer: 2))
            for (s, offset) in [(0, 0), (3, 12), (6, 0), (8, 0), (11, 12), (14, 7)] {
                steps[base + s].append(MusicNote(midi: root + offset, instrument: .bass, layer: 0))
            }
            // 旋律
            for (s, note) in melody[bar] {
                steps[base + s].append(MusicNote(midi: note, instrument: .lead, layer: 1))
            }
            // 小鼓與鈸
            for s in [4, 12] { steps[base + s].append(MusicNote(midi: 0, instrument: .snare, layer: 2)) }
            for s in stride(from: 2, to: 16, by: 4) { steps[base + s].append(MusicNote(midi: 0, instrument: .hat, layer: 2)) }
            // 琶音
            for s in 0..<16 {
                steps[base + s].append(MusicNote(midi: chords[bar][s % 4], instrument: .arp, layer: 3))
            }
        }
        return steps
    }()
}
