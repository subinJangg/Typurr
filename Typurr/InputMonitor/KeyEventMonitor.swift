import AppKit

final class KeyEventMonitor {
    private var globalMonitor: Any?
    private var permissionTimer: Timer?
    private let onKeyPress: () -> Void

    init(onKeyPress: @escaping () -> Void) {
        self.onKeyPress = onKeyPress
    }

    deinit {
        stop()
    }

    func start() {
        guard globalMonitor == nil else { return }

        guard AccessibilityPermission.isGranted else {
            _ = AccessibilityPermission.requestIfNeeded()
            startPermissionPolling()
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.startMonitoring()
        }
    }

    func stop() {
        permissionTimer?.invalidate()
        permissionTimer = nil

        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
    }

    var isRunning: Bool {
        globalMonitor != nil
    }

    private func startPermissionPolling() {
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
            if AccessibilityPermission.isGranted {
                timer.invalidate()
                self?.permissionTimer = nil
                DispatchQueue.main.async {
                    self?.startMonitoring()
                }
            }
        }
    }

    private func startMonitoring() {
        guard globalMonitor == nil else { return }
        let callback = onKeyPress
        NSLog("[Typurr] Accessibility granted: \(AccessibilityPermission.isGranted)")
        let monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { _ in
            NSLog("[Typurr] KEY EVENT received!")
            DispatchQueue.main.async {
                callback()
            }
        }
        if let monitor = monitor {
            globalMonitor = monitor
            NSLog("[Typurr] Key event monitoring started")
        } else {
            NSLog("[Typurr] Failed to create event monitor - accessibility may not be granted")
        }
    }
}
