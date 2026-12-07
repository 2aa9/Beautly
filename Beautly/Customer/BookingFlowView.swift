import SwiftUI

struct BookingFlowView: View {
    let salon: Salon
    let services: [Service]
    let onDone: () -> Void

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var specialist: Specialist?
    @State private var day = Calendar.current.startOfDay(for: .now)
    @State private var slot: Date?
    @State private var atHome = false
    @State private var notes = ""
    @State private var payment = "Pay at salon"
    @State private var confirmed: Booking?
    @State private var failed = false
    @State private var useGift = true
    @State private var checkingOut = false

    private var minutes: Int { max(30, services.reduce(0) { $0 + $1.minutes }) }
    private var subtotal: Double { services.reduce(0) { $0 + $1.price } }
    private var fee: Double { atHome ? 50 : 0 }
    private var giftBalance: Double { store.giftBalance(for: salon.id) }
    private var giftPart: Double { useGift ? min(giftBalance, subtotal + fee) : 0 }

    private var days: [Date] {
        (0..<14).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: Calendar.current.startOfDay(for: .now)) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let confirmed {
                    BookingConfirmedView(booking: confirmed) { onDone(); dismiss() }
                } else {
                    form
                }
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(confirmed == nil ? store.t("Book a visit", "احجزي موعد") : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if confirmed == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: { Image(systemName: "xmark") }
                            .accessibilityLabel(store.t("Close", "إغلاق"))
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: confirmed?.id)
    }

    private var form: some View {
        let ar = store.isArabic
        return ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xxl) {
                Text(ar ? salon.arabicName : salon.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.muted)

                // 1. Who
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    step(1, store.t("Who would you like?", "مع منو؟"))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.Space.s) {
                            person(nil, store.t("Anyone", "أي وحدة"), store.t("First free", "أول وحدة فاضية"))
                            ForEach(salon.specialists) { p in person(p, p.name, p.titleText(ar)) }
                        }
                        .padding(.vertical, 2)
                    }
                    .scrollClipDisabled()
                }

                // 2. Day
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    step(2, store.t("Pick a day", "اختاري اليوم"))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.Space.s) {
                            ForEach(days, id: \.self) { d in
                                let on = Calendar.current.isDate(d, inSameDayAs: day)
                                let hasFree = store.daySlots(for: salon, on: d)
                                    .contains { store.isAvailable(salon: salon, specialist: specialist, start: $0, minutes: minutes) }
                                Button { day = d } label: {
                                    VStack(spacing: 2) {
                                        Text(Fmt.weekdayShort(d)).font(.caption.weight(.semibold))
                                        Text(Fmt.dayNumber(d)).font(.title3.weight(.bold))
                                        Circle().fill(on ? .white : (hasFree ? Theme.green : .clear)).frame(width: 5, height: 5)
                                    }
                                    .frame(width: 56, height: 72)
                                    .foregroundStyle(on ? .white : (hasFree ? Theme.ink : Theme.muted))
                                    .background(on ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Theme.card), in: .rect(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? .clear : Theme.line))
                                }
                                .buttonStyle(Pressable())
                                .accessibilityLabel(Fmt.day(d))
                                .accessibilityAddTraits(on ? .isSelected : [])
                            }
                        }
                    }
                    .scrollClipDisabled()
                    Text(Fmt.day(day)).font(.subheadline).foregroundStyle(Theme.muted)
                }

                // 3. Time
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    step(3, store.t("Pick a time", "اختاري الوقت"))
                    let slots = store.daySlots(for: salon, on: day).map { ($0, store.isAvailable(salon: salon, specialist: specialist, start: $0, minutes: minutes)) }
                    let free = slots.filter(\.1)
                    if free.isEmpty {
                        Text(store.t("No free times this day. Try another day.", "ما في أوقات فاضية هاليوم. جربي يوم ثاني."))
                            .font(.callout).foregroundStyle(Theme.muted)
                    }
                    // Only free times are shown, so nothing looks broken or crossed out.
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: Theme.Space.s)], spacing: Theme.Space.s) {
                        ForEach(free, id: \.0) { t, _ in
                            Button { slot = t } label: {
                                Text(Fmt.time(t))
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(slot == t ? .white : Theme.ink)
                                    .background(slot == t ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Theme.card), in: .rect(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(slot == t ? .clear : Theme.line))
                            }
                            .buttonStyle(Pressable())
                            .accessibilityAddTraits(slot == t ? .isSelected : [])
                        }
                    }
                    .sensoryFeedback(.selection, trigger: slot)
                }

                // 4. Details
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    step(4, store.t("Details", "التفاصيل"))
                    if salon.homeService {
                        Picker(store.t("Where", "وين"), selection: $atHome) {
                            Text(store.t("At the salon", "في الصالون")).tag(false)
                            Text(store.t("At my home (+ AED 50)", "في بيتي (+50 د.إ)")).tag(true)
                        }
                        .pickerStyle(.segmented)
                    }
                    TextField(store.t("Notes for the salon (optional)", "ملاحظات للصالون (اختياري)"), text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                        .card()
                    Label(store.t("Next you choose how to pay: Apple Pay, card or at the salon.",
                                  "بعدها تختارين طريقة الدفع: Apple Pay، بطاقة أو في الصالون."),
                          systemImage: "creditcard")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                }

                // Summary
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    ForEach(services) { s in
                        HStack { Text(s.display(ar)); Spacer(); Text(Fmt.aed(s.price)) }.font(.subheadline)
                    }
                    if atHome { HStack { Text(store.t("Home visit", "زيارة منزلية")); Spacer(); Text(Fmt.aed(fee)) }.font(.subheadline) }
                    if giftBalance > 0 {
                        Toggle(isOn: $useGift) {
                            Label(store.t("Use my gift balance (\(Fmt.aed(giftBalance)))", "استخدمي رصيد الهدايا (\(Fmt.aed(giftBalance)))"), systemImage: "gift.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                        .tint(Theme.green)
                        if useGift {
                            HStack { Text(store.t("Gift", "هدية")); Spacer(); Text("−" + Fmt.aed(giftPart)) }
                                .font(.subheadline).foregroundStyle(Theme.green)
                        }
                    }
                    Divider()
                    HStack {
                        Text(giftPart > 0 ? store.t("To pay at the salon", "المتبقي بالصالون") : store.t("Total", "المجموع")).font(.headline)
                        Spacer()
                        Text(Fmt.aed(subtotal + fee - giftPart)).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                    }
                    Text(store.t("About \(Fmt.duration(minutes)). Free cancellation until 2 hours before.",
                                 "تقريباً \(Fmt.duration(minutes)). إلغاء مجاني لين قبل الموعد بساعتين."))
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .card()
            }
            .padding(Theme.Space.l)
            .padding(.bottom, 96)
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                guard slot != nil else { return }
                if dueNow <= 0 { confirm(.atSalon) } else { checkingOut = true }
            } label: {
                Text(slot == nil ? store.t("Choose a time first", "اختاري الوقت أول")
                     : dueNow <= 0 ? store.t("Send booking · paid by gift", "أرسلي الحجز · مدفوع بالهدية")
                     : store.t("Continue to payment · \(Fmt.aed(dueNow))", "متابعة للدفع · \(Fmt.aed(dueNow))"))
            }
            .buttonStyle(PrimaryButton(enabled: slot != nil))
            .disabled(slot == nil)
            .padding(.horizontal, Theme.Space.l).padding(.vertical, Theme.Space.s)
            .background { Rectangle().fill(Theme.card.shadow(.drop(color: .black.opacity(0.08), radius: 8, y: -2))).ignoresSafeArea() }
        }
        .onAppear {
            if let first = store.firstOpenDay(for: salon, specialist: nil, minutes: minutes) { day = first }
        }
        .onChange(of: day) { slot = nil }
        .onChange(of: specialist) { slot = nil }
        .sheet(isPresented: $checkingOut) {
            CheckoutView(title: (store.isArabic ? salon.arabicName : salon.name) + (slot.map { " · \(Fmt.relativeDay($0)) \(Fmt.time($0))" } ?? ""),
                         lines: services.map { CheckoutLine(title: $0.display(store.isArabic), amount: $0.price) }
                            + (atHome ? [CheckoutLine(title: store.t("Home visit", "زيارة منزلية"), amount: fee)] : [])
                            + (giftPart > 0 ? [CheckoutLine(title: store.t("Gift balance", "رصيد الهدايا"), amount: -giftPart, highlight: true)] : []),
                         total: dueNow) { m in confirm(m) }
        }
        .alert(store.t("That time was just taken", "هالوقت انحجز توه"), isPresented: $failed) {
            Button(store.t("OK", "تمام")) { slot = nil }
        } message: { Text(store.t("Please pick another time.", "اختاري وقت ثاني لو سمحتي.")) }
    }

    private var dueNow: Double { max(0, subtotal + fee - giftPart) }

    private func confirm(_ method: PayMethod) {
        guard let slot else { return }
        if let b = store.book(salon: salon, services: services, specialist: specialist, start: slot,
                              atHome: atHome, notes: notes, payment: "Pay at salon", useGift: useGift && giftBalance > 0, method: method) {
            withAnimation(.spring) { confirmed = b }
        } else {
            failed = true
        }
    }

    private func step(_ n: Int, _ t: String) -> some View {
        HStack(spacing: Theme.Space.s) {
            Text("\(n)").font(.caption.weight(.bold)).foregroundStyle(Theme.ink)
                .frame(width: 24, height: 24).background(Theme.fill, in: .circle)
                .accessibilityHidden(true)
            Text(t).font(.headline).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
        }
    }

    private func person(_ p: Specialist?, _ name: String, _ sub: String) -> some View {
        let on = specialist?.id == p?.id
        return Button { specialist = p } label: {
            VStack(spacing: 6) {
                if p == nil {
                    Image(systemName: "person.2.fill").font(.title3).foregroundStyle(Theme.ink)
                        .frame(width: 52, height: 52).background(Theme.fill, in: .circle)
                } else {
                    Avatar(name: name, size: 52, palette: salon.palette + name.count)
                }
                Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(sub).font(.caption).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: 100)
            .padding(.vertical, Theme.Space.m)
            .background(on ? Theme.roseLight : Theme.card, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? Theme.rose : Theme.line, lineWidth: on ? 2 : 1))
        }
        .buttonStyle(Pressable())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// After sending: waits live for the salon's answer (accept, decline or another time).
struct BookingConfirmedView: View {
    @Environment(Store.self) private var store
    let booking: Booking
    let done: () -> Void
    @State private var pulse = false

    private var live: Booking { store.bookings.first { $0.id == booking.id } ?? booking }

    var body: some View {
        let b = live
        VStack(spacing: Theme.Space.l) {
            Spacer()
            ZStack {
                Circle().fill(iconColor(b).opacity(0.12)).frame(width: 140, height: 140)
                    .scaleEffect(b.status == .pending && pulse ? 1.15 : 1)
                Circle().fill(iconColor(b)).frame(width: 96, height: 96)
                Image(systemName: icon(b))
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityHidden(true)
            .animation(.spring(response: 0.5, dampingFraction: 0.6), value: b.status)

            Text(title(b)).font(.title2.weight(.bold)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            Text(subtitle(b)).font(.body).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Space.xl)

            VStack(alignment: .leading, spacing: Theme.Space.m) {
                row("building.2", store.isArabic ? (store.salon(b.salonID)?.arabicName ?? b.salonName) : b.salonName)
                row("calendar", Fmt.day(b.start))
                row("clock", "\(Fmt.time(b.start)) – \(Fmt.time(b.end))")
                row("person", store.t("With \(b.specialistName)", "مع \(b.specialistName)"))
                if b.atHome { row("house", store.t("At your home", "في بيتج")) }
                row("creditcard", PaymentSummary.text(b, store))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
            .padding(.horizontal, Theme.Space.l)

            Spacer()
            VStack(spacing: Theme.Space.s) {
                if b.status == .newTime, let t = b.proposedStart {
                    Button(store.t("Take \(Fmt.relativeDay(t)) \(Fmt.time(t))", "موافقة على \(Fmt.relativeDay(t)) \(Fmt.time(t))")) {
                        withAnimation { store.acceptNewTime(b.id) }
                    }
                    .buttonStyle(PrimaryButton())
                    Button(store.t("Pick another time", "اختاري وقت ثاني")) { store.setStatus(b.id, .cancelled); done() }
                        .buttonStyle(SecondaryButton())
                } else {
                    Button(store.t("Done", "تم"), action: done)
                        .buttonStyle(b.status == .pending ? AnyButtonStyle(SecondaryButton()) : AnyButtonStyle(PrimaryButton()))
                }
            }
            .padding(.horizontal, Theme.Space.l).padding(.bottom, Theme.Space.l)
        }
        .sensoryFeedback(.success, trigger: b.status == .confirmed)
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) { pulse = true }
        }
    }

    private func icon(_ b: Booking) -> String {
        switch b.status {
        case .confirmed: "checkmark"
        case .declined, .cancelled: "xmark"
        case .newTime: "clock.arrow.circlepath"
        default: "hourglass"
        }
    }

    private func iconColor(_ b: Booking) -> Color {
        switch b.status {
        case .confirmed: Theme.green
        case .declined, .cancelled: Theme.red
        case .newTime: Theme.goldText
        default: Theme.rose
        }
    }

    private func title(_ b: Booking) -> String {
        switch b.status {
        case .confirmed: store.t("You're booked ✓", "تم الحجز ✓")
        case .declined: store.t("The salon can't take it", "الصالون ما يقدر")
        case .newTime: store.t("The salon offered another time", "الصالون اقترح وقت ثاني")
        default: store.t("Waiting for the salon to confirm…", "ننتظر الصالون يأكد…")
        }
    }

    private func subtitle(_ b: Booking) -> String {
        switch b.status {
        case .confirmed: store.t("We'll remind you before your visit.", "بنذكرج قبل موعدج.")
        case .declined: store.t("Sorry! Try another time or another salon.", "السموحة! جربي وقت ثاني أو صالون ثاني.")
        case .newTime:
            if let t = b.proposedStart { store.t("They can do \(Fmt.day(t)) at \(Fmt.time(t)).", "يقدرون \(Fmt.day(t)) الساعة \(Fmt.time(t)).") } else { "" }
        default: store.t("Salons usually answer within a few minutes. You'll get a notification.", "الصالونات عادةً ترد خلال دقايق. بيوصلج إشعار.")
        }
    }

    private func row(_ s: String, _ t: String) -> some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: s).foregroundStyle(Theme.muted).frame(width: 24).accessibilityHidden(true)
            Text(t).font(.subheadline).foregroundStyle(Theme.ink)
        }
    }
}

/// Lets one button switch between two styles.
struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView
    init<S: ButtonStyle>(_ style: S) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}
