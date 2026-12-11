import SwiftUI

/// Sound, music, vibration and haptic toggles, privacy information and progress reset.
struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @State private var confirmReset = false
    @State private var showPrivacy = false

    var body: some View {
        let settings = app.store.settings
        ZStack {
            GameBackground()
            VStack(spacing: 8) {
                ScreenHeader(title: "Settings") { AudioManager.shared.play(.tap); app.goBack() }
                ScrollView {
                    VStack(spacing: 16) {
                        SettingsGroup(title: "Audio & Feel") {
                            ToggleRow(symbol: "speaker.wave.2.fill", title: "Sound Effects", isOn: settings.soundEnabled) {
                                update { $0.soundEnabled.toggle() }
                                AudioManager.shared.play(.tap)
                            }
                            ToggleRow(symbol: "music.note", title: "Music", isOn: settings.musicEnabled) {
                                update { $0.musicEnabled.toggle() }
                            }
                            ToggleRow(symbol: "iphone.radiowaves.left.and.right", title: "Vibration", isOn: settings.vibrationEnabled) {
                                update { $0.vibrationEnabled.toggle() }
                                HapticsManager.shared.vibrate()
                            }
                            ToggleRow(symbol: "hand.tap.fill", title: "Haptic Feedback", isOn: settings.hapticsEnabled) {
                                update { $0.hapticsEnabled.toggle() }
                                HapticsManager.shared.play(.pop)
                            }
                        }

                        SettingsGroup(title: "Help") {
                            LinkRow(symbol: "questionmark.circle.fill", title: "How to Play") { app.go(.tutorial) }
                            LinkRow(symbol: "hand.raised.fill", title: "Privacy") {
                                withAnimation(.spring(response: 0.4)) { showPrivacy.toggle() }
                            }
                            if showPrivacy {
                                Text(PrivacyText.summary)
                                    .font(.game(14, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal, 6)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }

                        SettingsGroup(title: "Data") {
                            Button { confirmReset = true } label: {
                                Label("Reset Game Progress", systemImage: "trash.fill")
                            }
                            .buttonStyle(ChunkyButtonStyle(top: Palette.coral, bottom: Palette.coralDark, height: 50))
                            .font(.game(18))
                        }

                        Text("Screw Word Quest \(Bundle.main.versionString)\nMade to be free. No ads, no tracking, no accounts.")
                            .font(.game(12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                            .padding(.top, 8)
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset Progress", role: .destructive) {
                app.store.resetProgress()
                AudioManager.shared.play(.plankDrop)
                HapticsManager.shared.play(.heavy)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Levels, stars, coins, statistics and achievements on this device will be erased. This cannot be undone.")
        }
    }

    private func update(_ change: (inout GameSettings) -> Void) {
        app.store.updateSettings(change)
        app.applySettings()
        HapticsManager.shared.play(.select)
    }
}

enum PrivacyText {
    static let summary = """
    Screw Word Quest works entirely on your device.
    • No ads and no advertising identifiers.
    • No analytics, tracking or third-party SDKs.
    • No account, login, or personal information requested.
    • No internet connection is used or required.
    • Your progress and settings are saved only on this device and are removed when you delete the app or tap Reset.
    """
}

extension Bundle {
    var versionString: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(version) (\(build))"
    }
}

private struct SettingsGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.game(12, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.leading, 6)
            VStack(spacing: 10) { content }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.black.opacity(0.25)))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.1), lineWidth: 1.5))
        }
    }
}

private struct ToggleRow: View {
    let symbol: String
    let title: String
    let isOn: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Palette.violet))
                Text(title)
                    .font(.game(17, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                ScrewSwitch(isOn: isOn)
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

/// A switch whose knob is a little screw head.
private struct ScrewSwitch: View {
    let isOn: Bool

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? Palette.mint : Color.black.opacity(0.35))
                .frame(width: 58, height: 32)
                .overlay(Capsule().strokeBorder(.white.opacity(0.2), lineWidth: 1.5))
            ScrewHead(letter: "", colorIndex: isOn ? 4 : 6, size: 26)
                .overlay(Image(systemName: "plus").font(.system(size: 12, weight: .black)).foregroundStyle(.white.opacity(0.8)))
                .rotationEffect(.degrees(isOn ? 180 : 0))
                .padding(3)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isOn)
    }
}

private struct LinkRow: View {
    let symbol: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Palette.sky))
                Text(title).font(.game(17, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(.white.opacity(0.5))
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}
