import AVFoundation
import Foundation

/// Every bundled sound effect. Raw value = file name in the bundle (.wav).
enum SoundEffect: String, CaseIterable, Sendable {
    case tap
    case screwSelect = "screw_select"
    case screwTurn = "screw_turn"
    case screwRemove = "screw_remove"
    case wordCorrect = "word_correct"
    case wordWrong = "word_wrong"
    case coin
    case bonus
    case plankDrop = "plank_drop"
    case unlock
    case levelComplete = "level_complete"
    case victory
    case levelFailed = "level_failed"
}

/// Plays locally bundled sound effects and the looping background music.
/// Uses the `.ambient` session so it never interrupts the player's own audio.
@MainActor
final class AudioManager {
    static let shared = AudioManager()

    private var pools: [SoundEffect: [AVAudioPlayer]] = [:]
    private var poolIndex: [SoundEffect: Int] = [:]
    private var musicPlayer: AVAudioPlayer?
    private(set) var soundEnabled = true
    private(set) var musicEnabled = true
    private var prepared = false

    private init() {}

    /// Configures the audio session and preloads every effect off the main thread.
    /// Safe to call more than once.
    func prepare() async {
        guard !prepared else { return }
        prepared = true
        let loaded = await Task.detached(priority: .utility) { AudioBank.load() }.value
        pools = loaded.pools
        musicPlayer = loaded.music
        if musicEnabled { musicPlayer?.play() }
    }

    func apply(_ settings: GameSettings) {
        soundEnabled = settings.soundEnabled
        setMusic(enabled: settings.musicEnabled)
    }

    func play(_ effect: SoundEffect, volume: Float = 1) {
        guard soundEnabled, let pool = pools[effect], !pool.isEmpty else { return }
        let index = (poolIndex[effect] ?? 0) % pool.count
        poolIndex[effect] = index + 1
        let player = pool[index]
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    func setMusic(enabled: Bool) {
        musicEnabled = enabled
        guard prepared, let musicPlayer else { return }
        if enabled {
            if !musicPlayer.isPlaying { musicPlayer.play() }
        } else {
            musicPlayer.pause()
        }
    }

    /// Pause music while the app is in the background to save battery.
    func suspend() { musicPlayer?.pause() }

    func resume() {
        if musicEnabled { musicPlayer?.play() }
    }
}

/// Players created on a background thread and handed to the main actor once.
/// `AVAudioPlayer` is not `Sendable`, but nothing touches these until the hand-off completes.
private struct AudioBank: @unchecked Sendable {
    let pools: [SoundEffect: [AVAudioPlayer]]
    let music: AVAudioPlayer?

    static func load() -> AudioBank {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)

        var pools: [SoundEffect: [AVAudioPlayer]] = [:]
        for effect in SoundEffect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") else { continue }
            let voices = (effect == .screwTurn || effect == .tap || effect == .screwSelect) ? 4 : 2
            pools[effect] = (0..<voices).compactMap { _ in
                let player = try? AVAudioPlayer(contentsOf: url)
                player?.prepareToPlay()
                return player
            }
        }
        var music: AVAudioPlayer?
        if let url = Bundle.main.url(forResource: "music_loop", withExtension: "m4a"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.numberOfLoops = -1
            player.volume = 0.35
            player.prepareToPlay()
            music = player
        }
        return AudioBank(pools: pools, music: music)
    }
}
