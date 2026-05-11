import AppKit

final class AssetStore {
    static let shared = AssetStore()

    private let fileManager = FileManager.default
    private let baseURL: URL

    private init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        baseURL = appSupport.appendingPathComponent(Constants.App.appSupportDirectory)
        try? fileManager.createDirectory(at: baseURL, withIntermediateDirectories: true)
    }

    var spritesDirectory: URL {
        let dir = baseURL.appendingPathComponent(Constants.App.spritesDirectory)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var profilesDirectory: URL {
        let dir = baseURL.appendingPathComponent(Constants.App.profilesDirectory)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func saveSprite(_ image: NSImage, catId: String, state: CatState) -> URL? {
        let catDir = spritesDirectory.appendingPathComponent(catId)
        try? fileManager.createDirectory(at: catDir, withIntermediateDirectories: true)

        let url = catDir.appendingPathComponent("\(state.rawValue).png")
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            return nil
        }

        try? pngData.write(to: url)
        return url
    }

    func loadSprite(catId: String, state: CatState) -> NSImage? {
        let url = spritesDirectory
            .appendingPathComponent(catId)
            .appendingPathComponent("\(state.rawValue).png")

        guard fileManager.fileExists(atPath: url.path) else { return nil }
        return NSImage(contentsOf: url)
    }

    func loadProfile(id: String) -> CatProfile? {
        let url = profilesDirectory.appendingPathComponent("\(id).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(CatProfile.self, from: data)
    }

    func saveProfile(_ profile: CatProfile) {
        let url = profilesDirectory.appendingPathComponent("\(profile.id.uuidString).json")
        guard let data = try? JSONEncoder().encode(profile) else { return }
        try? data.write(to: url)
    }

    func allProfiles() -> [CatProfile] {
        guard let files = try? fileManager.contentsOfDirectory(
            at: profilesDirectory,
            includingPropertiesForKeys: nil
        ) else { return [] }

        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { url in
                guard let data = try? Data(contentsOf: url) else { return nil }
                return try? JSONDecoder().decode(CatProfile.self, from: data)
            }
    }
}
