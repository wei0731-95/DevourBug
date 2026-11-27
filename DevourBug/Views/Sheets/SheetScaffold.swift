import SwiftUI

/// 所有 sheet 共用的外框：標題、關閉按鈕、廣告風格的背景。
struct SheetScaffold<Content: View>: View {
    let title: String
    let sprite: String
    var color: Color = Theme.sky
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(sprite).resizable().scaledToFit().frame(width: 40, height: 40)
                OutlinedText(title, size: 28)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark") }
                    .buttonStyle(RoundButtonStyle(size: 40))
                    .accessibilityLabel("關閉")
            }
            .padding(.horizontal, 18).padding(.top, 20).padding(.bottom, 12)
            ScrollView {
                content
                    .padding(.horizontal, 16)
                    .padding(.bottom, 30)
            }
        }
        .background(
            LinearGradient(colors: [color, color.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .presentationDragIndicator(.visible)
    }
}
