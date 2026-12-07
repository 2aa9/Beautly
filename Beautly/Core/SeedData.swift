import Foundation

/// Example salons for the demo. Names are made up; prices are sample prices, not real quotes.
enum SeedData {
    static let templates: [ServiceCategory: [(String, Double, Int)]] = [
        .nails: [("Classic Manicure", 80, 40), ("Gel Manicure", 140, 60), ("Classic Pedicure", 110, 50),
                 ("Gel Pedicure", 170, 70), ("Nail Art (full set)", 90, 30), ("Acrylic Extensions", 280, 90)],
        .hair: [("Blow-dry", 120, 45), ("Haircut & Styling", 220, 60), ("Root Colour", 280, 90),
                ("Full Colour", 450, 120), ("Keratin Treatment", 900, 180), ("Moroccan Hair Bath", 250, 60)],
        .lashes: [("Brow Threading", 40, 15), ("Lash Lift & Tint", 220, 60),
                  ("Classic Lash Extensions", 350, 90), ("Brow Lamination", 200, 45)],
        .makeup: [("Soft Glam Makeup", 450, 60), ("Full Glam Makeup", 650, 90), ("Eid Makeup", 400, 60)],
        .henna: [("Henna – Hands", 120, 45), ("Henna – Hands & Feet", 220, 75), ("Bridal Henna", 900, 180)],
        .spa: [("Moroccan Bath", 300, 75), ("Body Scrub & Wrap", 350, 75), ("Relaxing Massage", 380, 60),
               ("Hydrating Facial", 320, 60), ("Full Body Waxing", 260, 60)],
        .bridal: [("Bride Package – Makeup & Hair", 3200, 240), ("Bride Trial Session", 800, 120),
                  ("Mother of the Bride", 900, 120)],
    ]

    /// Arabic for the built-in service names, job titles and areas.
    static let arabicNames: [String: String] = [
        "Classic Manicure": "مناكير كلاسيك", "Gel Manicure": "مناكير جل", "Classic Pedicure": "باديكير كلاسيك",
        "Gel Pedicure": "باديكير جل", "Nail Art (full set)": "رسم أظافر (كامل)", "Acrylic Extensions": "تركيب أظافر أكريليك",
        "Blow-dry": "سشوار", "Haircut & Styling": "قص وتسريح", "Root Colour": "صبغة جذور", "Full Colour": "صبغة كاملة",
        "Keratin Treatment": "علاج كيراتين", "Moroccan Hair Bath": "حمام مغربي للشعر",
        "Brow Threading": "تنظيف الحواجب بالخيط", "Lash Lift & Tint": "رفع وصبغ الرموش",
        "Classic Lash Extensions": "تركيب رموش كلاسيك", "Brow Lamination": "تصفيف الحواجب",
        "Soft Glam Makeup": "مكياج ناعم", "Full Glam Makeup": "مكياج سهرة كامل", "Eid Makeup": "مكياج العيد",
        "Henna – Hands": "حناء – اليدين", "Henna – Hands & Feet": "حناء – اليدين والرجلين", "Bridal Henna": "حناء عروس",
        "Moroccan Bath": "حمام مغربي", "Body Scrub & Wrap": "تقشير ولف الجسم", "Relaxing Massage": "مساج استرخاء",
        "Hydrating Facial": "تنظيف بشرة مرطب", "Full Body Waxing": "واكس كامل للجسم",
        "Bride Package – Makeup & Hair": "باقة العروس – مكياج وشعر", "Bride Trial Session": "جلسة تجربة للعروس",
        "Mother of the Bride": "أم العروس",
        "Nail artist": "فنانة أظافر", "Hair stylist": "مصففة شعر", "Lash & brow expert": "خبيرة رموش وحواجب",
        "Makeup artist": "خبيرة مكياج", "Henna artist": "نقّاشة حناء", "Spa therapist": "أخصائية سبا", "Bridal stylist": "خبيرة عرايس",
        "Al Reem Island": "جزيرة الريم", "Khalifa City": "مدينة خليفة", "Al Bateen": "البطين",
        "Mohammed Bin Zayed City": "مدينة محمد بن زايد", "Al Raha Beach": "شاطئ الراحة", "Al Khalidiyah": "الخالدية",
        "Jumeirah 1": "جميرا 1", "Dubai Marina": "دبي مارينا", "Al Barsha": "البرشاء", "Al Mizhar": "المزهر",
        "Downtown": "وسط المدينة", "Al Majaz": "المجاز", "Al Khan": "الخان", "Al Jimi": "الجيمي", "Al Mutaredh": "المطارد",
        "Al Nuaimiya": "النعيمية", "Al Nakheel": "النخيل", "Fujairah City": "مدينة الفجيرة", "Al Salamah": "السلامة",
    ]

    static let arabicAbout: [String: String] = [
        "Lulwa Ladies Lounge": "صالون نسائي هادئ في جزيرة الريم، معروف بالجل اللي يدوم وشغل الرموش الناعم.",
        "Dar Al Zain Salon": "صالون عائلي موثوق للأعراس والأعياد، فيه أجنحة للعرايس بمدخل خاص.",
        "Ward Beauty Studio": "ستوديو عصري على البحر في البطين. مواعيد سريعة وسشوار ممتاز.",
        "Mehndi Majlis": "نقوش حناء تراثية وعصرية، ونجي البيت للمناسبات والأعراس.",
        "Saffron Spa for Ladies": "حمام مغربي وتقشير وتنظيف بشرة في سبا هادئ وخاص.",
        "Yasmeen Hair House": "متخصصات في الصبغات، وعلاجات الكيراتين وحمام الشعر لكل أنواع الشعر.",
        "Mirage Glam Room": "مكياج لكل مناسبة: أعراس وتخرج وعيد.",
        "Pearl & Petal Nails": "رسم أظافر ورموش بإطلالة على المارينا.",
        "Oud Spa Ladies": "سبا دافي بريحة العود، فيه غرف خاصة وأجنحة للصديقات.",
        "Bait Al Henna": "حناء إماراتية وخليجية ناعمة. مواعيد ليلة العيد تفتح بدري.",
        "Noor Beauty Lounge": "صالون في وسط المدينة للسشوار والحواجب ومكياج السهرات.",
        "Reem Ladies Salon": "صالون الفريج المفضل جنب واجهة المجاز.",
        "Shams Beauty": "مكياج عرايس وحفلات، مع خدمة منزلية في كل الشارقة.",
        "Ghaf Ladies Spa": "سبا مريح في مدينة الحدائق بعلاجات تراثية.",
        "Oasis Bridal House": "كل اللي تحتاجه العروس وأهلها تحت سقف واحد.",
        "Zahra Beauty": "فريق ودود وأسعار معقولة في قلب عجمان.",
        "Jebel Glow Salon": "وجهة رأس الخيمة للصبغات والأظافر والرموش.",
        "Coral Ladies Salon": "صالون على البحر في الساحل الشرقي.",
        "Lagoon Beauty": "صالون صغير ودافي، ونزور البيوت في كل أم القيوين.",
    ]

    static func services(_ cats: [ServiceCategory]) -> [Service] {
        cats.flatMap { c in (templates[c] ?? []).map { Service(name: $0.0, category: c, price: $0.1, minutes: $0.2) } }
    }

    static let specialistNames = ["Mariam", "Rania", "Leila", "Joy", "Hiba", "Nadia", "Grace", "Farah", "Priya", "Salma", "Dana", "Lina"]

    static func title(for c: ServiceCategory) -> String {
        switch c {
        case .nails: "Nail artist"
        case .hair: "Hair stylist"
        case .lashes: "Lash & brow expert"
        case .makeup: "Makeup artist"
        case .henna: "Henna artist"
        case .spa: "Spa therapist"
        case .bridal: "Bridal stylist"
        }
    }

    static let reviewers = ["Shamma", "Fatima", "Hessa", "Noura", "Aisha", "Latifa", "Maitha", "Sara", "Amna", "Mariam", "Alia", "Reem"]
    static let reviewTexts = [
        "Beautiful place, very clean and the team is so kind. My gel lasted three weeks!",
        "ما شاء الله، شغلهم مرتب وفي الموعد. أنصح فيهم",
        "Booked an hour before and they had a slot. Loved the private room.",
        "The henna was so fine and dark the next day. Will come back before Eid.",
        "Very professional, they listened to exactly what I wanted.",
        "الصالون هادي ونظيف والأسعار معقولة",
        "Came to my home on time with everything they needed. Perfect for busy days.",
        "Lovely Arabic coffee and dates while waiting — feels like home.",
    ]

    struct Def {
        let name: String, ar: String, city: City, area: String, lat: Double, lon: Double
        let cats: [ServiceCategory], home: Bool, open: Int, close: Int, about: String
    }

    static let defs: [Def] = [
        Def(name: "Lulwa Ladies Lounge", ar: "صالون لؤلؤة", city: .abuDhabi, area: "Al Reem Island", lat: 24.4990, lon: 54.4040,
            cats: [.nails, .lashes, .spa], home: true, open: 10, close: 22,
            about: "A calm, all-women lounge on Reem Island known for long-lasting gel and gentle lash work."),
        Def(name: "Dar Al Zain Salon", ar: "دار الزين", city: .abuDhabi, area: "Khalifa City", lat: 24.4195, lon: 54.5770,
            cats: [.hair, .makeup, .bridal, .henna], home: false, open: 9, close: 23,
            about: "Family salon trusted for weddings and Eid. Bridal suites with private entrance."),
        Def(name: "Ward Beauty Studio", ar: "ستوديو ورد", city: .abuDhabi, area: "Al Bateen", lat: 24.4560, lon: 54.3360,
            cats: [.nails, .hair, .lashes], home: false, open: 10, close: 21,
            about: "Modern studio by the sea in Al Bateen. Quick appointments, great blow-dries."),
        Def(name: "Mehndi Majlis", ar: "مجلس الحناء", city: .abuDhabi, area: "Mohammed Bin Zayed City", lat: 24.3390, lon: 54.5370,
            cats: [.henna, .makeup], home: true, open: 11, close: 23,
            about: "Traditional and modern henna designs. Home visits for gatherings and weddings."),
        Def(name: "Saffron Spa for Ladies", ar: "سبا زعفران", city: .abuDhabi, area: "Al Raha Beach", lat: 24.4510, lon: 54.6050,
            cats: [.spa, .nails], home: false, open: 10, close: 22,
            about: "Moroccan bath, scrubs and facials in a quiet, private spa."),
        Def(name: "Yasmeen Hair House", ar: "بيت ياسمين", city: .abuDhabi, area: "Al Khalidiyah", lat: 24.4700, lon: 54.3530,
            cats: [.hair, .bridal], home: false, open: 9, close: 22,
            about: "Colour specialists. Keratin and hair-bath treatments for every hair type."),

        Def(name: "Mirage Glam Room", ar: "سراب", city: .dubai, area: "Jumeirah 1", lat: 25.2210, lon: 55.2560,
            cats: [.makeup, .hair, .bridal], home: true, open: 9, close: 23,
            about: "Glam for every occasion — weddings, graduations and Eid."),
        Def(name: "Pearl & Petal Nails", ar: "لؤلؤ وبتلة", city: .dubai, area: "Dubai Marina", lat: 25.0805, lon: 55.1403,
            cats: [.nails, .lashes], home: true, open: 10, close: 22,
            about: "Nail art and lashes with a marina view."),
        Def(name: "Oud Spa Ladies", ar: "سبا عود", city: .dubai, area: "Al Barsha", lat: 25.1130, lon: 55.1960,
            cats: [.spa, .nails], home: false, open: 10, close: 23,
            about: "Warm oud-scented spa with private rooms and couple-of-friends suites."),
        Def(name: "Bait Al Henna", ar: "بيت الحناء", city: .dubai, area: "Al Mizhar", lat: 25.2440, lon: 55.4370,
            cats: [.henna, .nails], home: true, open: 11, close: 23,
            about: "Fine Emirati and Khaleeji henna. Night-before-Eid slots open early."),
        Def(name: "Noor Beauty Lounge", ar: "نور", city: .dubai, area: "Downtown", lat: 25.1972, lon: 55.2744,
            cats: [.hair, .lashes, .makeup], home: false, open: 10, close: 22,
            about: "Downtown lounge for blow-dries, brows and evening makeup."),

        Def(name: "Reem Ladies Salon", ar: "صالون ريم", city: .sharjah, area: "Al Majaz", lat: 25.3270, lon: 55.3870,
            cats: [.hair, .nails, .henna], home: false, open: 9, close: 22,
            about: "Neighbourhood favourite by Al Majaz waterfront."),
        Def(name: "Shams Beauty", ar: "شمس", city: .sharjah, area: "Al Khan", lat: 25.3310, lon: 55.3640,
            cats: [.makeup, .bridal, .lashes], home: true, open: 10, close: 23,
            about: "Bridal and party makeup, with home service across Sharjah."),

        Def(name: "Ghaf Ladies Spa", ar: "سبا الغاف", city: .alAin, area: "Al Jimi", lat: 24.2410, lon: 55.7260,
            cats: [.spa, .nails, .henna], home: false, open: 10, close: 22,
            about: "Relaxing spa in the Garden City with traditional treatments."),
        Def(name: "Oasis Bridal House", ar: "بيت الواحة للعرايس", city: .alAin, area: "Al Mutaredh", lat: 24.2190, lon: 55.7650,
            cats: [.bridal, .makeup, .hair], home: true, open: 9, close: 23,
            about: "Everything for the bride and her family, under one roof."),

        Def(name: "Zahra Beauty", ar: "زهرة", city: .ajman, area: "Al Nuaimiya", lat: 25.3930, lon: 55.4500,
            cats: [.nails, .hair, .henna], home: false, open: 10, close: 22,
            about: "Friendly team and fair prices in the heart of Ajman."),
        Def(name: "Jebel Glow Salon", ar: "جبل جلو", city: .rasAlKhaimah, area: "Al Nakheel", lat: 25.7890, lon: 55.9530,
            cats: [.hair, .nails, .lashes], home: true, open: 10, close: 22,
            about: "RAK's go-to for colour, nails and lashes."),
        Def(name: "Coral Ladies Salon", ar: "مرجان", city: .fujairah, area: "Fujairah City", lat: 25.1280, lon: 56.3320,
            cats: [.nails, .spa, .henna], home: false, open: 10, close: 21,
            about: "Seaside salon on the east coast."),
        Def(name: "Lagoon Beauty", ar: "بحيرة", city: .ummAlQuwain, area: "Al Salamah", lat: 25.5240, lon: 55.6120,
            cats: [.hair, .makeup, .nails], home: true, open: 10, close: 22,
            about: "Small, warm salon with home visits across UAQ."),
    ]

    static func salons() -> [Salon] {
        defs.enumerated().map { i, d in
            let staff = (0..<3).map { k in
                Specialist(name: specialistNames[(i * 3 + k) % specialistNames.count],
                           title: title(for: d.cats[k % d.cats.count]))
            }
            let reviews = (0..<3).map { k in
                Review(author: reviewers[(i + k * 5) % reviewers.count],
                       rating: k == 2 ? 4 : 5,
                       text: reviewTexts[(i * 2 + k) % reviewTexts.count],
                       date: Date().addingTimeInterval(Double(-(k + 1) * 86400 * (i % 6 + 2))))
            }
            return Salon(name: d.name, arabicName: d.ar, city: d.city, area: d.area,
                         latitude: d.lat, longitude: d.lon, about: d.about,
                         phone: "+97150000\(String(format: "%04d", 1000 + i))",
                         services: services(d.cats), specialists: staff, reviews: reviews,
                         baseRating: 4.3 + Double((i * 3) % 7) / 10, baseReviewCount: 40 + (i * 37) % 300,
                         homeService: d.home, privateRooms: i % 3 != 2,
                         openHour: d.open, closeHour: d.close, palette: i)
        }
    }

    /// One finished visit so the "rate your visit" flow can be shown straight away.
    static func bookings(for salons: [Salon], customer: String) -> [Booking] {
        guard let s = salons.first, let svc = s.services.first else { return [] }
        let start = Calendar.current.date(byAdding: .day, value: -4, to: Calendar.current.date(bySettingHour: 17, minute: 0, second: 0, of: .now)!)!
        return [Booking(salonID: s.id, salonName: s.name, services: [svc], specialistID: s.specialists.first?.id,
                        specialistName: s.specialists.first?.name ?? "", start: start, atHome: false, homeFee: 0,
                        customerName: customer, notes: "", payment: "Pay at salon", status: .completed)]
    }
}
