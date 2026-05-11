import AppKit
import Combine

final class AnimationController: ObservableObject {
    @Published private(set) var currentFrame: NSImage?
    @Published private(set) var currentState: CatState = .idle

    private var idleFrames: [NSImage] = []
    private var runFrames: [NSImage] = []
    private var sleepFrames: [NSImage] = []
    private var frameIndex: Int = 0
    private var timer: Timer?
    private var currentKPM: Int = 0
    private(set) var currentCharacter: CatCharacter

    init(character: CatCharacter = .lego) {
        self.currentCharacter = character
        loadSprites(for: character)
    }

    func switchCharacter(_ character: CatCharacter) {
        guard character != currentCharacter else { return }
        currentCharacter = character
        frameIndex = 0
        loadSprites(for: character)
    }

    func updateKPM(_ kpm: Int) {
        let changed = kpm != currentKPM
        currentKPM = kpm
        if changed {
            restartTimer()
        }
    }

    func transition(to state: CatState) {
        let stateChanged = state != currentState
        currentState = state

        if stateChanged {
            frameIndex = 0
        }

        restartTimer()
    }

    private func restartTimer() {
        timer?.invalidate()
        let speed = animationSpeed()
        timer = Timer.scheduledTimer(
            withTimeInterval: speed,
            repeats: false
        ) { [weak self] _ in
            self?.advanceFrame()
        }
    }

    private func animationSpeed() -> TimeInterval {
        switch currentState {
        case .sleep:
            return 0.5
        case .idle:
            return 0.35
        case .walk, .run, .sprint:
            // KPM 1 → 0.30s (느긋), KPM 200+ → 0.04s (전력질주)
            let slowest = 0.30
            let fastest = 0.04
            let kpm = Double(currentKPM)
            let t = min(kpm / 200.0, 1.0)
            let eased = t * t
            return slowest - (slowest - fastest) * eased
        }
    }

    private func advanceFrame() {
        let frames = activeFrames()
        guard !frames.isEmpty else { return }
        frameIndex = (frameIndex + 1) % frames.count
        currentFrame = frames[frameIndex]
        restartTimer()
    }

    private func activeFrames() -> [NSImage] {
        switch currentState {
        case .idle:
            return idleFrames
        case .walk, .run, .sprint:
            return runFrames
        case .sleep:
            return sleepFrames
        }
    }

    private func loadSprites(for character: CatCharacter) {
        idleFrames = character.idleNames.compactMap { loadAndProcess($0) }
        runFrames = character.runNames.compactMap { loadAndProcess($0) }
        sleepFrames = character.sleepNames.compactMap { loadAndProcess($0) }

        if let first = idleFrames.first {
            currentFrame = first
        }

        NSLog("[Typurr] Sprites loaded for \(character.rawValue): idle=\(idleFrames.count) run=\(runFrames.count) sleep=\(sleepFrames.count)")
    }

    private func loadAndProcess(_ name: String) -> NSImage? {
        guard let image = NSImage(named: name) else { return nil }
        return Self.processImage(image)
    }

    private static func processImage(_ image: NSImage) -> NSImage? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }

        let maxDim = 200
        let origW = cgImage.width
        let origH = cgImage.height
        let scale = min(Double(maxDim) / Double(origW), Double(maxDim) / Double(origH), 1.0)
        let newW = Int(round(Double(origW) * scale))
        let newH = Int(round(Double(origH) * scale))

        guard let context = CGContext(
            data: nil,
            width: newW,
            height: newH,
            bitsPerComponent: 8,
            bytesPerRow: newW * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: newW, height: newH))

        guard let data = context.data else { return image }
        let pixels = data.bindMemory(to: UInt8.self, capacity: newW * newH * 4)

        let threshold: UInt8 = 230
        var visited = [Bool](repeating: false, count: newW * newH)
        var queue = [Int]()

        // 가장자리 픽셀 중 흰색인 것을 시작점으로 추가
        for x in 0..<newW {
            for y in [0, newH - 1] {
                let idx = y * newW + x
                if Self.isWhite(pixels, at: idx, threshold: threshold) {
                    queue.append(idx)
                    visited[idx] = true
                }
            }
        }
        for y in 0..<newH {
            for x in [0, newW - 1] {
                let idx = y * newW + x
                if !visited[idx] && Self.isWhite(pixels, at: idx, threshold: threshold) {
                    queue.append(idx)
                    visited[idx] = true
                }
            }
        }

        // BFS: 가장자리에서 연결된 흰색 픽셀만 투명 처리
        var head = 0
        while head < queue.count {
            let idx = queue[head]
            head += 1
            pixels[idx * 4 + 3] = 0

            let x = idx % newW
            let y = idx / newW
            let neighbors = [(x-1, y), (x+1, y), (x, y-1), (x, y+1)]
            for (nx, ny) in neighbors {
                guard nx >= 0, nx < newW, ny >= 0, ny < newH else { continue }
                let nIdx = ny * newW + nx
                guard !visited[nIdx] else { continue }
                if Self.isWhite(pixels, at: nIdx, threshold: threshold) {
                    visited[nIdx] = true
                    queue.append(nIdx)
                }
            }
        }

        guard let processed = context.makeImage() else { return image }
        return NSImage(cgImage: processed, size: NSSize(width: newW, height: newH))
    }

    private static func isWhite(_ pixels: UnsafeMutablePointer<UInt8>, at idx: Int, threshold: UInt8) -> Bool {
        let offset = idx * 4
        return pixels[offset] >= threshold && pixels[offset + 1] >= threshold && pixels[offset + 2] >= threshold
    }
}
