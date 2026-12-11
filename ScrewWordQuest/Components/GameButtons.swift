import SwiftUI

/// Squashes on press like a physical button.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.93

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Glossy "candy" button with a raised 3D edge that sinks when pressed.
struct ChunkyButtonStyle: ButtonStyle {
    var top: Color
    var bottom: Color
    var height: CGFloat = 58
    var depth: CGFloat = 6

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.game(22))
            .foregroundStyle(.white)
            .shadow(color: bottom.opacity(0.8), radius: 0, x: 0, y: 2)
            .frame(maxWidth: .infinity, minHeight: height)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: height * 0.36, style: .continuous)
                        .fill(bottom)
                        .offset(y: depth)
                    RoundedRectangle(cornerRadius: height * 0.36, style: .continuous)
                        .fill(LinearGradient(colors: [top.blend(.white, 0.25), top],
                                             startPoint: .top, endPoint: .bottom))
                        .offset(y: pressed ? depth - 1 : 0)
                    RoundedRectangle(cornerRadius: height * 0.3, style: .continuous)
                        .fill(.white.opacity(0.25))
                        .frame(height: height * 0.32)
                        .padding(.horizontal, 10)
                        .offset(y: (pressed ? depth - 1 : 0) - height * 0.22)
                        .blur(radius: 0.5)
                }
            }
            .offset(y: pressed ? depth - 1 : 0)
            .padding(.bottom, depth)
            .animation(.spring(response: 0.18, dampingFraction: 0.6), value: pressed)
    }
}

/// Round icon button used for the in-game tools (hint, undo, shuffle, pause).
struct ToolButton: View {
    let symbol: String
    let label: String
    var cost: Int? = nil
    var tint: Color = Palette.sky
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Circle()
                        .fill(LinearGradient(colors: [tint.blend(.white, 0.25), tint.blend(.black, 0.2)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 2))
                        .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
                        .frame(width: 52, height: 52)
                        .overlay(Image(systemName: symbol).font(.system(size: 21, weight: .bold)).foregroundStyle(.white))
                    if let cost {
                        Text(cost == 0 ? "FREE" : "\(cost)")
                            .font(.game(10))
                            .foregroundStyle(Palette.ink)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Palette.gold))
                            .offset(x: 10, y: -4)
                    }
                }
                Text(label)
                    .font(.game(11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .opacity(enabled ? 1 : 0.45)
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .accessibilityLabel(cost.map { "\(label), costs \($0) coins" } ?? label)
    }
}

/// Header with a back button and a title, used by the menu screens.
struct ScreenHeader: View {
    let title: String
    let back: () -> Void

    var body: some View {
        HStack {
            Button(action: back) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.15)))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Back")
            Spacer()
            Text(title)
                .font(.game(26))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal)
    }
}

/// Frosted card container for menus and overlays.
struct Panel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(22)
            .background {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x4A3AA8), Color(hex: 0x2C2270)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .strokeBorder(.white.opacity(0.18), lineWidth: 2))
                    .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
            }
    }
}
