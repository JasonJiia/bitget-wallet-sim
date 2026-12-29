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
}

struct WalletRootView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var selection: WalletTab = .home
    @State private var drawerOpen = false
    @State private var drawerDrag: CGFloat = 0
    @State private var showDeposit = false
    @State private var showSearch = false
    @State private var showConsole = false
    @State private var showAmountEditor = false
    @State private var homeScrolledDown = false
    @State private var homeScrollTopToken = 0
    @State private var toastText: String?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let safeTop = geo.safeAreaInsets.top
            let statusCenterY: CGFloat = {
                if safeTop >= 54 { return 29.0 }      // Dynamic Island (59pt/62pt)
                if safeTop >= 40 { return 25.0 }      // Notched iPhones (44/47/48pt -> official 24.9pt)
                return max(safeTop * 0.5, 10.0)       // Classic status bar (20pt)
            }()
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
                    onOpenAmountEditor: {
                        closeDrawer()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showAmountEditor = true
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
                .offset(x: -drawerWidth * (1 - progress) * 0.14)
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
                                onOpenAmountEditor: { showAmountEditor = true },
                                onCopyAddress: { copyAddress() },
                                onSwitchTab: { tab in selection = tab },
                                isScrolledDown: $homeScrolledDown,
                                scrollToTopToken: homeScrollTopToken
                            )
                        case .market:
                            WalletMarketView(
                                onOpenDrawer: { openDrawer() },
                                onOpenSearch: { showSearch = true }
                            )
                        case .trade:
                            WalletTradeView(
                                onOpenDrawer: { openDrawer() }
                            )
                        case .pay:
                            WalletPayView(
                                onOpenDrawer: { openDrawer() },
                                onOpenDeposit: { showDeposit = true }
                            )
                        case .wallet:
                            WalletAssetsView(
                                onOpenDrawer: { openDrawer() },
                                onOpenDeposit: { showDeposit = true },
                                onOpenSearch: { showSearch = true },
                                onCopyAddress: { copyAddress() },
                                onOpenAmountEditor: { showAmountEditor = true }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    WalletFloatingTabBar(
                        selection: $selection,
                        homeScrolledDown: homeScrolledDown,
                        onTapHomeScrollTop: {
                            homeScrollTopToken += 1
                            withAnimation(.easeOut(duration: 0.2)) {
                                homeScrolledDown = false
                            }
                        }
                    )
                }
                .frame(width: w, height: geo.size.height)
                .background(WalletTheme.bg)
                .overlay(alignment: .top) {
                    WalletBrandHeaderMark(onLongPress: { showConsole = true })
                        .frame(height: 16)
                        .offset(y: statusCenterY - safeTop - 8)
                }
                .overlay {
                    if progress > 0.01 {
                        Color.black.opacity(0.14 * Double(progress))
                            .ignoresSafeArea()
                            .onTapGesture { closeDrawer() }
                    }
                }
                .shadow(color: Color.black.opacity(0.10 * Double(progress)), radius: 14, x: -6, y: 0)
                .offset(x: drawerWidth * progress)
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { val in
                            guard abs(val.translation.width) > abs(val.translation.height) else { return }
                            if drawerOpen {
                                drawerDrag = min(0, max(-drawerWidth, val.translation.width))
                            } else if val.startLocation.x < 28 && val.translation.width > 0 {
                                drawerDrag = min(drawerWidth, max(0, val.translation.width))
                            }
                        }
                        .onEnded { val in
                            if drawerOpen {
                                if val.translation.width < -drawerWidth * 0.25 {
                                    closeDrawer()
                                } else {
                                    withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
                                        drawerDrag = 0
                                    }
                                }
                            } else if val.startLocation.x < 28 {
                                if val.translation.width > drawerWidth * 0.25 {
                                    withAnimation(.easeOut(duration: 0.24)) {
                                        drawerOpen = true
                                        drawerDrag = 0
                                    }
                                } else {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                                        drawerDrag = 0
                                    }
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
        .onChange(of: selection) { _, newTab in
            if newTab == .wallet {
                store.triggerWalletTabSync()
            }
        }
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
        .sheet(isPresented: $showAmountEditor) {
            WalletAmountEditorSheet(onOpenAdvanced: {
                showAmountEditor = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                    showConsole = true
                }
            })
            .environmentObject(store)
            .presentationDetents([.large, .fraction(0.82)])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(26)
        }
        .sheet(isPresented: $showConsole) {
            WalletConsoleView()
                .environmentObject(store)
        }
    }

    private func openDrawer() {
        drawerDrag = 0
        withAnimation(.easeOut(duration: 0.26)) {
            drawerOpen = true
        }
    }

    private func closeDrawer() {
        withAnimation(.easeOut(duration: 0.22)) {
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

/// Floating Liquid-Glass capsule Tab Bar with official monochrome vector micro-animations (~250ms).
/// Selected icons always remain pure `#0D0E12` (never flash cyan or scale up 1.15x).
struct WalletFloatingTabBar: View {
    @Binding var selection: WalletTab
    let homeScrolledDown: Bool
    let onTapHomeScrollTop: () -> Void

    @State private var animProgress: [WalletTab: CGFloat] = [
        .home: 1, .market: 1, .trade: 1, .pay: 1, .wallet: 1
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(WalletTab.allCases) { tab in
                let isSelected = selection == tab
                let showBackToTop = (tab == .home && isSelected && homeScrolledDown)
                let progress = animProgress[tab] ?? 1.0

                Button {
                    if showBackToTop {
                        onTapHomeScrollTop()
                    } else {
                        selection = tab
                        triggerTabAnimation(tab)
                    }
                } label: {
                    VStack(spacing: 3) {
                        tabIconView(tab: tab, selected: isSelected, showBackToTop: showBackToTop, progress: progress)
                            .frame(width: 24, height: 22)
                        Text(showBackToTop ? "回到顶部" : tab.title)
                            .font(.system(size: 10, weight: isSelected ? .medium : .regular))
                            .foregroundStyle(isSelected ? WalletTheme.text : WalletTheme.sub)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .fill(Color.white.opacity(0.18))
                )
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.82), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 6)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func triggerTabAnimation(_ tab: WalletTab) {
        animProgress[tab] = 0.0
        withAnimation(.easeOut(duration: 0.25)) {
            animProgress[tab] = 1.0
        }
    }

    @ViewBuilder
    private func tabIconView(tab: WalletTab, selected: Bool, showBackToTop: Bool, progress: CGFloat) -> some View {
        let color = selected ? WalletTheme.text : WalletTheme.sub
        switch tab {
        case .home:
            if showBackToTop {
                ZStack {
                    Circle().stroke(WalletTheme.text, lineWidth: 1.7).frame(width: 20, height: 20)
                    Image(systemName: "arrow.up")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(WalletTheme.text)
                }
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            } else {
                Image(systemName: selected ? "house.fill" : "house")
                    .font(.system(size: 19, weight: selected ? .semibold : .regular))
                    .foregroundStyle(color)
            }
        case .market:
            MarketTabVectorIcon(selected: selected, progress: selected ? progress : 1.0, color: color)
        case .trade:
            TradeTabVectorIcon(selected: selected, progress: selected ? progress : 1.0, color: color)
        case .pay:
            PayTabVectorIcon(selected: selected, progress: selected ? progress : 1.0, color: color)
        case .wallet:
            WalletTabBoxIcon(selected: selected, progress: selected ? progress : 1.0, color: color)
        }
    }
}

/// Market icon: L-shaped coordinate axis + polyline drawn left-to-right on selection.
private struct MarketTabVectorIcon: View {
    let selected: Bool
    let progress: CGFloat
    let color: Color

    var body: some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 3.5, y: 3))
                p.addLine(to: CGPoint(x: 3.5, y: 18.5))
                p.addLine(to: CGPoint(x: 20.5, y: 18.5))
            }
            .stroke(color, style: StrokeStyle(lineWidth: selected ? 1.9 : 1.45, lineCap: .round, lineJoin: .round))

            Path { p in
                p.move(to: CGPoint(x: 6.5, y: 14.5))
                p.addLine(to: CGPoint(x: 10.5, y: 10.0))
                p.addLine(to: CGPoint(x: 14.0, y: 13.0))
                p.addLine(to: CGPoint(x: 19.5, y: 6.2))
            }
            .trim(from: 0, to: selected ? max(0.05, progress) : 1.0)
            .stroke(color, style: StrokeStyle(lineWidth: selected ? 2.1 : 1.5, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 24, height: 22)
    }
}

/// Trade icon: opposing horizontal arrows sliding smoothly across each other on selection.
private struct TradeTabVectorIcon: View {
    let selected: Bool
    let progress: CGFloat
    let color: Color

    var body: some View {
        let shift = selected ? (1.0 - progress) * 4.5 : 0.0
        let lw: CGFloat = selected ? 2.0 : 1.5
        ZStack {
            // Top right-pointing arrow
            Path { p in
                p.move(to: CGPoint(x: 4.5, y: 8))
                p.addLine(to: CGPoint(x: 19.5, y: 8))
                p.move(to: CGPoint(x: 15.5, y: 4.5))
                p.addLine(to: CGPoint(x: 19.5, y: 8))
                p.addLine(to: CGPoint(x: 15.5, y: 11.5))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
            .offset(x: -shift)

            // Bottom left-pointing arrow
            Path { p in
                p.move(to: CGPoint(x: 19.5, y: 14.5))
                p.addLine(to: CGPoint(x: 4.5, y: 14.5))
                p.move(to: CGPoint(x: 8.5, y: 11))
                p.addLine(to: CGPoint(x: 4.5, y: 14.5))
                p.addLine(to: CGPoint(x: 8.5, y: 18))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
            .offset(x: shift)
        }
        .frame(width: 24, height: 22)
    }
}

/// Pay icon: circular `$` coin performing a crisp horizontal Y-axis flip into solid black circle with white `$`.
private struct PayTabVectorIcon: View {
    let selected: Bool
    let progress: CGFloat
    let color: Color

    var body: some View {
        let angle = selected ? (1.0 - progress) * 180.0 : 0.0
        ZStack {
            if selected {
                Circle()
                    .fill(WalletTheme.text)
                    .frame(width: 19.5, height: 19.5)
                Text("$")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .stroke(color, lineWidth: 1.5)
                    .frame(width: 19, height: 19)
                Text("$")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(color)
            }
        }
        .rotation3DEffect(.degrees(Double(angle)), axis: (x: 0, y: 1, z: 0))
        .frame(width: 24, height: 22)
    }
}

/// Official Wallet tab icon: rounded rectangle containing the Bitget Wallet `>` chevron.
/// On selection, fills solid black and slides white `>` in smoothly from the left.
private struct WalletTabBoxIcon: View {
    let selected: Bool
    let progress: CGFloat
    let color: Color

    var body: some View {
        ZStack {
            if selected {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(WalletTheme.text)
                    .frame(width: 21, height: 17)
                WalletChevronShape()
                    .fill(.white)
                    .frame(width: 8, height: 10)
                    .offset(x: -7.0 * (1.0 - progress))
            } else {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(color, lineWidth: 1.5)
                    .frame(width: 21, height: 17)
                WalletChevronShape()
                    .fill(color)
                    .frame(width: 8, height: 10)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 4.5, style: .continuous))
        .frame(width: 24, height: 22)
    }
}
