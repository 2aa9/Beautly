import SwiftUI
import MapKit
import PhotosUI

struct OwnerRegisterView: View {
    @Environment(Store.self) private var store
    @State private var name = ""
    @State private var arabicName = ""
    @State private var city: City = .abuDhabi
    @State private var area = ""
    @State private var phone = ""
    @State private var about = ""
    @State private var homeService = false
    @State private var privateRooms = true
    @State private var openHour = 10
    @State private var closeHour = 22
    @State private var team = ""
    @State private var chosen: Set<String> = []
    @State private var position: MapCameraPosition = .automatic
    @State private var center = City.abuDhabi.center
    @State private var priceListItem: PhotosPickerItem?
    @State private var instagram = ""

    private var sentPriceList: Bool { priceListItem != nil || !instagram.trimmingCharacters(in: .whitespaces).isEmpty }
    private var canSubmit: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && (!chosen.isEmpty || sentPriceList) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(store.t("Join Beautly", "انضمي لبيوتلي")).font(.largeTitle.weight(.bold)).foregroundStyle(Theme.ink)
                        Text(store.t("Free to start. No card needed. Ladies nearby find you and book straight into your Desk.",
                                     "مجاني للبداية وبدون بطاقة. البنات القريبات يلقونج ويحجزون على طول في شاشتج."))
                            .font(.callout).foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Color.clear)
                }

                Section {
                    Button { store.registerSampleSalon() } label: {
                        Label(store.t("Try it with a sample salon", "جربي بصالون تجريبي"), systemImage: "sparkles")
                    }
                } footer: {
                    Text(store.t("See how the salon side works in one tap. You can remove it later.", "شوفي كيف تشتغل واجهة الصالون بضغطة. تقدرين تحذفينه بعدين."))
                }

                Section {
                    PhotosPicker(selection: $priceListItem, matching: .images) {
                        Label(priceListItem == nil ? store.t("Send a photo of your price list", "أرسلي صورة قائمة الأسعار")
                                                   : store.t("Price list photo added ✓", "تمت إضافة صورة الأسعار ✓"),
                              systemImage: "photo.on.rectangle")
                    }
                    TextField(store.t("Or your Instagram link", "أو رابط الإنستقرام"), text: $instagram)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                } header: {
                    Text(store.t("Easiest: we build your menu", "الأسهل: نحن نجهز قائمتج"))
                } footer: {
                    Text(store.t("Send your price list or Instagram and the Beautly team sets up your services and prices for you. Or pick a starter menu below.",
                                 "أرسلي قائمة الأسعار أو الإنستقرام وفريق بيوتلي يجهز خدماتج وأسعارج. أو اختاري قائمة جاهزة تحت."))
                }

                Section(store.t("Your salon", "صالونج")) {
                    TextField(store.t("Salon name (English)", "اسم الصالون (بالإنجليزي)"), text: $name).autocorrectionDisabled()
                    TextField("اسم الصالون بالعربي", text: $arabicName)
                        .multilineTextAlignment(.trailing)
                    Picker(store.t("City", "المدينة"), selection: $city) {
                        ForEach(City.allCases) { Text($0.label(store.isArabic)).tag($0) }
                    }
                    TextField(store.t("Area (e.g. Khalifa City)", "المنطقة (مثلاً مدينة خليفة)"), text: $area)
                    TextField(store.t("Phone", "الهاتف"), text: $phone).keyboardType(.phonePad)
                    TextField(store.t("A short line about your salon", "سطر قصير عن صالونج"), text: $about, axis: .vertical).lineLimit(2...4)
                }

                Section {
                    Map(position: $position)
                        .onMapCameraChange(frequency: .continuous) { center = $0.region.center }
                        .overlay {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 38))
                                .foregroundStyle(.white, Theme.rose)
                                .offset(y: -18)
                                .allowsHitTesting(false)
                        }
                        .frame(height: 220)
                        .listRowInsets(EdgeInsets())
                } header: {
                    Text(store.t("Location: move the map so the pin sits on your salon", "الموقع: حركي الخريطة لين الدبوس يكون على صالونج"))
                }

                Section(store.t("Opening hours", "ساعات الدوام")) {
                    Stepper(store.t("Opens at ", "يفتح ") + "\(Fmt.hour(openHour))", value: $openHour, in: 6...14)
                    Stepper(store.t("Closes at ", "يسكر ") + "\(Fmt.hour(closeHour))", value: $closeHour, in: 16...23)
                }

                Section {
                    ForEach(ServiceCategory.allCases) { c in
                        DisclosureGroup {
                            ForEach(SeedData.templates[c] ?? [], id: \.0) { t in
                                Toggle(isOn: Binding(
                                    get: { chosen.contains(t.0) },
                                    set: { if $0 { chosen.insert(t.0) } else { chosen.remove(t.0) } })) {
                                    HStack {
                                        Text(store.isArabic ? (SeedData.arabicNames[t.0] ?? t.0) : t.0)
                                        Spacer()
                                        Text("\(Fmt.aed(t.1)) · \(Fmt.duration(t.2))").font(.caption).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                        } label: {
                            let count = (SeedData.templates[c] ?? []).filter { chosen.contains($0.0) }.count
                            Label("\(c.label(store.isArabic))\(count > 0 ? "  (\(count))" : "")", systemImage: c.symbol)
                        }
                    }
                } header: {
                    Text(store.t("Or pick a starter menu", "أو اختاري قائمة جاهزة"))
                } footer: {
                    Text(store.t("You can change names and prices any time.", "تقدرين تغيرين الأسماء والأسعار أي وقت."))
                }

                Section {
                    TextField(store.t("Team names, e.g. Mariam, Joy, Hiba", "أسماء الفريق، مثلاً مريم، جوي، هبة"), text: $team).autocorrectionDisabled()
                    Toggle(store.t("We visit ladies at home", "نزور البنات في البيوت"), isOn: $homeService)
                    Toggle(store.t("We have private rooms", "عندنا غرف خاصة"), isOn: $privateRooms)
                } header: { Text(store.t("Team and extras", "الفريق والإضافات")) } footer: { Text(store.t("Separate names with commas.", "افصلي الأسماء بفاصلة.")) }

                Section {
                    Button { register() } label: { Text(store.t("Register my salon", "سجّلي صالوني")) }
                        .buttonStyle(PrimaryButton(enabled: canSubmit))
                        .disabled(!canSubmit)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    Button(store.t("Back to customer mode", "رجوع لوضع العميلة")) { store.role = .customer }
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(store.t("Register salon", "تسجيل الصالون"))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                city = store.city
                recenter()
            }
            .onChange(of: city) { recenter() }
        }
    }

    private func recenter() {
        center = city.center
        position = .region(MKCoordinateRegion(center: city.center, span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)))
    }

    private func register() {
        let services = ServiceCategory.allCases.flatMap { c in
            (SeedData.templates[c] ?? []).filter { chosen.contains($0.0) }
                .map { Service(name: $0.0, category: c, price: $0.1, minutes: $0.2) }
        }
        var names = team.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if names.isEmpty { names = ["Specialist 1", "Specialist 2"] }
        let mainCategory = services.first?.category ?? .nails
        // Price list sent but no starter menu: the team builds the menu; until then the salon is listed as "menu coming soon".
        let staff = names.map { Specialist(name: $0, title: SeedData.title(for: mainCategory)) }

        let salon = Salon(name: name.trimmingCharacters(in: .whitespaces),
                          arabicName: arabicName.isEmpty ? name : arabicName,
                          city: city, area: area.isEmpty ? city.name : area,
                          latitude: center.latitude, longitude: center.longitude,
                          about: about.isEmpty ? "A new ladies' salon on Beautly." : about,
                          phone: phone, services: services, specialists: staff, reviews: [],
                          baseRating: 0, baseReviewCount: 0, homeService: homeService, privateRooms: privateRooms,
                          openHour: openHour, closeHour: closeHour, palette: Int.random(in: 0..<6),
                          isOwnerManaged: true)
        store.registerSalon(salon)
    }
}
