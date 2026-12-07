import Foundation
import CoreLocation
import SwiftUI

// MARK: - Cities

enum City: String, CaseIterable, Codable, Identifiable {
    case abuDhabi, dubai, sharjah, alAin, ajman, rasAlKhaimah, fujairah, ummAlQuwain

    var id: String { rawValue }

    var name: String {
        switch self {
        case .abuDhabi: "Abu Dhabi"
        case .dubai: "Dubai"
        case .sharjah: "Sharjah"
        case .alAin: "Al Ain"
        case .ajman: "Ajman"
        case .rasAlKhaimah: "Ras Al Khaimah"
        case .fujairah: "Fujairah"
        case .ummAlQuwain: "Umm Al Quwain"
        }
    }

    var arabic: String {
        switch self {
        case .abuDhabi: "أبوظبي"
        case .dubai: "دبي"
        case .sharjah: "الشارقة"
        case .alAin: "العين"
        case .ajman: "عجمان"
        case .rasAlKhaimah: "رأس الخيمة"
        case .fujairah: "الفجيرة"
        case .ummAlQuwain: "أم القيوين"
        }
    }

    var center: CLLocationCoordinate2D {
        switch self {
        case .abuDhabi: .init(latitude: 24.4539, longitude: 54.3773)
        case .dubai: .init(latitude: 25.2048, longitude: 55.2708)
        case .sharjah: .init(latitude: 25.3463, longitude: 55.4209)
        case .alAin: .init(latitude: 24.2075, longitude: 55.7447)
        case .ajman: .init(latitude: 25.4052, longitude: 55.5136)
        case .rasAlKhaimah: .init(latitude: 25.8007, longitude: 55.9762)
        case .fujairah: .init(latitude: 25.1288, longitude: 56.3265)
        case .ummAlQuwain: .init(latitude: 25.5647, longitude: 55.5552)
        }
    }
}

// MARK: - Service categories

enum ServiceCategory: String, CaseIterable, Codable, Identifiable {
    case nails, hair, lashes, makeup, henna, spa, bridal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nails: "Nails"
        case .hair: "Hair"
        case .lashes: "Lashes & Brows"
        case .makeup: "Makeup"
        case .henna: "Henna"
        case .spa: "Body & Spa"
        case .bridal: "Bridal"
        }
    }

    var arabic: String {
        switch self {
        case .nails: "أظافر"
        case .hair: "شعر"
        case .lashes: "رموش وحواجب"
        case .makeup: "مكياج"
        case .henna: "حناء"
        case .spa: "سبا"
        case .bridal: "عرايس"
        }
    }

    var symbol: String {
        switch self {
        case .nails: "hand.raised.fill"
        case .hair: "scissors"
        case .lashes: "eye"
        case .makeup: "paintbrush.pointed.fill"
        case .henna: "leaf.fill"
        case .spa: "drop.fill"
        case .bridal: "crown.fill"
        }
    }
}

// MARK: - Core records

struct Service: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var category: ServiceCategory
    var price: Double
    var minutes: Int
}

struct Specialist: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var title: String
}

struct Review: Identifiable, Codable, Hashable {
    var id = UUID()
    var author: String
    var rating: Int
    var text: String
    var date: Date
}

struct Salon: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var arabicName: String
    var city: City
    var area: String
    var latitude: Double
    var longitude: Double
    var about: String
    var phone: String
    var services: [Service]
    var specialists: [Specialist]
    var reviews: [Review]
    var baseRating: Double
    var baseReviewCount: Int
    var homeService: Bool
    var privateRooms: Bool
    var openHour: Int
    var closeHour: Int
    var acceptingBookings: Bool = true
    /// Busy salons can skip the accept step: bookings are confirmed straight away.
    var autoAccept: Bool = false
    var palette: Int
    var isOwnerManaged: Bool = false

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    var categories: [ServiceCategory] {
        ServiceCategory.allCases.filter { c in services.contains { $0.category == c } }
    }

    var mainCategory: ServiceCategory { categories.first ?? .nails }

    var reviewCount: Int { baseReviewCount + reviews.count }

    var rating: Double {
        guard reviewCount > 0 else { return 0 }
        let added = reviews.reduce(0) { $0 + Double($1.rating) }
        return (baseRating * Double(baseReviewCount) + added) / Double(reviewCount)
    }

    var startingPrice: Double { services.map(\.price).min() ?? 0 }

    var hoursText: String { "\(Fmt.hour(openHour)) – \(Fmt.hour(closeHour))" }
    func aboutText(_ ar: Bool) -> String { ar ? (SeedData.arabicAbout[name] ?? about) : about }
    func areaText(_ ar: Bool) -> String { ar ? (SeedData.arabicNames[area] ?? area) : area }
}

enum BookingStatus: String, Codable {
    case pending, confirmed, completed, cancelled, declined, newTime

    var label: String {
        switch self {
        case .pending: "Waiting for salon"
        case .confirmed: "Confirmed"
        case .completed: "Completed"
        case .cancelled: "Cancelled"
        case .declined: "Declined"
        case .newTime: "New time offered"
        }
    }

    var color: Color {
        switch self {
        case .pending, .newTime: Theme.goldText
        case .confirmed: Theme.green
        case .completed: Theme.muted
        case .cancelled, .declined: Theme.red
        }
    }

    var isActive: Bool { self == .pending || self == .confirmed || self == .newTime }
}

struct Booking: Identifiable, Codable, Hashable {
    var id = UUID()
    var salonID: UUID
    var salonName: String
    var services: [Service]
    var specialistID: UUID?
    var specialistName: String
    var start: Date
    var atHome: Bool
    var homeFee: Double
    var customerName: String
    var notes: String
    var payment: String
    var status: BookingStatus
    var rated: Bool = false
    var createdByMe: Bool = true
    /// When the salon can't make it, it suggests another time; she accepts it or picks another.
    var proposedStart: Date? = nil
    var createdAt: Date = .now
    /// Part of the price paid with a Beautly gift.
    var giftUsed: Double = 0
    /// Paid in the app (demo checkout).
    var paidOnline: Double = 0

    var minutes: Int { max(30, services.reduce(0) { $0 + $1.minutes }) }
    var end: Date { start.addingTimeInterval(Double(minutes) * 60) }
    var subtotal: Double { services.reduce(0) { $0 + $1.price } }
    var total: Double { subtotal + homeFee }
    /// What she still pays at the salon after gifts.
    var toPay: Double { max(0, total - giftUsed - paidOnline) }
}

// MARK: - Gifts

/// A Beautly gift: bought by one person, sent to a phone number, redeemed in the app with its code.
struct Gift: Identifiable, Codable, Hashable {
    var id = UUID()
    var code: String
    var amount: Double
    /// nil = any Beautly salon.
    var salonID: UUID?
    var salonName: String?
    /// Set when the gift is a treatment (e.g. "Gel Manicure") rather than money.
    var serviceName: String? = nil
    var design: Int
    var fromName: String
    var toName: String
    var toPhone: String          // international format, e.g. 971501234567
    var message: String
    var createdAt: Date = .now
    /// Money left after using it in bookings (only meaningful once redeemed).
    var remaining: Double
    var redeemed = false

    static func newCode() -> String {
        let letters = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        return "BTY-" + String((0..<4).map { _ in letters.randomElement()! }) + "-" + String((0..<4).map { _ in letters.randomElement()! })
    }

    /// Accepts 05X XXX XXXX, 5XXXXXXXX, +9715XXXXXXXX or 009715XXXXXXXX. Returns 9715XXXXXXXX or nil.
    static func uaeMobile(_ raw: String) -> String? {
        var d = raw.filter(\.isNumber)
        if d.hasPrefix("00") { d.removeFirst(2) }
        if d.hasPrefix("971") { d.removeFirst(3) }
        if d.hasPrefix("0") { d.removeFirst() }
        guard d.count == 9, d.hasPrefix("5") else { return nil }
        return "971" + d
    }
}

// MARK: - Formatting (follows the app language)

enum Fmt {
    static var arabic = false
    /// UAE Arabic with Western digits, which is what most UAE apps and receipts use.
    static var locale: Locale { Locale(identifier: arabic ? "ar_AE@numbers=latn" : "en_AE") }

    static func aed(_ v: Double) -> String { arabic ? "\(Int(v.rounded())) د.إ" : "AED \(Int(v.rounded()))" }

    static func hour(_ h: Int) -> String {
        var c = DateComponents(); c.hour = h % 24
        let d = Calendar.current.date(from: c) ?? .now
        return d.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale))
    }

    static func duration(_ m: Int) -> String {
        if arabic {
            if m < 60 { return "\(m) دقيقة" }
            let h = m / 60, r = m % 60
            let hs = h == 1 ? "ساعة" : h == 2 ? "ساعتان" : "\(h) ساعات"
            return r == 0 ? hs : "\(hs) و\(r) دقيقة"
        }
        if m < 60 { return "\(m) min" }
        let h = m / 60, r = m % 60
        return r == 0 ? "\(h) hr" : "\(h) hr \(r) min"
    }

    static func time(_ d: Date) -> String { d.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)) }
    static func day(_ d: Date) -> String { d.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale)) }
    static func weekdayShort(_ d: Date) -> String { d.formatted(.dateTime.weekday(.abbreviated).locale(locale)) }
    static func monthShort(_ d: Date) -> String { d.formatted(.dateTime.month(.abbreviated).locale(locale)) }
    static func dayNumber(_ d: Date) -> String { d.formatted(.dateTime.day().locale(locale)) }
    static func shortDate(_ d: Date) -> String { d.formatted(.dateTime.day().month(.abbreviated).year().locale(locale)) }

    static func km(_ v: Double) -> String {
        if arabic { return v < 1 ? "\(Int(v * 1000)) م" : String(format: "%.1f كم", v) }
        return v < 1 ? "\(Int(v * 1000)) m" : String(format: "%.1f km", v)
    }

    /// "today", "tomorrow" or the weekday, for use inside a sentence.
    static func relativeDayInline(_ d: Date) -> String {
        let cal = Calendar.current
        if !arabic && (cal.isDateInToday(d) || cal.isDateInTomorrow(d)) { return relativeDay(d).lowercased() }
        return relativeDay(d)
    }

    /// "Today", "Tomorrow" or the weekday.
    static func relativeDay(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return arabic ? "اليوم" : "Today" }
        if cal.isDateInTomorrow(d) { return arabic ? "بكرة" : "Tomorrow" }
        return d.formatted(.dateTime.weekday(.wide).locale(locale))
    }
}

// MARK: - Arabic wording for built-in data

extension Service {
    var arabicName: String { SeedData.arabicNames[name] ?? name }
    func display(_ ar: Bool) -> String { ar ? arabicName : name }
}

extension Specialist {
    func titleText(_ ar: Bool) -> String { ar ? (SeedData.arabicNames[title] ?? title) : title }
}

extension City {
    func label(_ ar: Bool) -> String { ar ? arabic : name }
}

extension ServiceCategory {
    func label(_ ar: Bool) -> String { ar ? arabic : title }
}

extension BookingStatus {
    func labelText(_ ar: Bool) -> String {
        guard ar else { return label }
        switch self {
        case .pending: return "بانتظار الصالون"
        case .confirmed: return "مؤكد"
        case .completed: return "مكتمل"
        case .cancelled: return "ملغي"
        case .declined: return "مرفوض"
        case .newTime: return "وقت بديل"
        }
    }
}
