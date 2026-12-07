import SwiftUI
import MapKit

struct SalonDetailView: View {
    let salonID: UUID
    var onClose: (() -> Void)? = nil

    @Environment(Store.self) private var store
    @Environment(LocationManager.self) private var location
    @State private var selected: Set<UUID> = []
    @State private var category: ServiceCategory?
    @State private var showBooking = false
    @State private var gifting = false

    var body: some View {
        if let salon = store.salon(salonID) {
            content(salon)
        } else {
            ContentUnavailableView(store.t("Salon not found", "الصالون غير موجود"), systemImage: "questionmark.circle")
        }
    }

    private func content(_ salon: Salon) -> some View {
        let ar = store.isArabic
        let chosen = salon.services.filter { selected.contains($0.id) }
        let current = category ?? salon.categories.first
        let shown = salon.services.filter { $0.category == current }
        let distance = store.distanceKm(salon, from: location.reference(for: salon.city))
        let saved = store.favorites.contains(salon.id)
        let open = store.isOpenNow(salon)

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header: picture on top, words below it on a clean background (no text on the picture).
                SalonCover(salon: salon, archWidth: 130)
                    .frame(height: 260)

                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text(ar ? salon.arabicName : salon.name)
                        .font(.title.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: Theme.Space.s) {
                        RatingBadge(rating: salon.rating, count: salon.reviewCount)
                        Text("·").foregroundStyle(Theme.muted)
                        Text("\(salon.areaText(ar)) · \(Fmt.km(distance))").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    HStack(spacing: 6) {
                        Circle().fill(open ? Theme.green : Theme.muted).frame(width: 8, height: 8)
                        Text(open ? store.t("Open now", "مفتوح الحين") : store.t("Closed now", "مسكّر الحين"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(open ? Theme.green : Theme.muted)
                        Text("· \(salon.hoursText)").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.top, Theme.Space.l)

                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    // What makes it special
                    FlowRow {
                        fact(store.t("Women-only team", "طاقم نسائي"), "person.2.fill")
                        if salon.privateRooms { fact(store.t("Private rooms", "غرف خاصة"), "lock.fill") }
                        if salon.homeService { fact(store.t("Home visits", "خدمة منزلية"), "house.fill") }
                    }

                    // Quick actions
                    HStack(spacing: Theme.Space.s) {
                        if let url = URL(string: "tel:\(salon.phone)") {
                            Link(destination: url) { action(store.t("Call", "اتصال"), "phone.fill") }.buttonStyle(Pressable())
                        }
                        Button { openDirections(salon) } label: { action(store.t("Directions", "الاتجاهات"), "arrow.triangle.turn.up.right.circle.fill") }
                            .buttonStyle(Pressable())
                        Button { withAnimation(.spring) { store.toggleFavorite(salon.id) } } label: {
                            action(saved ? store.t("Saved", "محفوظ") : store.t("Save", "حفظ"), saved ? "heart.fill" : "heart")
                                .symbolEffect(.bounce, value: saved)
                        }
                        .buttonStyle(Pressable())
                        .sensoryFeedback(.impact(weight: .light), trigger: saved)
                        Button { gifting = true } label: { action(store.t("Gift", "هدية"), "gift") }
                            .buttonStyle(Pressable())
                    }

                    Text(salon.aboutText(ar)).font(.body).foregroundStyle(Theme.ink)

                    // What would you like?
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        SectionTitle(title: store.t("What would you like?", "شو تبين اليوم؟"))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: Theme.Space.s) {
                                ForEach(salon.categories) { c in
                                    let n = salon.services.filter { $0.category == c && selected.contains($0.id) }.count
                                    Button {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { category = c }
                                    } label: {
                                        Chip(title: c.label(store.isArabic) + (n > 0 ? " · \(n)" : ""), symbol: c.symbol, selected: c == current)
                                    }
                                    .buttonStyle(Pressable())
                                }
                            }
                        }
                        .scrollClipDisabled()
                        .sensoryFeedback(.selection, trigger: category)

                        VStack(spacing: Theme.Space.s) {
                            ForEach(shown) { s in
                                ServiceRow(service: s, isSelected: selected.contains(s.id)) {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        if selected.contains(s.id) { selected.remove(s.id) } else { selected.insert(s.id) }
                                    }
                                }
                                .transition(.opacity)
                            }
                        }
                        .id(current)
                        .sensoryFeedback(.impact(weight: .light), trigger: selected)
                    }

                    // Team
                    if !salon.specialists.isEmpty {
                        VStack(alignment: .leading, spacing: Theme.Space.m) {
                            SectionTitle(title: store.t("Meet the team", "تعرّفي على الفريق"))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: Theme.Space.l) {
                                    ForEach(Array(salon.specialists.enumerated()), id: \.element.id) { i, p in
                                        VStack(spacing: 6) {
                                            Avatar(name: p.name, size: 64, palette: salon.palette + i + 1)
                                            Text(p.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                                            Text(p.titleText(ar)).font(.caption).foregroundStyle(Theme.muted)
                                                .multilineTextAlignment(.center)
                                        }
                                        .frame(width: 100)
                                        .accessibilityElement(children: .combine)
                                    }
                                }
                            }
                        }
                    }

                    // Reviews
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        SectionTitle(title: store.t("Reviews", "التقييمات"),
                                     trailing: salon.reviewCount > 0 ? String(format: "%.1f ★", salon.rating) : nil)
                        if salon.reviews.isEmpty {
                            Text(store.t("No reviews yet. Be the first after your visit.", "ما في تقييمات بعد. كوني أول وحدة بعد زيارتج."))
                                .font(.callout).foregroundStyle(Theme.muted)
                        }
                        ForEach(salon.reviews.prefix(6)) { r in
                            VStack(alignment: .leading, spacing: Theme.Space.s) {
                                HStack {
                                    Avatar(name: r.author, size: 36, palette: r.author.count)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(r.author).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                                        Text(Fmt.shortDate(r.date)).font(.caption).foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    HStack(spacing: 1) {
                                        ForEach(0..<5) { i in
                                            Image(systemName: i < r.rating ? "star.fill" : "star").font(.caption2).foregroundStyle(Theme.gold)
                                        }
                                    }
                                    .accessibilityLabel(store.t("\(r.rating) stars", "\(r.rating) نجوم"))
                                }
                                Text(r.text).font(.callout).foregroundStyle(Theme.ink)
                            }
                            .padding(.vertical, Theme.Space.s)
                            Divider()
                        }
                    }
                }
                .padding(Theme.Space.l)
                .padding(.bottom, chosen.isEmpty ? Theme.Space.xxl : 120)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Theme.sand.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .overlay(alignment: .topTrailing) {
            if let onClose {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .glassyCircle()
                }
                .buttonStyle(Pressable())
                .padding(Theme.Space.l)
                .accessibilityLabel(store.t("Close", "إغلاق"))
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !chosen.isEmpty {
                HStack(spacing: Theme.Space.m) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.t("\(chosen.count) service\(chosen.count == 1 ? "" : "s") · \(Fmt.duration(chosen.reduce(0) { $0 + $1.minutes }))",
                                     "\(chosen.count) خدمة · \(Fmt.duration(chosen.reduce(0) { $0 + $1.minutes }))"))
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
                        Text(Fmt.aed(chosen.reduce(0) { $0 + $1.price }))
                            .font(.title3.weight(.heavy)).foregroundStyle(Theme.ink)
                            .contentTransition(.numericText())
                    }
                    Button { showBooking = true } label: {
                        Text(salon.acceptingBookings ? store.t("Book", "احجزي") : store.t("Not taking bookings", "الحجز متوقف"))
                    }
                    .buttonStyle(PrimaryButton(enabled: salon.acceptingBookings))
                    .frame(maxWidth: 200)
                    .disabled(!salon.acceptingBookings)
                }
                .padding(.horizontal, Theme.Space.l).padding(.vertical, Theme.Space.m)
                .frame(maxWidth: .infinity)
                .background { Rectangle().fill(Theme.card.shadow(.drop(color: .black.opacity(0.08), radius: 8, y: -2))).ignoresSafeArea() }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $gifting) { SendGiftView(salon: salon) }
        .sheet(isPresented: $showBooking) {
            BookingFlowView(salon: salon, services: chosen) { selected = [] }
        }
    }

    private func fact(_ t: String, _ s: String) -> some View {
        Label(t, systemImage: s)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, Theme.Space.m).padding(.vertical, Theme.Space.s)
            .foregroundStyle(Theme.ink)
            .background(Theme.fill, in: .capsule)
    }

    private func action(_ t: String, _ s: String) -> some View {
        VStack(spacing: Theme.Space.xs) {
            Image(systemName: s).font(.title2)
            Text(t).font(.caption.weight(.semibold))
        }
        .foregroundStyle(Theme.ink)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(Theme.card, in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
    }

    private func openDirections(_ s: Salon) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: s.coordinate))
        item.name = s.name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
}

/// Lays items out in rows, wrapping to the next line when they don't fit (no cut-off pills).
struct FlowRow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
        return CGSize(width: proposal.width ?? x, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

struct ServiceRow: View {
    @Environment(Store.self) private var store
    let service: Service
    let isSelected: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(service.display(store.isArabic)).font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                    Label(Fmt.duration(service.minutes), systemImage: "clock").font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(Fmt.aed(service.price)).font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                ZStack {
                    Circle().fill(isSelected ? Theme.rose : Theme.fill)
                    Image(systemName: isSelected ? "checkmark" : "plus")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(isSelected ? .white : Theme.ink)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: 36, height: 36)
            }
            .padding(Theme.Space.l)
            .frame(minHeight: 64)
            .background(Theme.card, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isSelected ? Theme.rose : Theme.line, lineWidth: isSelected ? 1.5 : 1))
        }
        .buttonStyle(Pressable())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(store.t(isSelected ? "Removes it from your booking" : "Adds it to your booking",
                                   isSelected ? "يشيلها من الحجز" : "يضيفها للحجز"))
    }
}
