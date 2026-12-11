import SwiftUI

/// Deep indigo backdrop with soft glows and a faint pattern of hex nuts.
struct GameBackground: View {
    var tint: Color = Palette.violet

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.indigo, Palette.night], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [tint.opacity(0.55), .clear], center: .init(x: 0.5, y: 0.18),
                           startRadius: 10, endRadius: 420)
            RadialGradient(colors: [Palette.mint.opacity(0.18), .clear], center: .init(x: 0.9, y: 0.95),
                           startRadius: 10, endRadius: 360)
            NutPattern()
                .opacity(0.05)
        }
        .drawingGroup()
        .ignoresSafeArea()
    }
}

/// Static, seeded scatter of hexagonal nuts. Drawn once with Canvas – cheap to render.
private struct NutPattern: View {
    var body: some View {
        Canvas { context, size in
            var rng = SeededGenerator(seed: 7)
            let count = Int(size.width * size.height / 14000)
            for _ in 0..<max(12, count) {
                let x = Double.random(in: 0...size.width, using: &rng)
                let y = Double.random(in: 0...size.height, using: &rng)
                let r = Double.random(in: 8...22, using: &rng)
                let rot = Double.random(in: 0...(.pi / 3), using: &rng)
                var hex = Path()
                for i in 0..<6 {
                    let a = rot + Double(i) * .pi / 3
                    let p = CGPoint(x: x + cos(a) * r, y: y + sin(a) * r)
                    if i == 0 { hex.move(to: p) } else { hex.addLine(to: p) }
                }
                hex.closeSubpath()
                context.stroke(hex, with: .color(.white), lineWidth: 2)
                context.stroke(Path(ellipseIn: CGRect(x: x - r * 0.45, y: y - r * 0.45, width: r * 0.9, height: r * 0.9)),
                               with: .color(.white), lineWidth: 1.5)
            }
        }
    }
}

/// Small deterministic RNG (SplitMix64) so decorative layouts never change between launches.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
