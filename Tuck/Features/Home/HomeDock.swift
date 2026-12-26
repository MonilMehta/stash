import SwiftUI

struct HomeDock: View {
    let zoom: Namespace.ID
    let compact: Bool

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            Button {
                router.search()
            } label: {
                HomeSearchPill(zoom: zoom, compact: compact) {
                    ViewThatFits(in: .horizontal) {
                        Text("Where did I put…")
                        Text("Search")
                    }
                    .lineLimit(1)
                    .foregroundStyle(typeSize.isAccessibilitySize ? Theme.ink : Theme.inkSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(PressableStyle(scale: 0.97))
            .accessibilityLabel("Search your things")

            Button {
                router.isCapturing = true
            } label: {
                Image(systemName: "camera.fill")
                    .font(.title2)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(Theme.onCobaltFill)
                    .frame(width: compact ? 48 : 58, height: compact ? 48 : 58)
                    .contentShape(.circle)
                    .glassEffect(.regular.tint(Theme.cobaltFill).interactive(), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Tuck something away")
            .matchedTransitionSource(id: "capture", in: zoom)
            .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
        }
        .padding(.horizontal, compact && !typeSize.isAccessibilitySize ? Theme.Space.xl : Theme.Space.m)
        .padding(.bottom, Theme.Space.s)
        .transition(.opacity)
        .animation(reduceMotion ? nil : Motion.snappy, value: compact)
    }
}

/// Keep the icon, insets and glass on the same moving surface in both states.
struct HomeSearchPill<Content: View>: View {
    let zoom: Namespace.ID
    var compact = false
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Theme.Space.s) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(Theme.cobalt)
                .accessibilityHidden(true)
            content
        }
        .font(.body)
        .padding(.horizontal, Theme.Space.m)
        .padding(.vertical, typeSize.isAccessibilitySize ? Theme.Space.s : 0)
        .frame(minHeight: compact ? 46 : 56)
        .contentShape(.capsule)
        .background(Theme.canvas.opacity(0.55), in: .capsule)
        .glassEffect(.regular.interactive(), in: .capsule)
        .matchedGeometryEffect(id: "searchPill", in: zoom, properties: reduceMotion ? [] : .frame)
    }
}
