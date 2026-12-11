import SwiftUI

extension Color {
    /// Creates a colour from a 0xRRGGBB literal.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// The game's original colour palette.
enum Palette {
    static let night = Color(hex: 0x1C1650)
    static let indigo = Color(hex: 0x3B2A8F)
    static let violet = Color(hex: 0x6A4BD8)
    static let gold = Color(hex: 0xFFC145)
    static let goldDark = Color(hex: 0xC27C0E)
    static let coral = Color(hex: 0xFF5A5F)
    static let coralDark = Color(hex: 0xB0213A)
    static let mint = Color(hex: 0x2EC4B6)
    static let mintDark = Color(hex: 0x0E7C74)
    static let sky = Color(hex: 0x4D96FF)
    static let skyDark = Color(hex: 0x1F5FC4)
    static let steel = Color(hex: 0x8D99AE)
    static let steelLight = Color(hex: 0xE6EAEF)
    static let steelDark = Color(hex: 0x56606E)
    static let cream = Color(hex: 0xFFF6E5)
    static let ink = Color(hex: 0x2B2350)

    /// Screw head colours (light, dark) – indexed by `ScrewData.color`.
    static let screwHeads: [(Color, Color)] = [
        (Color(hex: 0xFF6B6F), Color(hex: 0xB0213A)),
        (Color(hex: 0xFF9F4A), Color(hex: 0xC2560E)),
        (Color(hex: 0xFFCB47), Color(hex: 0xC27C0E)),
        (Color(hex: 0x74D67F), Color(hex: 0x2E8B3E)),
        (Color(hex: 0x3BD1C2), Color(hex: 0x0E7C74)),
        (Color(hex: 0x5FA2FF), Color(hex: 0x1F5FC4)),
        (Color(hex: 0xAE76F0), Color(hex: 0x6331A8)),
    ]

    static func screwHead(_ index: Int) -> (Color, Color) {
        screwHeads[((index % screwHeads.count) + screwHeads.count) % screwHeads.count]
    }

    /// Wooden plank tones (light, mid, dark) – indexed by `PlankData.style`.
    static let woods: [(Color, Color, Color)] = [
        (Color(hex: 0xF2C487), Color(hex: 0xD39352), Color(hex: 0xA8672F)),
        (Color(hex: 0xE8B27A), Color(hex: 0xC27E45), Color(hex: 0x8F5527)),
        (Color(hex: 0xF5D3A1), Color(hex: 0xDDA867), Color(hex: 0xB07C3E)),
        (Color(hex: 0xD9A06A), Color(hex: 0xB36F3C), Color(hex: 0x7E4722)),
    ]

    static func wood(_ index: Int) -> (Color, Color, Color) {
        woods[((index % woods.count) + woods.count) % woods.count]
    }

    static func difficulty(_ d: Difficulty) -> (Color, Color) {
        switch d {
        case .beginner: (mint, mintDark)
        case .easy: (sky, skyDark)
        case .medium: (gold, goldDark)
        case .hard: (Color(hex: 0xFF9F4A), Color(hex: 0xC2560E))
        case .expert: (coral, coralDark)
        }
    }
}

extension Font {
    /// Rounded, heavy game typography built on the system font (no bundled font files needed).
    static func game(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

extension Color {
    /// Linear blend towards `other` (0 = self, 1 = other). Works on iOS 17.
    func blend(_ other: Color, _ amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(min(1, max(0, amount)))
        return Color(.sRGB, red: Double(r1 + (r2 - r1) * t), green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t), opacity: Double(a1 + (a2 - a1) * t))
    }
}
