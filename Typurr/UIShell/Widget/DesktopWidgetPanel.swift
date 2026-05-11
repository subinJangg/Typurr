import AppKit

final class DesktopWidgetPanel: NSPanel {
    private let appSettings: AppSettings

    init(appSettings: AppSettings) {
        self.appSettings = appSettings

        let size = appSettings.widgetSize
        let screen = NSScreen.main ?? NSScreen.screens.first
        let screenFrame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let x: CGFloat
        let y: CGFloat

        if appSettings.widgetX >= 0 && appSettings.widgetY >= 0 {
            x = appSettings.widgetX
            y = appSettings.widgetY
        } else {
            x = screenFrame.maxX - size - Constants.Widget.defaultRightMargin
            y = screenFrame.minY + Constants.Widget.defaultBottomMargin
        }

        let frame = NSRect(x: x, y: y, width: size, height: size)

        super.init(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        self.isFloatingPanel = true
        self.level = .floating
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.ignoresMouseEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        self.isMovableByWindowBackground = false
        self.animationBehavior = .none

        ensureOnScreen()
    }

    func updateSize() {
        let size = appSettings.widgetSize
        let frame = self.frame
        setFrame(
            NSRect(x: frame.origin.x, y: frame.origin.y, width: size, height: size),
            display: true
        )
    }

    func savePosition() {
        let origin = frame.origin
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let screenFrame = screen.visibleFrame

        if screenFrame.contains(NSPoint(x: origin.x + frame.width / 2, y: origin.y + frame.height / 2)) {
            appSettings.widgetX = origin.x
            appSettings.widgetY = origin.y
        }
    }

    func enableDrag() {
        ignoresMouseEvents = false
        isMovableByWindowBackground = true
        backgroundColor = NSColor.white.withAlphaComponent(0.1)
    }

    func disableDrag() {
        ignoresMouseEvents = true
        isMovableByWindowBackground = false
        backgroundColor = .clear
        savePosition()
    }

    private func ensureOnScreen() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let screenFrame = screen.visibleFrame
        var panelFrame = self.frame

        if panelFrame.maxX > screenFrame.maxX {
            panelFrame.origin.x = screenFrame.maxX - panelFrame.width
        }
        if panelFrame.minX < screenFrame.minX {
            panelFrame.origin.x = screenFrame.minX
        }
        if panelFrame.maxY > screenFrame.maxY {
            panelFrame.origin.y = screenFrame.maxY - panelFrame.height
        }
        if panelFrame.minY < screenFrame.minY {
            panelFrame.origin.y = screenFrame.minY
        }

        if panelFrame != self.frame {
            setFrame(panelFrame, display: true)
            savePosition()
        }
    }
}
