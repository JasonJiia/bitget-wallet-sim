import SwiftUI

/// Profile ("V0" account) page — rebuilt from the second half of the new reference recording 123.mp4.
struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    let onBack: () -> Void
    var onNavigate: ((AppTab, String) -> Void)? = nil
    @State private var showDeposit = false

    private let quickEntries: [(title: String, icon: String, hot: Bool)] = [
        ("理财狂欢季", "chart.line.uptrend.xyaxis", true),
        ("福利中心", "gift.fill", false),
        ("邀请好友", "person.badge.plus", false),
        ("合约活动", "doc.text.fill", false),
        ("C2C买币", "person.2.fill", false),
        ("编辑", "square.and.pencil", false)
    ]

    private let commonEntries: [(title: String, icon: String)] = [
        ("闪兑", "arrow.left.arrow.right"),
        ("充值", "arrow.down.to.line"),
        ("Crypto Card", "creditcard.fill"),
        ("活动中心", "sparkles"),
        ("打新专区", "seal.fill"),
        ("Bitget 支付", "dollarsign.circle.fill"),
        ("PoolX", "drop.fill"),
        ("俱乐部争霸赛", "crown.fill"),
        ("Super Pairs", "circle.hexagongrid.fill"),
        ("合约", "chart.bar.fill"),
        ("Launchpool", "leaf.fill"),
        ("策略交易", "wand.and.stars"),
        ("美股热点雷达", "dot.radiowaves.left.and.right"),
        ("一百万奖励", "gift.circle.fill"),
        ("选股器", "slider.horizontal.3"),
        ("免开户资金托管", "building.columns.fill"),
        ("MCP", "puzzlepiece.extension.fill")
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                topBar
                userBlock
                vipCard
                securityHint
                quickSection
                commonSection
                aboutRow
            }
            .padding(.bottom, 40)
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(isPresented: $showDeposit) {
            FundsSheet(action: .deposit)
                .environmentObject(store)
        }
    }

    private func handleCommon(_ title: String) {
        switch title {
        case "闪兑":
            onNavigate?(.trade, "闪兑")
        case "充值":
            showDeposit = true
        case "合约":
            onNavigate?(.trade, "合约")
        default:
            break
        }
    }

    private var topBar: some View {
        HStack(spacing: 16) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 28, height: 32)
            }
            .buttonStyle(.plain)
            Spacer()
            Image(systemName: "person.badge.plus")
            Image(systemName: "qrcode.viewfinder")
            Image(systemName: "headphones")
            Image(systemName: "gearshape.fill")
        }
        .font(.system(size: 17, weight: .medium))
        .foregroundStyle(Theme.text)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var userBlock: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.tile)
                BitgetLogoMark(size: 38)
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 3) {
                Text("UID: 9667482021")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Text("BGUSER-9P0EVPBJ")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text("已认证")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.up)
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(Theme.up.opacity(0.8), lineWidth: 0.8)
                    )
            }
            Spacer(minLength: 4)
            Image(systemName: "arrow.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.text)
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var vipCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("VIP 0")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            Text("下一级享20%现货费率折扣")
                .font(.system(size: 13))
                .foregroundStyle(Theme.sub)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.sub.opacity(0.22))
                    Capsule()
                        .fill(Theme.text)
                        .frame(width: max(geo.size.width * 0.03, 6))
                }
            }
            .frame(height: 3)
            .padding(.vertical, 2)
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Text("近30天平均资产")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Image(systemName: "info.circle")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Text("1 / 30,000 USDT")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.text)
            }
        }
        .padding(14)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var securityHint: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle()
                    .fill(Theme.tile)
                    .frame(width: 30, height: 30)
                Image(systemName: "lock.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("您的账户安全设置弱于多数用户，推荐您设置：")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
                HStack(spacing: 12) {
                    Text("通行密钥")
                    Text("谷歌验证")
                    Text("防钓鱼码")
                }
                .font(.system(size: 13))
                .foregroundStyle(Theme.up)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var quickSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("快捷入口")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.square.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                    Text("添加到首页")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sub)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 18) {
                ForEach(quickEntries.indices, id: \.self) { index in
                    let item = quickEntries[index]
                    VStack(spacing: 6) {
                        Text(item.hot ? "HOT" : " ")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Theme.text)
                            .frame(height: 10)
                        Image(systemName: item.icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(Theme.text)
                            .frame(height: 24)
                        Text(item.title)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.text)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 26)
    }

    private var commonSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("常用功能")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.text)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 18) {
                ForEach(commonEntries.indices, id: \.self) { index in
                    let item = commonEntries[index]
                    Button {
                        handleCommon(item.title)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: item.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(Theme.text)
                                .frame(height: 24)
                            Text(item.title)
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.text)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
            Button {
            } label: {
                HStack(spacing: 4) {
                    Text("更多服务")
                        .font(.system(size: 15, weight: .medium))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Theme.sub)
                .frame(maxWidth: .infinity)
                .padding(.top, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 26)
    }

    private var aboutRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(Theme.text)
            Text("关于 Bitget")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.text)
            Text("V3.5.0")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            Spacer()
            Text("去打分")
                .font(.system(size: 13))
                .foregroundStyle(Theme.up)
            Image(systemName: "arrow.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.sub)
        }
        .padding(.horizontal, 16)
        .padding(.top, 26)
    }
}
