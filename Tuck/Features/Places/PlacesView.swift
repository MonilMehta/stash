import SwiftUI
struct PlacesView: View {
    let zoom: Namespace.ID
    var body: some View { Text("Places") }
}
struct PlaceDetailView: View {
    let placeID: UUID
    let zoom: Namespace.ID
    var body: some View { Text("Place") }
}
