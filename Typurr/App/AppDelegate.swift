import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let appSettings = AppSettings.shared
    let typingSpeedCalculator = TypingSpeedCalculator()
    let catStateMachine = CatStateMachine()
    lazy var animationController = AnimationController(character: appSettings.selectedCatCharacter)

    private var keyEventMonitor: KeyEventMonitor?
    private var desktopWidgetPanel: DesktopWidgetPanel?
    private var menubarController: MenubarController?
    private var onboardingWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSLog("[Typurr] applicationDidFinishLaunching started")
        setupPipeline()

        if appSettings.onboardingCompleted {
            NSLog("[Typurr] Onboarding completed, starting widget")
            startWidget()
        } else {
            NSLog("[Typurr] Showing onboarding")
            showOnboarding()
        }

        NSLog("[Typurr] Creating MenubarController")
        menubarController = MenubarController(
            appSettings: appSettings,
            catStateMachine: catStateMachine,
            onShowOnboarding: { [weak self] in self?.showOnboarding() },
            onToggleWidget: { [weak self] in self?.toggleWidget() },
            onShowSettings: { [weak self] in self?.showSettings() },
            onMoveWidget: { [weak self] in self?.toggleDragMode() },
            onQuit: { NSApp.terminate(nil) }
        )
        NSLog("[Typurr] MenubarController created: \(menubarController != nil)")
    }

    private func setupPipeline() {
        typingSpeedCalculator.$kpm
            .receive(on: RunLoop.main)
            .sink { [weak self] kpm in
                self?.catStateMachine.updateKPM(kpm)
                self?.animationController.updateKPM(kpm)
            }
            .store(in: &cancellables)

        catStateMachine.$currentState
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                self?.animationController.transition(to: state)
            }
            .store(in: &cancellables)
    }

    func startWidget() {
        guard desktopWidgetPanel == nil else { return }
        NSLog("[Typurr] startWidget called")

        _ = AccessibilityPermission.requestIfNeeded()

        NSLog("[Typurr] Starting input monitoring")
        startInputMonitoring()

        NSLog("[Typurr] Creating panel")
        let panel = DesktopWidgetPanel(appSettings: appSettings)
        let widgetView = CatWidgetView(animationController: animationController, appSettings: appSettings, typingSpeedCalculator: typingSpeedCalculator)
        panel.contentView = NSHostingView(rootView: widgetView)
        panel.orderFront(nil)
        desktopWidgetPanel = panel
        NSLog("[Typurr] Widget started, panel visible")
    }

    private func startInputMonitoring() {
        guard keyEventMonitor == nil else { return }
        keyEventMonitor = KeyEventMonitor { [weak self] in
            self?.typingSpeedCalculator.recordKeyPress()
        }
        keyEventMonitor?.start()
    }

    private func stopInputMonitoring() {
        keyEventMonitor?.stop()
        keyEventMonitor = nil
    }

    func toggleWidget() {
        appSettings.widgetVisible.toggle()
        if appSettings.widgetVisible {
            startInputMonitoring()
            desktopWidgetPanel?.orderFront(nil)
        } else {
            stopInputMonitoring()
            desktopWidgetPanel?.orderOut(nil)
        }
    }

    func showSettings() {
        if let existing = settingsWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView(onCatCharacterChanged: { [weak self] cat in
                self?.animationController.switchCharacter(cat)
            })
            .environmentObject(appSettings)
            .environmentObject(catStateMachine)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 350),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Typurr 설정"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: settingsView)
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
    }

    func showOnboarding() {
        if let existing = onboardingWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let onboardingView = OnboardingContainerView(onComplete: { [weak self] cat in
            self?.animationController.switchCharacter(cat)
            self?.completeOnboarding()
        })

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 600),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Typurr"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: onboardingView)
        window.center()
        window.delegate = self
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        onboardingWindow = window
    }

    private var dragMode = false

    func toggleDragMode() {
        dragMode.toggle()
        if dragMode {
            desktopWidgetPanel?.enableDrag()
        } else {
            desktopWidgetPanel?.disableDrag()
        }
    }

    private func completeOnboarding() {
        guard !appSettings.onboardingCompleted else { return }
        NSLog("[Typurr] Onboarding completed")
        appSettings.onboardingCompleted = true
        onboardingWindow?.close()
        onboardingWindow = nil
        startWidget()
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              window === onboardingWindow else { return }
        completeOnboarding()
    }
}
