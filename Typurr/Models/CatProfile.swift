import Foundation

enum CatCharacter: String, CaseIterable, Identifiable, Codable {
    case mango
    case lingo
    case lego

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lego: return "레고"
        case .lingo: return "링고"
        case .mango: return "망고"
        }
    }

    var idleNames: [String] {
        ["\(rawValue)_idle_1", "\(rawValue)_idle_2"]
    }

    var runNames: [String] {
        ["\(rawValue)_run_1", "\(rawValue)_run_2", "\(rawValue)_run_3"]
    }

    var sleepNames: [String] {
        ["\(rawValue)_sleep_1"]
    }

    var previewImageName: String {
        "\(rawValue)_idle_1"
    }
}

struct CatProfile: Codable, Identifiable {
    let id: UUID
    var name: String
    var originalPhotoFileNames: [String]
    var selectedSpriteIndex: Int
    var accessory: Accessory
    var createdAt: Date

    init(name: String, originalPhotoFileNames: [String] = []) {
        self.id = UUID()
        self.name = name
        self.originalPhotoFileNames = originalPhotoFileNames
        self.selectedSpriteIndex = 0
        self.accessory = .none
        self.createdAt = Date()
    }

    var spritesDirectoryName: String {
        id.uuidString
    }
}

enum Accessory: String, Codable, CaseIterable, Identifiable {
    case none
    case wizardHat
    case glasses
    case scarf

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none: return "없음"
        case .wizardHat: return "마법사 모자"
        case .glasses: return "안경"
        case .scarf: return "목도리"
        }
    }
}
