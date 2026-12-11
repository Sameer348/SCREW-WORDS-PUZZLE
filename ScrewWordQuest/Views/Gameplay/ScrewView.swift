import SwiftUI

/// A 3D-style screw: metallic notched washer, glossy coloured head and an engraved letter.
/// The washer turns as the screw is loosened; locked screws wear a steel hex cap.
struct ScrewView: View {
    let letter: String
    let colorIndex: Int
    var size: CGFloat = 56
    var turnsDone = 0
    var turnsRemaining = 1
    var locksRemaining = 0
    var isHinted = false

    var body: some View {
        ZStack {
            // Drop shadow on the board.
            Circle()
                .fill(.black.opacity(0.4))
                .frame(width: size * 0.96, height: size * 0.96)
                .offset(x: size * 0.04, y: size * 0.09)
                .blur(radius: size * 0.05)

            NotchedWasher(size: size)
                .rotationEffect(.degrees(Double(turnsDone) * 140))

            ScrewHead(letter: letter, colorIndex: colorIndex, size: size * 0.78)
                .rotationEffect(.degrees(Double(turnsDone) * 12))

            if turnsRemaining > 1 && locksRemaining == 0 {
                TightBadge(turns: turnsRemaining, size: size)
                    .transition(.scale.combined(with: .opacity))
            }

            if locksRemaining > 0 {
                LockCap(count: locksRemaining, size: size)
                    .transition(.asymmetric(insertion: .opacity,
                                            removal: .scale(scale: 1.7).combined(with: .opacity)))
            }

            if isHinted {
                HintGlow(size: size)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
    }

    private var accessibilityText: String {
        if locksRemaining > 0 { return "Locked screw, opens after \(locksRemaining) more words" }
        if turnsRemaining > 1 { return "Tight screw \(letter), \(turnsRemaining) turns" }
        return "Screw \(letter)"
    }
}

/// Glossy coloured dome with the letter. Reused by the tray, menus and tutorial.
struct ScrewHead: View {
    let letter: String
    let colorIndex: Int
    var size: CGFloat = 44

    var body: some View {
        let (light, dark) = Palette.screwHead(colorIndex)
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [light.blend(.white, 0.45), light, dark],
                                     center: .init(x: 0.32, y: 0.28), startRadius: 0, endRadius: size * 0.72))
            Circle()
                .strokeBorder(dark.blend(.black, 0.2).opacity(0.6), lineWidth: size * 0.04)
            Ellipse()
                .fill(.white.opacity(0.55))
                .frame(width: size * 0.38, height: size * 0.22)
                .rotationEffect(.degrees(-30))
                .offset(x: -size * 0.17, y: -size * 0.22)
                .blur(radius: size * 0.04)
            Text(letter)
                .font(.system(size: size * 0.56, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: dark.blend(.black, 0.35), radius: 0, x: 0, y: size * 0.035)
                .minimumScaleFactor(0.5)
        }
        .frame(width: size, height: size)
    }
}

/// Brushed-steel washer with six notches so the turning is visible.
private struct NotchedWasher: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: [Palette.steelLight, Palette.steel, Color(hex: 0xF7F9FB),
                                               Palette.steelDark, Palette.steelLight],
                                      center: .center))
            Circle().strokeBorder(Palette.steelDark.opacity(0.7), lineWidth: 1)
            ForEach(0..<6, id: \.self) { i in
                Capsule()
                    .fill(Palette.steelDark.opacity(0.75))
                    .frame(width: size * 0.05, height: size * 0.1)
                    .offset(y: -size * 0.445)
                    .rotationEffect(.degrees(Double(i) * 60))
            }
        }
        .frame(width: size, height: size)
    }
}

/// Small badge telling how many turns a tight screw still needs.
private struct TightBadge: View {
    let turns: Int
    let size: CGFloat

    var body: some View {
        HStack(spacing: 1) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: size * 0.15, weight: .black))
            Text("\(turns)")
                .font(.system(size: size * 0.2, weight: .black, design: .rounded))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, size * 0.06)
        .padding(.vertical, size * 0.02)
        .background(Capsule().fill(Palette.ink.opacity(0.9)))
        .overlay(Capsule().strokeBorder(.white.opacity(0.6), lineWidth: 1))
        .offset(x: size * 0.36, y: size * 0.36)
    }
}

/// Hexagonal steel cap covering a locked screw, with a counter of words still needed.
private struct LockCap: View {
    let count: Int
    let size: CGFloat

    var body: some View {
        ZStack {
            Hexagon()
                .fill(LinearGradient(colors: [Color(hex: 0xC9D1DA), Color(hex: 0x7B8796), Color(hex: 0x4B5563)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Hexagon().stroke(Color(hex: 0x39414C), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
            Hexagon()
                .fill(.white.opacity(0.18))
                .scaleEffect(0.62)
            VStack(spacing: -size * 0.03) {
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.22, weight: .bold))
                Text("\(count)")
                    .font(.system(size: size * 0.24, weight: .black, design: .rounded))
            }
            .foregroundStyle(Color(hex: 0x2B323C))
        }
        .frame(width: size * 0.92, height: size * 0.92)
    }
}

struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for i in 0..<6 {
            let a = Double(i) * .pi / 3 - .pi / 6
            let p = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }
}

/// Pulsing golden ring that points out the hinted screw.
private struct HintGlow: View {
    let size: CGFloat
    @State private var pulse = false

    var body: some View {
        Circle()
            .strokeBorder(Palette.gold, lineWidth: size * 0.08)
            .shadow(color: Palette.gold, radius: 8)
            .frame(width: size * 1.18, height: size * 1.18)
            .scaleEffect(pulse ? 1.12 : 0.96)
            .opacity(pulse ? 0.55 : 1)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { pulse = true }
            }
    }
}
