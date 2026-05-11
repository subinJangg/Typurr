import SwiftUI

struct MenubarPopoverView: View {
    @ObservedObject var appSettings: AppSettings
    @ObservedObject var catStateMachine: CatStateMachine
    let onShowOnboarding: () -> Void
    let onToggleWidget: () -> Void
    let onShowSettings: () -> Void
    let onQuit: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            header
            Divider()
            statusSection
            Divider()
            controlsSection
            Divider()
            bottomButtons
        }
        .padding()
        .frame(width: 280)
    }

    private var header: some View {
        HStack {
            Text("🐱")
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text("Typurr")
                    .font(.headline)
                Text(appSettings.activeCatId.isEmpty ? "고양이 없음" : "활성")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
    }

    private var statusSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("상태: \(catStateMachine.currentState.displayName)")
                    .font(.subheadline)
                Text("속도: \(catStateMachine.currentKPM) KPM")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            stateEmoji
                .font(.title)
        }
    }

    private var stateEmoji: Text {
        switch catStateMachine.currentState {
        case .idle: return Text("🐱")
        case .walk: return Text("🐈")
        case .run: return Text("💨")
        case .sprint: return Text("⚡")
        case .sleep: return Text("😴")
        }
    }

    private var controlsSection: some View {
        VStack(spacing: 8) {
            Toggle("위젯 표시", isOn: Binding(
                get: { appSettings.widgetVisible },
                set: { _ in onToggleWidget() }
            ))

            Picker("크기", selection: $appSettings.widgetSizeLevel) {
                Text("작게").tag(0)
                Text("보통").tag(1)
                Text("크게").tag(2)
            }
            .pickerStyle(.segmented)
        }
    }

    private var bottomButtons: some View {
        VStack(spacing: 8) {
            HStack {
                Button("온보딩 다시보기") {
                    onShowOnboarding()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("설정") {
                    onShowSettings()
                }
                .buttonStyle(.bordered)
            }

            HStack {
                Spacer()
                Button("종료") {
                    onQuit()
                }
                .foregroundColor(.red)
            }
        }
    }
}
