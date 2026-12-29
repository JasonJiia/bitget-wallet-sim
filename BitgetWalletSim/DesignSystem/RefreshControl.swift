import SwiftUI

struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Invisible zero-height marker at the very top of a ScrollView's content reporting overscroll (minY).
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

/// Official Bitget pull-to-refresh mark (per frame analysis of 111.mp4):
/// two single thick chevrons (‹ left, › right) with a 6.3pt diagonal stagger.
/// While pulling they only translate horizontally apart (no rotation/scale/fade);
/// during refresh they snap compact and spin counter-clockwise at 360°/0.8s.
struct BitgetRefreshIndicator: View {
    let pull: CGFloat
    let isRefreshing: Bool

    private var separation: CGFloat {
        if isRefreshing { return 8.7 }
        return max(8.6, 0.196 * pull - 3.0)
    }

    private var visible: Bool {
        isRefreshing || pull > 1.5
    }

    var body: some View {
        ZStack {
            if isRefreshing {
                TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { context in
                    let phase = context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: 0.8) / 0.8
                    mark(rotation: -phase * 360)
                }
            } else {
                mark(rotation: 0)
            }
        }
        .opacity(visible ? 1 : 0)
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
        .frame(width: 64, height: 34)
        .rotationEffect(.degrees(rotation))
    }
}

/// Shared pull-to-refresh behaviour: tracks overscroll, arms past a threshold and triggers on release.
final class PullToRefreshState: ObservableObject {
    @Published var pull: CGFloat = 0
    @Published var isRefreshing: Bool = false
    private var armed = false
    private let threshold: CGFloat = 60

    var indicatorProgress: CGFloat {
        isRefreshing ? 1 : min(max(pull / 60, 0), 1)
    }

    func handle(minY: CGFloat, onRefresh: @escaping () -> Void) {
        let value = max(minY, 0)
        if value > 0 {
            pull = min(value, 220)
        } else if !isRefreshing && pull > 0 {
            pull = 0
        }
        if value > threshold {
            armed = true
        }
        if armed && value < 6 && !isRefreshing {
            armed = false
            trigger(onRefresh)
        }
    }

    func trigger(_ onRefresh: @escaping () -> Void) {
        guard !isRefreshing else { return }
        isRefreshing = true
        pull = 0
        onRefresh()
        // Official: spin ~0.72s while content is held at the hold offset, then spring back (~0.37s).
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) { [weak self] in
            guard let self else { return }
            withAnimation(.spring(response: 0.37, dampingFraction: 0.86)) {
                self.isRefreshing = false
            }
        }
    }
}
