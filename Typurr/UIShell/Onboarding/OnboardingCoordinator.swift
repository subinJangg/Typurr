import SwiftUI

struct OnboardingContainerView: View {
    @State private var step: OnboardingStep = .permission
    var onComplete: ((CatCharacter) -> Void)?

    enum OnboardingStep {
        case permission
        case catSelection
    }

    var body: some View {
        Group {
            switch step {
            case .permission:
                WelcomeView(onNext: {
                    withAnimation {
                        step = .catSelection
                    }
                })
            case .catSelection:
                CatSelectionView(onComplete: { cat in
                    onComplete?(cat)
                })
            }
        }
        .frame(width: 480, height: 560)
    }
}
