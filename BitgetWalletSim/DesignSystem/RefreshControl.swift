import SwiftUI

struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Invisible zero-height marker placed at the very top of a ScrollView's content. It reports the
/// content-top offset (relative to the named scroll coordinate space) so pull-to-refresh can be detected.
struct ScrollOffsetMarker: View {
    let space: String
    var body: some View {
        GeometryReader { geo in
            Color.clear.preference(
                key: ScrollOffsetPreferenceKey.self,
                value: geo.frame(in: .named(space)).minY
            )
        }
        .frame(height: 0)
    }
}

/// Custom pull-to-refresh indicator matching the official Bitget app: a black double-chevron mark
/// that is revealed under the top bar while pulling and rotates while the refresh is running.
struct BitgetRefreshIndicator: View {
    let progress: CGFloat
    let isRefreshing: Bool

    var body: some View {
        Group {
            if isRefreshing {
                TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { context in
                    let phase = context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: 0.8) / 0.8
                    mark(rotation: phase * 360)
                }
            } else {
                mark(rotation: Double(min(max(progress, 0), 1)) * 180)
            }
        }
        .allowsHitTesting(false)
    }

    private func mark(rotation: Double) -> some View {
        HStack(spacing: -2) {
            Image(systemName: "chevron.left.2")
            Image(systemName: "chevron.right.2")
        }
        .font(.system(size: 17, weight: .black))
        .foregroundStyle(Theme.text)
        .rotationEffect(.degrees(rotation))
        .scaleEffect(0.72 + 0.28 * min(max(progress, 0), 1))
        .opacity(Double(min(max(progress, 0), 1)))
    }
}

/// Shared pull-to-refresh behaviour: tracks overscroll, arms past a threshold and triggers refresh on release.
final class PullToRefreshState: ObservableObject {
    @Published var pull: CGFloat = 0
    @Published var isRefreshing: Bool = false
    private var armed = false
    private let threshold: CGFloat = 64

    var indicatorProgress: CGFloat {
        isRefreshing ? 1 : min(max(pull / 64, 0), 1)
    }

    func handle(minY: CGFloat, onRefresh: @escaping () -> Void) {
        // Home/Market content has a 6pt resting top padding; subtract it so the indicator is invisible at rest.
        let value = max(minY - 6, 0)
        if value > 0 {
            pull = min(value, 96)
        } else if !isRefreshing && pull > 0 {
            pull = 0
        }
        if value > threshold {
            armed = true
        }
        if armed && value < 4 && !isRefreshing {
            armed = false
            trigger(onRefresh)
        }
    }

    func trigger(_ onRefresh: @escaping () -> Void) {
        guard !isRefreshing else { return }
        isRefreshing = true
        pull = 72
        onRefresh()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.isRefreshing = false
                self.pull = 0
            }
        }
    }
}
