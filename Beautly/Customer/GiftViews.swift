import SwiftUI

// MARK: - Gift card picture

/// The gift card itself: amount, who it's for, and the design she picked.
struct GiftCardView: View {
    @Environment(Store.self) private var store
    let amount: Double
    let design: Int
    var toName: String = ""
    var salonName: String? = nil
    var serviceName: String? = nil
    var code: String? = nil

    static let designs: [(bg: Color, fg: Color, symbol: String)] = [
        (Theme.rose, .white, "gift.fill"),
        (Color(hex: 0x1B1B1F), Color(hex: 0xF5C977), "sparkles"),
        (Color(hex: 0xFFE3E9), Color(hex: 0x8E1F3D), "heart.fill"),
        (Color(hex: 0x1F5C4D), Color(hex: 0xF3E9DC), "moon.stars.fill"),
    ]

    var body: some View {
        let d = GiftCardView.designs[abs(design) % GiftCardView.designs.count]
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack {
                Text(store.t("Beautly gift", "هدية بيوتلي")).font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: d.symbol).font(.title2)
            }
            Spacer(minLength: Theme.Space.l)
            if let serviceName {
                Text(serviceName).font(.title.weight(.bold)).lineLimit(2).minimumScaleFactor(0.7)
                Text(store.t("Worth \(Fmt.aed(amount))", "بقيمة \(Fmt.aed(amount))")).font(.subheadline.weight(.semibold))
            } else {
                Text(Fmt.aed(amount)).font(.system(size: 40, weight: .bold)).contentTransition(.numericText())
            }
            Text(salonName.map { store.t("At \($0)", "في \($0)") } ?? store.t("At any Beautly salon", "في أي صالون على بيوتلي"))
                .font(.subheadline)
            HStack {
                if !toName.isEmpty { Text(store.t("For \(toName)", "إلى \(toName)")).font(.subheadline.weight(.semibold)) }
                Spacer()
                if let code { Text(code).font(.caption.monospaced().weight(.semibold)) }
            }
        }
        .foregroundStyle(d.fg)
        .padding(Theme.Space.xl)
        .frame(maxWidth: .infinity, minHeight: 200, alignment: .leading)
        .background(d.bg, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Send a gift

struct SendGiftView: View {
    var salon: Salon? = nil
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    enum Kind { case money, treatment }
    @State private var kind: Kind = .money
    @State private var amount: Double = 200
    @State private var custom = ""
    @State private var anySalon = true
    @State private var treatmentSalonID: UUID?
    @State private var serviceID: UUID?
    @State private var design = 0
    @State private var toName = ""
    @State private var phone = ""
    @State private var message = ""
    @State private var fromName = ""
    @State private var showErrors = false
    @State private var checkingOut = false
    @State private var sent: Gift?

    private let amounts: [Double] = [100, 200, 300, 500]
    private var citySalons: [Salon] { store.salons.filter { $0.city == store.city && !$0.services.isEmpty } }
    private var treatmentSalon: Salon? { treatmentSalonID.flatMap(store.salon) ?? salon ?? citySalons.first }
    private var service: Service? { treatmentSalon?.services.first { $0.id == serviceID } }
    private var giftSalon: Salon? { kind == .treatment ? treatmentSalon : (anySalon ? nil : salon) }
    private var finalAmount: Double {
        kind == .treatment ? (service?.price ?? 0) : (Double(custom.filter(\.isNumber)) ?? amount)
    }
    private var mobile: String? { Gift.uaeMobile(phone) }
    private var amountOK: Bool { kind == .treatment ? service != nil : (finalAmount >= 50 && finalAmount <= 5000) }
    private var canSend: Bool { mobile != nil && !toName.trimmingCharacters(in: .whitespaces).isEmpty && !fromName.trimmingCharacters(in: .whitespaces).isEmpty && amountOK }

    var body: some View {
        NavigationStack {
            if let sent {
                GiftSentView(gift: sent) { dismiss() }
            } else {
                form
            }
        }
    }

    private var form: some View {
        let ar = store.isArabic
        return ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                GiftCardView(amount: finalAmount, design: design, toName: toName,
                             salonName: giftSalon.map { ar ? $0.arabicName : $0.name },
                             serviceName: kind == .treatment ? service?.display(ar) : nil)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: design)

                // Design
                HStack(spacing: Theme.Space.m) {
                    ForEach(GiftCardView.designs.indices, id: \.self) { i in
                        Button { design = i } label: {
                            Circle().fill(GiftCardView.designs[i].bg)
                                .frame(width: 36, height: 36)
                                .overlay(Circle().stroke(design == i ? Theme.ink : Theme.line, lineWidth: design == i ? 3 : 1).padding(-4))
                                .frame(width: 48, height: 48)
                        }
                        .accessibilityLabel(store.t("Design \(i + 1)", "تصميم \(i + 1)"))
                        .accessibilityAddTraits(design == i ? .isSelected : [])
                    }
                }
                .sensoryFeedback(.selection, trigger: design)

                // Money or a treatment
                Picker(store.t("Gift type", "نوع الهدية"), selection: $kind) {
                    Text(store.t("Money", "مبلغ")).tag(Kind.money)
                    Text(store.t("A treatment", "خدمة")).tag(Kind.treatment)
                }
                .pickerStyle(.segmented)

                if kind == .money {
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text(store.t("Amount (AED)", "المبلغ (د.إ)")).font(.headline)
                        HStack(spacing: Theme.Space.s) {
                            ForEach(amounts, id: \.self) { a in
                                Button { amount = a; custom = "" } label: {
                                    Chip(title: "\(Int(a))", selected: custom.isEmpty && amount == a)
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(Pressable())
                            }
                        }
                        TextField(store.t("Other amount (AED 50 – 5,000)", "مبلغ ثاني (50 – 5,000 د.إ)"), text: $custom)
                            .keyboardType(.numberPad)
                            .padding(.horizontal, Theme.Space.m).frame(minHeight: 48)
                            .background(Theme.fill, in: .rect(cornerRadius: 12))
                        if showErrors && !amountOK {
                            Text(store.t("Choose an amount between AED 50 and 5,000.", "اختاري مبلغ بين 50 و5,000 د.إ."))
                                .font(.caption).foregroundStyle(Theme.red)
                        }
                        if let salon {
                            Picker(store.t("Where", "وين"), selection: $anySalon) {
                                Text(store.t("Any salon", "أي صالون")).tag(true)
                                Text(ar ? salon.arabicName : salon.name).tag(false)
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        HStack {
                            Text(store.t("Salon", "الصالون")).font(.headline)
                            Spacer()
                            Menu {
                                ForEach(citySalons) { s in
                                    Button(ar ? s.arabicName : s.name) { treatmentSalonID = s.id; serviceID = nil }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(treatmentSalon.map { ar ? $0.arabicName : $0.name } ?? "—").lineLimit(1)
                                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                                }
                                .font(.subheadline.weight(.semibold))
                                .frame(minHeight: 44)
                            }
                        }
                        if let s = treatmentSalon {
                            ForEach(s.services) { sv in
                                Button { serviceID = sv.id } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(sv.display(ar)).font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                                            Text(sv.category.label(ar)).font(.caption).foregroundStyle(Theme.muted)
                                        }
                                        Spacer()
                                        Text(Fmt.aed(sv.price)).font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                                        Image(systemName: serviceID == sv.id ? "checkmark.circle.fill" : "circle")
                                            .font(.title3).foregroundStyle(serviceID == sv.id ? Theme.rose : Theme.line)
                                    }
                                    .padding(Theme.Space.m)
                                    .background(Theme.card, in: .rect(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(serviceID == sv.id ? Theme.rose : Theme.line))
                                }
                                .buttonStyle(Pressable())
                                .accessibilityAddTraits(serviceID == sv.id ? .isSelected : [])
                            }
                        }
                        if showErrors && service == nil {
                            Text(store.t("Pick a treatment.", "اختاري خدمة.")).font(.caption).foregroundStyle(Theme.red)
                        }
                    }
                }

                // Who
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text(store.t("Who is it for?", "لمن الهدية؟")).font(.headline)
                    field(store.t("Her name", "اسمها"), text: $toName)
                        .textContentType(.name)
                    HStack(spacing: Theme.Space.s) {
                        Text("🇦🇪 +971").font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, Theme.Space.m).frame(minHeight: 48)
                            .background(Theme.fill, in: .rect(cornerRadius: 12))
                            .environment(\.layoutDirection, .leftToRight)
                        field(store.t("Her mobile, e.g. 50 123 4567", "رقمها، مثلاً 50 123 4567"), text: $phone)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                    }
                    if showErrors && toName.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text(store.t("Add her name.", "اكتبي اسمها.")).font(.caption).foregroundStyle(Theme.red)
                    }
                    if showErrors && mobile == nil {
                        Text(store.t("Enter a UAE mobile number starting with 5.", "اكتبي رقم موبايل إماراتي يبدأ بـ 5."))
                            .font(.caption).foregroundStyle(Theme.red)
                    }
                    field(store.t("From (your name)", "من (اسمج)"), text: $fromName)
                    if showErrors && fromName.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text(store.t("Add your name so she knows who it's from.", "اكتبي اسمج عشان تعرف الهدية من منو.")).font(.caption).foregroundStyle(Theme.red)
                    }
                    TextField(store.t("Your message (optional)", "رسالتج (اختياري)"), text: $message, axis: .vertical)
                        .lineLimit(2...4)
                        .padding(Theme.Space.m)
                        .background(Theme.fill, in: .rect(cornerRadius: 12))
                }
            }
            .padding(Theme.Space.l)
            .padding(.bottom, 96)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button {
                guard canSend else { showErrors = true; return }
                checkingOut = true
            } label: {
                Text(store.t("Continue to payment · \(Fmt.aed(finalAmount))", "متابعة للدفع · \(Fmt.aed(finalAmount))"))
            }
            .buttonStyle(PrimaryButton())
            .padding(.horizontal, Theme.Space.l).padding(.vertical, Theme.Space.s)
            .frame(maxWidth: .infinity)
            .background { Rectangle().fill(Theme.card.shadow(.drop(color: .black.opacity(0.08), radius: 8, y: -2))).ignoresSafeArea() }
        }
        .sheet(isPresented: $checkingOut) {
            CheckoutView(title: store.t("Beautly gift for \(toName)", "هدية بيوتلي لـ\(toName)"),
                         lines: [CheckoutLine(title: kind == .treatment ? (service?.display(ar) ?? "") : store.t("Gift card", "بطاقة هدية"), amount: finalAmount)],
                         total: finalAmount, allowPayAtSalon: false) { _ in buy() }
        }
        .background(Theme.sand.ignoresSafeArea())
        .navigationTitle(store.t("Send a gift", "أرسلي هدية"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("Cancel", "إلغاء")) { dismiss() } } }
        .onAppear {
            if salon != nil { anySalon = false; treatmentSalonID = salon?.id }
            if fromName.isEmpty { fromName = store.customerName }
        }
    }

    private func buy() {
        guard let mobile else { return }
        if store.customerName.isEmpty { store.customerName = fromName.trimmingCharacters(in: .whitespaces) }
        withAnimation(.spring) {
            sent = store.sendGift(amount: finalAmount, salon: giftSalon, service: kind == .treatment ? service : nil, design: design,
                                  fromName: fromName.trimmingCharacters(in: .whitespaces),
                                  toName: toName.trimmingCharacters(in: .whitespaces), toPhone: mobile,
                                  message: message.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .autocorrectionDisabled()
            .padding(.horizontal, Theme.Space.m).frame(minHeight: 48)
            .background(Theme.fill, in: .rect(cornerRadius: 12))
    }
}

// MARK: - After buying: send it on WhatsApp

struct GiftSentView: View {
    let gift: Gift
    let done: () -> Void
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.xl) {
                GiftCardView(amount: gift.amount, design: gift.design, toName: gift.toName, salonName: gift.salonName, serviceName: gift.serviceName, code: gift.code)
                    .padding(.top, Theme.Space.l)

                VStack(spacing: Theme.Space.s) {
                    Text(store.t("Your gift is ready 🎁", "هديتج جاهزة 🎁")).font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
                    Text(store.t("Send it to \(gift.toName) on WhatsApp. She opens Beautly, enters the code, and the money is hers to book with.",
                                 "أرسليها لـ\(gift.toName) على الواتساب. تفتح بيوتلي، تكتب الكود، والمبلغ يصير لها تحجز فيه."))
                        .font(.body).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text(store.t("Message preview", "شكل الرسالة")).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
                    Text(whatsAppText)
                        .font(.callout)
                        .foregroundStyle(Theme.ink)
                        .padding(Theme.Space.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: 0xDCF8C6), in: .rect(cornerRadius: 12))
                }

                Button {
                    if let url = whatsAppURL { openURL(url) }
                } label: {
                    Label(store.t("Send on WhatsApp", "أرسلي على الواتساب"), systemImage: "paperplane.fill")
                }
                .buttonStyle(PrimaryButton(color: Color(hex: 0x1A7F4B)))

                ShareLink(item: whatsAppText) {
                    Label(store.t("Share another way", "مشاركة بطريقة ثانية"), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(SecondaryButton())

                Button(store.t("Done", "تم"), action: done)
                    .font(.headline).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(Theme.Space.l)
        }
        .background(Theme.sand.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: gift.id)
    }

    private var whatsAppText: String {
        let place = gift.salonName.map { store.t("at \($0)", "في \($0)") } ?? store.t("at any Beautly salon", "في أي صالون على بيوتلي")
        let what = gift.serviceName.map { store.t("a \($0)", "\($0)") } ?? Fmt.aed(gift.amount)
        let note = gift.message.isEmpty ? "" : "\n\n“\(gift.message)”"
        return store.t(
            "🎁 \(gift.toName), \(gift.fromName) sent you a Beautly gift: \(what) \(place).\(note)\n\nOpen the Beautly app, tap Gifts and enter your code: \(gift.code)",
            "🎁 \(gift.toName)، \(gift.fromName) أرسلت لج هدية من بيوتلي: \(what) \(place).\(note)\n\nافتحي تطبيق بيوتلي، اضغطي على الهدايا واكتبي الكود: \(gift.code)")
    }

    /// wa.me opens WhatsApp straight to her chat with the message ready; the sender taps Send.
    private var whatsAppURL: URL? {
        var c = URLComponents(string: "https://wa.me/\(gift.toPhone)")
        c?.queryItems = [URLQueryItem(name: "text", value: whatsAppText)]
        return c?.url
    }
}

// MARK: - Gifts hub: balance, redeem, sent

struct GiftsView: View {
    @Environment(Store.self) private var store
    @State private var code = ""
    @State private var result: String?
    @State private var resultOK = false
    @State private var sending = false

    var body: some View {
        let balance = store.giftBalance(for: nil) + store.wallet.filter { $0.salonID != nil }.reduce(0) { $0 + $1.remaining }
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                // Balance
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(store.t("Your gift balance", "رصيد هداياج")).font(.subheadline).foregroundStyle(Theme.muted)
                    Text(Fmt.aed(balance)).font(.largeTitle.weight(.bold)).foregroundStyle(Theme.ink).contentTransition(.numericText())
                    Text(store.t("Used automatically when you book.", "ينخصم تلقائياً لما تحجزين."))
                        .font(.footnote).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()

                // Redeem
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text(store.t("Got a gift?", "وصلتج هدية؟")).font(.headline)
                    HStack(spacing: Theme.Space.s) {
                        TextField(store.t("Gift code", "كود الهدية"), text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.body.monospaced())
                            .padding(.horizontal, Theme.Space.m).frame(minHeight: 48)
                            .background(Theme.fill, in: .rect(cornerRadius: 12))
                            .environment(\.layoutDirection, .leftToRight)
                        Button(store.t("Redeem", "استخدام")) { redeem() }
                            .buttonStyle(PrimaryButton(enabled: !code.isEmpty))
                            .frame(width: 120)
                            .disabled(code.isEmpty)
                    }
                    if let result {
                        Label(result, systemImage: resultOK ? "checkmark.circle.fill" : "exclamationmark.circle")
                            .font(.subheadline).foregroundStyle(resultOK ? Theme.green : Theme.red)
                    }
                }
                .sensoryFeedback(.success, trigger: resultOK)

                Button { sending = true } label: {
                    Label(store.t("Send a gift", "أرسلي هدية"), systemImage: "gift.fill")
                }
                .buttonStyle(PrimaryButton())

                if !store.wallet.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        SectionTitle(title: store.t("Gifts you received", "هدايا وصلتج"))
                        ForEach(store.wallet) { g in row(g, received: true) }
                    }
                }
                if !store.giftsSent.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        SectionTitle(title: store.t("Gifts you sent", "هدايا أرسلتيها"))
                        ForEach(store.giftsSent) { g in row(g, received: false) }
                    }
                }
            }
            .padding(Theme.Space.l)
        }
        .background(Theme.sand.ignoresSafeArea())
        .navigationTitle(store.t("Gifts", "الهدايا"))
        .sheet(isPresented: $sending) { SendGiftView() }
    }

    private func row(_ g: Gift, received: Bool) -> some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: GiftCardView.designs[g.design % GiftCardView.designs.count].symbol)
                .foregroundStyle(GiftCardView.designs[g.design % GiftCardView.designs.count].fg)
                .frame(width: 44, height: 44)
                .background(GiftCardView.designs[g.design % GiftCardView.designs.count].bg, in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(received ? store.t("From \(g.fromName)", "من \(g.fromName)") : store.t("To \(g.toName)", "إلى \(g.toName)"))
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text([g.serviceName, g.salonName ?? store.t("Any salon", "أي صالون")].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(Theme.muted)
                if !received { Text(g.code).font(.caption.monospaced()).foregroundStyle(Theme.muted) }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.aed(received ? g.remaining : g.amount)).font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                if !received {
                    Text(g.redeemed ? store.t("Redeemed", "استُخدمت") : store.t("Not redeemed yet", "ما استُخدمت"))
                        .font(.caption).foregroundStyle(g.redeemed ? Theme.green : Theme.muted)
                } else if g.remaining < g.amount {
                    Text(store.t("of \(Fmt.aed(g.amount))", "من \(Fmt.aed(g.amount))")).font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(.vertical, Theme.Space.xs)
    }

    private func redeem() {
        switch store.redeem(code: code) {
        case .ok(let g):
            withAnimation { resultOK = true; result = store.t("\(Fmt.aed(g.amount)) from \(g.fromName) added to your balance.", "تمت إضافة \(Fmt.aed(g.amount)) من \(g.fromName) لرصيدج.") }
            code = ""
        case .notFound:
            resultOK = false
            result = store.t("We couldn't find that code. Check it and try again.", "ما لقينا هالكود. تأكدي منه وجربي مرة ثانية.")
        case .alreadyUsed:
            resultOK = false
            result = store.t("This gift has already been redeemed.", "هالهدية مستخدمة من قبل.")
        }
    }
}

/// Small banner on the home list.
struct GiftBanner: View {
    @Environment(Store.self) private var store
    var body: some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: "gift.fill").font(.title2).foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.18), in: .rect(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.t("Send a Beautly gift", "أرسلي هدية بيوتلي")).font(.headline).foregroundStyle(.white)
                Text(store.t("To her phone, on WhatsApp", "لرقمها، على الواتساب")).font(.subheadline).foregroundStyle(.white)
            }
            Spacer()
            Image(systemName: "chevron.forward").font(.caption.weight(.bold)).foregroundStyle(.white)
                .flipsForRightToLeftLayoutDirection(true)
                .accessibilityHidden(true)
        }
        .padding(Theme.Space.m)
        .background(Theme.rose, in: .rect(cornerRadius: Theme.radius))
        .accessibilityElement(children: .combine)
    }
}
