import Foundation
import CoreLocation
import Observation

/// Holds everything the app knows and saves it on the phone after every change.
@Observable
final class Store {
    enum Role: String, Codable { case customer, owner }
    enum Language: String, Codable { case english, arabic }

    var salons: [Salon] = [] { didSet { save() } }
    var bookings: [Booking] = [] { didSet { save() } }
    var favorites: Set<UUID> = [] { didSet { save() } }
    var role: Role = .customer { didSet { save() } }
    var city: City = .abuDhabi { didSet { save() } }
    var customerName: String = "" { didSet { save() } }
    var onboarded = false { didSet { save() } }
    var mySalonID: UUID? { didSet { save() } }
    var giftsSent: [Gift] = [] { didSet { save() } }
    /// Gifts she redeemed: her Beautly balance.
    var wallet: [Gift] = [] { didSet { save() } }
    var language: Language = Store.deviceLanguage { didSet { Fmt.arabic = isArabic; save() } }

    var isArabic: Bool { language == .arabic }
    /// Pick the English or Arabic wording for the current language.
    func t(_ en: String, _ ar: String) -> String { isArabic ? ar : en }

    static var deviceLanguage: Language {
        (Locale.preferredLanguages.first ?? "en").hasPrefix("ar") ? .arabic : .english
    }

    @ObservationIgnored private var loading = true

    private struct Snapshot: Codable {
        var salons: [Salon]
        var bookings: [Booking]
        var favorites: [UUID]
        var role: Role
        var city: City
        var customerName: String
        var onboarded: Bool
        var mySalonID: UUID?
        var language: Language?
        var giftsSent: [Gift]?
        var wallet: [Gift]?
    }

    @ObservationIgnored private let url = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("beautly-v4.json")

    init() {
        if let data = try? Data(contentsOf: url),
           let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            salons = s.salons
            bookings = s.bookings
            favorites = Set(s.favorites)
            role = s.role
            city = s.city
            customerName = s.customerName
            onboarded = s.onboarded
            mySalonID = s.mySalonID
            language = s.language ?? Store.deviceLanguage
            giftsSent = s.giftsSent ?? []
            wallet = s.wallet ?? []
        } else {
            salons = SeedData.salons()
            bookings = SeedData.bookings(for: salons, customer: "")
        }
        loading = false
        Fmt.arabic = isArabic
        refreshStatuses()
    }

    private func save() {
        guard !loading else { return }
        let s = Snapshot(salons: salons, bookings: bookings, favorites: Array(favorites), role: role,
                         city: city, customerName: customerName, onboarded: onboarded, mySalonID: mySalonID,
                         language: language, giftsSent: giftsSent, wallet: wallet)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: url, options: .atomic) }
    }

    func resetDemo() {
        loading = true
        salons = SeedData.salons()
        bookings = SeedData.bookings(for: salons, customer: customerName)
        favorites = []
        mySalonID = nil
        giftsSent = []
        wallet = []
        role = .customer
        loading = false
        save()
    }

    // MARK: Lookups

    func salon(_ id: UUID) -> Salon? { salons.first { $0.id == id } }
    var mySalon: Salon? { mySalonID.flatMap(salon) }

    var myBookings: [Booking] { bookings.filter(\.createdByMe).sorted { $0.start < $1.start } }

    func bookings(forSalon id: UUID) -> [Booking] {
        bookings.filter { $0.salonID == id }.sorted { $0.start < $1.start }
    }

    func distanceKm(_ s: Salon, from ref: CLLocation) -> Double {
        CLLocation(latitude: s.latitude, longitude: s.longitude).distance(from: ref) / 1000
    }

    func isOpenNow(_ s: Salon) -> Bool {
        let h = Calendar.current.component(.hour, from: .now)
        return h >= s.openHour && h < s.closeHour
    }

    func toggleFavorite(_ id: UUID) {
        if favorites.contains(id) { favorites.remove(id) } else { favorites.insert(id) }
    }

    /// Visits whose time has passed become "completed".
    func refreshStatuses() {
        let now = Date()
        for i in bookings.indices where bookings[i].status == .confirmed && bookings[i].end < now {
            bookings[i].status = .completed
        }
    }

    // MARK: Availability

    func daySlots(for salon: Salon, on day: Date) -> [Date] {
        let cal = Calendar.current
        guard let open = cal.date(bySettingHour: salon.openHour, minute: 0, second: 0, of: day),
              let close = cal.date(bySettingHour: min(salon.closeHour, 23), minute: salon.closeHour >= 24 ? 59 : 0, second: 0, of: day)
        else { return [] }
        var out: [Date] = []
        var t = open
        while t < close {
            out.append(t)
            t = t.addingTimeInterval(1800)
        }
        return out
    }

    private func closing(of salon: Salon, on day: Date) -> Date {
        Calendar.current.date(bySettingHour: min(salon.closeHour, 23), minute: 0, second: 0, of: day) ?? day
    }

    func freeSpecialist(salon: Salon, preferred: Specialist?, start: Date, minutes: Int) -> Specialist? {
        guard salon.acceptingBookings, start > Date() else { return nil }
        let end = start.addingTimeInterval(Double(minutes) * 60)
        guard end <= closing(of: salon, on: start) else { return nil }
        let staff = preferred.map { [$0] } ?? salon.specialists
        return staff.first { isFree(salon: salon, specialist: $0, start: start, end: end) }
    }

    func isAvailable(salon: Salon, specialist: Specialist?, start: Date, minutes: Int) -> Bool {
        freeSpecialist(salon: salon, preferred: specialist, start: start, minutes: minutes) != nil
    }

    private func isFree(salon: Salon, specialist: Specialist, start: Date, end: Date) -> Bool {
        for b in bookings where b.salonID == salon.id && b.status.isActive && b.specialistID == specialist.id {
            if b.start < end && start < b.end { return false }
        }
        // Demo salons look realistically busy: some slots are already taken by "other customers".
        if !salon.isOwnerManaged {
            var t = start
            while t < end {
                if pseudoBusy(salon: salon, specialist: specialist, at: t) { return false }
                t = t.addingTimeInterval(1800)
            }
        }
        return true
    }

    private func pseudoBusy(salon: Salon, specialist: Specialist, at t: Date) -> Bool {
        let slot = UInt64(max(0, t.timeIntervalSince1970 / 1800))
        var seed: UInt64 = 1469598103934665603
        for u in (salon.name + specialist.name).unicodeScalars { seed = (seed ^ UInt64(u.value)) &* 1099511628211 }
        var h = (seed ^ (slot &* 0x9E3779B97F4A7C15)) &* 0xBF58476D1CE4E5B9
        h ^= h >> 31
        h = h &* 0x94D049BB133111EB
        h ^= h >> 29
        return h % 10 < 3   // roughly 3 in 10 slots already taken
    }

    /// The first day (from today) that has at least one free time for these services.
    func firstOpenDay(for salon: Salon, specialist: Specialist?, minutes: Int) -> Date? {
        let cal = Calendar.current
        for d in 0..<14 {
            guard let day = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: .now)) else { continue }
            if daySlots(for: salon, on: day).contains(where: { isAvailable(salon: salon, specialist: specialist, start: $0, minutes: minutes) }) {
                return day
            }
        }
        return nil
    }

    func nextAvailable(_ salon: Salon) -> Date? {
        let cal = Calendar.current
        for d in 0..<3 {
            guard let day = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: .now)) else { continue }
            for t in daySlots(for: salon, on: day) where isAvailable(salon: salon, specialist: nil, start: t, minutes: 30) {
                return t
            }
        }
        return nil
    }

    // MARK: Customer actions

    @discardableResult
    func book(salon: Salon, services: [Service], specialist: Specialist?, start: Date,
              atHome: Bool, notes: String, payment: String, useGift: Bool = false, method: PayMethod = .atSalon) -> Booking? {
        let minutes = max(30, services.reduce(0) { $0 + $1.minutes })
        guard let who = freeSpecialist(salon: salon, preferred: specialist, start: start, minutes: minutes) else { return nil }
        var b = Booking(salonID: salon.id, salonName: salon.name, services: services, specialistID: who.id,
                        specialistName: who.name, start: start, atHome: atHome, homeFee: atHome ? 50 : 0,
                        customerName: customerName.isEmpty ? "Guest" : customerName, notes: notes,
                        payment: payment, status: salon.autoAccept ? .confirmed : .pending)
        if useGift { b.giftUsed = spendGifts(b.total, salonID: salon.id) }
        if method.isOnline { b.paidOnline = b.toPay; b.payment = method.rawValue }
        bookings.append(b)
        Notifier.shared.askPermission()

        if b.status == .confirmed {
            notifyCustomer(b)
        } else if salon.id == mySalonID {
            // Her own salon (demo on one phone): the salon side rings.
            notifySalonOfNew(b)
        } else {
            // Sample salons answer by themselves after a few seconds, like a real salon tapping Accept.
            let id = b.id
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(6))
                guard let self, let current = self.bookings.first(where: { $0.id == id }), current.status == .pending else { return }
                self.setStatus(id, .confirmed)
            }
        }
        return b
    }

    func setStatus(_ id: UUID, _ status: BookingStatus) {
        guard let i = bookings.firstIndex(where: { $0.id == id }) else { return }
        bookings[i].status = status
        if status != .newTime { bookings[i].proposedStart = nil }
        // Cancelled or declined: the gift money goes back to her balance.
        if (status == .cancelled || status == .declined) && bookings[i].giftUsed > 0 {
            refundGifts(bookings[i].giftUsed, salonID: bookings[i].salonID)
            bookings[i].giftUsed = 0
        }
        // Paid in the app and then cancelled or declined: refunded (demo).
        if (status == .cancelled || status == .declined) && bookings[i].paidOnline > 0 {
            bookings[i].paidOnline = 0
            bookings[i].payment = "Refunded"
        }
        Notifier.shared.cancel(id: "remind-\(id)")
        notifyCustomer(bookings[i])
    }

    /// The salon can't make that time and offers another one.
    func proposeTime(_ id: UUID, _ start: Date) {
        guard let i = bookings.firstIndex(where: { $0.id == id }) else { return }
        bookings[i].proposedStart = start
        bookings[i].status = .newTime
        Notifier.shared.cancel(id: "remind-\(id)")
        notifyCustomer(bookings[i])
    }

    /// The customer takes the time the salon offered.
    func acceptNewTime(_ id: UUID) {
        guard let i = bookings.firstIndex(where: { $0.id == id }), let t = bookings[i].proposedStart else { return }
        bookings[i].start = t
        bookings[i].proposedStart = nil
        bookings[i].status = .confirmed
    }

    /// Free start times the salon could offer instead (same specialist first, then anyone).
    func alternativeTimes(for b: Booking, limit: Int = 8) -> [Date] {
        guard let salon = salon(b.salonID) else { return [] }
        let cal = Calendar.current
        var out: [Date] = []
        for d in 0..<4 {
            guard let day = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: max(.now, b.start))) else { continue }
            for t in daySlots(for: salon, on: day) where t != b.start && isAvailable(salon: salon, specialist: nil, start: t, minutes: b.minutes) {
                out.append(t)
                if out.count == limit { return out }
            }
        }
        return out
    }

    // MARK: Notifications

    private func notifyCustomer(_ b: Booking) {
        guard b.createdByMe else { return }
        let name = isArabic ? (salon(b.salonID)?.arabicName ?? b.salonName) : b.salonName
        let when = "\(Fmt.relativeDay(b.start)) \(Fmt.time(b.start))"
        switch b.status {
        case .confirmed:
            Notifier.shared.send(id: "status-\(b.id)", title: t("Booking confirmed ✓", "تم تأكيد الحجز ✓"),
                                 body: t("\(name) is expecting you \(when).", "\(name) بانتظارج \(when)."))
        case .declined:
            Notifier.shared.send(id: "status-\(b.id)", title: t("The salon can't take this booking", "الصالون ما يقدر ياخذ الحجز"),
                                 body: t("Pick another time or another salon.", "اختاري وقت ثاني أو صالون ثاني."))
        case .newTime:
            let offered = b.proposedStart.map { "\(Fmt.relativeDay($0)) \(Fmt.time($0))" } ?? ""
            Notifier.shared.send(id: "status-\(b.id)", title: t("\(name) offered another time", "\(name) اقترح وقت ثاني"),
                                 body: t("\(offered). Open Beautly to accept it.", "\(offered). افتحي بيوتلي عشان توافقين."))
        default: break
        }
    }

    private func notifySalonOfNew(_ b: Booking) {
        let services = b.services.map { $0.display(isArabic) }.joined(separator: isArabic ? "، " : ", ")
        let when = "\(Fmt.relativeDay(b.start)) \(Fmt.time(b.start))"
        Notifier.shared.send(id: "new-\(b.id)", title: t("New booking 🔔", "حجز جديد 🔔"),
                             body: "\(b.customerName) · \(services) · \(when)")
        // Nobody answered in 5 minutes: remind the owner (later this also goes to WhatsApp).
        Notifier.shared.send(id: "remind-\(b.id)", title: t("A booking is still waiting", "في حجز ينتظر ردج"),
                             body: t("\(b.customerName) is waiting for your answer. Reply in Beautly Desk.",
                                     "\(b.customerName) تنتظر ردج. ردي من شاشة بيوتلي."),
                             after: 5 * 60)
    }

    func addReview(bookingID: UUID, rating: Int, text: String) {
        guard let bi = bookings.firstIndex(where: { $0.id == bookingID }),
              let si = salons.firstIndex(where: { $0.id == bookings[bi].salonID }) else { return }
        let name = customerName.isEmpty ? "Guest" : customerName
        salons[si].reviews.insert(Review(author: name, rating: rating, text: text, date: .now), at: 0)
        bookings[bi].rated = true
    }

    // MARK: Gifts

    /// Gift money she can use at this salon right now.
    func giftBalance(for salonID: UUID? = nil) -> Double {
        wallet.filter { $0.salonID == nil || $0.salonID == salonID }.reduce(0) { $0 + $1.remaining }
    }

    @discardableResult
    func sendGift(amount: Double, salon: Salon?, service: Service? = nil, design: Int, fromName: String, toName: String, toPhone: String, message: String) -> Gift {
        var g = Gift(code: Gift.newCode(), amount: amount, salonID: salon?.id, salonName: salon.map { isArabic ? $0.arabicName : $0.name },
                     design: design, fromName: fromName,
                     toName: toName, toPhone: toPhone, message: message, remaining: amount)
        g.serviceName = service?.display(isArabic)
        giftsSent.insert(g, at: 0)
        return g
    }

    enum RedeemResult { case ok(Gift), notFound, alreadyUsed }

    /// In this demo, gift codes live on this phone; with the database any phone can redeem them.
    func redeem(code raw: String) -> RedeemResult {
        let code = raw.uppercased().filter { $0.isLetter || $0.isNumber }
        if wallet.contains(where: { $0.code.filter { $0.isLetter || $0.isNumber } == code }) { return .alreadyUsed }
        guard let i = giftsSent.firstIndex(where: { $0.code.filter { $0.isLetter || $0.isNumber } == code }) else { return .notFound }
        if giftsSent[i].redeemed { return .alreadyUsed }
        giftsSent[i].redeemed = true
        var g = giftsSent[i]
        g.redeemed = true
        wallet.insert(g, at: 0)
        return .ok(g)
    }

    /// Takes up to `amount` from her gifts that work at this salon (salon-only gifts first).
    private func spendGifts(_ amount: Double, salonID: UUID) -> Double {
        var left = amount
        let order = wallet.indices.sorted { (wallet[$0].salonID != nil ? 0 : 1) < (wallet[$1].salonID != nil ? 0 : 1) }
        for i in order where left > 0 && (wallet[i].salonID == nil || wallet[i].salonID == salonID) {
            let take = min(left, wallet[i].remaining)
            wallet[i].remaining -= take
            left -= take
        }
        return amount - left
    }

    private func refundGifts(_ amount: Double, salonID: UUID) {
        guard amount > 0 else { return }
        if let i = wallet.firstIndex(where: { $0.salonID == salonID }) ?? wallet.firstIndex(where: { $0.salonID == nil }) {
            wallet[i].remaining += amount
        }
    }

    // MARK: Salon owner actions

    /// A ready-made salon so the salon side can be tried in one tap.
    func registerSampleSalon() {
        let services = [ServiceCategory.nails, .hair, .lashes].flatMap { c in
            (SeedData.templates[c] ?? []).prefix(3).map { Service(name: $0.0, category: c, price: $0.1, minutes: $0.2) }
        }
        let jitter = Double.random(in: -0.01...0.01)
        let s = Salon(name: "My Beautly Salon", arabicName: "صالوني في بيوتلي", city: city, area: city.name,
                      latitude: city.center.latitude + jitter, longitude: city.center.longitude - jitter,
                      about: "A ladies' salon trying Beautly.", phone: "+971500000000", services: services,
                      specialists: [Specialist(name: "Mariam", title: "Nail artist"), Specialist(name: "Joy", title: "Hair stylist"),
                                    Specialist(name: "Hiba", title: "Lash & brow expert")],
                      reviews: [], baseRating: 0, baseReviewCount: 0, homeService: true, privateRooms: true,
                      openHour: 9, closeHour: 23, palette: 0, isOwnerManaged: true)
        registerSalon(s)
    }

    func registerSalon(_ s: Salon) {
        salons.append(s)
        mySalonID = s.id
    }

    func update(_ s: Salon) {
        guard let i = salons.firstIndex(where: { $0.id == s.id }) else { return }
        salons[i] = s
    }

    func deleteMySalon() {
        guard let id = mySalonID else { return }
        salons.removeAll { $0.id == id }
        bookings.removeAll { $0.salonID == id }
        mySalonID = nil
    }

    /// Demo helper: pretends a customer just booked the owner's salon.
    func simulateIncomingBooking() {
        guard let s = mySalon, !s.services.isEmpty, !s.specialists.isEmpty else { return }
        let names = ["Shamma Al Mazrouei", "Hessa Al Ketbi", "Noura Al Dhaheri", "Maitha Al Suwaidi", "Aisha Al Nuaimi", "Latifa Al Kaabi"]
        let picked = Array(s.services.shuffled().prefix(Int.random(in: 1...2)))
        let minutes = max(30, picked.reduce(0) { $0 + $1.minutes })
        let cal = Calendar.current
        for d in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: .now)) else { continue }
            for t in daySlots(for: s, on: day).shuffled() {
                if let who = freeSpecialist(salon: s, preferred: nil, start: t, minutes: minutes) {
                    let home = s.homeService && Bool.random()
                    let notes = ["", "", "First time here", "Please Mariam if she's free", "Allergic to strong perfume"].randomElement()!
                    var b = Booking(salonID: s.id, salonName: s.name, services: picked, specialistID: who.id,
                                    specialistName: who.name, start: t, atHome: home, homeFee: home ? 50 : 0,
                                    customerName: names.randomElement()!, notes: notes,
                                    payment: "Pay at salon", status: s.autoAccept ? .confirmed : .pending, createdByMe: false)
                    if Bool.random() { b.paidOnline = b.total; b.payment = PayMethod.applePay.rawValue }
                    bookings.append(b)
                    if b.status == .pending { notifySalonOfNew(b) }
                    return
                }
            }
        }
    }
}
