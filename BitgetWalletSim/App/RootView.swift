import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home, market, swap, discover, profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .market: return "行情"
        case .swap: return "兑换"
        case .discover: return "发现"
        case .profile: return "我的"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .market: return "chart.line.uptrend.xyaxis"
        case .swap: return "arrow.left.arrow.right"
        case .discover: return "safari.fill"
        case .profile: return "person.fill"
        }
    }
}

struct RootView: View {
    @State private var selection: AppTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selection {
                case .home: HomeView()
                case .market: MarketView()
                case .swap: SwapView()
                case .discover: DiscoverView()
                case .profile: ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            SimTabBar(selection: $selection)
        }
        .background(Theme.background.ignoresSafeArea())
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
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 20, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(selection == tab ? Theme.textPrimary : Theme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 4)
                }
                .buttonStyle(.plain)
            }
        }
        .background(
            Theme.card
                .overlay(alignment: .top) {
                    Rectangle().fill(Theme.divider).frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
