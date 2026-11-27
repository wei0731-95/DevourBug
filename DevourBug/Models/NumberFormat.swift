import Foundation

/// 增量遊戲的數字很快就會大到天文數字。這裡用手遊常見的 K / M / B / T，
/// 再往上用 aa、ab、ac…（每一級 ×1000），永遠不會出現一長串零。
nonisolated enum NumberFormat {
    private static let named = ["", "K", "M", "B", "T"]

    static func unit(for group: Int) -> String {
        if group < named.count { return named[group] }
        let index = group - named.count          // 0 → aa, 1 → ab …
        let letters = Array("abcdefghijklmnopqrstuvwxyz")
        let first = letters[min(index / 26, 25)]
        let second = letters[index % 26]
        return String([first, second])
    }

    /// - Parameter fraction: 小於 10 時是否顯示一位小數（例如每秒 +0.5）。
    static func short(_ value: Double, fraction: Bool = false) -> String {
        guard value.isFinite else { return "∞" }
        if value < 0 { return "-" + short(-value, fraction: fraction) }
        if value < 1000 {
            if fraction && value < 10 && value.truncatingRemainder(dividingBy: 1) != 0 {
                return String(format: "%.1f", (value * 10).rounded(.down) / 10)
            }
            return String(Int(value.rounded(.down)))
        }
        let group = Int(log10(value) / 3)
        let mantissa = value / pow(10, Double(group * 3))
        let digits = mantissa < 10 ? 2 : (mantissa < 100 ? 1 : 0)
        let factor = pow(10, Double(digits))
        let truncated = (mantissa * factor).rounded(.down) / factor
        return String(format: "%.\(digits)f", truncated) + unit(for: group)
    }

    static func duration(_ seconds: Double) -> String {
        let s = Int(seconds)
        if s < 60 { return "\(s) 秒" }
        if s < 3600 { return "\(s / 60) 分 \(s % 60) 秒" }
        return "\(s / 3600) 小時 \(s % 3600 / 60) 分"
    }
}

extension Double {
    var short: String { NumberFormat.short(self) }
}
