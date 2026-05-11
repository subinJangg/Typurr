import AppKit

protocol ImageGenerationService {
    func generateVariations(from photo: NSImage, count: Int) async throws -> [NSImage]
    func generatePoses(from selectedImage: NSImage) async throws -> [CatState: NSImage]
}

enum AIGenerationError: LocalizedError {
    case networkError(Error)
    case invalidResponse
    case generationFailed(String)
    case imageEncodingFailed
    case timeout

    var errorDescription: String? {
        switch self {
        case .networkError(let error): return "네트워크 오류: \(error.localizedDescription)"
        case .invalidResponse: return "API 응답을 처리할 수 없습니다"
        case .generationFailed(let msg): return "이미지 생성 실패: \(msg)"
        case .imageEncodingFailed: return "이미지를 변환할 수 없습니다"
        case .timeout: return "응답 시간이 초과되었습니다"
        }
    }
}

final class GeminiGenerationService: ImageGenerationService {
    private let model = "gemini-2.0-flash-preview-image-generation"
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models"
    private let apiKey = Secrets.geminiApiKey

    func generateVariations(from photo: NSImage, count: Int) async throws -> [NSImage] {
        let base64Image = try await MainActor.run { try encodeImage(photo) }

        let prompts = [
            Constants.AI.variationPrompt,
            Constants.AI.variationPrompt + " Make it extra wobbly and round.",
            Constants.AI.variationPrompt + " Add tiny sparkle eyes.",
            Constants.AI.variationPrompt + " Make the proportions hilariously wrong — huge head, tiny body.",
            Constants.AI.variationPrompt + " Draw it as if a 5-year-old tried their best.",
            Constants.AI.variationPrompt + " Make it look like a chubby blob version."
        ]

        let actualCount = min(count, prompts.count)

        return try await withThrowingTaskGroup(of: (Int, NSImage?).self) { group in
            for i in 0..<actualCount {
                group.addTask {
                    do {
                        let image = try await self.callGeminiAPI(base64Image: base64Image, prompt: prompts[i])
                        return (i, image)
                    } catch {
                        return (i, nil)
                    }
                }
            }

            var results = [(Int, NSImage)]()
            for try await (index, image) in group {
                if let image = image {
                    results.append((index, image))
                }
            }

            results.sort { $0.0 < $1.0 }
            return results.map { $0.1 }
        }
    }

    func generatePoses(from selectedImage: NSImage) async throws -> [CatState: NSImage] {
        let base64Image = try await MainActor.run { try encodeImage(selectedImage) }

        return try await withThrowingTaskGroup(of: (CatState, NSImage?).self) { group in
            for state in CatState.allCases {
                group.addTask {
                    do {
                        let prompt = self.posePrompt(for: state)
                        let image = try await self.callGeminiAPI(base64Image: base64Image, prompt: prompt)
                        return (state, image)
                    } catch {
                        return (state, nil)
                    }
                }
            }

            var results: [CatState: NSImage] = [:]
            for try await (state, image) in group {
                if let image = image {
                    results[state] = image
                }
            }

            for state in CatState.allCases where results[state] == nil {
                results[state] = selectedImage
            }

            return results
        }
    }

    private func posePrompt(for state: CatState) -> String {
        let base = "Look at this cat character. Redraw it in the EXACT same clumsy scribbly MS-Paint style, same colors, same face. White background. Full body side view."
        switch state {
        case .idle:
            return base + " The cat is sitting still on the ground, looking calm and relaxed. Tail wrapped around its body."
        case .walk:
            return base + " The cat is walking slowly to the right. One front leg and opposite back leg forward. Relaxed posture."
        case .run:
            return base + " The cat is running to the right. Legs stretched out mid-stride. Body leaning forward."
        case .sprint:
            return base + " The cat is sprinting at FULL SPEED to the right! All legs extended, body stretched long. Add 2-3 horizontal motion lines behind it."
        case .sleep:
            return base + " The cat is curled up in a ball sleeping. Eyes closed (drawn as two horizontal lines). Tiny 'zzz' floating above."
        }
    }

    private func callGeminiAPI(base64Image: String, prompt: String) async throws -> NSImage {
        let url = URL(string: "\(baseURL)/\(model):generateContent?key=\(apiKey)")!

        let body: [String: Any] = [
            "contents": [[
                "parts": [
                    ["inlineData": ["mimeType": "image/jpeg", "data": base64Image]],
                    ["text": prompt]
                ]
            ]],
            "generationConfig": [
                "responseModalities": ["IMAGE", "TEXT"]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIGenerationError.invalidResponse
        }

        if httpResponse.statusCode != 200 {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIGenerationError.generationFailed("HTTP \(httpResponse.statusCode): \(errorBody)")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            throw AIGenerationError.invalidResponse
        }

        for part in parts {
            if let inlineData = part["inlineData"] as? [String: Any],
               let base64String = inlineData["data"] as? String,
               let imageData = Data(base64Encoded: base64String),
               let image = NSImage(data: imageData) {
                return image
            }
        }

        throw AIGenerationError.invalidResponse
    }

    private func encodeImage(_ image: NSImage) throws -> String {
        let maxDimension: CGFloat = 512

        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw AIGenerationError.imageEncodingFailed
        }

        let width = cgImage.width
        let height = cgImage.height

        let targetWidth: Int
        let targetHeight: Int

        if max(width, height) > Int(maxDimension) {
            let scale = maxDimension / CGFloat(max(width, height))
            targetWidth = Int(CGFloat(width) * scale)
            targetHeight = Int(CGFloat(height) * scale)
        } else {
            targetWidth = width
            targetHeight = height
        }

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil,
                width: targetWidth,
                height: targetHeight,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw AIGenerationError.imageEncodingFailed
        }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))

        guard let resizedCGImage = context.makeImage() else {
            throw AIGenerationError.imageEncodingFailed
        }

        let bitmapRep = NSBitmapImageRep(cgImage: resizedCGImage)
        guard let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            throw AIGenerationError.imageEncodingFailed
        }

        return jpegData.base64EncodedString()
    }
}
