import SwiftUI

/// Lightweight confetti + tiny bolts burst, drawn with Canvas on the animation timeline.
/// Particles are computed from elapsed time, so there is no per-frame state to manage.
struct ConfettiView: View {
    private struct Particle {
        let x: Double, speed: Double, drift: Double, spin: Double, size: Double, delay: Double
        let color: Color, isBolt: Bool
    }

    private let particles: [Particle]
    @State private var start = Date()
    @State private var finished = false

    init(count: Int = 90) {
        var rng = SeededGenerator(seed: UInt64(Date().timeIntervalSince1970))
        let colors = [Palette.gold, Palette.coral, Palette.mint, Palette.sky, Color(hex: 0xAE76F0), .white]
        particles = (0..<count).map { _ in
            Particle(x: .random(in: 0...1, using: &rng),
                     speed: .random(in: 0.18...0.4, using: &rng),
                     drift: .random(in: -0.08...0.08, using: &rng),
                     spin: .random(in: 2...8, using: &rng),
                     size: .random(in: 6...12, using: &rng),
                     delay: .random(in: 0...0.8, using: &rng),
                     color: colors.randomElement(using: &rng) ?? .white,
                     isBolt: Double.random(in: 0...1, using: &rng) < 0.2)
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: finished)) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                for p in particles {
                    let life = t - p.delay
                    guard life > 0 else { continue }
                    let y = -20 + life * p.speed * size.height
                    guard y < size.height + 20 else { continue }
                    let x = p.x * size.width + sin(life * 2 + p.spin) * 30 + p.drift * life * size.width
                    var ctx = context
                    ctx.translateBy(x: x, y: y)
                    ctx.rotate(by: .radians(life * p.spin))
                    if p.isBolt {
                        ctx.fill(Path(ellipseIn: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size)),
                                 with: .color(Palette.steelLight))
                        ctx.stroke(Path { $0.move(to: CGPoint(x: -p.size / 3, y: 0)); $0.addLine(to: CGPoint(x: p.size / 3, y: 0)) },
                                   with: .color(Palette.steelDark), lineWidth: 1.5)
                    } else {
                        let w = p.size * abs(cos(life * p.spin))
                        ctx.fill(Path(CGRect(x: -w / 2, y: -p.size / 3, width: max(1, w), height: p.size * 0.66)),
                                 with: .color(p.color))
                    }
                }
            }
        }
        .onAppear { start = Date() }
        .task {
            // Stop redrawing once every particle has fallen off screen (saves battery).
            try? await Task.sleep(for: .seconds(6.5))
            finished = true
        }
    }
}
