import SwiftUI

struct CatSelectionView: View {
    @State private var selected: CatCharacter = AppSettings.shared.selectedCatCharacter
    var onComplete: (CatCharacter) -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("고양이를 골라주세요!")
                .font(.title2)
                .fontWeight(.bold)

            Text("함께 달릴 고양이를 선택하세요")
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack(spacing: 20) {
                ForEach(CatCharacter.allCases) { cat in
                    catCard(cat)
                }
            }

            Spacer()

            Button("시작하기") {
                AppSettings.shared.selectedCatCharacter = selected
                onComplete(selected)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Spacer()
                .frame(height: 20)
        }
    }

    private func catCard(_ cat: CatCharacter) -> some View {
        let isSelected = selected == cat
        return VStack(spacing: 8) {
            if let img = NSImage(named: cat.previewImageName) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 100, height: 100)
            }

            Text(cat.displayName)
                .font(.headline)
                .fontWeight(isSelected ? .bold : .regular)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 3)
        )
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: selected)
        .onTapGesture {
            selected = cat
        }
    }
}
