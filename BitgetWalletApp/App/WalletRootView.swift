import SwiftUI
import UIKit

enum WalletTab: String, CaseIterable, Identifiable {
    case home, market, trade, pay, wallet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .market: return "行情"
        case .trade: return "交易"
        case .pay: return "Pay"
        case .wallet: return "钱包"
        }
    }

    func icon(selected: Bool) -> String {
        switch self {
        case .home: return selected ? "house.fill" : "house"
        case .market: return "chart.xyaxis.line"
        case .trade: return "arrow.left.arrow.right"
        case .pay: return selected ? "dollarsign.circle.fill" : "dollarsign.circle"
        case .wallet: return selected ? "wallet.pass.fill" : "wallet.pass"
        }
    }
}

struct WalletRootView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var selection: WalletTab = .home
    @State private var drawerOpen = false
    @State private var drawerDrag: CGFloat = 0
    @State private var showDeposit = false
    @State private var showSearch = false
    @State private var showConsole = false
    @State private var toastText: String?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let drawerWidth = w * 0.80
            let rawProgress = (drawerOpen ? 1.0 : 0.0) + drawerDrag / max(drawerWidth, 1)
            let progress = max(0, min(1, rawProgress))

            ZStack(alignment: .leading) {
                // Left push-drawer
                WalletDrawerView(
                    onCopyAddress: { copyAddress() },
                    onAddWallet: {
                        closeDrawer()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showDeposit = true
                        }
                    },
                    onOpenSettings: {
                        closeDrawer()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showConsole = true
                        }
                    },
                    onDismiss: { closeDrawer() }
                )
                .frame(width: drawerWidth, height: geo.size.height)
                .offset(x: -drawerWidth * (1 - progress) * 0.15)
                .opacity(progress > 0.01 ? 1 : 0)

                // Main tab container pushed right by 80% when drawer opens
                ZStack(alignment: .bottom) {
                    Group {
                        switch selection {
                        case .home:
                            WalletHomeView(
                                onOpenDrawer: { openDrawer() },
                                onOpenDeposit: { showDeposit = true },
                                onOpenSearch: { showSearch = true },
                                onOpenConsole: { showConsole = true },
                                onSwitchTab: { tab in selection = tab }
                            )
                        case .market:
                            WalletMarketView(
                                onOpenDrawer: { openDrawer() },
                                onOpenSearch: { showSearch = true },
                                onOpenConsole: { showConsole = true }
                            )
                        case .trade:
                            WalletTradeView(
                                onOpenDrawer: { openDrawer() },
                                onOpenConsole: { showConsole = true }
                            )
                        case .pay:
                            WalletPayView(
                                onOpenDrawer: { openDrawer() },
                                onOpenDeposit: { showDeposit = true },
                                onOpenConsole: { showConsole = true }
                            )
                        case .wallet:
                            WalletAssetsView(
                                onOpenDrawer: { openDrawer() },
                                onOpenDeposit: { showDeposit = true },
                                onOpenSearch: { showSearch = true },
                                onCopyAddress: { copyAddress() },
                                onOpenConsole: { showConsole = true }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    WalletFloatingTabBar(selection: $selection)
                }
                .frame(width: w, height: geo.size.height)
                .background(WalletTheme.bg)
                .overlay {
                    if progress > 0.01 {
                        Color.white.opacity(0.45 * Double(progress))
                            .ignoresSafeArea()
                            .onTapGesture { closeDrawer() }
                    }
                }
                .shadow(color: Color.black.opacity(0.08 * Double(progress)), radius: 14, x: -6, y: 0)
                .offset(x: drawerWidth * progress)
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { val in
                            guard drawerOpen, abs(val.translation.width) > abs(val.translation.height) else { return }
                            drawerDrag = min(0, max(-drawerWidth, val.translation.width))
                        }
                        .onEnded { val in
                            guard drawerOpen else { return }
                            if val.translation.width < -drawerWidth * 0.25 {
                                closeDrawer()
                            } else {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.88)) {
                                    drawerDrag = 0
                                }
                            }
                        }
                )
            }
            .overlay(alignment: .top) {
                if let toastText {
                    Text(toastText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(WalletTheme.text.opacity(0.88), in: Capsule())
                        .padding(.top, 52)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .background(WalletTheme.bg.ignoresSafeArea())
        .sheet(isPresented: $showDeposit) {
            WalletDepositSheet(onCopyAddress: { copyAddress() })
                .environmentObject(store)
                .presentationDetents([.fraction(0.56), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(26)
        }
        .sheet(isPresented: $showSearch) {
            WalletSearchSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showConsole) {
            WalletConsoleView()
                .environmentObject(store)
        }
    }

    private func openDrawer() {
        drawerDrag = 0
        withAnimation(.easeOut(duration: 0.28)) {
            drawerOpen = true
        }
    }

    private func closeDrawer() {
        withAnimation(.easeOut(duration: 0.24)) {
            drawerOpen = false
            drawerDrag = 0
        }
    }

    private func copyAddress() {
        UIPasteboard.general.string = store.data.evmAddressFull
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeOut(duration: 0.2)) {
            toastText = "已复制 EVM 地址"
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation(.easeOut(duration: 0.22)) {
                toastText = nil
            }
        }
    }
}

/// Floating Liquid-Glass capsule Tab Bar matching the Bitget Wallet reference recording.
struct WalletFloatingTabBar: View {
    @Binding var selection: WalletTab
    @State private var bounceTab: WalletTab?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(WalletTab.allCases) { tab in
                let isSelected = selection == tab
                Button {
                    selection = tab
                    bounceTab = tab
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                        if bounceTab == tab { bounceTab = nil }
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon(selected: isSelected))
                            .font(.system(size: 19, weight: isSelected ? .semibold : .regular))
                            .foregroundStyle(
                                bounceTab == tab ? WalletTheme.cyan :
                                    (isSelected ? WalletTheme.text : WalletTheme.sub)
                            )
                            .scaleEffect(bounceTab == tab ? 1.15 : 1.0)
                            .frame(height: 22)
                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .medium : .regular))
                            .foregroundStyle(isSelected ? WalletTheme.text : WalletTheme.sub)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.26, dampingFraction: 0.65), value: bounceTab)
            }
        }
        .padding(.horizontal, 10)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .fill(Color.white.opacity(0.45))
                )
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.85), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 18, x: 0, y: 6)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
}
