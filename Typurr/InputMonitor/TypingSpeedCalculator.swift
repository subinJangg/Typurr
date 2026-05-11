import Foundation
import Combine

final class TypingSpeedCalculator: ObservableObject {
    @Published private(set) var kpm: Int = 0

    private var timestamps: [Date] = []
    private var timer: Timer?
    private let lock = NSLock()

    init() {
        timer = Timer.scheduledTimer(
            withTimeInterval: Constants.Typing.calculationInterval,
            repeats: true
        ) { [weak self] _ in
            self?.calculate()
        }
    }

    deinit {
        timer?.invalidate()
    }

    func recordKeyPress() {
        let now = Date()
        let windowStart = now.addingTimeInterval(-Constants.Typing.slidingWindowSeconds)

        lock.lock()
        timestamps.append(now)
        timestamps.removeAll { $0 < windowStart }
        let count = timestamps.count
        lock.unlock()

        let minuteFraction = Constants.Typing.slidingWindowSeconds / 60.0
        let newKPM = max(Int(Double(count) / minuteFraction), 1)
        DispatchQueue.main.async {
            self.kpm = newKPM
        }
    }

    private func calculate() {
        let now = Date()
        let windowStart = now.addingTimeInterval(-Constants.Typing.slidingWindowSeconds)

        lock.lock()
        timestamps.removeAll { $0 < windowStart }
        let count = timestamps.count
        lock.unlock()

        let minuteFraction = Constants.Typing.slidingWindowSeconds / 60.0
        let newKPM = Int(Double(count) / minuteFraction)

        if newKPM != kpm {
            DispatchQueue.main.async {
                self.kpm = newKPM
            }
        }
    }
}
