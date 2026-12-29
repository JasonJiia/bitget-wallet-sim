import SwiftUI
import UIKit

/// Fallback preference key used only on iOS 17 where `onScrollGeometryChange` is unavailable.
struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Single thick chevron path used by the refresh mark.
struct RefreshChevronShape: Shape {
    let pointsRight: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        if pointsRight {
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.midX + rect.width * 0.35, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            p.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.midX - rect.width * 0.35, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        }
        return p
    }
}

/// Official Bitget pull-to-refresh mark (per frame analysis of 111.mp4 / 123.mp4):
/// two single thick chevrons (‹ left, › right) with a 6.3pt diagonal stagger.
/// While pulling they fade in and translate horizontally apart; during refresh they
/// spring compact and spin counter-clockwise at 360°/0.8s starting cleanly from 0°.
struct BitgetRefreshIndicator: View {
    let pull: CGFloat
    let isRefreshing: Bool
    let spinStartDate: Date

    private var separation: CGFloat {
        if isRefreshing { return 8.7 }
        return 8.7 + min(max(pull - 14, 0), 120) * 0.195
    }

    private var opacity: Double {
        if isRefreshing { return 1.0 }
        return Double(min(max((pull - 2) / 16, 0), 1))
    }

    var body: some View {
        TimelineView(.animation(paused: !isRefreshing)) { context in
            let rotation: Double = isRefreshing
                ? -(max(context.date.timeIntervalSince(spinStartDate), 0) / 0.8) * 360.0
                : 0
            mark(rotation: rotation)
        }
        .opacity(opacity)
        .allowsHitTesting(false)
    }

    private func mark(rotation: Double) -> some View {
        ZStack {
            RefreshChevronShape(pointsRight: false)
                .stroke(Theme.text, style: StrokeStyle(lineWidth: 3.8, lineCap: .round, lineJoin: .round))
                .frame(width: 6, height: 11)
                .offset(x: -separation / 2, y: -3.15)
            RefreshChevronShape(pointsRight: true)
                .stroke(Theme.text, style: StrokeStyle(lineWidth: 3.8, lineCap: .round, lineJoin: .round))
                .frame(width: 6, height: 11)
                .offset(x: separation / 2, y: 3.15)
        }
        .animation(.spring(response: 0.24, dampingFraction: 0.82), value: isRefreshing)
        .frame(width: 72, height: 34)
        .rotationEffect(.degrees(rotation))
        .animation(nil, value: isRefreshing)
    }
}

/// Shared pull-to-refresh state: tracks overscroll, arms at threshold with light haptic,
/// triggers on finger release, holds content smoothly during refresh, and springs back.
final class PullToRefreshState: ObservableObject {
    @Published var pull: CGFloat = 0
    @Published var rawOffset: CGFloat = 0
    @Published var holdOffset: CGFloat = 0
    @Published var isRefreshing: Bool = false
    @Published var spinStartDate: Date = Date()

    let holdHeight: CGFloat
    let threshold: CGFloat

    private var isInteracting = false
    private var armed = false
    private var didTriggerHaptic = false
    private var refreshGeneration = 0
    private var legacyBaseline: CGFloat?

    init(holdHeight: CGFloat = 58, threshold: CGFloat = 60) {
        self.holdHeight = holdHeight
        self.threshold = threshold
    }

    var revealedHeight: CGFloat {
        max(pull + holdOffset, 0)
    }

    var indicatorOffsetY: CGFloat {
        revealedHeight * 0.5 + min(rawOffset, 0) - 17
    }

    func handleScrollOffset(_ offset: CGFloat, onRefresh: @escaping () -> Void) {
        let normalized: CGFloat = abs(offset) < 0.5 ? 0 : offset
        rawOffset = normalized
        let newPull = min(max(normalized, 0), 220)
        pull = newPull

        if isRefreshing {
            // Seamlessly hand off from UIScrollView bounce-back to visual hold offset.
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

        // Fallback trigger if a release phase callback was missed.
        if armed && !isInteracting && newPull <= holdHeight {
            trigger(onRefresh, releasePull: newPull)
        }

        if newPull == 0 && !isInteracting {
            didTriggerHaptic = false
            armed = false
        }
    }

    func handlePhaseChange(
        wasInteracting: Bool,
        isInteracting: Bool,
        rawOffset: CGFloat,
        onRefresh: @escaping () -> Void
    ) {
        self.isInteracting = isInteracting
        guard wasInteracting && !isInteracting else { return }

        let currentPull = min(max(rawOffset, 0), 220)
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
        refreshGeneration += 1
        let gen = refreshGeneration

        isRefreshing = true
        spinStartDate = Date()
        pull = releasePull
        holdOffset = max(holdHeight - releasePull, 0)
        onRefresh()

        // Spin one full CCW revolution (0.80s), then spring content back cleanly to rest.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.80) { [weak self] in
            guard let self, self.refreshGeneration == gen else { return }
            withAnimation(.spring(response: 0.37, dampingFraction: 0.86)) {
                self.isRefreshing = false
                self.holdOffset = 0
            }
            self.didTriggerHaptic = false
        }
    }
}

/// Reusable vertically scrollable container with the Bitget pull-to-refresh indicator
/// pinned below the container top, tracking overscroll via iOS 18+ `onScrollGeometryChange`
/// and `onScrollPhaseChange` (with a safe PreferenceKey fallback on iOS 17).
struct BitgetRefreshScrollView<Content: View>: View {
    let holdHeight: CGFloat
    let threshold: CGFloat
    let onRefresh: () -> Void
    let content: Content

    @StateObject private var state: PullToRefreshState
    private let coordSpace = "bitgetRefreshScroll"

    init(
        holdHeight: CGFloat = 58,
        threshold: CGFloat = 60,
        onRefresh: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.holdHeight = holdHeight
        self.threshold = threshold
        self.onRefresh = onRefresh
        self.content = content()
        _state = StateObject(wrappedValue: PullToRefreshState(holdHeight: holdHeight, threshold: threshold))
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
                                key: ScrollOffsetPreferenceKey.self,
                                value: geo.frame(in: .named(coordSpace)).minY
                            )
                        }
                    )
                }
                .scrollBounceBehavior(.always, axes: .vertical)
                .coordinateSpace(name: coordSpace)
                .onPreferenceChange(ScrollOffsetPreferenceKey.self) { minY in
                    DispatchQueue.main.async {
                        state.handleLegacyOffset(minY: minY, onRefresh: onRefresh)
                    }
                }
            }
        }
        .overlay(alignment: .top) {
            BitgetRefreshIndicator(
                pull: state.pull,
                isRefreshing: state.isRefreshing,
                spinStartDate: state.spinStartDate
            )
            .offset(y: state.indicatorOffsetY)
        }
        .clipped()
        .background(Theme.bg)
    }

    private var scrolledContent: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .offset(y: state.holdOffset)
    }
}
