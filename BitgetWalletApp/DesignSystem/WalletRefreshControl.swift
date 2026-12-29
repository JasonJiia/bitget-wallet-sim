import SwiftUI
import UIKit

struct WalletScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Official Bitget Wallet pull-to-refresh indicator (24fps frame analysis of uploaded video):
/// solid cyan rounded chevron `>` above gray caption "Crypto for Everyone".
/// Refresh loop (~0.65s):
///   0.00-0.40: anchor `>` stays sharp while semi-transparent ghost `>` slides right +14pt and fades
///   0.40-0.58: collapses horizontally into 2 vertically stacked cyan dots (`:`) that fade out
///   0.58-0.63: brief clear frame
///   0.63-1.00: crisp cyan chevron sweeps in from left with trailing cyan glow dissipating
struct BitgetWalletRefreshIndicator: View {
    let pull: CGFloat
    let isRefreshing: Bool
    let animStartDate: Date

    private let period: Double = 0.65

    private var opacity: Double {
        if isRefreshing { return 1.0 }
        return Double(min(max((pull - 6) / 26, 0), 1))
    }

    var body: some View {
        TimelineView(.animation(paused: !isRefreshing)) { context in
            let phase: Double = isRefreshing
                ? context.date.timeIntervalSince(animStartDate)
                    .truncatingRemainder(dividingBy: period) / period
                : 0.0
            let pullScale = isRefreshing ? 1.0 : min(max(0.78 + pull / 310.0, 0.78), 1.05)

            VStack(spacing: 8) {
                chevronFrame(phase: phase, pullScale: pullScale)
                    .frame(width: 44, height: 22)
                Text("Crypto for Everyone")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(WalletTheme.sub)
            }
        }
        .frame(height: 52)
        .opacity(opacity)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func chevronFrame(phase: Double, pullScale: CGFloat) -> some View {
        if !isRefreshing {
            WalletChevronShape()
                .fill(WalletTheme.chevronGradient)
                .frame(width: 17, height: 21)
                .scaleEffect(pullScale)
        } else if phase < 0.40 {
            let p = phase / 0.40 // 0 -> 1
            let easeOut = 1.0 - pow(1.0 - p, 2.0)
            ZStack {
                // Sliding semi-transparent ghost copy moving right +14pt
                WalletChevronShape()
                    .fill(WalletTheme.cyan)
                    .frame(width: 17, height: 21)
                    .opacity(0.42 * (1.0 - p))
                    .offset(x: 14.0 * easeOut)

                // Crisp anchor chevron
                WalletChevronShape()
                    .fill(WalletTheme.chevronGradient)
                    .frame(width: 17, height: 21)
            }
        } else if phase < 0.58 {
            let p = (phase - 0.40) / 0.18 // 0 -> 1
            ZStack {
                WalletChevronShape()
                    .fill(WalletTheme.cyan)
                    .frame(width: 17, height: 21)
                    .scaleEffect(x: max(0.10, 1.0 - p * 0.90), y: max(0.50, 1.0 - p * 0.45), anchor: .center)
                    .opacity(max(0.0, 1.0 - p * 1.45))

                // Official 2 vertically stacked dots (:)
                let dotAlpha = p < 0.5 ? (p * 2.0) : max(0.0, (1.0 - p) * 2.0)
                VStack(spacing: 7) {
                    Circle().fill(WalletTheme.cyan).frame(width: 3.5, height: 3.5)
                    Circle().fill(WalletTheme.cyan).frame(width: 3.5, height: 3.5)
                }
                .opacity(dotAlpha)
            }
        } else if phase < 0.63 {
            Color.clear
        } else {
            let p = (phase - 0.63) / 0.37 // 0 -> 1
            let easeOut = 1.0 - pow(1.0 - p, 2.6)
            ZStack {
                // Soft trailing cyan halo dissipating on settle
                WalletChevronShape()
                    .fill(WalletTheme.cyan)
                    .frame(width: 17, height: 21)
                    .opacity(0.30 * (1.0 - easeOut))
                    .offset(x: 5.0 * (1.0 - easeOut))
                    .blur(radius: 2.2)

                WalletChevronShape()
                    .fill(WalletTheme.chevronGradient)
                    .frame(width: 17, height: 21)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: max(1, 18 * easeOut), height: 22)
                    }
                    .offset(x: -9.0 * (1.0 - easeOut))
                    .opacity(min(1.0, p * 2.8))
            }
        }
    }
}

final class WalletPullToRefreshState: ObservableObject {
    @Published var pull: CGFloat = 0
    @Published var rawOffset: CGFloat = 0
    @Published var holdOffset: CGFloat = 0
    @Published var isRefreshing: Bool = false
    @Published var animStartDate: Date = Date()

    let holdHeight: CGFloat
    let threshold: CGFloat

    private var isInteracting = false
    private var armed = false
    private var didTriggerHaptic = false
    private var generation = 0
    private var legacyBaseline: CGFloat?

    init(holdHeight: CGFloat = 76, threshold: CGFloat = 78) {
        self.holdHeight = holdHeight
        self.threshold = threshold
    }

    var revealedHeight: CGFloat {
        max(pull + holdOffset, 0)
    }

    var indicatorOffsetY: CGFloat {
        revealedHeight * 0.5 + min(rawOffset, 0) - 26
    }

    func handleScrollOffset(_ offset: CGFloat, onRefresh: @escaping () -> Void) {
        let normalized: CGFloat = abs(offset) < 0.5 ? 0 : offset
        rawOffset = normalized
        let newPull = min(max(normalized, 0), 130)
        pull = newPull

        if isRefreshing {
            holdOffset = max(holdHeight - newPull, 0)
            return
        }

        if newPull >= threshold {
            armed = true
            if !didTriggerHaptic {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                didTriggerHaptic = true
            }
        } else if isInteracting {
            armed = false
        }

        if armed && !isInteracting && newPull <= holdHeight {
            trigger(onRefresh, releasePull: newPull)
        }

        if newPull == 0 && !isInteracting {
            armed = false
            didTriggerHaptic = false
        }
    }

    func handlePhaseChange(wasInteracting: Bool, isInteracting: Bool, rawOffset: CGFloat, onRefresh: @escaping () -> Void) {
        self.isInteracting = isInteracting
        guard wasInteracting && !isInteracting else { return }

        let currentPull = min(max(rawOffset, 0), 130)
        if !isRefreshing && currentPull >= threshold {
            trigger(onRefresh, releasePull: currentPull)
        } else if !isRefreshing {
            armed = false
            didTriggerHaptic = false
        }
    }

    func handleLegacyOffset(minY: CGFloat, onRefresh: @escaping () -> Void) -> CGFloat {
        guard let baseline = legacyBaseline else {
            legacyBaseline = minY
            return 0
        }
        let offset = minY - baseline
        handleScrollOffset(offset, onRefresh: onRefresh)
        return offset
    }

    func trigger(_ onRefresh: @escaping () -> Void, releasePull: CGFloat = 0) {
        guard !isRefreshing else { return }
        armed = false
        generation += 1
        let gen = generation

        isRefreshing = true
        animStartDate = Date()
        pull = releasePull
        holdOffset = max(holdHeight - releasePull, 0)
        onRefresh()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.15) { [weak self] in
            guard let self, self.generation == gen else { return }
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                self.isRefreshing = false
                self.holdOffset = 0
            }
            self.didTriggerHaptic = false
        }
    }
}

struct WalletRefreshScrollView<Content: View>: View {
    let holdHeight: CGFloat
    let threshold: CGFloat
    let scrollToTopTrigger: Int
    let onScrollOffsetChange: ((CGFloat) -> Void)?
    let onRefresh: () -> Void
    let content: Content

    @StateObject private var state: WalletPullToRefreshState
    private let coordSpace = "walletRefreshScroll"
    private let topAnchorID = "walletRefreshTopAnchor"

    init(
        holdHeight: CGFloat = 76,
        threshold: CGFloat = 78,
        scrollToTopTrigger: Int = 0,
        onScrollOffsetChange: ((CGFloat) -> Void)? = nil,
        onRefresh: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.holdHeight = holdHeight
        self.threshold = threshold
        self.scrollToTopTrigger = scrollToTopTrigger
        self.onScrollOffsetChange = onScrollOffsetChange
        self.onRefresh = onRefresh
        self.content = content()
        _state = StateObject(wrappedValue: WalletPullToRefreshState(holdHeight: holdHeight, threshold: threshold))
    }

    var body: some View {
        ScrollViewReader { proxy in
            Group {
                if #available(iOS 18.0, *) {
                    ScrollView(showsIndicators: false) {
                        scrolledContent
                    }
                    .scrollBounceBehavior(.always, axes: .vertical)
                    .onScrollGeometryChange(for: CGFloat.self) { geo in
                        -(geo.contentOffset.y + geo.contentInsets.top)
                    } action: { _, rawOffset in
                        state.handleScrollOffset(rawOffset, onRefresh: onRefresh)
                        onScrollOffsetChange?(rawOffset)
                    }
                    .onScrollPhaseChange { oldPhase, newPhase, context in
                        let wasInteracting = (oldPhase == .interacting || oldPhase == .tracking)
                        let isInteracting = (newPhase == .interacting || newPhase == .tracking)
                        let rawOffset = -(context.geometry.contentOffset.y + context.geometry.contentInsets.top)
                        state.handlePhaseChange(
                            wasInteracting: wasInteracting,
                            isInteracting: isInteracting,
                            rawOffset: rawOffset,
                            onRefresh: onRefresh
                        )
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            scrolledContent
                        }
                        .background(
                            GeometryReader { geo in
                                Color.clear.preference(
                                    key: WalletScrollOffsetPreferenceKey.self,
                                    value: geo.frame(in: .named(coordSpace)).minY
                                )
                            }
                        )
                    }
                    .scrollBounceBehavior(.always, axes: .vertical)
                    .coordinateSpace(name: coordSpace)
                    .onPreferenceChange(WalletScrollOffsetPreferenceKey.self) { minY in
                        DispatchQueue.main.async {
                            let offset = state.handleLegacyOffset(minY: minY, onRefresh: onRefresh)
                            onScrollOffsetChange?(offset)
                        }
                    }
                }
            }
            .onChange(of: scrollToTopTrigger) { _, _ in
                withAnimation(.spring(response: 0.40, dampingFraction: 0.88)) {
                    proxy.scrollTo(topAnchorID, anchor: .top)
                }
            }
        }
        .overlay(alignment: .top) {
            BitgetWalletRefreshIndicator(
                pull: state.pull,
                isRefreshing: state.isRefreshing,
                animStartDate: state.animStartDate
            )
            .offset(y: state.indicatorOffsetY)
        }
        .clipped()
        .background(WalletTheme.bg)
    }

    private var scrolledContent: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 0)
                .id(topAnchorID)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .offset(y: state.holdOffset)
    }
}
