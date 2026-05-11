import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var catStateMachine: CatStateMachine
    var onCatCharacterChanged: ((CatCharacter) -> Void)?

    var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("일반", systemImage: "gear")
                }

            catTab
                .tabItem {
                    Label("고양이", systemImage: "cat")
                }

            aboutTab
                .tabItem {
                    Label("정보", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 350)
    }

    private var generalTab: some View {
        Form {
            Section {
                Toggle("로그인 시 자동 실행", isOn: $appSettings.launchAtLogin)
                Toggle("사운드 효과", isOn: $appSettings.soundEnabled)
            }

            Section("위젯") {
                Picker("크기", selection: $appSettings.widgetSizeLevel) {
                    Text("작게 (120pt)").tag(0)
                    Text("보통 (200pt)").tag(1)
                    Text("크게 (300pt)").tag(2)
                }
            }

            Section("현재 상태") {
                LabeledContent("상태") {
                    Text(catStateMachine.currentState.displayName)
                }
                LabeledContent("타이핑 속도") {
                    Text("\(catStateMachine.currentKPM) KPM")
                }
            }
        }
        .padding()
    }

    private var catTab: some View {
        VStack(spacing: 16) {
            Text("고양이 선택")
                .font(.headline)

            HStack(spacing: 16) {
                ForEach(CatCharacter.allCases) { cat in
                    catCard(cat)
                }
            }

            Spacer()
        }
        .padding()
    }

    private func catCard(_ cat: CatCharacter) -> some View {
        let isSelected = appSettings.selectedCatCharacter == cat
        return VStack(spacing: 8) {
            if let img = NSImage(named: cat.previewImageName) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 80, height: 80)
            }

            Text(cat.displayName)
                .font(.subheadline)
                .fontWeight(isSelected ? .bold : .regular)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .onTapGesture {
            appSettings.selectedCatCharacter = cat
            onCatCharacterChanged?(cat)
        }
    }

    private var aboutTab: some View {
        VStack(spacing: 16) {
            Text("🐱")
                .font(.system(size: 50))

            Text("Typurr")
                .font(.title)
                .fontWeight(.bold)

            Text("v0.1.0")
                .foregroundColor(.secondary)

            Text("타자가 빨라질수록,\n내 고양이는 더 빨리 달린다.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            Text("Made with ❤️ and 🐱")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}
