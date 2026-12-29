import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home, market, trade, tradFi, assets

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .market: return "行情"
        case .trade: return "交易"
        case .tradFi: return "TradFi"
        case .assets: return "资产"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .market: return "chart.line.uptrend.xyaxis"
        case .trade: return "arrow.left.arrow.right"
        case .tradFi: return "square.stack.3d.up.fill"
        case .assets: return "creditcard.fill"
        }
    }
}

enum ActiveSheet: String, Identifiable {
    case console
    case dailyPicks

    var id: String { rawValue }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selection: AppTab
    @State private var tradeSegment: String
    @State private var activeSheet: ActiveSheet?
    @State private var showMascotMenu = false
    @State private var showProfile = false
    @State private var profileMounted = false
    @State private var profileDrag: CGFloat = 0

    /// Supports CI screenshot launches: `-initialTab market -tradeSegment 链上交易 -initialSheet console`.
    init() {
        let defaults = UserDefaults.standard
        let tabArg = defaults.string(forKey: "initialTab") ?? "home"
        let tab: AppTab
        switch tabArg {
        case "market": tab = .market
        case "trade": tab = .trade
        case "tradFi", "tradfi", "TradFi": tab = .tradFi
        case "assets": tab = .assets
        default: tab = .home
        }
        _selection = State(initialValue: tab)
        _tradeSegment = State(initialValue: defaults.string(forKey: "tradeSegment") ?? "合约")
        let sheetArg = defaults.string(forKey: "initialSheet") ?? ""
        switch sheetArg {
        case "console": _activeSheet = State(initialValue: .console)
        case "dailyPicks": _activeSheet = State(initialValue: .dailyPicks)
        default: _activeSheet = State(initialValue: nil)
        }
        let profileAtLaunch = sheetArg == "profile"
        _showProfile = State(initialValue: profileAtLaunch)
        _profileMounted = State(initialValue: profileAtLaunch)
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let progress = max(0, min(1, (showProfile ? 1 : 0) - profileDrag / max(w, 1)))
            ZStack(alignment: .bottom) {
                Group {
                    switch selection {
                    case .home:
                        HomeView(
                            onNavigate: { tab, segment in
                                if !segment.isEmpty {
                                    tradeSegment = segment
                                }
                                selection = tab
                            },
                            onOpenProfile: { openProfile() }
                        )
                    case .market:
                        MarketView(
                            onOpenChainTrade: {
                                tradeSegment = "链上交易"
                                selection = .trade
                            },
                            onOpenSpotTrade: {
                                tradeSegment = "现货"
                                selection = .trade
                            }
                        )
                    case .trade:
                        TradeView(segment: $tradeSegment)
                    case .tradFi:
                        TradFiView(onStart: {
                            tradeSegment = "现货"
                            selection = .trade
                        })
                    case .assets:
                        AssetsView(onOpenConsole: { activeSheet = .console })
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .offset(x: -0.30 * w * progress)
                .overlay {
                    Color.black.opacity(0.07 * Double(progress))
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                SimTabBar(selection: $selection)
                    .offset(x: -0.30 * w * progress)

                if profileMounted {
                    ProfileView(
                        onBack: { closeProfile() },
                        onNavigate: { tab, segment in
                            closeProfile()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                                if !segment.isEmpty {
                                    tradeSegment = segment
                                }
                                selection = tab
                            }
                        }
                    )
                    .environmentObject(store)
                    .frame(width: w, height: h, alignment: .top)
                    .background(Theme.bg)
                    .clipShape(RoundedRectangle(cornerRadius: 46 * (1 - progress), style: .continuous))
                    .shadow(color: Color.black.opacity(0.10), radius: 18, x: -8, y: 0)
                    .offset(x: (1 - progress) * w)
                    .ignoresSafeArea(edges: .bottom)
                    .zIndex(10)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { value in
                                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                                profileDrag = max(0, min(value.translation.width, w))
                            }
                            .onEnded { value in
                                let predicted = value.predictedEndTranslation.width
                                if value.translation.width > 0.25 * w || predicted > 0.45 * w {
                                    withAnimation(.easeOut(duration: 0.22)) {
                                        profileDrag = w
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                                        showProfile = false
                                        profileMounted = false
                                        profileDrag = 0
                                    }
                                } else {
                                    withAnimation(.easeOut(duration: 0.28)) {
                                        profileDrag = 0
                                    }
                                }
                            }
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .bottomTrailing) {
                Button {
                    showMascotMenu = true
                } label: {
                    MascotBadge(size: 26)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 5)
                .padding(.bottom, 98)
                .opacity(profileMounted ? 0 : 1)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .confirmationDialog("小助手", isPresented: $showMascotMenu, titleVisibility: .visible) {
            Button("演示数据控制台") { activeSheet = .console }
            Button("每日精选") { activeSheet = .dailyPicks }
            Button("取消", role: .cancel) {}
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .console:
                NavigationStack {
                    DemoDataConsoleView()
                        .environmentObject(store)
                }
            case .dailyPicks:
                DailyPicksSheet()
                    .environmentObject(store)
            }
        }
    }

    private func openProfile() {
        profileDrag = 0
        profileMounted = true
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.38)) {
                showProfile = true
            }
        }
    }

    private func closeProfile() {
        withAnimation(.easeOut(duration: 0.30)) {
            showProfile = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            if !showProfile {
                profileMounted = false
                profileDrag = 0
            }
        }
    }
}

struct SimTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    selection = tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 20, weight: .bold))
                            .frame(height: 22)
                        Text(tab.title)
                            .font(.system(size: 11, weight: selection == tab ? .semibold : .regular))
                    }
                    .foregroundStyle(selection == tab ? Theme.text : Theme.tabInactive)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 4)
        )
        .padding(.horizontal, 18)
        .padding(.bottom, 2)
    }
}
