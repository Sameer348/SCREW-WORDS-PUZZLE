import SwiftUI

/// Pause overlay with resume, restart, quick sound toggles and exit.
struct PauseMenuView: View {
    @Environment(AppModel.self) private var app
    let resume: () -> Void
    let restart: () -> Void
    let howToPlay: () -> Void
    let menu: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture(perform: resume)
            Panel {
                VStack(spacing: 16) {
                    Text("Paused")
                        .font(.game(34))
                        .foregroundStyle(.white)
                    Button("Resume", action: resume)
                        .buttonStyle(ChunkyButtonStyle(top: Palette.mint, bottom: Palette.mintDark))
                    Button("Restart", action: restart)
                        .buttonStyle(ChunkyButtonStyle(top: Palette.sky, bottom: Palette.skyDark, height: 50))
                    HStack(spacing: 12) {
                        SettingChip(symbol: app.store.settings.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                                    label: "Sound", on: app.store.settings.soundEnabled) {
                            app.store.updateSettings { $0.soundEnabled.toggle() }
                            app.applySettings()
                            AudioManager.shared.play(.tap)
                        }
                        SettingChip(symbol: app.store.settings.musicEnabled ? "music.note" : "music.note.slash",
                                    label: "Music", on: app.store.settings.musicEnabled) {
                            app.store.updateSettings { $0.musicEnabled.toggle() }
                            app.applySettings()
                        }
                        SettingChip(symbol: "iphone.radiowaves.left.and.right", label: "Haptics",
                                    on: app.store.settings.hapticsEnabled) {
                            app.store.updateSettings { $0.hapticsEnabled.toggle() }
                            app.applySettings()
                            HapticsManager.shared.play(.pop)
                        }
                    }
                    HStack(spacing: 12) {
                        Button(action: howToPlay) {
                            Label("How to Play", systemImage: "questionmark.circle.fill")
                        }
                        .buttonStyle(ChunkyButtonStyle(top: Color(hex: 0xAE76F0), bottom: Color(hex: 0x6331A8), height: 46))
                        Button(action: menu) {
                            Label("Menu", systemImage: "house.fill")
                        }
                        .buttonStyle(ChunkyButtonStyle(top: Palette.coral, bottom: Palette.coralDark, height: 46))
                    }
                    .font(.game(17))
                }
            }
            .frame(maxWidth: 380)
            .padding(24)
        }
    }
}

struct SettingChip: View {
    let symbol: String
    let label: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 20, weight: .bold))
                Text(label).font(.game(12, weight: .bold))
            }
            .foregroundStyle(on ? .white : .white.opacity(0.45))
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(on ? Palette.violet.opacity(0.8) : .black.opacity(0.25)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(on ? 0.3 : 0.1), lineWidth: 1.5))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(label) \(on ? "on" : "off")")
    }
}
