import SwiftUI

enum CustomerTab: Hashable { case explore, bookings, gifts, me }

/// The customer portal: bookings and gifts are always one tap away.
struct CustomerTabs: View {
    @Environment(Store.self) private var store
    @State private var tab: CustomerTab = .explore

    var body: some View {
        let upcoming = store.myBookings.filter { $0.status.isActive }.count
        TabView(selection: $tab) {
            Tab(store.t("Explore", "استكشفي"), systemImage: "sparkles", value: CustomerTab.explore) {
                ExploreView { tab = $0 }
            }
            Tab(store.t("Bookings", "حجوزاتي"), systemImage: "calendar", value: CustomerTab.bookings) {
                NavigationStack { BookingsList() }
            }
            .badge(upcoming)
            Tab(store.t("Gifts", "الهدايا"), systemImage: "gift", value: CustomerTab.gifts) {
                NavigationStack { GiftsView() }
            }
            Tab(store.t("Me", "حسابي"), systemImage: "person.crop.circle", value: CustomerTab.me) {
                MeView(asTab: true)
            }
        }
        .tint(Theme.rose)
        .sensoryFeedback(.selection, trigger: tab)
    }
}
