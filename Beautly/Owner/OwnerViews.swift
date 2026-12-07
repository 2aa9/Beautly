import SwiftUI

struct OwnerTabs: View {
    @Environment(Store.self) private var store
    var body: some View {
        TabView {
            OwnerDashboardView().tabItem { Label(store.t("Today", "اليوم"), systemImage: "square.grid.2x2.fill") }
            OwnerBookingsView().tabItem { Label(store.t("Bookings", "الحجوزات"), systemImage: "calendar") }
            OwnerServicesView().tabItem { Label(store.t("Menu", "الخدمات"), systemImage: "list.bullet.rectangle") }
            OwnerSettingsView().tabItem { Label(store.t("Salon", "الصالون"), systemImage: "storefront") }
        }
    }
}

private extension Store {
    func salonBinding(_ fallback: Salon) -> Binding<Salon> {
        Binding(get: { self.mySalon ?? fallback }, set: { self.update($0) })
    }
}

// MARK: - Dashboard

struct OwnerDashboardView: View {
    @Environment(Store.self) private var store
    @State private var showDesk = false

    var body: some View {
        NavigationStack {
            if let salon = store.mySalon {
                let all = store.bookings(forSalon: salon.id)
                let pending = all.filter { $0.status == .pending }
                let today = all.filter { Calendar.current.isDateInToday($0.start) && $0.status == .confirmed }
                let weekAgo = Date().addingTimeInterval(-7 * 86400)
                let revenue = all.filter { ($0.status == .confirmed || $0.status == .completed) && $0.start > weekAgo }
                    .reduce(0) { $0 + $1.total }

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.t("Welcome back", "هلا والله")).font(.subheadline).foregroundStyle(Theme.muted)
                            Text(store.isArabic ? salon.arabicName : salon.name).font(.largeTitle.weight(.bold)).foregroundStyle(Theme.ink)
                        }

                        Button { showDesk = true } label: {
                            HStack(spacing: Theme.Space.m) {
                                Image(systemName: "bell.badge.fill").font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(store.t("Open Beautly Desk", "افتحي شاشة بيوتلي")).font(.headline)
                                    Text(store.t("Leave it open at reception. New bookings ring there.", "خليها مفتوحة عند الاستقبال. الحجوزات الجديدة ترن فيها."))
                                        .font(.caption)
                                }
                                Spacer()
                                if !pending.isEmpty {
                                    Text("\(pending.count)").font(.headline).foregroundStyle(Theme.rose)
                                        .frame(width: 32, height: 32).background(.white, in: .circle)
                                }
                            }
                            .foregroundStyle(.white)
                            .padding(Theme.Space.l)
                            .background(Theme.rose, in: .rect(cornerRadius: Theme.radius))
                        }
                        .buttonStyle(Pressable())

                        Toggle(isOn: store.salonBinding(salon).acceptingBookings) {
                            VStack(alignment: .leading) {
                                Text(salon.acceptingBookings ? store.t("Taking bookings", "الحجز مفتوح") : store.t("Bookings paused", "الحجز متوقف")).font(.headline)
                                Text(salon.acceptingBookings ? store.t("Ladies can book you now", "البنات يقدرون يحجزون الحين") : store.t("You're hidden from new bookings", "صالونج مخفي عن الحجوزات الجديدة"))
                                    .font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        .tint(Theme.green)
                        .card()

                        Toggle(isOn: store.salonBinding(salon).autoAccept) {
                            VStack(alignment: .leading) {
                                Text(store.t("Auto-accept bookings", "قبول الحجوزات تلقائياً")).font(.headline)
                                Text(store.t("Skip the accept step when you're busy", "بدون ما تضغطين قبول، لما تكونين مشغولة"))
                                    .font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        .tint(Theme.green)
                        .card()

                        PaymentsCard(bookings: all.filter { ($0.status == .confirmed || $0.status == .completed) && $0.start > weekAgo })

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            stat(store.t("Need reply", "تنتظر ردج"), "\(pending.count)", "bell.badge.fill", Theme.gold)
                            stat(store.t("Today", "اليوم"), "\(today.count)", "calendar", Theme.rose)
                            stat(store.t("Last 7 days", "آخر 7 أيام"), Fmt.aed(revenue), "banknote.fill", Theme.green)
                            stat(store.t("Rating", "التقييم"), salon.reviewCount == 0 ? store.t("New", "جديد") : String(format: "%.1f ★", salon.rating), "star.fill", Theme.gold)
                        }

                        SectionTitle(title: store.t("Needs your reply", "بانتظار ردج"))
                        if pending.isEmpty {
                            Text(store.t("All caught up. New requests appear here.", "ما في شي ينتظر. الطلبات الجديدة تطلع هني.")).font(.callout).foregroundStyle(Theme.muted)
                        }
                        ForEach(pending) { b in OwnerBookingCard(booking: b) }

                        SectionTitle(title: store.t("Today", "اليوم"))
                        if today.isEmpty {
                            Text(store.t("No confirmed visits today yet.", "ما في مواعيد مؤكدة اليوم للحين.")).font(.callout).foregroundStyle(Theme.muted)
                        }
                        ForEach(today) { b in OwnerBookingCard(booking: b) }

                        Button {
                            withAnimation { store.simulateIncomingBooking() }
                        } label: {
                            Label(store.t("Demo: a customer books now", "تجربة: عميلة تحجز الحين"), systemImage: "wand.and.stars")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(Theme.rose)
                                .background(Theme.roseLight, in: .rect(cornerRadius: 16))
                        }
                        .padding(.top, 6)
                    }
                    .padding(20)
                }
                .background(Theme.sand.ignoresSafeArea())
                .navigationTitle(store.t("Dashboard", "لوحة التحكم"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.hidden, for: .navigationBar)
                .fullScreenCover(isPresented: $showDesk) { DeskView() }
            }
        }
    }

    private func stat(_ title: String, _ value: String, _ symbol: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(value).font(.title2.weight(.bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

struct OwnerBookingCard: View {
    @Environment(Store.self) private var store
    @State private var offering: Booking?
    let booking: Booking

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Avatar(name: booking.customerName, size: 40, palette: booking.customerName.count)
                VStack(alignment: .leading, spacing: 2) {
                    Text(booking.customerName).font(.headline)
                    Text("\(Fmt.day(booking.start)) · \(Fmt.time(booking.start))").font(.subheadline)
                    Text(booking.services.map { $0.display(store.isArabic) }.joined(separator: "، ")).font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                StatusPill(status: booking.status)
            }
            HStack {
                Label(booking.specialistName, systemImage: "person.fill")
                if booking.atHome { Label(store.t("Home visit", "زيارة منزلية"), systemImage: "house.fill").foregroundStyle(Theme.goldText) }
                Spacer()
                Text(Fmt.aed(booking.total)).fontWeight(.semibold)
            }
            .font(.caption)
            HStack {
                Text(PaymentSummary.text(booking, store)).foregroundStyle(Theme.muted)
                Spacer()
            }
            .font(.caption)
            if !booking.notes.isEmpty {
                Text("“\(booking.notes)”").font(.caption).italic().foregroundStyle(Theme.ink.opacity(0.8))
            }
            HStack(spacing: 10) {
                switch booking.status {
                case .pending:
                    Button { withAnimation { store.setStatus(booking.id, .declined) } } label: {
                        Text(store.t("Decline", "رفض")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButton(tint: Theme.red))
                    Button { offering = booking } label: {
                        Text(store.t("Other time", "وقت ثاني")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButton())
                    Button { withAnimation { store.setStatus(booking.id, .confirmed) } } label: {
                        Text(store.t("Accept", "قبول")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButton(color: Theme.green))
                case .confirmed:
                    Button { withAnimation { store.setStatus(booking.id, .cancelled) } } label: {
                        Text(store.t("Cancel", "إلغاء")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButton(tint: Theme.red))
                    Button { withAnimation { store.setStatus(booking.id, .completed) } } label: {
                        Text(store.t("Mark done", "تم")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButton(tint: Theme.green))
                default:
                    EmptyView()
                }
            }
            .font(.subheadline.weight(.semibold))
        }
        .card()
        .sheet(item: $offering) { OfferTimeSheet(booking: $0) }
    }
}

// MARK: - All bookings

struct OwnerBookingsView: View {
    @Environment(Store.self) private var store
    @State private var filter = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("", selection: $filter) {
                        Text(store.t("Requests", "الطلبات")).tag(0)
                        Text(store.t("Upcoming", "الجاية")).tag(1)
                        Text(store.t("History", "السابقة")).tag(2)
                    }
                    .pickerStyle(.segmented)

                    let all = store.mySalon.map { store.bookings(forSalon: $0.id) } ?? []
                    let list: [Booking] = switch filter {
                    case 0: all.filter { $0.status == .pending }
                    case 1: all.filter { $0.status == .confirmed || $0.status == .newTime }
                    default: all.filter { !$0.status.isActive }.reversed()
                    }
                    if list.isEmpty {
                        Text(store.t("Nothing here yet.", "ما في شي هني.")).foregroundStyle(Theme.muted).padding(.top, 50)
                    }
                    ForEach(list) { OwnerBookingCard(booking: $0) }
                }
                .padding(20)
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(store.t("Bookings", "الحجوزات"))
            .onAppear { store.refreshStatuses() }
        }
    }
}

// MARK: - Menu of services

struct OwnerServicesView: View {
    @Environment(Store.self) private var store
    @State private var editing: Service?
    @State private var adding = false

    var body: some View {
        NavigationStack {
            List {
                if let salon = store.mySalon {
                    ForEach(salon.categories) { c in
                        Section(c.label(store.isArabic)) {
                            ForEach(salon.services.filter { $0.category == c }) { s in
                                Button { editing = s } label: {
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(s.display(store.isArabic)).foregroundStyle(Theme.ink)
                                            Text(Fmt.duration(s.minutes)).font(.caption).foregroundStyle(Theme.muted)
                                        }
                                        Spacer()
                                        Text(Fmt.aed(s.price)).fontWeight(.semibold).foregroundStyle(Theme.rose)
                                    }
                                }
                            }
                            .onDelete { idx in
                                var copy = salon
                                let ids = idx.map { salon.services.filter { $0.category == c }[$0].id }
                                copy.services.removeAll { ids.contains($0.id) }
                                store.update(copy)
                            }
                        }
                    }
                    if salon.services.isEmpty {
                        Text(store.t("Add your first service with the + button.", "أضيفي أول خدمة من زر +")).foregroundStyle(Theme.muted)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(store.t("Your menu", "خدماتج"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { adding = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $editing) { s in ServiceEditor(service: s, isNew: false) }
            .sheet(isPresented: $adding) {
                ServiceEditor(service: Service(name: "", category: store.mySalon?.mainCategory ?? .nails, price: 100, minutes: 45), isNew: true)
            }
        }
    }
}

struct ServiceEditor: View {
    @State var service: Service
    let isNew: Bool
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField(store.t("Service name", "اسم الخدمة"), text: $service.name)
                Picker(store.t("Category", "القسم"), selection: $service.category) {
                    ForEach(ServiceCategory.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                }
                Stepper(store.t("Price: ", "السعر: ") + "\(Fmt.aed(service.price))", value: $service.price, in: 10...10000, step: 10)
                Stepper(store.t("Time: ", "المدة: ") + "\(Fmt.duration(service.minutes))", value: $service.minutes, in: 15...480, step: 15)
            }
            .navigationTitle(isNew ? store.t("New service", "خدمة جديدة") : store.t("Edit service", "تعديل الخدمة"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(store.t("Cancel", "إلغاء")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.t("Save", "حفظ")) { save() }.disabled(service.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        guard var salon = store.mySalon else { return }
        if let i = salon.services.firstIndex(where: { $0.id == service.id }) {
            salon.services[i] = service
        } else {
            salon.services.append(service)
        }
        store.update(salon)
        dismiss()
    }
}

// MARK: - Salon settings

struct OwnerSettingsView: View {
    @Environment(Store.self) private var store
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            if let salon = store.mySalon {
                let b = store.salonBinding(salon)
                Form {
                    Section(store.t("Salon details", "بيانات الصالون")) {
                        TextField(store.t("Name", "الاسم"), text: b.name)
                        TextField("الاسم بالعربي", text: b.arabicName).multilineTextAlignment(.trailing)
                        TextField(store.t("Area", "المنطقة"), text: b.area)
                        TextField(store.t("Phone", "الهاتف"), text: b.phone).keyboardType(.phonePad)
                        TextField(store.t("About", "نبذة"), text: b.about, axis: .vertical).lineLimit(2...5)
                    }
                    Section(store.t("Hours", "الدوام")) {
                        Stepper(store.t("Opens at ", "يفتح ") + "\(Fmt.hour(salon.openHour))", value: b.openHour, in: 6...14)
                        Stepper(store.t("Closes at ", "يسكر ") + "\(Fmt.hour(salon.closeHour))", value: b.closeHour, in: 16...23)
                    }
                    Section(store.t("Extras", "إضافات")) {
                        Toggle(store.t("Home visits", "زيارات منزلية"), isOn: b.homeService)
                        Toggle(store.t("Private rooms", "غرف خاصة"), isOn: b.privateRooms)
                    }
                    Section(store.t("Language", "اللغة")) { LanguageSwitch() }
                    Section(store.t("Team", "الفريق")) {
                        ForEach(salon.specialists) { p in
                            HStack { Avatar(name: p.name, size: 30, palette: p.name.count); Text(p.name); Spacer(); Text(p.titleText(store.isArabic)).font(.caption).foregroundStyle(Theme.muted) }
                        }
                    }
                    Section {
                        NavigationLink(store.t("See my salon as customers see it", "شوفي صالونج مثل ما تشوفه العميلات")) { SalonDetailView(salonID: salon.id) }
                        Toggle(store.t("Auto-accept bookings", "قبول الحجوزات تلقائياً"), isOn: b.autoAccept)
                        Button(store.t("Switch to customer side", "التحويل لواجهة العميلة")) { store.role = .customer }
                        Button(store.t("Remove my salon from Beautly", "حذف صالوني من بيوتلي"), role: .destructive) { confirmDelete = true }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Theme.sand.ignoresSafeArea())
                .navigationTitle(store.t("My salon", "صالوني"))
                .confirmationDialog(store.t("Remove \(salon.name) and all its bookings?", "حذف \(salon.arabicName) وكل حجوزاته؟"), isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button(store.t("Remove", "حذف"), role: .destructive) { store.deleteMySalon() }
                }
            }
        }
    }
}

/// Salon payments for the last 7 days (demo): what came through the app, through gifts, and what to collect.
struct PaymentsCard: View {
    @Environment(Store.self) private var store
    let bookings: [Booking]

    var body: some View {
        let online = bookings.reduce(0) { $0 + $1.paidOnline }
        let gifts = bookings.reduce(0) { $0 + $1.giftUsed }
        let atSalon = bookings.reduce(0) { $0 + $1.toPay }
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack {
                Text(store.t("Payments · last 7 days", "المدفوعات · آخر 7 أيام")).font(.headline)
                Spacer()
                Text(store.t("Demo", "تجربة")).font(.caption.weight(.bold)).foregroundStyle(Theme.goldText)
                    .padding(.horizontal, 8).padding(.vertical, 3).background(Theme.goldLight, in: .capsule)
            }
            row("iphone", store.t("Paid in the app", "مدفوع بالتطبيق"), online)
            row("gift", store.t("Paid with Beautly gifts", "مدفوع بهدايا بيوتلي"), gifts)
            row("building.2", store.t("Collected at the salon", "تحصيل بالصالون"), atSalon)
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.t("Next payout to your bank", "التحويل الجاي لحسابج")).font(.subheadline.weight(.semibold))
                    Text(store.t("Every Monday · bank details added when payments go live", "كل يوم اثنين · تضيفين الحساب البنكي لما يشتغل الدفع"))
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(Fmt.aed(online + gifts)).font(.title3.weight(.bold))
            }
        }
        .foregroundStyle(Theme.ink)
        .card()
    }

    private func row(_ symbol: String, _ title: String, _ value: Double) -> some View {
        HStack {
            Label(title, systemImage: symbol).font(.subheadline)
            Spacer()
            Text(Fmt.aed(value)).font(.subheadline.weight(.semibold))
        }
    }
}
