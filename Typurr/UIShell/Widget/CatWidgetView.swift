import SwiftUI

struct CatWidgetView: View {
    @ObservedObject var animationController: AnimationController
    @ObservedObject var appSettings: AppSettings
    @ObservedObject var typingSpeedCalculator: TypingSpeedCalculator

    var body: some View {
        ZStack {
            if let frame = animationController.currentFrame {
                Image(nsImage: frame)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: appSettings.widgetSize, height: appSettings.widgetSize)
            }

            if animationController.currentState == .sleep {
                SleepEmotionView(widgetSize: appSettings.widgetSize)
            }
        }
    }
}

struct SleepEmotionView: View {
    let widgetSize: CGFloat
    @State private var animate = false

    var body: some View {
        ZStack {
            FloatingZzz(delay: 0.0, animate: animate, widgetSize: widgetSize)
            FloatingZzz(delay: 1.2, animate: animate, widgetSize: widgetSize)
            FloatingZzz(delay: 2.4, animate: animate, widgetSize: widgetSize)
        }
        .onAppear { animate = true }
    }
}

struct FloatingZzz: View {
    let delay: Double
    let animate: Bool
    let widgetSize: CGFloat

    @State private var visible = false
    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 0

    var body: some View {
        Text("💤")
            .font(.system(size: widgetSize * 0.15))
            .offset(x: widgetSize * 0.2, y: -widgetSize * 0.3 + offset)
            .opacity(opacity)
            .onAppear {
                guard animate else { return }
                startLoop()
            }
    }

    private func startLoop() {
        offset = 0
        opacity = 0

        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            cycle()
        }
    }

    private func cycle() {
        offset = 0
        opacity = 0

        withAnimation(.easeIn(duration: 0.4)) {
            opacity = 1.0
        }
        withAnimation(.easeOut(duration: 3.0)) {
            offset = -widgetSize * 0.4
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 1.0)) {
                opacity = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            cycle()
        }
    }
}
