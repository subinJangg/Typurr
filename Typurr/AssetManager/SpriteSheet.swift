import AppKit

struct SpriteSheet {
    let catId: String
    var frames: [CatState: [NSImage]]

    init(catId: String) {
        self.catId = catId
        self.frames = [:]
    }

    mutating func load() {
        let store = AssetStore.shared
        for state in CatState.allCases {
            if let image = store.loadSprite(catId: catId, state: state) {
                frames[state] = [image]
            }
        }
    }

    func image(for state: CatState, frameIndex: Int) -> NSImage? {
        guard let stateFrames = frames[state], !stateFrames.isEmpty else { return nil }
        return stateFrames[frameIndex % stateFrames.count]
    }
}
