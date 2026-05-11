import SwiftUI

@main
struct TypurrApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(onCatCharacterChanged: { [weak appDelegate] cat in
                appDelegate?.animationController.switchCharacter(cat)
            })
                .environmentObject(appDelegate.appSettings)
                .environmentObject(appDelegate.catStateMachine)
        }
    }
}
