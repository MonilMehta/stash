import SwiftUI

struct HomeDock: View {
    let zoom: Namespace.ID
    let compact: Bool

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GlassEffectContainer(spacing: Theme.Space.s) {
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
                        .foregroundStyle(Theme.inkSoft)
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
                        .frame(minWidth: 28, minHeight: 28)
                }
                .controlSize(compact ? .regular : .large)
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .tint(Theme.cobaltFill)
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityLabel("Tuck something away")
                .matchedTransitionSource(id: "capture", in: zoom)
                .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, compact && !typeSize.isAccessibilitySize ? Theme.Space.xl : Theme.Space.m)
        .padding(.bottom, Theme.Space.s)
        .id(reduceMotion && compact)
        .transition(.opacity)
        .animation(reduceMotion ? Motion.reduced : Motion.snappy, value: compact)
    }
}

/// Keep the icon, insets and glass on the same moving surface in both states.
struct HomeSearchPill<Content: View>: View {
    let zoom: Namespace.ID
    var compact = false
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Theme.Space.s) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.cobalt)
                .accessibilityHidden(true)
            content
        }
        .font(.body)
        .padding(.horizontal, Theme.Space.m)
        .frame(minHeight: compact ? 46 : 56)
        .contentShape(.capsule)
        .glassEffect(.regular.interactive(), in: .capsule)
        .matchedGeometryEffect(id: "searchPill", in: zoom, properties: reduceMotion ? [] : .frame)
    }
}
