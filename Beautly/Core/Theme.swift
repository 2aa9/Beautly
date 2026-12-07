import SwiftUI

/// Look B, "clean and bright" (see docs/DESIGN_NOTES.md):
/// - White surfaces, one strong pink, big photos. No decoration behind text.
/// - Every text colour passes WCAG AA contrast (4.5:1) on the backgrounds it is used on.
/// - Text uses Apple's built-in text styles, so it grows with the iPhone's text-size setting.
/// - Spacing sits on a 4-point grid: 4, 8, 12, 16, 24, 32.
/// - Anything tappable is at least 44 × 44 points.
enum Theme {
    // Surfaces
    static let sand = Color.white                 // app background
    static let card = Color.white
    static let fill = Color(hex: 0xF2F2F4)        // search field, quiet buttons, inactive chips
    static let line = Color(hex: 0xE6E6EA)        // hairlines around cards
    // Text and accents (contrast on white in brackets)
    static let ink = Color(hex: 0x1B1B1F)         // main text (17:1)
    static let muted = Color(hex: 0x6B6B73)       // secondary text (5.3:1)
    static let rose = Color(hex: 0xD62A52)        // the one brand pink (4.9:1; white text on it 4.9:1)
    static let roseLight = Color(hex: 0xFFE8EC)   // tinted backgrounds only (ink text or pink icons on it)
    static let gold = Color(hex: 0xF5A524)        // stars only, never text
    static let goldText = Color(hex: 0x8A5A00)    // amber text (5.9:1)
    static let goldLight = Color(hex: 0xFFF4DE)
    static let green = Color(hex: 0x1F7A4D)       // free / confirmed (5.3:1)
    static let red = Color(hex: 0xB3261E)

    enum Space {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
    }
    static let radius: CGFloat = 16

    /// Soft colours used only behind a salon that has no photo.
    static let palettes: [[Color]] = [
        [Color(hex: 0xFFC2CF), Color(hex: 0xF27A95), Color(hex: 0xFFE3E9)],
        [Color(hex: 0xFFCDB8), Color(hex: 0xF08A6E), Color(hex: 0xFFE7DC)],
        [Color(hex: 0xD9CCFA), Color(hex: 0x9C84E0), Color(hex: 0xEFE9FF)],
        [Color(hex: 0xB5E6D6), Color(hex: 0x5CB39D), Color(hex: 0xE2F5EE)],
        [Color(hex: 0xFBDDA6), Color(hex: 0xE9AE4F), Color(hex: 0xFFF2D9)],
        [Color(hex: 0xF7C2DA), Color(hex: 0xD272A0), Color(hex: 0xFDE4EF)],
    ]
    static let brandDeep: [Color] = [Color(hex: 0xE8455F), Color(hex: 0xD62A52), Color(hex: 0xC92048)]
    static let brandPalette = -1

    private static func colors(_ i: Int) -> [Color] { i == brandPalette ? brandDeep : palettes[abs(i) % palettes.count] }

    static func gradient(_ i: Int) -> LinearGradient {
        let p = colors(i)
        return LinearGradient(colors: [p[0], p[1]], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Soft blend of a palette, for salons without a photo.
    static func mesh(_ i: Int, t: Double = 0) -> MeshGradient {
        let p = colors(i)
        let a = Float(sin(t) * 0.14), b = Float(cos(t * 0.8) * 0.14)
        return MeshGradient(
            width: 3, height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.5], [0.5 + a, 0.5 + b], [1, 0.5],
                [0, 1], [0.5, 1], [1, 1],
            ],
            colors: [p[2], p[0], p[1],
                     p[0], p[2], p[0],
                     p[1], p[0], p[2]])
    }

    /// Flat brand pink as a fill style.
    static let brandGradient = LinearGradient(colors: [rose, rose], startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// A salon's picture: the photo for its main service, or a soft colour blend if there is none.
struct SalonCover: View {
    let salon: Salon
    var archWidth: CGFloat = 70
    var animated = false
    var iconShift: CGSize = .zero

    /// Photo for the salon's main service, e.g. "photo-henna" in the asset catalog.
    private var photo: UIImage? { UIImage(named: "photo-\(salon.mainCategory.rawValue)") }

    var body: some View {
        if let photo {
            // Same photo per service type; salons get a slightly different crop so neighbours don't look identical.
            let anchors: [UnitPoint] = [.center, .leading, .trailing, .top, .bottom]
            Color.clear
                .overlay {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(1 + CGFloat(abs(salon.palette) % 3) * 0.12, anchor: anchors[abs(salon.palette) % anchors.count])
                }
                .clipped()
                .accessibilityHidden(true)
        } else {
            ZStack {
                Theme.mesh(salon.palette)
                Image(systemName: salon.mainCategory.symbol)
                    .font(.system(size: archWidth * 0.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
                    .offset(iconShift)
            }
            .clipped()
            .accessibilityHidden(true)
        }
    }
}

/// Every custom button gets a visible pressed state.
struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// The one prominent action on a screen: solid pink, white text.
struct PrimaryButton: ButtonStyle {
    var enabled = true
    var color: Color = Theme.rose
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(enabled ? .white : Theme.muted)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, Theme.Space.l)
            .background(enabled ? color : Theme.fill, in: .rect(cornerRadius: 14))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Secondary action: outlined, never competing with the primary one.
struct SecondaryButton: ButtonStyle {
    var tint: Color = Theme.ink
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Theme.card, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(tint == Theme.ink ? Theme.line : tint.opacity(0.4), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Filter chip: outlined when off, solid pink when on.
struct Chip: View {
    let title: String
    var symbol: String? = nil
    var selected = false

    var body: some View {
        HStack(spacing: 6) {
            if let symbol { Image(systemName: symbol).font(.caption.weight(.semibold)) }
            Text(title).font(.subheadline.weight(.semibold)).lineLimit(1)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 36)
        .foregroundStyle(selected ? .white : Theme.ink)
        .background(selected ? Theme.rose : Theme.card, in: .capsule)
        .overlay(Capsule().stroke(selected ? .clear : Theme.line, lineWidth: 1))
        .padding(.vertical, 4)
        .contentShape(.rect)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct RatingBadge: View {
    @Environment(Store.self) private var store
    let rating: Double
    let count: Int

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill").foregroundStyle(Theme.gold)
            if count == 0 {
                Text(store.t("New", "جديد")).fontWeight(.semibold).foregroundStyle(Theme.ink)
            } else {
                Text(String(format: "%.1f", rating)).fontWeight(.semibold).foregroundStyle(Theme.ink)
                Text("(\(count))").foregroundStyle(Theme.muted)
            }
        }
        .font(.subheadline)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count == 0 ? store.t("New salon", "صالون جديد")
                            : store.t("Rated \(String(format: "%.1f", rating)) from \(count) reviews",
                                      "التقييم \(String(format: "%.1f", rating)) من \(count) تقييم"))
    }
}

struct StatusPill: View {
    @Environment(Store.self) private var store
    let status: BookingStatus
    var body: some View {
        Text(status.labelText(store.isArabic))
            .font(.caption.weight(.bold))
            .padding(.horizontal, 10).padding(.vertical, 5)
            .foregroundStyle(status.color)
            .background(status.color.opacity(0.1), in: .capsule)
    }
}

struct SectionTitle: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing { Text(trailing).font(.subheadline).foregroundStyle(Theme.muted) }
        }
    }
}

struct Avatar: View {
    let name: String
    var size: CGFloat = 44
    var palette = 0
    private static let tints: [(Color, Color)] = [
        (Theme.roseLight, Theme.rose), (Color(hex: 0xEFE9FF), Color(hex: 0x5B43B5)),
        (Color(hex: 0xE2F5EE), Theme.green), (Theme.goldLight, Theme.goldText),
    ]
    var body: some View {
        let t = Avatar.tints[abs(palette) % Avatar.tints.count]
        Text(String(name.prefix(1)).uppercased())
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(t.1)
            .frame(width: size, height: size)
            .background(t.0, in: .circle)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Flat card: white surface, thin outline, 16 pt corners, 16 pt padding.
    func card(padding: CGFloat = Theme.Space.l) -> some View {
        self.padding(padding)
            .background(Theme.card, in: .rect(cornerRadius: Theme.radius))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.line, lineWidth: 1))
    }

    /// Floating controls over photos or the map: Liquid Glass on iOS 26, frosted glass before.
    @ViewBuilder func glassy(_ radius: CGFloat = 22) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: .rect(cornerRadius: radius))
        } else {
            self.background(.regularMaterial, in: .rect(cornerRadius: radius))
        }
    }

    @ViewBuilder func glassyCircle() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: .circle)
        } else {
            self.background(.regularMaterial, in: .circle)
        }
    }
}
