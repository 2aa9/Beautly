import SwiftUI

/// Opened from the round picture on the map: name, language, bookings, saved salons, salon-owner switch.
struct MeView: View {
    var asTab = false
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        let ar = store.isArabic
        let upcoming = store.myBookings.filter(\.status.isActive)
        let favs = store.salons.filter { store.favorites.contains($0.id) }

        NavigationStack {
            List {
                Section {
                    HStack(spacing: Theme.Space.m) {
                        Avatar(name: store.customerName.isEmpty ? "B" : store.customerName, size: 60)
                        VStack(alignment: .leading, spacing: 2) {
                            TextField(store.t("Your name", "اسمك"), text: $store.customerName)
                                .font(.title3.weight(.bold))
                                .autocorrectionDisabled()
                            Text(store.city.label(ar)).font(.subheadline).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.vertical, Theme.Space.xs)
                }

                Section {
                    NavigationLink { BookingsList() } label: {
                        HStack {
                            Label(store.t("My bookings", "حجوزاتي"), systemImage: "calendar")
                            Spacer()
                            if !upcoming.isEmpty {
                                Text(store.t("\(upcoming.count) upcoming", "\(upcoming.count) جاية"))
                                    .font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, Theme.Space.s).padding(.vertical, 3)
                                    .background(Theme.brandGradient, in: .capsule)
                            }
                        }
                    }
                }

                Section {
                    NavigationLink { GiftsView() } label: {
                        HStack {
                            Label(store.t("Gifts", "الهدايا"), systemImage: "gift")
                            Spacer()
                            let bal = store.wallet.reduce(0) { $0 + $1.remaining }
                            if bal > 0 {
                                Text(Fmt.aed(bal)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.green)
                            }
                        }
                    }
                }

                Section(store.t("Saved salons", "المفضلة")) {
                    if favs.isEmpty {
                        Text(store.t("Tap the heart on a salon to save it here.", "اضغطي على القلب في أي صالون عشان تحفظينه هني."))
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(favs) { s in
                        NavigationLink { SalonDetailView(salonID: s.id) } label: {
                            HStack(spacing: Theme.Space.m) {
                                SalonCover(salon: s, archWidth: 26).frame(width: 44, height: 44).clipShape(.rect(cornerRadius: 12))
                                VStack(alignment: .leading) {
                                    Text(ar ? s.arabicName : s.name).font(.subheadline.weight(.semibold))
                                    Text("\(s.areaText(ar)), \(s.city.label(ar))").font(.caption).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                }

                Section(store.t("Language", "اللغة")) {
                    LanguageSwitch()
                }

                Section(store.t("Salon side", "واجهة الصالون")) {
                    Button { dismiss(); store.role = .owner } label: {
                        Label(store.mySalon == nil ? store.t("List my salon on Beautly", "سجّلي صالونج في بيوتلي")
                                                   : store.t("Open my salon dashboard", "لوحة صالوني"),
                              systemImage: "storefront")
                    }
                }

                Section {
                    LabeledContent(store.t("Version", "الإصدار"), value: "1.0")
                    Text(store.t("Salons, prices and reviews in this version are sample data for showing how Beautly works.",
                                 "الصالونات والأسعار والتقييمات في هالنسخة أمثلة للتجربة فقط."))
                        .font(.caption).foregroundStyle(Theme.muted)
                    Button(store.t("Reset demo data", "إعادة بيانات التجربة"), role: .destructive) { confirmReset = true }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(store.t("Me", "حسابي"))
            .toolbar { if !asTab { ToolbarItem(placement: .confirmationAction) { Button(store.t("Done", "تم")) { dismiss() } } } }
            .confirmationDialog(store.t("Reset all demo data?", "تعيدين كل بيانات التجربة؟"), isPresented: $confirmReset, titleVisibility: .visible) {
                Button(store.t("Reset", "إعادة"), role: .destructive) { store.resetDemo(); dismiss() }
            }
        }
    }
}

struct BookingsList: View {
    @Environment(Store.self) private var store
    @State private var showPast = false
    @State private var rating: Booking?
    @State private var cancelling: Booking?

    private var list: [Booking] {
        let all = store.myBookings
        return showPast ? all.filter { !$0.status.isActive }.reversed() : all.filter { $0.status.isActive }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                Picker("", selection: $showPast) {
                    Text(store.t("Upcoming", "الجاية")).tag(false)
                    Text(store.t("Past", "السابقة")).tag(true)
                }
                .pickerStyle(.segmented)

                if list.isEmpty {
                    ContentUnavailableView {
                        Label(showPast ? store.t("No past visits yet", "ما في زيارات سابقة") : store.t("No upcoming bookings", "ما في حجوزات جاية"),
                              systemImage: "calendar.badge.plus")
                    } description: {
                        Text(store.t("Pick a salon on the map and book in under a minute.", "اختاري صالون من الخريطة واحجزي بأقل من دقيقة."))
                    }
                    .padding(.top, Theme.Space.xxl)
                }

                ForEach(list) { b in
                    BookingCard(booking: b) {
                        if b.status.isActive {
                            Button(role: .destructive) { cancelling = b } label: {
                                Text(store.t("Cancel booking", "إلغاء الحجز"))
                            }
                            .buttonStyle(SecondaryButton(tint: Theme.red))
                        } else if b.status == .completed && !b.rated {
                            Button { rating = b } label: {
                                Label(store.t("Rate your visit", "قيّمي زيارتج"), systemImage: "star.fill")
                            }
                            .buttonStyle(SecondaryButton(tint: Theme.goldText))
                        } else if b.rated {
                            Label(store.t("Thanks for your review", "شكراً على تقييمج"), systemImage: "heart.fill")
                                .font(.caption).foregroundStyle(Theme.rose)
                        }
                    }
                }
            }
            .padding(Theme.Space.l)
        }
        .background(Theme.sand.ignoresSafeArea())
        .navigationTitle(store.t("My bookings", "حجوزاتي"))
        .onAppear { store.refreshStatuses() }
        .sheet(item: $rating) { b in RateVisitView(booking: b) }
        .confirmationDialog(store.t("Cancel this booking?", "تلغين هالحجز؟"),
                            isPresented: Binding(get: { cancelling != nil }, set: { if !$0 { cancelling = nil } }),
                            titleVisibility: .visible, presenting: cancelling) { b in
            Button(store.t("Cancel booking", "إلغاء الحجز"), role: .destructive) {
                withAnimation { store.setStatus(b.id, .cancelled) }
            }
            Button(store.t("Keep it", "خليه"), role: .cancel) {}
        } message: { b in
            Text(b.paidOnline > 0 || b.giftUsed > 0
                 ? store.t("Any amount you paid or used from gifts goes back to you.", "أي مبلغ دفعتيه أو من الهدايا يرجع لج.")
                 : store.t("The salon will be told straight away.", "بيوصل الصالون إشعار على طول."))
        }
    }
}

struct BookingCard<Actions: View>: View {
    @Environment(Store.self) private var store
    let booking: Booking
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        let ar = store.isArabic
        let salon = store.salon(booking.salonID)
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack(alignment: .top, spacing: Theme.Space.m) {
                if let salon {
                    SalonCover(salon: salon, archWidth: 32).frame(width: 52, height: 52).clipShape(.rect(cornerRadius: 14))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(ar ? (salon?.arabicName ?? booking.salonName) : booking.salonName).font(.headline).foregroundStyle(Theme.ink)
                    Text("\(Fmt.day(booking.start)) · \(Fmt.time(booking.start))").font(.subheadline).foregroundStyle(Theme.ink)
                    Text(booking.services.map { $0.display(ar) }.joined(separator: "، ")).font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
                }
                Spacer()
                StatusPill(status: booking.status)
            }
            HStack {
                Label(booking.specialistName, systemImage: "person.fill")
                if booking.atHome { Label(store.t("At home", "في البيت"), systemImage: "house.fill") }
                Spacer()
                Text(Fmt.aed(booking.total)).fontWeight(.bold)
            }
            .font(.caption)
            .foregroundStyle(Theme.ink)
            Text(PaymentSummary.text(booking, store)).font(.caption).foregroundStyle(Theme.muted)
            actions()
        }
        .card()
    }
}

struct RateVisitView: View {
    let booking: Booking
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var stars = 5
    @State private var text = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Space.xl) {
                Text(store.t("How was your visit?", "كيف كانت زيارتج؟")).font(.title2.weight(.bold)).multilineTextAlignment(.center)
                HStack(spacing: Theme.Space.s) {
                    ForEach(1...5, id: \.self) { i in
                        Button { withAnimation(.spring) { stars = i } } label: {
                            Image(systemName: i <= stars ? "star.fill" : "star")
                                .font(.system(size: 34))
                                .foregroundStyle(Theme.gold)
                                .frame(width: 48, height: 48)
                                .symbolEffect(.bounce, value: stars)
                        }
                        .accessibilityLabel(store.t("\(i) stars", "\(i) نجوم"))
                    }
                }
                .sensoryFeedback(.selection, trigger: stars)
                TextField(store.t("Tell other ladies about your visit…", "قولي للبنات عن تجربتج…"), text: $text, axis: .vertical)
                    .lineLimit(3...6)
                    .card()
                Button(store.t("Post review", "نشر التقييم")) {
                    store.addReview(bookingID: booking.id, rating: stars,
                                    text: text.isEmpty ? store.t("Lovely visit.", "زيارة حلوة.") : text)
                    dismiss()
                }
                .buttonStyle(PrimaryButton())
                Spacer()
            }
            .padding(Theme.Space.xl)
            .background(Theme.sand.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("Later", "بعدين")) { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
