import SwiftUI

/// How she pays. In this prototype nothing is charged and no real card details are ever asked for.
enum PayMethod: String, Codable, CaseIterable {
    case applePay, card, atSalon

    func title(_ store: Store) -> String {
        switch self {
        case .applePay: "Apple Pay"
        case .card: store.t("Visa •••• 4242", "فيزا •••• 4242")
        case .atSalon: store.t("Pay at the salon", "الدفع في الصالون")
        }
    }

    func subtitle(_ store: Store) -> String {
        switch self {
        case .applePay: store.t("Demo, nothing is charged", "تجربة، ما ينخصم شي")
        case .card: store.t("Demo card, nothing is charged", "بطاقة تجريبية، ما ينخصم شي")
        case .atSalon: store.t("Cash or card when you arrive", "كاش أو بطاقة لما توصلين")
        }
    }

    var symbol: String {
        switch self {
        case .applePay: "apple.logo"
        case .card: "creditcard.fill"
        case .atSalon: "building.2.fill"
        }
    }

    var isOnline: Bool { self != .atSalon }
}

/// One line on the receipt.
struct CheckoutLine: Hashable {
    var title: String
    var amount: Double
    var highlight = false
}

/// The checkout: what she's paying for, how she pays, then a short "processing" and done.
struct CheckoutView: View {
    let title: String
    let lines: [CheckoutLine]
    let total: Double
    var allowPayAtSalon = true
    let onPaid: (PayMethod) -> Void

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var method: PayMethod = .applePay
    @State private var processing = false
    @State private var done = false

    private var methods: [PayMethod] { allowPayAtSalon ? PayMethod.allCases : [.applePay, .card] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    // Receipt
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text(title).font(.headline).foregroundStyle(Theme.ink)
                        ForEach(lines, id: \.self) { l in
                            HStack {
                                Text(l.title)
                                Spacer()
                                Text(l.amount < 0 ? "−" + Fmt.aed(-l.amount) : Fmt.aed(l.amount))
                            }
                            .font(.subheadline)
                            .foregroundStyle(l.highlight ? Theme.green : Theme.ink)
                        }
                        Divider()
                        HStack {
                            Text(store.t("Total", "المجموع")).font(.headline)
                            Spacer()
                            Text(Fmt.aed(total)).font(.title2.weight(.bold))
                        }
                        .foregroundStyle(Theme.ink)
                    }
                    .card()

                    // Method
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text(store.t("Pay with", "طريقة الدفع")).font(.headline).foregroundStyle(Theme.ink)
                        ForEach(methods, id: \.self) { m in
                            Button { method = m } label: {
                                HStack(spacing: Theme.Space.m) {
                                    Image(systemName: m.symbol)
                                        .font(.title3)
                                        .foregroundStyle(m == .applePay ? .white : Theme.ink)
                                        .frame(width: 44, height: 32)
                                        .background(m == .applePay ? Color.black : Theme.fill, in: .rect(cornerRadius: 6))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(m.title(store)).font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                                        Text(m.subtitle(store)).font(.caption).foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    Image(systemName: method == m ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(method == m ? Theme.rose : Theme.line)
                                }
                                .padding(Theme.Space.m)
                                .background(Theme.card, in: .rect(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(method == m ? Theme.rose : Theme.line, lineWidth: method == m ? 2 : 1))
                            }
                            .buttonStyle(Pressable())
                            .accessibilityAddTraits(method == m ? .isSelected : [])
                        }
                        .sensoryFeedback(.selection, trigger: method)
                    }

                    Label(store.t("Prototype: payments are pretend. Real Apple Pay and cards come with the payment provider.",
                                  "نسخة تجريبية: الدفع وهمي. Apple Pay والبطاقات الحقيقية تجي مع شركة الدفع."),
                          systemImage: "lock.fill")
                        .font(.footnote).foregroundStyle(Theme.muted)
                }
                .padding(Theme.Space.l)
                .padding(.bottom, 96)
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: pay) {
                    HStack(spacing: Theme.Space.s) {
                        if processing { ProgressView().tint(.white) }
                        else if done { Image(systemName: "checkmark") }
                        Text(buttonTitle)
                    }
                }
                .buttonStyle(PrimaryButton(color: method == .applePay && !done ? .black : (done ? Theme.green : Theme.rose)))
                .disabled(processing || done)
                .padding(.horizontal, Theme.Space.l).padding(.vertical, Theme.Space.s)
                .frame(maxWidth: .infinity)
                .background { Rectangle().fill(Theme.card.shadow(.drop(color: .black.opacity(0.08), radius: 8, y: -2))).ignoresSafeArea() }
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(store.t("Checkout", "الدفع"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(store.t("Back", "رجوع")) { dismiss() }.disabled(processing) } }
            .sensoryFeedback(.success, trigger: done)
        }
        .interactiveDismissDisabled(processing)
    }

    private var buttonTitle: String {
        if done { return store.t("Paid", "تم الدفع") }
        if processing { return store.t("Processing…", "جاري الدفع…") }
        switch method {
        case .applePay: return store.t("Pay \(Fmt.aed(total)) with Apple Pay", "ادفعي \(Fmt.aed(total)) بـ Apple Pay")
        case .card: return store.t("Pay \(Fmt.aed(total))", "ادفعي \(Fmt.aed(total))")
        case .atSalon: return store.t("Confirm, pay at the salon", "تأكيد، الدفع بالصالون")
        }
    }

    private func pay() {
        if method == .atSalon { finish(); return }
        processing = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.4))
            processing = false
            withAnimation { done = true }
            try? await Task.sleep(for: .seconds(0.6))
            finish()
        }
    }

    private func finish() {
        let m = method
        dismiss()
        onPaid(m)
    }
}

/// "AED 250 · paid with Apple Pay" / "AED 200 gift + AED 50 at the salon" etc.
enum PaymentSummary {
    static func text(_ b: Booking, _ store: Store) -> String {
        var parts: [String] = []
        if b.giftUsed > 0 { parts.append(store.t("\(Fmt.aed(b.giftUsed)) gift", "\(Fmt.aed(b.giftUsed)) هدية")) }
        if b.paidOnline > 0 {
            let how = PayMethod(rawValue: b.payment)?.title(store) ?? store.t("in the app", "بالتطبيق")
            parts.append(store.t("\(Fmt.aed(b.paidOnline)) paid (\(how))", "\(Fmt.aed(b.paidOnline)) مدفوع (\(how))"))
        }
        if b.toPay > 0 { parts.append(store.t("\(Fmt.aed(b.toPay)) at the salon", "\(Fmt.aed(b.toPay)) بالصالون")) }
        if b.payment == "Refunded" { parts.append(store.t("refunded", "مسترجع")) }
        return parts.isEmpty ? Fmt.aed(b.total) : parts.joined(separator: " + ")
    }
}
