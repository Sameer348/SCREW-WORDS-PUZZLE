import Foundation

/// Offline English word list bundled as `words.txt` (one lowercase word per line).
struct WordDictionary: WordValidating {
    private let words: Set<String>

    var count: Int { words.count }

    init(words: Set<String>) {
        self.words = words
    }

    func contains(_ word: String) -> Bool {
        words.contains(word.lowercased())
    }

    enum LoadError: Error { case missingResource, unreadable }

    /// Loads the bundled list. Runs off the main thread when called from a detached task.
    static func loadBundled(bundle: Bundle = .main) throws -> WordDictionary {
        guard let url = bundle.url(forResource: "words", withExtension: "txt") else { throw LoadError.missingResource }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { throw LoadError.unreadable }
        var set = Set<String>(minimumCapacity: 130_000)
        text.enumerateLines { line, _ in
            if !line.isEmpty { set.insert(line) }
        }
        return WordDictionary(words: set)
    }
}

/// Validator used until the full list has loaded: accepts only the level's own target words.
struct TargetOnlyDictionary: WordValidating {
    let words: Set<String>
    func contains(_ word: String) -> Bool { words.contains(word.lowercased()) }
}
