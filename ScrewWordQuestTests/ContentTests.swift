import Foundation
import Testing
@testable import ScrewWordQuest

@Suite("Bundled levels and dictionary")
struct ContentTests {
    @Test func exactlyOneHundredLevelsLoadOffline() {
        let levels = Fixtures.levels.levels
        #expect(levels.count == 100)
        #expect(levels.map(\.id) == Array(1...100))
    }

    @Test func difficultyTiersFollowTheCurve() {
        for level in Fixtures.levels.levels {
            #expect(level.difficulty.range.contains(level.id), "level \(level.id) is \(level.difficulty)")
        }
        let avg = { (d: Difficulty) -> Double in
            let ls = Fixtures.levels.levels(in: d)
            return Double(ls.reduce(0) { $0 + $1.screws.count }) / Double(max(1, ls.count))
        }
        #expect(avg(.beginner) < avg(.easy))
        #expect(avg(.easy) < avg(.medium))
        #expect(avg(.medium) < avg(.hard))
        #expect(avg(.hard) < avg(.expert))
    }

    @Test func everyLevelHasValidWordsAndMatchingLetters() {
        for level in Fixtures.levels.levels {
            #expect(!level.words.isEmpty)
            #expect(Set(level.words).count == level.words.count)
            for word in level.words {
                #expect(Fixtures.words.contains(word), "\(word) missing from dictionary")
            }
            #expect(level.screws.map(\.letter).sorted() == level.words.joined().map(String.init).sorted())
            #expect(level.screws.allSatisfy { $0.lock < level.words.count && (1...3).contains($0.turns) })
            #expect(level.screws.allSatisfy { s in level.planks.contains { $0.id == s.plank } })
            if let limit = level.moveLimit { #expect(limit > level.minimumMoves) }
        }
    }

    @Test func noTwoLevelsShareALayout() {
        let keys = Fixtures.levels.levels.map { level in
            level.words.joined(separator: ",") + "|" + level.screws.map { "\($0.x),\($0.y)" }.joined(separator: ";")
        }
        #expect(Set(keys).count == keys.count)
    }

    @Test func everyLevelIsSolvableWithinItsMoveLimit() {
        for level in Fixtures.levels.levels {
            var engine = PuzzleEngine(level: level, dictionary: Fixtures.words)
            do { let result = engine.solveInOrder(); #expect(result, "level \(level.id) could not be solved") }
            #expect(!engine.isFailed)
            #expect(engine.movesUsed == level.minimumMoves)
        }
    }

    @Test func levelsStaySolvableWhenWordsAreSolvedOutOfOrder() {
        // Solve the last-listed formable word first whenever possible; locks must never strand the player.
        for level in Fixtures.levels.levels {
            var engine = PuzzleEngine(level: level, dictionary: Fixtures.words)
            var guardCount = 0
            while !engine.isComplete && guardCount < 20 {
                guardCount += 1
                guard let word = engine.remainingWords.reversed().first(where: { engine.canSpell($0) }) else { break }
                for ch in word {
                    if let s = engine.screws.first(where: { $0.letter == String(ch) && engine.isAccessible($0) }) {
                        engine.pull(s.id)
                    }
                }
            }
            #expect(engine.isComplete, "level \(level.id) got stuck")
        }
    }

    @Test func dictionaryValidatesWords() {
        let dict = Fixtures.words
        #expect(dict.count > 50_000)
        #expect(dict.contains("apple"))
        #expect(dict.contains("SCREW"))
        #expect(dict.contains("cats"))
        #expect(!dict.contains("xqzt"))
        #expect(!dict.contains(""))
    }

    @Test func appRequestsNoPrivacySensitivePermissions() {
        let info = Bundle.main.infoDictionary ?? [:]
        let forbidden = ["NSUserTrackingUsageDescription", "NSLocationWhenInUseUsageDescription",
                         "NSCameraUsageDescription", "NSMicrophoneUsageDescription",
                         "NSPhotoLibraryUsageDescription", "NSContactsUsageDescription",
                         "NSAppTransportSecurity", "UIBackgroundModes"]
        for key in forbidden { #expect(info[key] == nil, "\(key) should not be present") }
        #expect(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy") != nil)
    }

    @Test func allSoundsAndMusicAreBundled() {
        for effect in SoundEffect.allCases {
            #expect(Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") != nil, "\(effect.rawValue)")
        }
        #expect(Bundle.main.url(forResource: "music_loop", withExtension: "m4a") != nil)
    }
}

extension PuzzleEngine {
    func canSpell(_ word: String) -> Bool {
        var pool = screws.filter { isAccessible($0) }.map(\.letter)
        for ch in word {
            guard let i = pool.firstIndex(of: String(ch)) else { return false }
            pool.remove(at: i)
        }
        return true
    }
}
