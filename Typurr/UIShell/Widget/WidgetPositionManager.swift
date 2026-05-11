import AppKit

final class WidgetPositionManager {
    private let panel: DesktopWidgetPanel
    private let appSettings: AppSettings

    init(panel: DesktopWidgetPanel, appSettings: AppSettings) {
        self.panel = panel
        self.appSettings = appSettings
    }

    func resetToDefault() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let screenFrame = screen.visibleFrame
        let size = appSettings.widgetSize

        let x = screenFrame.maxX - size - Constants.Widget.defaultRightMargin
        let y = screenFrame.minY + Constants.Widget.defaultBottomMargin

        panel.setFrame(
            NSRect(x: x, y: y, width: size, height: size),
            display: true,
            animate: true
        )
        panel.savePosition()
    }

    func ensureOnScreen() {
        guard let screen = screenContainingPanel() else { return }
        let screenFrame = screen.visibleFrame
        var frame = panel.frame

        if frame.maxX > screenFrame.maxX {
            frame.origin.x = screenFrame.maxX - frame.width
        }
        if frame.minX < screenFrame.minX {
            frame.origin.x = screenFrame.minX
        }
        if frame.maxY > screenFrame.maxY {
            frame.origin.y = screenFrame.maxY - frame.height
        }
        if frame.minY < screenFrame.minY {
            frame.origin.y = screenFrame.minY
        }

        panel.setFrame(frame, display: true)
        panel.savePosition()
    }

    private func screenContainingPanel() -> NSScreen? {
        let panelCenter = NSPoint(
            x: panel.frame.midX,
            y: panel.frame.midY
        )
        for screen in NSScreen.screens {
            if screen.frame.contains(panelCenter) {
                return screen
            }
        }
        return NSScreen.main ?? NSScreen.screens.first
    }
}
