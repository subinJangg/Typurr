import Foundation

enum CatState: String, CaseIterable {
    case idle
    case walk
    case run
    case sprint
    case sleep

    var displayName: String {
        switch self {
        case .idle: return "가만히"
        case .walk: return "어슬렁"
        case .run: return "달리기"
        case .sprint: return "전력질주"
        case .sleep: return "잠자기"
        }
    }

    var frameCount: Int {
        switch self {
        case .idle: return 4
        case .walk: return 6
        case .run: return 6
        case .sprint: return 6
        case .sleep: return 4
        }
    }

    var animationSpeed: TimeInterval {
        switch self {
        case .idle: return 1.0 / 4
        case .walk: return 1.0 / 8
        case .run: return 1.0 / 12
        case .sprint: return 1.0 / 16
        case .sleep: return 1.0 / 2
        }
    }

    static func from(kpm: Int) -> CatState {
        switch kpm {
        case 0: return .idle
        case 1..<Constants.Typing.runMinKPM: return .walk
        case Constants.Typing.runMinKPM..<Constants.Typing.sprintMinKPM: return .run
        default: return .sprint
        }
    }
}
