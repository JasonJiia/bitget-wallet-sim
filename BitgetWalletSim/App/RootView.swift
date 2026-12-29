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
    @State private var showProfileCover = false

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
        _showProfileCover = State(initialValue: sheetArg == "profile")
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selection {
                case .home:
                    HomeView(onNavigate: { tab, segment in
                        if !segment.isEmpty {
                            tradeSegment = segment
                        }
                        selection = tab
                    })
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

            SimTabBar(selection: $selection)
        }
        .background(Theme.bg.ignoresSafeArea())
        .overlay(alignment: .bottomTrailing) {
            Button {
                showMascotMenu = true
            } label: {
                MascotBadge(size: 26)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 5)
            .padding(.bottom, 98)
        }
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
        .fullScreenCover(isPresented: $showProfileCover) {
            ProfileView(
                onBack: { showProfileCover = false },
                onNavigate: { tab, segment in
                    showProfileCover = false
                    if !segment.isEmpty {
                        tradeSegment = segment
                    }
                    selection = tab
                }
            )
            .environmentObject(store)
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
