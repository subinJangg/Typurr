import SwiftUI

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    @AppStorage("launchAtLogin") var launchAtLogin = false
    @AppStorage("widgetVisible") var widgetVisible = true
    @AppStorage("widgetX") var widgetX: Double = -1
    @AppStorage("widgetY") var widgetY: Double = -1
    @AppStorage("widgetSizeLevel") var widgetSizeLevel: Int = 1 // 0=small, 1=medium, 2=large
    @AppStorage("soundEnabled") var soundEnabled = false
    @AppStorage("onboardingCompleted") var onboardingCompleted = false
    @AppStorage("activeCatId") var activeCatId: String = ""
    @AppStorage("selectedCatCharacter") var selectedCatCharacterRaw: String = CatCharacter.lego.rawValue

    var selectedCatCharacter: CatCharacter {
        get { CatCharacter(rawValue: selectedCatCharacterRaw) ?? .lego }
        set { selectedCatCharacterRaw = newValue.rawValue }
    }

    var widgetSize: CGFloat {
        switch widgetSizeLevel {
        case 0: return Constants.Widget.smallSize
        case 2: return Constants.Widget.largeSize
        default: return Constants.Widget.defaultSize
        }
    }

    private init() {}
}
