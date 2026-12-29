import SwiftUI
import UIKit

struct WalletScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Official Bitget Wallet pull-to-refresh indicator (per 24fps analysis of refer video):
/// solid cyan chevron `>` above gray caption "Crypto for Everyone".
/// While refreshing, cycles every ~0.90s:
///   0.00-0.58: steady full cyan `>`
///   0.58-0.76: contracts rightward & fades with faint paired dot remnants
///   0.76-0.81: brief clear frame
///   0.81-1.00: redraws left-to-right with subtle spring overshoot
struct BitgetWalletRefreshIndicator: View {
    let pull: CGFloat
    let isRefreshing: Bool
    let animStartDate: Date

    private var opacity: Double {
        if isRefreshing { return 1.0 }
        return Double(min(max((pull - 6) / 28, 0), 1))
    }

    var body: some View {
        TimelineView(.animation(paused: !isRefreshing)) { context in
            let phase: Double = isRefreshing
                ? context.date.timeIntervalSince(animStartDate)
                    .truncatingRemainder(dividingBy: 0.90) / 0.90
                : 0.0
            let pullScale = isRefreshing ? 1.0 : min(max(0.75 + pull / 320.0, 0.75), 1.06)

            VStack(spacing: 8) {
                chevronFrame(phase: phase, pullScale: pullScale)
                    .frame(width: 24, height: 22)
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
        if !isRefreshing || phase < 0.58 {
            WalletChevronShape()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x52F2FF), WalletTheme.cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 16, height: 20)
                .scaleEffect(pullScale)
        } else if phase < 0.76 {
            let p = (phase - 0.58) / 0.18 // 0 -> 1
            ZStack {
                WalletChevronShape()
                    .fill(WalletTheme.cyan)
                    .frame(width: 16, height: 20)
                    .scaleEffect(x: max(0.05, 1.0 - p * 0.95), y: max(0.15, 1.0 - p * 0.8), anchor: .trailing)
                    .opacity(max(0.0, 1.0 - p * 1.15))

                if p > 0.45 {
                    let dotAlpha = (1.0 - (p - 0.45) / 0.55) * 0.45
                    VStack(spacing: 9) {
                        HStack(spacing: 5) {
                            Circle().fill(WalletTheme.cyan).frame(width: 2.5, height: 2.5)
                            Circle().fill(WalletTheme.cyan).frame(width: 2.5, height: 2.5)
                        }
                        HStack(spacing: 5) {
                            Circle().fill(WalletTheme.cyan).frame(width: 2.5, height: 2.5)
                            Circle().fill(WalletTheme.cyan).frame(width: 2.5, height: 2.5)
                        }
                    }
                    .opacity(dotAlpha)
                }
            }
        } else if phase < 0.81 {
            Color.clear
        } else {
            let p = (phase - 0.81) / 0.19 // 0 -> 1
            let easeOut = 1.0 - pow(1.0 - p, 2.5)
            let overshoot = sin(p * .pi) * 1.6
            WalletChevronShape()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x52F2FF), WalletTheme.cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 16, height: 20)
                .mask(alignment: .leading) {
                    Rectangle().frame(width: max(1, 16 * easeOut), height: 22)
                }
                .offset(x: -2.0 * (1.0 - easeOut) + overshoot)
                .opacity(min(1.0, p * 2.2))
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

    func handleLegacyOffset(minY: CGFloat, onRefresh: @escaping () -> Void) {
        guard let baseline = legacyBaseline else {
            legacyBaseline = minY
            return
        }
        handleScrollOffset(minY - baseline, onRefresh: onRefresh)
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

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.25) { [weak self] in
            guard let self, self.generation == gen else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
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
    let onRefresh: () -> Void
    let content: Content

    @StateObject private var state: WalletPullToRefreshState
    private let coordSpace = "walletRefreshScroll"

    init(
        holdHeight: CGFloat = 76,
        threshold: CGFloat = 78,
        onRefresh: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.holdHeight = holdHeight
        self.threshold = threshold
        self.onRefresh = onRefresh
        self.content = content()
        _state = StateObject(wrappedValue: WalletPullToRefreshState(holdHeight: holdHeight, threshold: threshold))
    }

    var body: some View {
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
                        state.handleLegacyOffset(minY: minY, onRefresh: onRefresh)
                    }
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
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .offset(y: state.holdOffset)
    }
}
