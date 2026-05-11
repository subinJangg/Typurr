import Foundation
import Combine

final class CatStateMachine: ObservableObject {
    @Published private(set) var currentState: CatState = .idle
    @Published private(set) var currentKPM: Int = 0

    private var lastInputTime = Date()
    private var idleTimer: Timer?

    init() {
        idleTimer = Timer.scheduledTimer(
            withTimeInterval: 0.5,
            repeats: true
        ) { [weak self] _ in
            self?.checkIdleAndSleep()
        }
    }

    deinit {
        idleTimer?.invalidate()
    }

    func updateKPM(_ kpm: Int) {
        currentKPM = kpm
        if kpm > 0 {
            lastInputTime = Date()
        }
        let targetState = CatState.from(kpm: kpm)
        if targetState != currentState {
            currentState = targetState
        }
    }

    private func checkIdleAndSleep() {
        guard currentKPM == 0 else { return }
        let elapsed = Date().timeIntervalSince(lastInputTime)

        if currentState == .idle && elapsed >= Constants.Typing.sleepThresholdSeconds {
            currentState = .sleep
        }
    }
}
