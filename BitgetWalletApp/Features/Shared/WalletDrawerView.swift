import SwiftUI

/// Left-side 80%-width push drawer matching the Bitget Wallet reference recording.
struct WalletDrawerView: View {
    @EnvironmentObject private var store: WalletStore
    let onCopyAddress: () -> Void
    let onAddWallet: () -> Void
    let onOpenAmountEditor: () -> Void
    let onOpenSettings: () -> Void
    let onDismiss: () -> Void

    private var mainItems: [(icon: String, title: String, trailing: String?)] {
        [
            ("slider.horizontal.3", "钱包管理", nil),
            ("info_shield", "安全中心", "\(store.data.securityBadgeCount)"),
            ("person", "个人主页", nil),
            ("bell", "消息", nil),
            ("person.badge.plus", "邀请中心", nil),
            ("star", "我的收藏", nil),
            ("clock.arrow.circlepath", "最近使用", nil)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top profile row
            HStack(alignment: .center) {
                RobotAvatarView(size: 52)
                Spacer()
                Button {
                    onAddWallet()
                } label: {
                    Text("添加")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(WalletTheme.text)
                        .padding(.horizontal, 14)
                        .frame(height: 30)
                        .background(WalletTheme.card, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 20)

            // Account email & EVM address row
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.data.emailMasked)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(WalletTheme.text)
                        .lineLimit(1)
                    Text("EVM: \(store.data.evmAddressShort)")
                        .font(.system(size: 12))
                        .foregroundStyle(WalletTheme.sub)
                        .monospacedDigit()
                }
                Spacer(minLength: 8)
                Button {
                    onCopyAddress()
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(WalletTheme.sub)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 16)
            .padding(.bottom, 22)

            // Main menu items
            VStack(spacing: 4) {
                ForEach(mainItems, id: \.title) { item in
                    Button {
                        if item.title == "钱包管理" {
                            onOpenAmountEditor()
                        } else {
                            onDismiss()
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Group {
                                if item.icon == "info_shield" {
                                    ZStack {
                                        Image(systemName: "shield")
                                            .font(.system(size: 18, weight: .regular))
                                        Text("i")
                                            .font(.system(size: 10, weight: .semibold))
                                            .offset(y: 0.5)
                                    }
                                    .foregroundStyle(WalletTheme.text)
                                } else {
                                    Image(systemName: item.icon)
                                        .font(.system(size: 18, weight: .regular))
                                        .foregroundStyle(WalletTheme.text)
                                }
                            }
                            .frame(width: 24, alignment: .center)
                            Text(item.title)
                                .font(.system(size: 16, weight: .regular))
                                .foregroundStyle(WalletTheme.text)
                            Spacer()
                            if let trailing = item.trailing {
                                Text(trailing)
                                    .font(.system(size: 14))
                                    .foregroundStyle(WalletTheme.sub)
                            }
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(WalletTheme.muted)
                        }
                        .frame(height: 50)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer(minLength: 16)

            // Bottom pinned items
            VStack(spacing: 4) {
                Button {
                    onOpenSettings()
                } label: {
                    drawerFooterRow(icon: "gearshape", title: "设置")
                }
                .buttonStyle(.plain)

                Button {
                    onDismiss()
                } label: {
                    drawerFooterRow(icon: "headphones", title: "获取帮助")
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 26)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(WalletTheme.bg.ignoresSafeArea())
    }

    private func drawerFooterRow(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(WalletTheme.text)
                .frame(width: 24, alignment: .center)
            Text(title)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(WalletTheme.text)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(WalletTheme.muted)
        }
        .frame(height: 48)
        .contentShape(Rectangle())
    }
}
