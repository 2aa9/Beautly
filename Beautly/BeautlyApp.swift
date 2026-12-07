import SwiftUI

@main
struct BeautlyApp: App {
    @State private var store = Store()
    @State private var location = LocationManager()

    init() { Notifier.shared.setUp() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(location)
                .tint(Theme.rose)
                .preferredColorScheme(.light)
                // Arabic mirrors the whole app right-to-left and formats dates the UAE way.
                .environment(\.layoutDirection, store.isArabic ? .rightToLeft : .leftToRight)
                .environment(\.locale, Fmt.locale)
                .id(store.language)
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store

    var body: some View {
        Group {
            if !store.onboarded {
                WelcomeView()
            } else if store.role == .owner {
                if store.mySalon == nil { OwnerRegisterView() } else { OwnerTabs() }
            } else {
                CustomerTabs()
            }
        }
        .animation(.easeInOut, value: store.onboarded)
        .animation(.easeInOut, value: store.role)
    }
}

/// Language picker used on the welcome screen and in "Me".
struct LanguageSwitch: View {
    @Environment(Store.self) private var store
    var body: some View {
        @Bindable var store = store
        Picker(store.t("Language", "اللغة"), selection: $store.language) {
            Text("English").tag(Store.Language.english)
            Text("العربية").tag(Store.Language.arabic)
        }
        .pickerStyle(.segmented)
    }
}

struct WelcomeView: View {
    @Environment(Store.self) private var store
    @Environment(LocationManager.self) private var location
    @State private var name = ""
    @State private var appear = false

    var body: some View {
        VStack(spacing: 0) {
            // Photo collage on top
            ZStack(alignment: .top) {
                GeometryReader { g in
                    HStack(spacing: Theme.Space.s) {
                        photo("photo-nails").frame(width: g.size.width * 0.58)
                        VStack(spacing: Theme.Space.s) {
                            photo("photo-hair")
                            photo("photo-henna")
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.top, 56)
                .frame(maxHeight: 340)
                .opacity(appear ? 1 : 0)
                .scaleEffect(appear ? 1 : 0.96)

                LanguageSwitch()
                    .frame(width: 200)
                    .padding(.top, Theme.Space.s)
            }

            VStack(alignment: .leading, spacing: Theme.Space.m) {
                Text(store.t("Beautly", "بيوتلي"))
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Theme.ink)
                Text(store.t("Ladies' salons near you, booked in seconds.", "صالونات السيدات القريبة منج، واحجزي بثواني."))
                    .font(.title3)
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                TextField(store.t("Your first name", "اسمج"), text: $name)
                    .textContentType(.givenName)
                    .autocorrectionDisabled()
                    .padding(.horizontal, Theme.Space.l)
                    .frame(minHeight: 52)
                    .background(Theme.fill, in: .rect(cornerRadius: 12))
                    .padding(.top, Theme.Space.s)

                Text(store.t("Choose your portal", "اختاري البوابة")).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
                    .padding(.top, Theme.Space.xs)
                portal(store.t("I want to book", "أبي أحجز"),
                       store.t("Find salons near you, book, pay and send gifts", "صالونات قريبة، حجز، دفع وهدايا"),
                       "sparkles", filled: true) { start(.customer) }
                portal(store.t("I run a salon", "عندي صالون"),
                       store.t("Accept bookings, manage your menu and payments", "استقبلي الحجوزات، الخدمات والمدفوعات"),
                       "storefront", filled: false) { start(.owner) }
            }
            .padding(.horizontal, Theme.Space.xl)
            .padding(.top, Theme.Space.xl)
            .padding(.bottom, Theme.Space.s)
            .offset(y: appear ? 0 : 30)
            .opacity(appear ? 1 : 0)
        }
        .background(Theme.sand.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.1)) { appear = true }
        }
    }

    private func portal(_ title: String, _ subtitle: String, _ symbol: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Theme.Space.m) {
                Image(systemName: symbol).font(.title2)
                    .frame(width: 48, height: 48)
                    .background(filled ? .white.opacity(0.2) : Theme.roseLight, in: .rect(cornerRadius: 12))
                    .foregroundStyle(filled ? .white : Theme.rose)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(filled ? .white : Theme.ink)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.caption.weight(.bold))
                    .foregroundStyle(filled ? .white : Theme.muted)
                    .flipsForRightToLeftLayoutDirection(true)
            }
            .padding(Theme.Space.m)
            .background(filled ? Theme.rose : Theme.card, in: .rect(cornerRadius: Theme.radius))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(filled ? .clear : Theme.line))
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
    }

    private func photo(_ name: String) -> some View {
        Color.clear
            .overlay { Image(name).resizable().scaledToFill() }
            .clipShape(.rect(cornerRadius: 20))
            .accessibilityHidden(true)
    }

    private func start(_ role: Store.Role) {
        store.customerName = name.trimmingCharacters(in: .whitespaces)
        location.request()   // Ask for location in context, when it's needed (UAE guideline).
        if let c = location.nearestCity() { store.city = c }
        store.role = role
        store.onboarded = true
    }
}
