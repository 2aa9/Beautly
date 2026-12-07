import SwiftUI
import AudioToolbox

/// Beautly Desk: the screen that stays open on a tablet (or phone) at the salon's reception.
/// A new booking rings and flashes until someone taps Accept, Decline or Other time.
struct DeskView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var muted = false
    @State private var flash = false
    @State private var offering: Booking?
    @State private var now = Date()

    private let ring = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
    private let clock = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        if let salon = store.mySalon {
            let all = store.bookings(forSalon: salon.id)
            let waiting = all.filter { $0.status == .pending }.sorted { $0.createdAt < $1.createdAt }
            let today = all.filter { Calendar.current.isDateInToday($0.start) && ($0.status == .confirmed || $0.status == .completed || $0.status == .newTime) }

            VStack(spacing: 0) {
                topBar(salon)
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Space.xl) {
                        if let b = waiting.first {
                            incoming(b, more: waiting.count - 1)
                                .id(b.id)
                                .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                        } else {
                            quiet(salon)
                        }

                        VStack(alignment: .leading, spacing: Theme.Space.m) {
                            SectionTitle(title: store.t("Today", "اليوم"),
                                         trailing: store.t(today.count == 1 ? "1 visit" : "\(today.count) visits", "\(today.count) مواعيد"))
                            if today.isEmpty {
                                Text(store.t("No visits booked for today yet.", "ما في مواعيد اليوم للحين."))
                                    .font(.callout).foregroundStyle(Theme.muted)
                            }
                            ForEach(today) { b in scheduleRow(b) }
                        }

                        Button {
                            withAnimation(.spring) { store.simulateIncomingBooking() }
                        } label: {
                            Label(store.t("Demo: a customer books now", "تجربة: عميلة تحجز الحين"), systemImage: "wand.and.stars")
                        }
                        .buttonStyle(SecondaryButton(tint: Theme.rose))
                    }
                    .padding(Theme.Space.l)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
            }
            .background((waiting.isEmpty ? Theme.sand : (flash ? Theme.roseLight : Theme.sand)).ignoresSafeArea())
            .animation(.easeInOut(duration: 0.6), value: flash)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: waiting.map(\.id))
            .onReceive(ring) { _ in
                guard !waiting.isEmpty else { flash = false; return }
                flash.toggle()
                if !muted {
                    AudioServicesPlayAlertSound(SystemSoundID(1005))   // chime + vibration
                }
            }
            .onReceive(clock) { now = $0 }
            .onAppear {
                now = .now
                UIApplication.shared.isIdleTimerDisabled = true      // screen stays on at reception
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            .sheet(item: $offering) { b in OfferTimeSheet(booking: b) }
        } else {
            ContentUnavailableView(store.t("Register your salon first", "سجّلي صالونج أول"), systemImage: "storefront")
        }
    }

    // MARK: Pieces

    private func topBar(_ salon: Salon) -> some View {
        HStack(spacing: Theme.Space.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.t("Beautly Desk", "شاشة بيوتلي")).font(.caption.weight(.bold)).foregroundStyle(Theme.rose)
                Text(store.isArabic ? salon.arabicName : salon.name).font(.headline).foregroundStyle(Theme.ink).lineLimit(1)
            }
            Spacer()
            Text(Fmt.time(now)).font(.title3.weight(.semibold).monospacedDigit()).foregroundStyle(Theme.ink)
            Button { muted.toggle() } label: {
                Image(systemName: muted ? "bell.slash.fill" : "bell.fill")
                    .foregroundStyle(muted ? Theme.muted : Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.fill, in: .circle)
            }
            .accessibilityLabel(muted ? store.t("Turn sound on", "شغّلي الصوت") : store.t("Mute", "كتم الصوت"))
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.fill, in: .circle)
            }
            .accessibilityLabel(store.t("Close Desk", "إغلاق الشاشة"))
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.vertical, Theme.Space.s)
        .background(Theme.card)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func incoming(_ b: Booking, more: Int) -> some View {
        let ar = store.isArabic
        return VStack(alignment: .leading, spacing: Theme.Space.l) {
            HStack {
                Label(store.t("NEW BOOKING", "حجز جديد"), systemImage: "bell.badge.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Space.m).padding(.vertical, Theme.Space.s)
                    .background(Theme.rose, in: .capsule)
                    .symbolEffect(.bounce, options: .repeating)
                Spacer()
                if more > 0 {
                    Text(store.t("+\(more) more waiting", "+\(more) ينتظرون"))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.rose)
                }
            }

            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text(b.customerName).font(.title.weight(.bold)).foregroundStyle(Theme.ink)
                Text(b.services.map { $0.display(ar) }.joined(separator: ar ? " + " : " + "))
                    .font(.title3.weight(.semibold)).foregroundStyle(Theme.ink)
            }

            VStack(alignment: .leading, spacing: Theme.Space.s) {
                info("calendar", "\(Fmt.relativeDay(b.start)) · \(Fmt.time(b.start)) – \(Fmt.time(b.end))")
                info("person", store.t("With \(b.specialistName)", "مع \(b.specialistName)"))
                info(b.atHome ? "house" : "building.2", b.atHome ? store.t("Home visit", "زيارة منزلية") : store.t("At the salon", "في الصالون"))
                info("banknote", "\(Fmt.aed(b.total)) · " + PaymentSummary.text(b, store))
                if !b.notes.isEmpty { info("text.bubble", "“\(b.notes)”") }
            }

            HStack(spacing: Theme.Space.s) {
                Button { withAnimation { store.setStatus(b.id, .declined) } } label: {
                    Text(store.t("Decline", "رفض")).frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButton(tint: Theme.red))
                Button { offering = b } label: {
                    Text(store.t("Other time", "وقت ثاني")).frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButton())
            }
            Button { withAnimation { store.setStatus(b.id, .confirmed) } } label: {
                Label(store.t("Accept", "قبول"), systemImage: "checkmark")
                    .font(.title3.weight(.bold))
            }
            .buttonStyle(PrimaryButton(color: Theme.green))
            .sensoryFeedback(.success, trigger: b.id)
        }
        .padding(Theme.Space.xl)
        .background(Theme.card, in: .rect(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.rose, lineWidth: 2))
        .shadow(color: Theme.rose.opacity(0.15), radius: 20, y: 8)
    }

    private func quiet(_ salon: Salon) -> some View {
        VStack(spacing: Theme.Space.m) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 48)).foregroundStyle(Theme.green)
            Text(store.t("All caught up", "ما في شي ينتظر")).font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
            Text(salon.autoAccept
                 ? store.t("Auto-accept is on: new bookings are confirmed straight away.", "القبول التلقائي شغّال: الحجوزات تتأكد على طول.")
                 : store.t("Keep this screen open. A new booking will ring here.", "خلي هالشاشة مفتوحة. الحجز الجديد بيرن هني."))
                .font(.body).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            VStack(spacing: Theme.Space.m) {
                Toggle(store.t("Taking bookings", "الحجز مفتوح"), isOn: binding(salon, \.acceptingBookings))
                Divider()
                Toggle(store.t("Auto-accept", "قبول تلقائي"), isOn: binding(salon, \.autoAccept))
            }
            .font(.subheadline.weight(.semibold))
            .tint(Theme.green)
            .card()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Space.xl)
    }

    private func scheduleRow(_ b: Booking) -> some View {
        HStack(spacing: Theme.Space.m) {
            Text(Fmt.time(b.start)).font(.headline.monospacedDigit()).foregroundStyle(Theme.ink).frame(width: 84, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(b.customerName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text("\(b.services.map { $0.display(store.isArabic) }.joined(separator: " + ")) · \(b.specialistName)")
                    .font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            if b.atHome { Image(systemName: "house.fill").foregroundStyle(Theme.goldText).accessibilityLabel(store.t("Home visit", "زيارة منزلية")) }
            StatusPill(status: b.status)
        }
        .padding(.vertical, Theme.Space.s)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func info(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: symbol).foregroundStyle(Theme.muted).frame(width: 24).accessibilityHidden(true)
            Text(text).font(.body).foregroundStyle(Theme.ink)
        }
    }

    private func binding(_ salon: Salon, _ key: WritableKeyPath<Salon, Bool>) -> Binding<Bool> {
        Binding(get: { store.mySalon?[keyPath: key] ?? salon[keyPath: key] },
                set: { var s = store.mySalon ?? salon; s[keyPath: key] = $0; store.update(s) })
    }
}

/// The salon picks another time to offer the customer.
struct OfferTimeSheet: View {
    let booking: Booking
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            let times = store.alternativeTimes(for: booking)
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    Text(store.t("\(booking.customerName) asked for \(Fmt.relativeDay(booking.start)) \(Fmt.time(booking.start)). Which time can you do?",
                                 "\(booking.customerName) طلبت \(Fmt.relativeDay(booking.start)) \(Fmt.time(booking.start)). أي وقت يناسبكم؟"))
                        .font(.body).foregroundStyle(Theme.muted)
                    if times.isEmpty {
                        Text(store.t("No free times in the next few days.", "ما في أوقات فاضية الأيام الجاية."))
                            .foregroundStyle(Theme.muted)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: Theme.Space.s)], spacing: Theme.Space.s) {
                        ForEach(times, id: \.self) { t in
                            Button {
                                store.proposeTime(booking.id, t)
                                dismiss()
                            } label: {
                                VStack(spacing: 2) {
                                    Text(Fmt.relativeDay(t)).font(.caption).foregroundStyle(Theme.muted)
                                    Text(Fmt.time(t)).font(.headline).foregroundStyle(Theme.ink)
                                }
                                .frame(maxWidth: .infinity, minHeight: 60)
                                .background(Theme.card, in: .rect(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                            }
                            .buttonStyle(Pressable())
                        }
                    }
                }
                .padding(Theme.Space.l)
            }
            .navigationTitle(store.t("Offer another time", "اقترحي وقت ثاني"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("Cancel", "إلغاء")) { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
