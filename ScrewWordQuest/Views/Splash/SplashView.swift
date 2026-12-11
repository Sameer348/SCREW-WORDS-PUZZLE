import SwiftUI

/// Animated logo while levels and the dictionary load.
struct SplashView: View {
    @Environment(AppModel.self) private var app
    @State private var spin = 0.0
    @State private var appear = false
    @State private var progress = 0.0

    var body: some View {
        ZStack {
            GameBackground()
            VStack(spacing: 28) {
                Spacer()
                GameLogo(spin: spin)
                    .scaleEffect(appear ? 1 : 0.5)
                    .opacity(appear ? 1 : 0)
                Spacer()
                if let error = app.loadError {
                    Text(error)
                        .font(.game(15, weight: .semibold))
                        .foregroundStyle(Palette.coral)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                } else {
                    VStack(spacing: 10) {
                        ProgressBar(value: progress)
                            .frame(width: 200)
                        Text("Tightening screws…")
                            .font(.game(14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                Spacer().frame(height: 60)
            }
        }
        .task {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.6)) { appear = true }
            withAnimation(.easeInOut(duration: 1.4)) { spin = 360; progress = 0.7 }
            let started = Date()
            try? await Task.sleep(for: .milliseconds(50))  // let the first frame render
            await app.load()
            let remaining = 1.5 - Date().timeIntervalSince(started)
            if remaining > 0 { try? await Task.sleep(for: .seconds(remaining)) }
            withAnimation(.easeOut(duration: 0.25)) { progress = 1 }
            try? await Task.sleep(for: .milliseconds(250))
            app.finishSplash()
        }
    }
}

/// Original "Screw Word Quest" wordmark built from screw heads.
struct GameLogo: View {
    var spin: Double = 0
    var compact = false

    var body: some View {
        let size: CGFloat = compact ? 40 : 52
        VStack(spacing: compact ? 6 : 10) {
            HStack(spacing: 3) {
                ForEach(Array("SCREW".enumerated()), id: \.offset) { i, ch in
                    ScrewHead(letter: String(ch), colorIndex: i, size: size)
                        .rotationEffect(.degrees(spin * (i.isMultiple(of: 2) ? 1 : -1) / 6))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 3)
                        .offset(y: i.isMultiple(of: 2) ? -3 : 3)
                }
            }
            Text("WORD QUEST")
                .font(.game(compact ? 30 : 40, weight: .black))
                .tracking(2)
                .foregroundStyle(LinearGradient(colors: [.white, Palette.gold], startPoint: .top, endPoint: .bottom))
                .shadow(color: Palette.goldDark, radius: 0, y: 3)
                .shadow(color: .black.opacity(0.35), radius: 6, y: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Screw Word Quest")
    }
}
