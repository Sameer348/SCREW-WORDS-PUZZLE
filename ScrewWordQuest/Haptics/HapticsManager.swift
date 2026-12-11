import AudioToolbox
import UIKit

/// Native haptic feedback. "Haptics" are the light taps during play; "vibration" is the
/// stronger buzz on big moments (win / fail). Each can be switched off independently.
@MainActor
final class HapticsManager {
    static let shared = HapticsManager()

    enum Kind {
        case select, turn, pop, success, error, heavy, soft
    }

    private(set) var hapticsEnabled = true
    private(set) var vibrationEnabled = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()

    private init() {}

    func apply(_ settings: GameSettings) {
        hapticsEnabled = settings.hapticsEnabled
        vibrationEnabled = settings.vibrationEnabled
        if hapticsEnabled { light.prepare(); rigid.prepare() }
    }

    func play(_ kind: Kind) {
        guard hapticsEnabled else { return }
        switch kind {
        case .select: selection.selectionChanged()
        case .turn: rigid.impactOccurred(intensity: 0.7)
        case .pop: medium.impactOccurred()
        case .success: notification.notificationOccurred(.success)
        case .error: notification.notificationOccurred(.error)
        case .heavy: heavyGenerator.impactOccurred()
        case .soft: softGenerator.impactOccurred()
        }
    }

    /// A full system vibration for milestone moments.
    func vibrate() {
        guard vibrationEnabled else { return }
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }
}
