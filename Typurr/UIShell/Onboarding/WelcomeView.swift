import SwiftUI

struct WelcomeView: View {
    @State private var permissionGranted = false
    @State private var pollTimer: Timer?
    var onNext: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            if let catImage = NSImage(named: "welcome_cats") {
                Image(nsImage: catImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 200)
            }

            Text("Typurr")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("타자가 빨라질수록,\n내 고양이는 더 빨리 달린다.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            VStack(spacing: 12) {
                HStack {
                    Image(systemName: permissionGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(permissionGranted ? .green : .orange)
                    Text(permissionGranted ? "접근성 권한 허용됨!" : "접근성 권한이 필요해요")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }

                if !permissionGranted {
                    Text("시스템 설정이 열리면 Typurr를 찾아서 켜주세요.\n이미 켜져 있다면 껐다가 다시 켜주세요.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    Button("시스템 설정 열기") {
                        _ = AccessibilityPermission.requestIfNeeded()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .controlSize(.regular)
                } else {
                    Button("다음") {
                        onNext()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.1)))
            .padding(.horizontal, 30)

            Spacer()
                .frame(height: 20)
        }
        .onAppear {
            permissionGranted = AccessibilityPermission.isGranted
            pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                permissionGranted = AccessibilityPermission.isGranted
            }
        }
        .onDisappear {
            pollTimer?.invalidate()
            pollTimer = nil
        }
    }
}
