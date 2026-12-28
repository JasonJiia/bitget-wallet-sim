import SwiftUI

struct DiscoverView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: "safari")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.accent)
                Text("发现")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("待参考截图到位后按 Bitget Wallet 原版还原")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle("发现")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
