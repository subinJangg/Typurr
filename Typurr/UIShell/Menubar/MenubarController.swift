import AppKit
import SwiftUI

final class MenubarController: NSObject {
    private var statusItem: NSStatusItem?
    private let onShowOnboarding: () -> Void
    private let onToggleWidget: () -> Void
    private let onShowSettings: () -> Void
    private let onMoveWidget: () -> Void
    private let onQuit: () -> Void
    private let appSettings: AppSettings
    private var isDragging = false

    init(
        appSettings: AppSettings,
        catStateMachine: CatStateMachine,
        onShowOnboarding: @escaping () -> Void,
        onToggleWidget: @escaping () -> Void,
        onShowSettings: @escaping () -> Void,
        onMoveWidget: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.appSettings = appSettings
        self.onShowOnboarding = onShowOnboarding
        self.onToggleWidget = onToggleWidget
        self.onShowSettings = onShowSettings
        self.onMoveWidget = onMoveWidget
        self.onQuit = onQuit
        super.init()

        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = "🐱"
        }
        statusItem.menu = buildMenu()
        self.statusItem = statusItem
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let toggleTitle = appSettings.widgetVisible ? "위젯 숨기기" : "위젯 보이기"
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(handleToggleWidget), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let moveTitle = isDragging ? "위치 고정하기" : "위치 이동하기"
        let moveItem = NSMenuItem(title: moveTitle, action: #selector(handleMoveWidget), keyEquivalent: "")
        moveItem.target = self
        menu.addItem(moveItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "설정...", action: #selector(handleShowSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let onboardingItem = NSMenuItem(title: "온보딩 다시보기", action: #selector(handleShowOnboarding), keyEquivalent: "")
        onboardingItem.target = self
        menu.addItem(onboardingItem)

        let resetItem = NSMenuItem(title: "초기화 (온보딩부터 다시)", action: #selector(handleReset), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "종료", action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        menu.delegate = self
        return menu
    }

    @objc private func handleToggleWidget() { onToggleWidget() }
    @objc private func handleShowSettings() { onShowSettings() }
    @objc private func handleShowOnboarding() { onShowOnboarding() }
    @objc private func handleMoveWidget() {
        isDragging.toggle()
        onMoveWidget()
    }
    @objc private func handleReset() {
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
            UserDefaults.standard.synchronize()
        }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["-n", Bundle.main.bundlePath]
        try? task.run()
        NSApp.terminate(nil)
    }
    @objc private func handleQuit() { onQuit() }
}

extension MenubarController: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        let rebuilt = buildMenu()
        for item in rebuilt.items {
            rebuilt.removeItem(item)
            menu.addItem(item)
        }
    }
}
