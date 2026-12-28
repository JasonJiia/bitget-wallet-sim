import SwiftUI

struct SwapView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: "arrow.left.arrow.right.circle")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.accent)
                Text("兑换")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("待参考截图到位后按 Bitget Wallet 原版还原")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle("兑换")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
