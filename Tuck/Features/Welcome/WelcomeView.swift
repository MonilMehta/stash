import SwiftUI

struct WelcomeView: View {
    /// Called with the page it was finished from.
    let finish: (Int) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var reading: Int?
    @Environment(Splash.self) private var splash: Splash?
    @State private var page = 0
    @State private var scroll = ScrollPosition()
    @State private var position: CGFloat = 0
    @State private var copyHeight: CGFloat = 0
    @GestureState private var dragging = false

    private static let steps = [
        ("Welcome to Stash", "Remember where you put things, from your car keys to your passport."),
        ("Snap a photo", "Take a picture of your keys. Stash turns them into a sticker you’ll recognize."),
        ("Save the spot", "Pick a place, then add a detail. Try “Hallway” and “Top drawer.”"),
        ("Find it later", "Ask where your keys are, or set a reminder before a warranty expires.")
    ]

    private var last: Int { Self.steps.count - 1 }
    private var large: Bool { typeSize.isAccessibilitySize }
    private var actionTitle: String {
        if page == last { return large ? "Open Stash" : "Start using Stash" }
        return page == 0 && !large ? "Show me how" : "Next"
    }

    var body: some View {
        VStack(spacing: 0) {
            navigation
            GeometryReader { space in
                let width = max(space.size.width, 1)
                ScrollView {
                    VStack(spacing: Theme.Space.l) {
                        illustration(position)
                            .frame(height: illustrationHeight(in: space.size))
                            .accessibilityHidden(true)

                        ZStack(alignment: .top) {
                            ForEach(Self.steps.indices, id: \.self) { index in
                                copy(index)
                                    // Keep adjacent pages ready to swipe in without
                                    // adding their extra lines to the scroll height.
                                    .frame(height: large && page != index ? 0 : nil, alignment: .top)
                                    .offset(x: reduceMotion ? 0 : (CGFloat(index) - position) * width)
                                    .opacity(reduceMotion ? (page == index ? 1 : 0) : 1)
                                    .accessibilityHidden(page != index)
                            }
                        }
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                            if !large { copyHeight = $0 }
                        }
                        if large { privacy.padding(.horizontal, Theme.Space.l) }
                    }
                    .padding(.vertical, Theme.Space.m)
                    .frame(width: width)
                    .frame(minHeight: space.size.height)
                    .contentShape(.rect)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollPosition($scroll)
                .simultaneousGesture(paging(width: width))
            }
            controls
        }
        .multilineTextAlignment(.center)
        // Finishing clears the page, down to the background it shares with Home.
        .opacity(splash?.departure != nil && splash?.isShowing == true ? 0 : 1)
        .background(SkyBackground())
        .sensoryFeedback(.selection, trigger: page)
        .accessibilityScrollAction { direction in
            if direction == .trailing { select(page + 1) }
            if direction == .leading { select(page - 1) }
        }
        .onAppear { if voiceOver { reading = page } }
        .onChange(of: dragging) { _, active in
            // A system interruption can cancel the drag without calling onEnded.
            if !active && position != CGFloat(page) { select(page) }
        }
        .onChange(of: page) { _, next in
            scroll.scrollTo(edge: .top)
            if voiceOver { reading = next }
        }
    }

    // Fit the tallest caption before resorting to vertical scrolling. At
    // accessibility sizes the copy can fill several screens on its own.
    private func illustrationHeight(in space: CGSize) -> CGFloat {
        if large { return space.height * 0.4 }
        let available = space.height - copyHeight - Theme.Space.l - 2 * Theme.Space.m
        return min(space.width, space.height * 0.66, max(164, available))
    }

    private var navigation: some View {
        HStack {
            if page > 0 {
                Button { select(page - 1) } label: {
                    Image(systemName: "chevron.backward")
                }
                .accessibilityLabel("Previous page")
            }
            Spacer()
            if page < last {
                Button("Skip") { finish(page) }
            }
        }
        .font(.headline)
        .foregroundStyle(Theme.accent)
        .buttonStyle(PressableStyle())
        .padding(.horizontal, Theme.Space.l)
    }

    @ViewBuilder
    private func illustration(_ progress: CGFloat) -> some View {
        if reduceMotion {
            WelcomeScene(position: CGFloat(page))
                .id(page)
                .transition(.opacity)
        } else {
            WelcomeScene(position: progress)
        }
    }

    private func copy(_ index: Int) -> some View {
        let (title, body) = Self.steps[index]
        return VStack(spacing: 12) {
            Text(title)
                .font(.display(large ? .title2 : .largeTitle))
                .foregroundStyle(Theme.accent)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($reading, equals: index)
            Text(body)
                .font(large ? .body : .title3)
                .foregroundStyle(Theme.inkSoft)
                .lineSpacing(2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Space.l)
    }

    private var privacy: some View {
        Text("Everything stays on your iPhone.")
            .font(.subheadline)
            .foregroundStyle(Theme.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var controls: some View {
        VStack(spacing: large ? Theme.Space.xs : Theme.Space.m) {
            HStack(spacing: Theme.Space.s) {
                ForEach(Self.steps.indices, id: \.self) { index in
                    Capsule()
                        .fill(page == index ? Theme.accent : Theme.inkSoft.opacity(0.36))
                        .frame(width: page == index && !reduceMotion ? 24 : 8, height: 8)
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Page")
            .accessibilityValue("\(page + 1) of \(last + 1)")
            .accessibilityAdjustableAction { direction in
                select(page + (direction == .increment ? 1 : -1))
            }
            Button {
                if page == last { finish(page) } else { select(page + 1) }
            } label: {
                Text(actionTitle)
                    .contentTransition(.opacity)
            }
            .buttonStyle(PrimaryButtonStyle())
            if !large { privacy }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.bottom, large ? Theme.Space.s : Theme.Space.m)
    }

    private func paging(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { value in
                let x = value.translation.width
                guard !reduceMotion, abs(x) > abs(value.translation.height) else { return }
                let edge = (page == 0 && x > 0) || (page == last && x < 0)
                // Track just one continuous value. A second animation resetting a
                // translation at release can otherwise advance the scene twice.
                var transaction = Transaction()
                transaction.isContinuous = true
                transaction.tracksVelocity = true
                withTransaction(transaction) {
                    position = CGFloat(page) - x / width * (edge ? 0.14 : 1)
                }
            }
            .onEnded { value in
                let x = value.translation.width
                let projected = x + value.velocity.width * 0.16
                guard abs(x) > abs(value.translation.height),
                      abs(x) > width * 0.28 || (abs(projected) > width * 0.28 && projected * x > 0)
                else { select(page); return }
                select(min(last, max(0, page + (x < 0 ? 1 : -1))))
            }
    }

    private func select(_ target: Int) {
        guard Self.steps.indices.contains(target) else { return }
        withAnimation(reduceMotion ? Motion.reduced : Motion.settle) {
            position = CGFloat(target)
            page = target
        }
    }
}
