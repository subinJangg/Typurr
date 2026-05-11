# Typurr 아키텍처 상세

각 모듈이 어떻게 동작하고 왜 이렇게 설계했는지를 정리한 문서.

---

## 전체 데이터 흐름

```
┌─────────────────────────────────────────────────────────────┐
│                         macOS 시스템                          │
│                                                             │
│   사용자 키 입력  ──→  CGEventTap (.listenOnly)              │
└──────────────────────────────────│──────────────────────────┘
                                   │ (raw count only)
                                   ▼
┌─────────────────────────────────────────────────────────────┐
│ KeyEventMonitor             (콜백에서 카운트만 증가)            │
└──────────────────────────────────│──────────────────────────┘
                                   ▼
┌─────────────────────────────────────────────────────────────┐
│ TypingSpeedCalculator       (10초 슬라이딩 윈도우, 0.5s 갱신)  │
│                             @Published kpm: Int             │
└──────────────────────────────────│──────────────────────────┘
                                   │ Combine .sink
                                   ▼
┌─────────────────────────────────────────────────────────────┐
│ CatStateMachine             (히스테리시스 + 무입력 타이머)     │
│                             @Published currentState         │
└──────────────────────────────────│──────────────────────────┘
                                   │ Combine .sink
                                   ▼
┌─────────────────────────────────────────────────────────────┐
│ AnimationController         (Timer 기반 프레임 순환)          │
│                             @Published currentFrame         │
└──────────────────────────────────│──────────────────────────┘
                                   │ @ObservedObject
                                   ▼
┌─────────────────────────────────────────────────────────────┐
│ CatWidgetView (SwiftUI)     (NSHostingView 안에서 렌더링)     │
│              ▼                                              │
│ DesktopWidgetPanel (NSPanel — 투명/클릭쓰루/최상위)            │
└─────────────────────────────────────────────────────────────┘
```

`AppDelegate`가 모든 컴포넌트를 인스턴스화하고 Combine 파이프라인으로 연결.

---

## 모듈별 책임 (단일 책임 원칙)

### InputMonitor — "키가 눌렸다"는 사실만 전달

| 파일 | 역할 |
|------|------|
| `AccessibilityPermission.swift` | 권한 체크/요청 헬퍼 |
| `KeyEventMonitor.swift` | CGEventTap 생성/해제, 콜백 |
| `TypingSpeedCalculator.swift` | 타임스탬프 누적 → KPM 계산 |

**디자인 결정**:
- 모니터와 계산기를 분리한 이유: 입력 소스를 (테스트 목적의) 다른 것으로 교체 가능
- KPM 계산은 별도 ObservableObject로 두어 SwiftUI에서도 직접 관찰 가능 (메뉴바에 "현재 N KPM" 표시)

### CharacterEngine — "지금 어떤 상태인가" + "어떤 프레임을 보여줄까"

| 파일 | 역할 |
|------|------|
| `CatState.swift` | 상태 enum + KPM→상태 매핑 + 상태별 메타데이터 (FPS, 프레임 수) |
| `CatStateMachine.swift` | KPM 변화 → 상태 전환 (히스테리시스 포함) |
| `AnimationController.swift` | 현재 상태의 프레임을 Timer로 순환 |

**디자인 결정**:
- 상태 머신과 애니메이션 컨트롤러를 분리: 상태는 "행동의 의미", 애니메이션은 "그림의 표현"
- 히스테리시스가 상태머신 책임 (애니메이션은 단순히 따라가기만)

### AssetManager — 이미지/프로필 영속화

| 파일 | 역할 |
|------|------|
| `AssetStore.swift` | `~/Library/Application Support/Typurr/` 파일 IO |
| `SpriteSheet.swift` | 메모리 상의 스프라이트 묶음 모델 |
| `AIGenerationService.swift` | API 추상화 (프로토콜 + Mock + 미래의 실 구현) |

**디자인 결정**:
- Protocol-oriented design — `ImageGenerationService` 프로토콜로 API 벤더 교체 가능
- `MockGenerationService`가 기본값 — API 키 없이도 앱 개발 가능
- 이미지는 PNG 파일로, 메타데이터는 JSON으로 분리 저장

### UIShell — 사용자가 직접 보는 모든 것

3개 레이어로 나뉨:
- **Widget**: 항상 떠있는 캐릭터
- **Menubar**: 빠른 조작
- **Onboarding/Settings**: 윈도우 기반 UI

**디자인 결정**:
- Widget만 AppKit, 나머지는 SwiftUI — AppKit 코드를 최소화
- 온보딩은 `OnboardingCoordinator`가 단계를 관리하는 패턴 (NavigationStack 대신 명시적 step enum)

### Models — Codable + UserDefaults

| 파일 | 역할 |
|------|------|
| `CatProfile.swift` | JSON으로 영속화되는 고양이 데이터 |
| `AppSettings.swift` | `@AppStorage` 래퍼 (싱글톤) |

**디자인 결정**:
- 설정값은 모두 `@AppStorage` → SwiftUI 뷰에서 양방향 바인딩 가능
- 고양이 프로필은 Codable → 향후 iCloud 동기화나 export/import 쉬움

---

## 핵심 의사결정 비교표

| 결정 사항 | 선택 | 대안 | 선택 이유 |
|----------|------|------|----------|
| 프로젝트 형식 | XcodeGen | 수동 `.xcodeproj` / SPM | pbxproj 관리 부담 ↓, SPM은 NSPanel 미지원 |
| 윈도우 클래스 | `NSPanel` | `NSWindow` | 클릭쓰루(`ignoresMouseEvents`), `.nonactivatingPanel` 지원 |
| 키 감지 | `CGEventTap (.listenOnly)` | `NSEvent.addGlobalMonitor` | listenOnly 모드로 명시적 권한, 더 안전 |
| 상태 변화 | Combine `@Published` | NotificationCenter | 타입 안정성, SwiftUI 자동 갱신 |
| KPM 계산 | 슬라이딩 윈도우 | 분당 누적 카운트 | 빠른 반응 (10초 단위 갱신) |
| 애니메이션 | `Timer` | `CADisplayLink` | 12fps면 충분, CPU 절약 |
| AI 서비스 | 프로토콜 + Mock | 직접 구현 | API 미선정 상태에서도 개발 가능 |
| 데이터 저장 | UserDefaults + JSON | Core Data / SQLite | MVP 단순화, 데이터 양 적음 |
| 샌드박스 | 비활성 | 활성 | App Store 외 DMG 직접 배포 가정 |

---

## CGEventTap 동작 원리

macOS의 입력 시스템을 가로채는 방법은 여러 가지가 있는데, Typurr는 `CGEventTap`을 사용:

```
[키보드 하드웨어]
    ↓
[IOKit HID 시스템]
    ↓
[CGEvent 시스템]  ← 여기에 tap을 꽂음
    ↓
[현재 활성 앱의 이벤트 큐]
```

`tap` 옵션 비교:

| 옵션 | 의미 | 권한 필요 |
|------|------|----------|
| `.defaultTap` | 이벤트를 수정/필터링 가능 | 접근성 |
| `.listenOnly` | 읽기만 가능, 수정 불가 | 접근성 |

→ Typurr는 **`.listenOnly`** 사용. 수정할 일이 없고, 더 가벼움.

`callback`에서는 가능한 한 빨리 리턴해야 함 (메인 이벤트 처리 지연 방지). 그래서 콜백은 단순히 `recordKeyPress()` 호출만 하고 끝.

```swift
callback: { _, _, _, refcon -> Unmanaged<CGEvent>? in
    Unmanaged<KeyEventMonitor>
        .fromOpaque(refcon!).takeUnretainedValue()
        .onKeyPress()                       // 카운터 +1
    return nil                              // listenOnly에서는 nil 반환 OK
}
```

---

## NSPanel 윈도우 레벨 / 컬렉션 동작

| 속성 | 값 | 효과 |
|------|------|------|
| `level` | `.floating` | 다른 일반 윈도우 위 |
| `styleMask` | `[.borderless, .nonactivatingPanel]` | 타이틀바 없음 + 클릭해도 앱 비활성 |
| `backgroundColor` | `.clear` | 투명 배경 |
| `hasShadow` | `false` | 그림자 없음 (배경 깔끔) |
| `ignoresMouseEvents` | `true` | 클릭이 아래 윈도우로 통과 |
| `collectionBehavior` | `.canJoinAllSpaces` | 모든 Space에서 보임 |
|  | `.fullScreenAuxiliary` | 풀스크린 앱 위에도 보임 |
|  | `.stationary` | Space 전환 애니메이션에 안 휩쓸림 |

→ "어떤 앱을 쓰든 배경 위에 항상 떠있음"이라는 PRD 요구사항 충족.

---

## SwiftUI ↔ AppKit 브리지

위젯의 SwiftUI 뷰를 NSPanel에 넣는 방법:

```swift
let panel = DesktopWidgetPanel(appSettings: appSettings)
let widgetView = CatWidgetView(
    animationController: animationController,
    appSettings: appSettings
)
panel.contentView = NSHostingView(rootView: widgetView)
```

`NSHostingView`가 SwiftUI 뷰를 AppKit 뷰로 감싸줌. `@ObservedObject`로 전달한 컨트롤러가 업데이트되면 자동으로 SwiftUI 재렌더 → NSHostingView가 다시 그림.

메뉴바 팝오버도 같은 패턴:
```swift
popover.contentViewController = NSHostingController(rootView: popoverView)
```

---

## 메모리 / 성능 고려사항

PRD 목표: idle 50MB, idle 1% CPU, sprint 5% CPU.

| 최적화 | 방법 |
|--------|------|
| 프레임 캐싱 | 스프라이트는 1회 로드 후 메모리 보관 |
| Timer 단일화 | 상태당 1개 Timer, 상태 전환 시 invalidate + 새로 생성 |
| 무입력 시 휴면 | sleep 상태에서 더 느린 FPS (2fps) |
| KPM 계산 빈도 | 0.5초 1회 (16ms 단위 갱신 불필요) |
| 동일 KPM 무전파 | `if newKPM != kpm` 체크 후 publish |

위젯 SwiftUI 뷰가 너무 자주 재렌더되지 않도록 `currentFrame` 변경 시에만 트리거.

---

## 보안 / 프라이버시 체크리스트

PRD에서 강조한 부분들:

- [x] **키 내용 미수집** — `.listenOnly`, 콜백에서 keycode 안 읽음
- [x] **로컬 저장만** — `~/Library/Application Support/Typurr/`
- [x] **네트워크는 AI 변환 시에만** — 그 외엔 일체 연결 없음
- [x] **계정 가입 없음** — UUID로 로컬 식별만
- [ ] **외부 API 전송 동의 화면** — PhotoUploadView에 추가 필요 (TODO)
- [ ] **오픈소스 공개** — 사용자가 "키로거 아냐?" 의심 해소용 (배포 시)

---

## 테스트 전략 (미구현, 향후 작업)

```
Unit Tests:
- TypingSpeedCalculator: 키 입력 시뮬레이션 → 예상 KPM 검증
- CatStateMachine: KPM 시퀀스 → 상태 전환 검증 (히스테리시스 포함)
- AssetStore: 임시 디렉토리에서 save/load roundtrip

Integration:
- KeyEventMonitor (Mock CGEvent) → Calculator → StateMachine 통합 흐름
- 권한 거부 시 fallback 동작

UI Tests:
- 온보딩 6단계 진행
- 메뉴바 팝오버 토글
```

XCTest 기반 타겟을 `project.yml`에 추가하면 됨.

---

## 빌드 시 주의사항

1. **Swift 5.9 모드 고정** — 시스템 Swift 6.x가 깔려 있어도 strict concurrency 검사를 피하기 위해 5.9 명시
2. **Hardened Runtime 활성** — DMG 배포 시 공증(notarization) 필수
3. **Entitlements 미사용** — sandbox false, accessibility는 OS 레벨 권한
4. **앱 아이콘 비어있음** — 처음 빌드 시 경고 무시 가능 (실제 PNG는 배포 전에)
