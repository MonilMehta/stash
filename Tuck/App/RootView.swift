import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Namespace private var zoom

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            HomeView(zoom: zoom)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .item(let id):
                        ItemDetailView(itemID: id).navigationTransition(.zoom(sourceID: id, in: zoom))
                    case .place(let id):
                        PlaceDetailView(placeID: id, zoom: zoom).navigationTransition(.zoom(sourceID: id, in: zoom))
                    case .places:
                        PlacesView(zoom: zoom)
                    case .reminders:
                        RemindersView()
                    }
                }
        }
        .fullScreenCover(isPresented: $router.isCapturing) {
            CaptureFlowView().navigationTransition(.zoom(sourceID: "capture", in: zoom))
        }
        .handlesTuckLinks()
    }
}
