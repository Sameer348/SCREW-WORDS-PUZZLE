import SwiftUI

/// The puzzle board: a steel backplate, wooden planks and the screws holding them.
struct BoardView: View {
    let engine: PuzzleEngine
    let namespace: Namespace.ID
    let onTap: (Int) -> Void

    var body: some View {
        let level = engine.level
        let aspect = CGFloat(level.columns) / CGFloat(level.rows)
        GeometryReader { geo in
            let size = fittedSize(in: geo.size, aspect: aspect)
            let cell = size.width / CGFloat(level.columns)
            let screwSize = min(cell * 0.8, 74)
            let dropped = engine.droppedPlanks

            ZStack(alignment: .topLeading) {
                ForEach(level.planks) { plank in
                    if !dropped.contains(plank.id) {
                        PlankView(plank: plank,
                                  holes: holes(for: plank, in: size),
                                  holeSize: screwSize * 0.62)
                            .frame(width: plank.w * size.width, height: plank.h * size.height)
                            .rotationEffect(.degrees(visualAngle(plank)))
                            .position(x: (plank.x + plank.w / 2) * size.width, y: (plank.y + plank.h / 2) * size.height)
                            .transition(.asymmetric(insertion: .opacity,
                                                    removal: PlankDrop.transition(angle: plank.id.isMultiple(of: 2) ? 18 : -18)))
                    }
                }

                ForEach(engine.screws.filter { $0.status == .seated }) { screw in
                    ScrewView(letter: screw.letter,
                              colorIndex: screw.color,
                              size: screwSize,
                              turnsDone: screw.turnsDone,
                              turnsRemaining: screw.turnsRemaining,
                              locksRemaining: engine.locksRemaining(for: screw),
                              isHinted: engine.hintedScrewID == screw.id)
                        .matchedGeometryEffect(id: screw.id, in: namespace)
                        .position(position(of: screw, in: size))
                        .onTapGesture { onTap(screw.id) }
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                        .zIndex(1)
                }
            }
            .frame(width: size.width, height: size.height)
            // The backplate sits behind the board with a 12pt rim; as a background it cannot
            // widen the board's layout and push it off-centre.
            .background { Backplate().padding(-12) }
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    private func fittedSize(in available: CGSize, aspect: CGFloat) -> CGSize {
        let inset: CGFloat = 28
        let w = max(10, available.width - inset)
        let h = max(10, available.height - inset)
        return w / h > aspect ? CGSize(width: h * aspect, height: h) : CGSize(width: w, height: w / aspect)
    }

    /// Planks lean very slightly for a hand-built look.
    private func visualAngle(_ plank: PlankData) -> Double { plank.angle * 0.4 }

    /// Screw centre in board points, following its plank's small rotation.
    private func position(of screw: ScrewState, in size: CGSize) -> CGPoint {
        let raw = CGPoint(x: screw.x * size.width, y: screw.y * size.height)
        guard let plank = engine.level.planks.first(where: { $0.id == screw.plank }) else { return raw }
        let center = CGPoint(x: (plank.x + plank.w / 2) * size.width, y: (plank.y + plank.h / 2) * size.height)
        let a = visualAngle(plank) * .pi / 180
        let dx = raw.x - center.x, dy = raw.y - center.y
        return CGPoint(x: center.x + dx * cos(a) - dy * sin(a), y: center.y + dx * sin(a) + dy * cos(a))
    }

    /// Hole positions in the plank's own (unrotated) coordinate space.
    private func holes(for plank: PlankData, in size: CGSize) -> [CGPoint] {
        engine.screws.filter { $0.plank == plank.id }.map {
            CGPoint(x: ($0.x - plank.x) * size.width, y: ($0.y - plank.y) * size.height)
        }
    }
}

/// Dark riveted steel plate behind the planks.
private struct Backplate: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: 0x4B4F6B), Color(hex: 0x2E3150)], startPoint: .top, endPoint: .bottom))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.35), .black.opacity(0.3)],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: 3)
            )
            .overlay(alignment: .topLeading) { Rivet().padding(9) }
            .overlay(alignment: .topTrailing) { Rivet().padding(9) }
            .overlay(alignment: .bottomLeading) { Rivet().padding(9) }
            .overlay(alignment: .bottomTrailing) { Rivet().padding(9) }
            .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
    }
}

private struct Rivet: View {
    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [.white, Palette.steel, Palette.steelDark],
                                 center: .init(x: 0.3, y: 0.3), startRadius: 0, endRadius: 7))
            .frame(width: 10, height: 10)
            .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
    }
}

/// A wooden plank with grain and the screw holes drilled into it.
struct PlankView: View {
    let plank: PlankData
    let holes: [CGPoint]
    let holeSize: CGFloat

    var body: some View {
        let (light, mid, dark) = Palette.wood(plank.style)
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(dark)
                .offset(y: 5)
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [light, mid], startPoint: .top, endPoint: .bottom))
            Canvas { context, size in
                var rng = SeededGenerator(seed: UInt64(plank.id * 31 + plank.style + 1))
                for i in 0..<7 {
                    let y = size.height * (CGFloat(i) + 0.5) / 7 + CGFloat.random(in: -3...3, using: &rng)
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addCurve(to: CGPoint(x: size.width, y: y + CGFloat.random(in: -6...6, using: &rng)),
                                  control1: CGPoint(x: size.width * 0.3, y: y + CGFloat.random(in: -8...8, using: &rng)),
                                  control2: CGPoint(x: size.width * 0.7, y: y + CGFloat.random(in: -8...8, using: &rng)))
                    context.stroke(path, with: .color(dark.opacity(0.28)), lineWidth: 1.4)
                }
                for _ in 0..<2 {
                    let x = CGFloat.random(in: 20...max(21, size.width - 20), using: &rng)
                    let y = CGFloat.random(in: 8...max(9, size.height - 8), using: &rng)
                    context.stroke(Path(ellipseIn: CGRect(x: x - 9, y: y - 4, width: 18, height: 8)),
                                   with: .color(dark.opacity(0.35)), lineWidth: 1.5)
                }
                for hole in holes {
                    let r = holeSize / 2
                    let rect = CGRect(x: hole.x - r, y: hole.y - r, width: holeSize, height: holeSize)
                    context.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0x3A220F).opacity(0.85)))
                    context.stroke(Path(ellipseIn: rect.insetBy(dx: -1.5, dy: -1.5)),
                                   with: .color(light.opacity(0.7)), lineWidth: 1.5)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(0.25), lineWidth: 1.5)
        }
        .shadow(color: .black.opacity(0.35), radius: 6, y: 4)
    }
}

/// Plank falling off the board once its last screw is gone.
private struct PlankDrop: ViewModifier {
    let progress: Double
    let angle: Double

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(angle * progress), anchor: angle > 0 ? .topLeading : .topTrailing)
            .offset(y: 700 * progress * progress)
            .opacity(1 - progress * 0.9)
    }

    static func transition(angle: Double) -> AnyTransition {
        .modifier(active: PlankDrop(progress: 1, angle: angle), identity: PlankDrop(progress: 0, angle: angle))
        .animation(.easeIn(duration: 0.75))
    }
}
