import SwiftUI
import MapKit
import CoreLocation

/// Home: big salon photos near her, nearest first. The map is one tap away.
struct ExploreView: View {
    /// Opens another tab (bookings, gifts, me).
    var openTab: (CustomerTab) -> Void = { _ in }
    @Environment(Store.self) private var store
    @Environment(LocationManager.self) private var location
    @State private var showMap = false
    @State private var selected: Salon?
    @State private var showMe = false
    @State private var query = ""
    @State private var category: ServiceCategory?
    @State private var homeOnly = false
    @State private var openNow = false
    @State private var didPickCity = false
    @State private var sendingGift = false
    @FocusState private var searching: Bool

    private var reference: CLLocation { location.reference(for: store.city) }
    private var nearUser: Bool {
        guard let l = location.location else { return false }
        return l.distance(from: CLLocation(latitude: store.city.center.latitude, longitude: store.city.center.longitude)) < 60_000
    }

    private var results: [Salon] {
        store.salons
            .filter { $0.city == store.city && !$0.services.isEmpty }
            .filter { s in category.map { s.categories.contains($0) } ?? true }
            .filter { !homeOnly || $0.homeService }
            .filter { !openNow || store.isOpenNow($0) }
            .filter { s in
                query.isEmpty
                || s.name.localizedCaseInsensitiveContains(query)
                || s.arabicName.contains(query)
                || s.area.localizedCaseInsensitiveContains(query)
                || s.areaText(true).contains(query)
                || s.services.contains { $0.name.localizedCaseInsensitiveContains(query) || $0.arabicName.contains(query) }
            }
            .sorted { store.distanceKm($0, from: reference) < store.distanceKm($1, from: reference) }
    }

    private var nextVisit: Booking? {
        store.myBookings.first { $0.status.isActive && $0.start > .now }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                header
                if showMap {
                    SalonMapView(salons: results, reference: reference, nearUser: nearUser) { open($0) }
                        .transition(.opacity)
                } else {
                    list.transition(.opacity)
                }
            }
            .background(Theme.sand.ignoresSafeArea())

            // Map / List switch, always in the same place.
            Button {
                searching = false
                withAnimation(.easeInOut(duration: 0.25)) { showMap.toggle() }
            } label: {
                Label(showMap ? store.t("List", "القائمة") : store.t("Map", "الخريطة"),
                      systemImage: showMap ? "list.bullet" : "map.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 48)
                    .background(Theme.ink, in: .capsule)
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            }
            .buttonStyle(Pressable())
            .padding(.bottom, showMap ? 140 : Theme.Space.l)
            .sensoryFeedback(.selection, trigger: showMap)
        }
        .sheet(item: $selected) { s in
            SalonDetailView(salonID: s.id, onClose: { selected = nil })
        }
        .sheet(isPresented: $showMe) { MeView() }
        .sheet(isPresented: $sendingGift) { SendGiftView() }
        .onChange(of: location.location) {
            if let c = location.nearestCity(), c != store.city, !didPickCity { store.city = c }
        }
    }

    // MARK: Header: name, city, profile, search, categories

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("Beautly", "بيوتلي"))
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(Theme.ink)
                    CityMenu { didPickCity = true }
                }
                Spacer()
                Button { openTab(.me) } label: {
                    Avatar(name: store.customerName.isEmpty ? "B" : store.customerName, size: 44)
                        .overlay(alignment: .topTrailing) {
                            if nextVisit != nil {
                                Circle().fill(Theme.rose).frame(width: 12, height: 12)
                                    .overlay(Circle().stroke(.white, lineWidth: 2))
                            }
                        }
                }
                .buttonStyle(Pressable())
                .accessibilityLabel(store.t("My profile and bookings", "حسابي وحجوزاتي"))
            }

            HStack(spacing: Theme.Space.s) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted).accessibilityHidden(true)
                TextField(store.t("Nails, hair, lashes or a salon", "أظافر، شعر، رموش أو اسم صالون"), text: $query)
                    .focused($searching)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(store.t("Clear search", "مسح البحث"))
                }
                Menu {
                    Toggle(store.t("Home visits", "يجون البيت"), isOn: $homeOnly)
                    Toggle(store.t("Open now", "مفتوح الحين"), isOn: $openNow)
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(homeOnly || openNow ? Theme.rose : Theme.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(store.t("Filters", "تصفية"))
            }
            .padding(.leading, Theme.Space.m)
            .frame(minHeight: 48)
            .background(Theme.fill, in: .rect(cornerRadius: 12))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Space.s) {
                    Button { category = nil } label: {
                        Chip(title: nearUser ? store.t("Near me", "قريب مني") : store.t("All", "الكل"),
                             symbol: "location.fill", selected: category == nil)
                    }
                    ForEach(ServiceCategory.allCases) { c in
                        Button { category = (category == c ? nil : c) } label: {
                            Chip(title: c.label(store.isArabic), selected: category == c)
                        }
                    }
                }
                .buttonStyle(Pressable())
            }
            .scrollClipDisabled()
            .sensoryFeedback(.selection, trigger: category)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.s)
        .padding(.bottom, Theme.Space.s)
        .background(Theme.sand)
    }

    // MARK: List of big photo cards

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Space.xl) {
                if let nextVisit, query.isEmpty {
                    Button { openTab(.bookings) } label: { NextVisitCard(booking: nextVisit) }
                        .buttonStyle(Pressable())
                }

                if query.isEmpty && category == nil {
                    Button { sendingGift = true } label: { GiftBanner() }
                        .buttonStyle(Pressable())
                }

                if results.isEmpty {
                    ContentUnavailableView {
                        Label(store.t("No salons match", "ما في نتائج"), systemImage: "magnifyingglass")
                    } description: {
                        Text(store.t("Try another word or category, or switch the city at the top.",
                                     "جربي كلمة أو قسم ثاني، أو غيّري المدينة من فوق."))
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(.top, Theme.Space.xxl)
                }

                ForEach(results) { s in
                    Button { open(s) } label: {
                        SalonCard(salon: s, distance: store.distanceKm(s, from: reference), next: store.nextAvailable(s))
                    }
                    .buttonStyle(Pressable())
                }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.top, Theme.Space.s)
            .padding(.bottom, 96)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func open(_ s: Salon) {
        searching = false
        selected = s
    }
}

// MARK: - Map mode

struct SalonMapView: View {
    @Environment(Store.self) private var store
    @Environment(LocationManager.self) private var location
    let salons: [Salon]
    let reference: CLLocation
    let nearUser: Bool
    let open: (Salon) -> Void
    @State private var position: MapCameraPosition = .automatic
    @State private var focused: Salon?

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $position) {
                UserAnnotation()
                ForEach(salons) { s in
                    Annotation(store.isArabic ? s.arabicName : s.name, coordinate: s.coordinate, anchor: .bottom) {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { focused = s }
                        } label: { MapPin(salon: s, selected: focused?.id == s.id, newLabel: store.t("New", "جديد")) }
                        .buttonStyle(Pressable())
                        .accessibilityLabel(store.isArabic ? s.arabicName : s.name)
                    }
                    .annotationTitles(.hidden)
                }
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .mapControls { MapUserLocationButton(); MapCompass() }

            if let s = focused ?? salons.first {
                Button { open(s) } label: {
                    HStack(spacing: Theme.Space.m) {
                        SalonCover(salon: s, archWidth: 40)
                            .frame(width: 84, height: 84)
                            .clipShape(.rect(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.isArabic ? s.arabicName : s.name).font(.headline).foregroundStyle(Theme.ink).lineLimit(1)
                            RatingBadge(rating: s.rating, count: s.reviewCount)
                            Text("\(Fmt.km(store.distanceKm(s, from: reference))) · \(store.t("from", "من")) \(Fmt.aed(s.startingPrice))")
                                .font(.subheadline).foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(Theme.Space.m)
                    .background(Theme.card, in: .rect(cornerRadius: Theme.radius))
                    .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                }
                .buttonStyle(Pressable())
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
        .onAppear { fit() }
        .onChange(of: salons.map(\.id)) { fit(); focused = nil }
    }

    private func fit() {
        if let l = location.location, nearUser {
            position = .region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: l.coordinate.latitude - 0.02, longitude: l.coordinate.longitude),
                                                  span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)))
            return
        }
        let pts = salons.map(\.coordinate)
        guard let minLat = pts.map(\.latitude).min(), let maxLat = pts.map(\.latitude).max(),
              let minLon = pts.map(\.longitude).min(), let maxLon = pts.map(\.longitude).max() else {
            position = .region(MKCoordinateRegion(center: store.city.center, span: MKCoordinateSpan(latitudeDelta: 0.25, longitudeDelta: 0.25)))
            return
        }
        let latSpan = max(0.06, (maxLat - minLat) * 1.9)
        let lonSpan = max(0.06, (maxLon - minLon) * 1.5)
        position = .region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2 - latSpan * 0.15, longitude: (minLon + maxLon) / 2),
                                              span: MKCoordinateSpan(latitudeDelta: latSpan, longitudeDelta: lonSpan)))
    }
}

// MARK: - Pieces

struct CityMenu: View {
    @Environment(Store.self) private var store
    var onPick: () -> Void = {}
    var body: some View {
        Menu {
            ForEach(City.allCases) { c in
                Button { store.city = c; onPick() } label: {
                    if c == store.city { Label(c.label(store.isArabic), systemImage: "checkmark") }
                    else { Text(c.label(store.isArabic)) }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "mappin.and.ellipse").foregroundStyle(Theme.rose)
                Text(store.city.label(store.isArabic)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Theme.muted)
            }
            .frame(minHeight: 32)
        }
        .accessibilityLabel(store.t("City: \(store.city.name)", "المدينة: \(store.city.arabic)"))
    }
}

/// Map pin: a white bubble with the salon's rating, pink when chosen.
/// Note: views inside a map annotation don't receive the app's shared data, so everything is passed in.
struct MapPin: View {
    let salon: Salon
    let selected: Bool
    var newLabel = "New"

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill").font(.caption2).foregroundStyle(selected ? .white : Theme.gold)
            Text(salon.reviewCount == 0 ? newLabel : String(format: "%.1f", salon.rating))
                .font(.caption.weight(.bold))
        }
        .foregroundStyle(selected ? .white : Theme.ink)
        .padding(.horizontal, 10)
        .frame(minHeight: 30)
        .background(selected ? Theme.rose : Theme.card, in: .capsule)
        .overlay(Capsule().stroke(selected ? .clear : Theme.line))
        .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
        .scaleEffect(selected ? 1.15 : 1, anchor: .bottom)
        .frame(minWidth: 44, minHeight: 44)
    }
}

/// One salon on the home list: big photo, then name, rating, distance, price and next free time.
struct SalonCard: View {
    @Environment(Store.self) private var store
    let salon: Salon
    let distance: Double
    let next: Date?

    var body: some View {
        let ar = store.isArabic
        let saved = store.favorites.contains(salon.id)
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            SalonCover(salon: salon, archWidth: 80)
                .frame(height: 190)
                .frame(maxWidth: .infinity)
                .clipShape(.rect(cornerRadius: Theme.radius))
                .overlay(alignment: .topTrailing) {
                    Button { withAnimation(.spring) { store.toggleFavorite(salon.id) } } label: {
                        Image(systemName: saved ? "heart.fill" : "heart")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(saved ? Theme.rose : Theme.ink)
                            .frame(width: 40, height: 40)
                            .background(.white, in: .circle)
                            .frame(width: 48, height: 48)
                            .symbolEffect(.bounce, value: saved)
                    }
                    .buttonStyle(Pressable())
                    .padding(Theme.Space.xs)
                    .accessibilityLabel(saved ? store.t("Remove from saved", "شيليه من المفضلة") : store.t("Save salon", "احفظي الصالون"))
                    .sensoryFeedback(.impact(weight: .light), trigger: saved)
                }
                .overlay(alignment: .topLeading) {
                    availability.padding(Theme.Space.m)
                }

            HStack(alignment: .firstTextBaseline) {
                Text(ar ? salon.arabicName : salon.name)
                    .font(.headline).foregroundStyle(Theme.ink).lineLimit(1)
                Spacer()
                RatingBadge(rating: salon.rating, count: salon.reviewCount)
            }
            HStack(spacing: 4) {
                Text("\(salon.areaText(ar)) · \(Fmt.km(distance)) · \(store.t("from", "من")) \(Fmt.aed(salon.startingPrice))")
                if salon.homeService {
                    Text("·")
                    Image(systemName: "house.fill").accessibilityLabel(store.t("Home visits", "زيارات منزلية"))
                }
            }
            .font(.subheadline)
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var availability: some View {
        let free = next != nil && salon.acceptingBookings
        let text: String = {
            if !salon.acceptingBookings { return store.t("Not taking bookings", "الحجز متوقف") }
            if let next { return store.t("Free \(Fmt.relativeDayInline(next)) \(Fmt.time(next))", "متاح \(Fmt.relativeDay(next)) \(Fmt.time(next))") }
            return store.t("Fully booked", "محجوز بالكامل")
        }()
        return HStack(spacing: 5) {
            Circle().fill(free ? Theme.green : Theme.muted).frame(width: 7, height: 7)
            Text(text).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.white, in: .capsule)
    }
}

struct NextVisitCard: View {
    @Environment(Store.self) private var store
    let booking: Booking
    var body: some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: booking.status == .confirmed ? "calendar.badge.checkmark" : "hourglass")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.rose)
                .frame(width: 52, height: 52)
                .background(.white, in: .rect(cornerRadius: 14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(booking.status == .confirmed ? store.t("Your next visit", "موعدك الجاي")
                                                  : booking.status.labelText(store.isArabic))
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
                Text(store.isArabic ? (store.salon(booking.salonID)?.arabicName ?? booking.salonName) : booking.salonName)
                    .font(.headline).foregroundStyle(Theme.ink)
                Text("\(Fmt.relativeDay(booking.start)) · \(Fmt.time(booking.start))").font(.subheadline).foregroundStyle(Theme.ink)
            }
            Spacer()
            Image(systemName: "chevron.forward").font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
                .flipsForRightToLeftLayoutDirection(true)
                .accessibilityHidden(true)
        }
        .padding(Theme.Space.m)
        .background(Theme.roseLight, in: .rect(cornerRadius: Theme.radius))
        .accessibilityElement(children: .combine)
    }
}
