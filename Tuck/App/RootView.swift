import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var zoom
    @State private var splash = Splash()

    var body: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()
            if router.isWelcoming {
                WelcomeView(finish: finishWelcome)
                .transition(.opacity)
            } else {
                library.transition(.opacity)
            }
            if splash.isShowing {
                Group {
                    if let departure = splash.departure {
                        WelcomeDeparture(splash: splash, departure: departure) { router.finishWelcome() }
                    } else {
                        SplashView(splash: splash, welcoming: router.isWelcoming)
                    }
                }
                .transition(.asymmetric(insertion: .identity, removal: .opacity))
                .zIndex(1)
            }
        }
        .environment(splash)
        // A shortcut, Spotlight or a reminder goes straight to its screen.
        .onChange(of: router.isRedirected, initial: true) { _, redirected in
            if redirected { splash.skip() }
        }
        .onChange(of: router.isWelcoming) { _, showing in splash.welcomeChanged(showing: showing) }
        .sensoryFeedback(.success, trigger: router.isWelcoming) { _, showing in
            !showing && !router.isCapturing && router.path.isEmpty
        }
        .onChange(of: router.isCapturing) { _, presented in
            if presented { router.captureDismissed = false }
        }
        .handlesTuckLinks()
    }

    private func finishWelcome(from page: Int) {
        withAnimation(Motion.reduced) {
            if !reduceMotion, let card = splash.welcomeCard {
                // Only the first page has the wordmark on screen already.
                splash = Splash(leaving: .init(mark: Splash.mark(on: card), visible: page == 0))
            } else {
                router.finishWelcome()
            }
        }
    }

    private var library: some View {
        @Bindable var router = router
        return NavigationStack(path: $router.path) {
            HomeView(zoom: zoom)
                // Present from the same hosting controller as the camera button.
                .fullScreenCover(isPresented: $router.isCapturing, onDismiss: {
                    router.captureDismissed = true
                }) {
                    CapturePresentation(zoom: zoom, reduced: reduceMotion || !router.path.isEmpty)
                }
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .item(let id):
                        if reduceMotion || router.path.contains(.reminders) {
                            ItemDetailView(itemID: id)
                        } else {
                            ItemDetailView(itemID: id).navigationTransition(.zoom(sourceID: id, in: zoom))
                        }
                    case .place(let id):
                        if reduceMotion {
                            PlaceDetailView(placeID: id, zoom: zoom)
                        } else {
                            PlaceDetailView(placeID: id, zoom: zoom).navigationTransition(.zoom(sourceID: id, in: zoom))
                        }
                    case .places:
                        PlacesView(zoom: zoom)
                    case .reminders:
                        RemindersView()
                    }
                }
        }
    }
}

/// Keep the presentation style stable for this draft, even if accessibility
/// settings change while it is open. The editor still reads the live setting.
private struct CapturePresentation: View {
    let zoom: Namespace.ID
    @State var reduced: Bool

    var body: some View {
        if reduced {
            CaptureFlowView()
        } else {
            CaptureFlowView().navigationTransition(.zoom(sourceID: "capture", in: zoom))
        }
    }
}
