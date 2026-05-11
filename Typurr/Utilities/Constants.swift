import Foundation

enum Constants {
    enum Typing {
        static let slidingWindowSeconds: TimeInterval = 1.5
        static let idleThresholdSeconds: TimeInterval = 0.8
        static let sleepThresholdSeconds: TimeInterval = 8
        static let calculationInterval: TimeInterval = 0.08

        static let walkMinKPM = 1
        static let runMinKPM = 60
        static let sprintMinKPM = 150

        static let hysteresisSeconds: TimeInterval = 0.0
    }

    enum Widget {
        static let defaultSize: CGFloat = 200
        static let smallSize: CGFloat = 120
        static let largeSize: CGFloat = 300
        static let defaultBottomMargin: CGFloat = 40
        static let defaultRightMargin: CGFloat = 40
    }

    enum Animation {
        static let framesPerSecond: Double = 12
        static let frameInterval: TimeInterval = 1.0 / framesPerSecond
    }

    enum AI {
        static let maxPhotos = 3
        static let generatedVariations = 6
        static let variationPrompt = "Look at this cat's face carefully. Now imagine what its FULL BODY looks like from the side — including body, all four legs, and tail. Draw the complete full-body side-view cat in the most clumsy, scribbly, and utterly pathetic way possible. White background, mouse-painted-in-MS-Paint vibe. The face should vaguely resemble the photo but drawn terribly. Keep the same fur color and pattern."
        static let poseTimeout: UInt64 = 20_000_000_000
    }

    enum App {
        static let bundleIdentifier = "com.typurr.app"
        static let appSupportDirectory = "Typurr"
        static let spritesDirectory = "sprites"
        static let profilesDirectory = "profiles"
    }
}
