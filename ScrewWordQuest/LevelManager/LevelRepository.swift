import Foundation

/// Loads the 100 bundled levels from `levels.json`.
struct LevelRepository: Sendable {
    let levels: [LevelData]

    var count: Int { levels.count }

    func level(_ id: Int) -> LevelData? {
        levels.indices.contains(id - 1) && levels[id - 1].id == id ? levels[id - 1] : levels.first { $0.id == id }
    }

    func levels(in difficulty: Difficulty) -> [LevelData] {
        levels.filter { $0.difficulty == difficulty }
    }

    enum LoadError: Error { case missingResource, corrupt(String) }

    static func loadBundled(bundle: Bundle = .main) throws -> LevelRepository {
        guard let url = bundle.url(forResource: "levels", withExtension: "json") else { throw LoadError.missingResource }
        do {
            let data = try Data(contentsOf: url)
            let pack = try JSONDecoder().decode(LevelPack.self, from: data)
            return LevelRepository(levels: pack.levels.sorted { $0.id < $1.id })
        } catch {
            throw LoadError.corrupt(String(describing: error))
        }
    }
}
