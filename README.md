# 🐱 Typurr

> 타자가 빨라질수록, 내 고양이는 더 빨리 달린다.

내 키보드 입력 속도에 반응해서 데스크톱 위를 달리는 macOS 위젯.

---

## 프로젝트 구조

```
Typurr/
├── project.yml                          # XcodeGen 설정
├── Makefile                             # 편의 명령어
├── README.md
│
├── Typurr/
│   ├── Info.plist                       # 앱 메타데이터 (LSUIElement, Accessibility 설명)
│   ├── Typurr.entitlements              # 권한 (sandbox = false)
│   ├── Assets.xcassets/                 # 앱 아이콘, 컬러
│   │
│   ├── App/                             # 앱 진입점
│   │   ├── TypurrApp.swift              # @main, Scene 정의
│   │   └── AppDelegate.swift            # 모든 모듈을 연결하는 오케스트레이터
│   │
│   ├── InputMonitor/                    # 키보드 입력 감지
│   │   ├── AccessibilityPermission.swift
│   │   ├── KeyEventMonitor.swift        # CGEventTap
│   │   └── TypingSpeedCalculator.swift  # 슬라이딩 윈도우 KPM
│   │
│   ├── CharacterEngine/                 # 고양이 상태/애니메이션
│   │   ├── CatState.swift               # idle/walk/run/sprint/sleep
│   │   ├── CatStateMachine.swift        # KPM → 상태 전환
│   │   └── AnimationController.swift    # 프레임 순환
│   │
│   ├── AssetManager/                    # 이미지 자원 관리
│   │   ├── AssetStore.swift             # 로컬 파일 관리
│   │   ├── SpriteSheet.swift            # 스프라이트 모델
│   │   └── AIGenerationService.swift    # AI API 호출 (Mock 포함)
│   │
│   ├── UIShell/                         # UI 레이어
│   │   ├── Widget/                      # 데스크톱 위젯
│   │   │   ├── DesktopWidgetPanel.swift # NSPanel 서브클래스
│   │   │   ├── CatWidgetView.swift      # SwiftUI 캐릭터 뷰
│   │   │   └── WidgetPositionManager.swift
│   │   │
│   │   ├── Menubar/                     # 메뉴바
│   │   │   ├── MenubarController.swift
│   │   │   └── MenubarPopoverView.swift
│   │   │
│   │   ├── Onboarding/                  # 6단계 온보딩
│   │   │   ├── OnboardingCoordinator.swift
│   │   │   ├── WelcomeView.swift
│   │   │   ├── PermissionView.swift
│   │   │   ├── PhotoUploadView.swift
│   │   │   ├── NameInputView.swift
│   │   │   ├── GeneratingView.swift
│   │   │   └── ResultSelectionView.swift
│   │   │
│   │   └── Settings/
│   │       └── SettingsView.swift
│   │
│   ├── Models/
│   │   ├── CatProfile.swift             # Codable 고양이 모델
│   │   └── AppSettings.swift            # @AppStorage 래퍼
│   │
│   └── Utilities/
│       └── Constants.swift              # KPM 임계값, 사이즈 등
│
└── Resources/DefaultCat/                # 기본 스프라이트 (PNG 자리)
```

---

## 핵심 구현 포인트

### 1. 키보드 입력 감지 — `CGEventTap` (프라이버시 최우선)

```swift
// KeyEventMonitor.swift
options: .listenOnly  // 🔒 핵심: 입력 내용을 읽지 않고 발생만 감지
```

- **`.listenOnly`** 옵션으로 키 이벤트가 발생했다는 사실만 알 수 있음. 어떤 키였는지조차 메모리에 들지 않음
- 콜백에서는 단순히 카운터만 증가시키고 즉시 반환
- Accessibility 권한 거부 시 `AXIsProcessTrustedWithOptions`로 시스템 다이얼로그 트리거

### 2. KPM (Keys Per Minute) 계산 — 슬라이딩 윈도우

```swift
// TypingSpeedCalculator.swift
slidingWindow = 10초
// 매 0.5초마다:
timestamps.removeAll { $0 < now - 10초 }
kpm = timestamps.count * (60.0 / 10.0)
```

- 10초 윈도우의 키 카운트 × 6 = 분당 KPM
- 0.5초 주기 갱신으로 반응성과 정확성 균형
- `NSLock`으로 백그라운드 콜백과 메인 스레드 안전성 확보

### 3. 상태 머신 — 히스테리시스로 떨림 방지

```
KPM = 0              → idle (3초 무입력)
KPM = 1-149          → walk
KPM = 150-299        → run
KPM = 300+           → sprint
1분 이상 무입력      → sleep
```

```swift
// CatStateMachine.swift
// 새 상태가 1초 이상 유지될 때만 전환 (idle 제외)
if pendingState == targetState && hysteresisElapsed >= 1.0 {
    transition(to: targetState)
}
```

- 빠르게 타이핑하다 잠시 멈췄을 때 `run ↔ walk` 무한 전환 방지
- `idle`은 예외 — 입력이 멈추면 즉시 반응

### 4. 데스크톱 위젯 — `NSPanel` 마법

```swift
// DesktopWidgetPanel.swift
styleMask: [.borderless, .nonactivatingPanel]
isFloatingPanel = true
level = .floating              // 항상 최상위
backgroundColor = .clear       // 투명
hasShadow = false
ignoresMouseEvents = true      // 클릭이 아래 윈도우로 통과
collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                               // 모든 Space + 풀스크린에서도 보임
```

- 일반 `NSWindow`로는 클릭쓰루가 안 됨 → `NSPanel` 필수
- `.nonactivatingPanel` — 클릭해도 앱이 활성화되지 않음 (다른 앱 작업 방해 X)
- 위치 조정 모드에서만 `ignoresMouseEvents = false`로 드래그 가능

### 5. 애니메이션 — Timer + 프레임 순환

```swift
// AnimationController.swift
Timer.scheduledTimer(withTimeInterval: state.animationSpeed) { _ in
    frameIndex = (frameIndex + 1) % frames.count
    currentFrame = frames[frameIndex]
}
```

- 상태별로 다른 FPS (idle 4fps → sprint 16fps)
- `CADisplayLink` 안 씀 — 60fps는 과함. 12fps면 충분히 자연스러움
- 좌우 반전(`scaleEffect`)으로 방향 전환

### 6. AppKit + SwiftUI 하이브리드

순수 SwiftUI로는 불가능한 것들 때문에 하이브리드 구조:

| 컴포넌트 | 프레임워크 | 이유 |
|---------|----------|------|
| 위젯 윈도우 | AppKit (`NSPanel`) | SwiftUI `Window`는 클릭쓰루 미지원 |
| 메뉴바 | AppKit (`NSStatusItem`) | `MenuBarExtra`보다 유연 |
| 위젯 내부 뷰 | SwiftUI (`NSHostingView`) | SwiftUI 렌더링 활용 |
| 온보딩/설정 | SwiftUI | 폼/네비게이션 작성 효율 |

### 7. Combine 파이프라인

```
KeyEventMonitor (콜백)
    ↓
TypingSpeedCalculator (@Published kpm)
    ↓
CatStateMachine (@Published currentState)
    ↓
AnimationController (@Published currentFrame)
    ↓
CatWidgetView (SwiftUI 자동 재렌더)
```

AppDelegate에서 Combine `.sink`로 각 단계를 연결.

### 8. 데이터 저장

| 항목 | 위치 | 형식 |
|------|------|------|
| 위젯 위치/크기/토글 | UserDefaults (`@AppStorage`) | 기본형 |
| 고양이 프로필 | `~/Library/Application Support/Typurr/profiles/` | JSON |
| 스프라이트 이미지 | `~/Library/Application Support/Typurr/sprites/<catId>/` | PNG |

- 계정 시스템 없음, 모두 로컬
- 샌드박스 비활성화 (App Store 외 배포 가정)

---

## 빌드 & 실행

### 1. 사전 요구사항

- macOS 13.0 (Ventura) 이상
- Xcode 15+ (`xcode-select --install`로는 부족, 정식 Xcode 필요)
- Homebrew

### 2. XcodeGen 설치

```bash
brew install xcodegen
```

### 3. 프로젝트 생성 + 열기

```bash
cd Typurr
make open
```

또는 수동으로:

```bash
xcodegen generate
open Typurr.xcodeproj
```

### 4. Xcode에서 빌드

`Cmd + R` — 첫 실행 시 시스템 설정에서 **접근성 권한**을 허용해야 키 감지가 작동합니다.

---

## 향후 작업 (MVP 이후)

### P0 — MVP 완성을 위한 다음 단계

- [ ] **실제 AI API 연동** — `AIGenerationService` 프로토콜에 Replicate/fal.ai 구현체 추가
- [ ] **기본 스프라이트 에셋** — `Resources/DefaultCat/` 에 PNG 5종 (idle/walk/run/sprint/sleep)
- [ ] **드래그 모드** — 메뉴바 토글로 위젯 위치 조정
- [ ] **실제 빌드 검증** — Xcode 설치 후 컴파일 에러 잡기

### P1

- [ ] 의상 시스템 (마법사 모자, 안경, 목도리)
- [ ] 여러 고양이 등록 + 전환
- [ ] 위젯 크기 변경 시 부드러운 트랜지션

### P2

- [ ] 타이핑 통계 대시보드
- [ ] 사운드 효과 (우다다, 야옹)
- [ ] GIF 캡처 → SNS 공유

---

## 알려진 이슈 / 개선 여지

### 빌드 관련

- **Xcode 미설치 환경에서 검증 불가** — 현재 코드는 모두 Swift 컴파일러 기준으로 작성했지만 실제 빌드 시 사소한 에러가 있을 수 있음
- **앱 아이콘 비어있음** — `AppIcon.appiconset` JSON만 있고 실제 PNG는 없음
- **기본 스프라이트 PNG 없음** — 현재는 `AnimationController.generatePlaceholder()`로 코드 그리기. 실제 출시 전에는 디자인 에셋 필요

### 기능 관련

- **AI 변환은 현재 Mock** — `MockGenerationService`가 placeholder만 리턴. 실 API 붙이려면 API 키 관리, 에러 처리, 재시도 로직 필요
- **다중 모니터 미고려** — 현재 메인 스크린 기준. 다른 모니터로 드래그 시 동작 미검증
- **macOS Sequoia 호환성** — macOS 13만 명시. 15+ 환경에서 NSPanel level 동작 차이 확인 필요

### 프라이버시 / UX

- **접근성 권한 거부 시 fallback** — 현재는 단순히 시스템 설정 열기만. PRD의 "데모 모드"는 미구현 (권한 없을 때 가짜로 움직이는 모드)
- **개인정보처리방침 화면 없음** — 첫 사진 업로드 시 외부 API 전송 동의 단계 추가 필요

---

## 라이선스 / 참고

- PRD: `Typurr_PRD_v0.1.docx` (작성: 숩인, 2026-05-11)
- 영감: Bongo Cat, Stardew Valley, Tamagotchi, Nyan Cat

---

Made with ❤️ and 🐱
