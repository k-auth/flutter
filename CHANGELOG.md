# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.8.5] - 2026-07-03

### Added

- **자동 설정 CLI**: `dart run k_auth setup` 추가
  - `--dry-run`으로 Android/iOS 설정 변경 미리보기
  - `--apply`로 안전하게 자동 수정 가능한 항목 적용
  - `--json`으로 AI 에이전트와 CI에서 파싱하기 쉬운 결과 출력
- **세션 스냅샷 API**: 현재 로그인 세션을 타입 안전하게 확인
  - `KAuthSessionState`
  - `kAuth.currentSession`
  - `kAuth.sessionChanges`
- **세션 복원 정책**: 저장된 세션 복원 조건을 명확하게 제어
  - 만료 세션 복원 차단
  - 오래된 세션 복원 차단
  - 서버 토큰 필수 정책 지원

### Changed

- **setup CLI 입력 검증 강화**
  - 지원하지 않는 `--platform`/`--providers` 값을 `ok: false`로 명확히 반환
  - platform 오타가 Android+iOS 전체 적용으로 번지지 않도록 수정
  - 설정 항목이 없는 platform/provider 조합을 빈 성공 결과로 처리하지 않음
- **문서/패키징 polish**
  - README에 자동 설정, 세션 스냅샷, 릴리즈 체크 흐름 보강
  - pub.dev 패키지에 `doc/SETUP.md`, `doc/TROUBLESHOOTING.md`, `doc/INTEGRATION.md` 포함
  - 내부 개발자 파일은 pub.dev 배포에서 제외

### Fixed

- `onSignIn` 콜백 실패 시 로그인 상태로 전환되지 않도록 안정성 강화
- `authStateChanges`/`sessionChanges` 구독 직후 현재 상태를 먼저 방출하도록 정리

## [0.8.4] - 2026-03-22

### Changed

- **의존성 업데이트**: flutter_svg 2.2.4, google_sign_in_ios 6.3.0 등 28개 패키지 최신화

### Docs

- **PATTERNS.md 보강**
  - 패턴 4: `TokenBanner` 위젯 사용 예제 및 커스터마이징 가이드 추가
  - 패턴 5: sealed class 패턴 매칭 (방법 6) 및 `ErrorSeverity` 기반 처리 (방법 7) 추가
  - 목차 업데이트

## [0.8.3] - 2026-03-22

### Fixed

- **signIn 잠금 해제 보장**: Provider 예외 시 `_signInLock`이 해제되지 않아 이후 로그인이 영구 차단될 수 있던 문제 수정
- **카카오 refreshToken 에러 매핑**: `KakaoApiException`이 누락되어 토큰 갱신 실패 시 에러 정보가 부정확했던 문제 수정
- **Google/Apple 사용자 ID 방어 처리**: `id`와 `sub` 필드가 모두 없을 때 `TypeError` 크래시 방지
- **dispose 후 스트림 안전성**: dispose 이후 `authStateChanges` 스트림에 이벤트 추가 시 `StateError` 방지

## [0.8.2] - 2026-03-22

### Fixed

- **CLI 버전 표시 수정**: `dart run k_auth version`이 `0.5.6`으로 하드코딩되어 있던 문제 수정
  - pubspec.yaml에서 동적으로 버전을 읽어오도록 변경

### Changed

- **LoginButtonGroup deprecated 어노테이션 추가**: `loadingStates`/`disabledStates`에 `@Deprecated` 어노테이션 추가
  - `loading` 파라미터 사용 권장
- **Example 앱 현행화**: deprecated API(`loadingStates`/`disabledStates`) → `loading` 파라미터로 교체
- **Example SDK 제약 정렬**: example/pubspec.yaml의 SDK 제약을 메인 패키지와 일치시킴 (`^3.4.0`/`>=3.22.0`)

### Tests

- **MockKAuth 테스트 보강** (+16개 테스트)
  - 호출 카운터: `signInCount`, `signInCountFor`, `signOutCount`, `refreshCount`, `unlinkCount`, `resetCounters`
  - 재시도 시뮬레이션: `failThenSucceed` (N번 실패 후 성공, 커스텀 실패 타입, 카운터 연동)
  - 토큰 만료: `expireAfter`, `expireNow`, `expiresAt`
  - 데모 팩토리: `MockKAuth.demo()` (기본/커스텀 사용자, 로그아웃 상태)

## [0.8.1] - 2026-01-10

### Added

- **TokenUtils**: 토큰 만료 로직 중앙화
  - `isExpired`, `isExpiringSoon`, `timeUntilExpiry` 로직 통합
  - KAuth, AuthResult, MockKAuth 간 일관성 확보

### Fixed

- `AuthResult.when()`의 하드코딩된 문자열을 `ErrorCodes.userCancelled` 상수로 변경

### Changed

- `configuredProviders`를 `late final`로 캐싱하여 성능 최적화

## [0.8.0] - 2026-01-10

### Added

- **에러 타입 세분화 (sealed class)**
  - `KAuthFailure`가 sealed class로 변경됨
  - 5개의 서브타입: `NetworkError`, `TokenError`, `ConfigError`, `CancelledError`, `AuthError`
  - 타입 기반 switch 문으로 에러 분기 가능
  - `ErrorSeverity` enum: `ignorable`, `retryable`, `authRequired`, `fixRequired`
  - 각 서브타입에 편의 메서드 추가 (예: `NetworkError.isTimeout`, `TokenError.isExpired`)

- **KAuthBuilder 토큰 만료 처리**
  - `expiring` 콜백: 토큰 만료 임박 시 표시할 위젯
  - `isExpiring` 함수: 만료 임박 여부 판단
  - `TokenBanner` 위젯: 토큰 갱신 배너 (기본 제공)

- **MockKAuth 강화**
  - `MockKAuth.demo()`: 데모 모드 팩토리 (앱 키 없이 UI 테스트)
  - 호출 카운터: `signInCount`, `signOutCount`, `refreshCount`, `unlinkCount`
  - Provider별 호출 카운터: `signInCountFor(provider)`, `signOutCountFor(provider)`
  - 토큰 만료 시뮬레이션: `expireAfter(duration)`, `expireNow()`
  - 재시도 테스트: `failThenSucceed(times: n)`
  - 지연 시뮬레이션: `delay` (기존 `mockDelay`에서 이름 변경)

### Changed

- `mockDelay` → `delay`로 이름 변경 (MockKAuth)
- `KAuthFailure`는 더 이상 직접 인스턴스화 불가 (서브타입 사용)

## [0.7.1] - 2026-01-04

### Docs

- **KAuth.init() dartdoc 개선**: 모든 파라미터에 대한 상세 설명 추가
  - Provider 설정 (kakao, naver, google, apple, config)
  - 콜백 (onSignIn, onSignOut)
  - 옵션 (autoRestore, autoRefresh, validateOnInitialize)

## [0.7.0] - 2026-01-02

### Breaking Changes

- **Phone Auth 제거**: 전화번호 인증 기능이 제거되었습니다
  - `AuthProvider.phone` 제거
  - `KAuth.init(phone: ...)` 파라미터 제거
  - `kAuth.sendCode()` / `kAuth.verifyCode()` 메서드 제거
  - `kAuth.canResendCode` / `kAuth.resendCodeIn` 제거
  - `lib/phone/` 모듈 전체 제거
  - `firebase_auth` 의존성 제거

### Why?

k_auth는 **한국 소셜 로그인**(카카오, 네이버, 구글, 애플)에 집중합니다.
전화번호 로그인은 Supabase나 Firebase를 직접 사용하는 것이 더 간단합니다.

### Migration

전화번호 로그인이 필요한 경우 직접 Supabase 또는 Firebase를 사용하세요:

```dart
// Supabase 사용 예시
final supabase = Supabase.instance.client;
await supabase.auth.signInWithOtp(phone: '+821012345678');

// Firebase 사용 예시
await FirebaseAuth.instance.verifyPhoneNumber(...);
```

## [0.6.1] - 2026-01-02

### Fixed

- **Firebase Phone Auth**: 실제 Firebase 인증 구현 완료
  - `FirebasePhoneProvider`가 `firebase_auth` 패키지 사용
  - 자동 인증 (Android SMS 자동 읽기) 지원
  - Firebase 에러 코드 한글 매핑 추가
- **Lint**: `library;` 선언 추가로 dangling doc comment 경고 해결
- **Testing**: Phone 테스트에서 Custom provider 사용 (Firebase 초기화 불필요)

## [0.6.0] - 2026-01-02

### Added

- **Phone Auth**: 전화번호 인증 로그인 지원
  - `AuthProvider.phone` 추가
  - `kAuth.sendCode('01012345678')` - 인증번호 발송
  - `kAuth.verifyCode('123456')` - 인증번호 확인 및 로그인
  - `kAuth.canResendCode` / `kAuth.resendCodeIn` - 재발송 상태
  - Firebase Phone Auth / 커스텀 백엔드 지원
- **Phone Config**: `PhoneConfig`, `PhoneConfig.firebase()`, `PhoneConfig.custom()`
- **Phone Result**: `PhoneResult` (fold/when 패턴), `PhoneFailure`, `PhoneUser`
- **Phone State**: `PhoneState` enum (idle, sending, codeSent, verifying, verified, error)
- **Widgets**: `OtpInput`, `SimpleOtpInput`, `PhoneAuthBuilder`, `PhoneAuthWidget`
- **Testing**: 26개 phone 테스트 추가

### Changed

- **Testing**: `MockKAuth` 헬퍼 메서드 추가
  - `setTimeout()` - 타임아웃 에러 시뮬레이션
  - `simulateTokenExpiry()` - 토큰 만료 시뮬레이션
  - `simulateAuthStateChange()` - 상태 변경 이벤트 발생
- **CLI**: `dart run k_auth` 명령어 개선
  - `init` 대화형 설정 제거, `doctor` 설정 진단을 기본 명령어로 변경
  - 비전공자도 이해하기 쉬운 친절한 가이드 제공

### Improved

- **Error**: Google/Naver 에러 매핑 안정화
- **Docs**: Provider dartdoc 대폭 강화

## [0.5.6] - 2026-01-02

### Added

- **Core**: `autoRefresh` 파라미터 - 토큰 자동 갱신 (Supabase 스타일)
  - `KAuth.init()`에서 기본값 `true`
  - 앱이 포그라운드로 돌아올 때 자동으로 토큰 갱신
- **Getter**: `expiresAt` - 토큰 만료 시간
- **Getter**: `expiresIn` - 토큰 남은 시간 (Duration)
- **Method**: `isExpiringSoon([Duration threshold])` - 만료 임박 여부 (기본 5분)
- **Getter**: `isExpired` - 토큰 만료 여부

## [0.5.5] - 2025-01

### Improved

- **Refactor**: Provider 에러 처리 공통화
  - `ErrorMapper.toFailure()`, `handleException()` 메서드 추가
  - 모든 Provider의 중복 에러 처리 코드 제거 (-76줄)
- **Security**: `kDebugMode` 민감정보 노출 제거 - 디버그 정보는 로거로만 출력
- **Safety**: `NaverProvider` null-assertion 제거 - account null 시 안전한 에러 반환

### Fixed

- **CI**: pub.dev OIDC 인증 설정 추가

## [0.5.4] - 2025-12

### Added

- **Widget**: `LoginButtonGroup.loading` 파라미터 - 단일 값으로 로딩 상태 관리
  - 로딩 중인 버튼 외 나머지 자동 비활성화
- **Model**: `KAuthFailure.canRetry` - 재시도 가능 여부 (네트워크/타임아웃 에러)
- **Model**: `KAuthFailure.shouldIgnore` - 무시해도 되는 에러 (사용자 취소)
- **Widget**: 모든 버튼에 `.icon()` 생성자 추가
  - `KakaoLoginButton.icon()`, `NaverLoginButton.icon()`, `GoogleLoginButton.icon()`, `AppleLoginButton.icon()`
- **Error**: `ErrorCodes.timeout` 에러 코드 추가

## [0.5.3] - 2025-12

### Fixed

- **Documentation**: API 문서 콜백 시그니처 수정
  - `onFailure((error) => ...)` → `onFailure((failure) => ...)`
  - `when(failure: (code, message) => ...)` → `when(failure: (failure) => ...)`
- **Documentation**: 에러 코드 docs 링크 404 방지 (트러블슈팅 섹션으로 연결)
- **Documentation**: PATTERNS.md `displayName` null 처리 예제 수정
- **Diagnostic**: 네이버 Info.plist 키 이름 수정 (`NidConsumerKey`, `NidConsumerSecret`)
- **CLI**: 버전 표시 수정

### Added

- **Widget**: `KAuthBuilder`에 `error` 콜백 추가 - 스트림 에러 처리 지원

### Improved

- **VSCode Snippets**: 콜백 시그니처 최신 API 반영

### Removed

- **Config**: `NaverCollectOptions` 클래스 제거 - 네이버는 scope 미지원 (개발자센터에서 설정)

## [0.5.2] - 2025-12

### Added

- **Testing**: `MockKAuth` 클래스 추가 - 테스트에서 실제 SDK 없이 인증 시뮬레이션
  - `MockKAuth.signedIn()` - 이미 로그인된 상태로 생성
  - `setCancelled()`, `setNetworkError()` - 실패 시뮬레이션
  - Widget 테스트, 유닛 테스트 지원

### Improved

- **Error**: 에러 문서 링크 개선 - README 트러블슈팅 섹션 직접 연결
  - `KAuthError.docs` → `https://github.com/k-auth/flutter#에러코드`

## [0.5.1] - 2025-12

### Changed

- **Breaking**: `KAuthUser.provider` 타입 변경: `String` → `AuthProvider` enum
  - 타입 안전성 향상
  - `user.provider == AuthProvider.kakao` 비교 가능
- **Refactor**: Provider 코드 개선 - `_buildResult` 헬퍼 메서드로 중복 제거
- **Refactor**: 버튼 위젯 리팩토링 - `_SocialButton` 베이스 클래스로 745→589 라인
- **Dependencies**: 의존성 업그레이드
  - `flutter_secure_storage`: 9.2.0 → 10.0.0 (보안 개선)
  - `flutter_lints`: 5.0.0 → 6.0.0
- **Environment**: SDK 버전 요구사항 명확화
  - Dart SDK: ^3.4.0 (기존 ^3.0.0)
  - Flutter: >=3.22.0 (기존 >=3.0.0)

### Added

- **API**: `signIn()` 동시성 제어 - 중복 호출 시 동일 Future 반환
- **Error**: Naver ErrorMapper 개선 - 더 많은 에러 패턴 지원
  - 한글 키워드: `거부`, `연결`, `시간 초과`, `만료`, `세션`, `권한`
  - 영문 키워드: `denied`, `timeout`, `oauth`, `permission`, `redirect`

### Fixed

- **Storage**: `SecureSessionStorage`에서 deprecated된 `encryptedSharedPreferences` 옵션 제거

### Migration Guide (0.5.0 → 0.5.1)

**KAuthUser.provider 타입 변경**
```dart
// Before (0.5.0)
if (user.provider == 'kakao') { ... }
print(user.provider.toUpperCase());

// After (0.5.1)
if (user.provider == AuthProvider.kakao) { ... }
print(user.provider.name.toUpperCase());
```

## [0.5.0] - 2024-12

### Added

- **CLI**: `dart run k_auth` - 설정 진단 도구
- **API**: `KAuth.init()` 팩토리 메서드 - 한 줄 초기화 + 자동 세션 복원
- **API**: 편의 getter 추가 - `userId`, `name`, `email`, `avatar`
- **Model**: `KAuthFailure` 클래스 - 실패 정보를 담는 데이터 클래스
  - `isCancelled`, `isNetworkError`, `isTokenExpired` 등 편의 getter
  - `displayMessage` - 기본 메시지 fallback
- **Widget**: `KAuthBuilder` - StreamBuilder 래퍼 위젯
- **Storage**: `SecureSessionStorage` - flutter_secure_storage 기반 기본 저장소

### Changed

- **Breaking**: `KAuthUser.image` → `avatar`로 필드명 변경
- **Breaking**: `fold`, `when`, `onFailure` 콜백 시그니처 변경
  - `onFailure((error) => ...)` → `onFailure((failure) => ...)`
  - `when(failure: (code, message) => ...)` → `when(failure: (failure) => ...)`

### Removed

- `llms.txt` 삭제 (CLAUDE.md로 대체)

### Migration Guide (0.4.x → 0.5.0)

**1. avatar 필드명 변경**
```dart
// Before
user.image

// After
user.avatar
```

**2. 콜백 시그니처 변경**
```dart
// Before
result.fold(
  onSuccess: (user) => ...,
  onFailure: (error) => print(error),
);
result.onFailure((code, message) => print(message));

// After
result.fold(
  onSuccess: (user) => ...,
  onFailure: (failure) => print(failure.message),
);
result.onFailure((failure) {
  if (failure.isCancelled) return;  // 취소 처리 간편화
  print(failure.displayMessage);
});
```

## [0.4.3] - 2024-12

### Added

- **Error**: `ErrorMapper` 클래스 추가 - Provider별 네이티브 에러를 한글 메시지로 변환
  - Kakao: `KakaoAuthException`, `KakaoApiException` 에러 매핑
  - Google: `GoogleSignInException` 에러 매핑
  - Naver: 에러 메시지 키워드 기반 매핑
- **Validation**: `GoogleConfig.validate()` - iOS에서 `iosClientId` 필수 검증 추가
- **Test**: `ErrorMapper` 테스트 42개 추가

### Changed

- **Refactor**: Provider별 에러 매핑 로직을 `ErrorMapper` 클래스로 분리
- **Error**: 에러 메시지에 해결 방법(hint)과 문서 링크(docs) 포함

## [0.4.2] - 2024-12

### Fixed

- **Documentation**: README에서 `scopes` 파라미터를 `collect` 옵션으로 수정 (실제 API와 일치)

## [0.4.1] - 2024-12

### Fixed

- **Documentation**: iOS Info.plist `CFBundleURLTypes` 중복 선언 문제 수정
- **Documentation**: 네이버 iOS 설정 추가 (Info.plist 키, AppDelegate URL 핸들링)
- **Documentation**: 네이버 Android 설정 추가 (strings.xml, AndroidManifest.xml 메타데이터)

## [0.4.0] - 2024-12

### Changed

- **API**: `signOut()`, `unlink()` 반환 타입을 `Future<AuthResult>`로 변경 (Result 패턴 통일)
- **API**: `signOutAll()` 반환 타입을 `Future<List<AuthResult>>`로 변경
- **Error**: 에러 메시지 kDebugMode 분기 (개발: 상세, 릴리즈: 간결)
- **Error**: `tokenRefreshFailed` → `refreshFailed`로 간결화

### Added

- **Error**: `signOutFailed`, `unlinkFailed`, `refreshFailed` 에러 코드 추가
- **CI/CD**: GitHub Actions 워크플로우 추가 (테스트, 분석, 자동 배포)
- **Test**: Provider별 테스트, 에러 케이스 테스트 추가

### Fixed

- **API**: `isConfigured()` 초기화 전에도 동작하도록 수정
- **API**: `refreshToken()` 기본 provider를 configuredProviders에서 선택
- **UI**: `.withOpacity()` deprecated API를 `.withValues(alpha:)`로 수정
- **Error**: Apple `unlink()` 명확한 에러 메시지 및 문서 링크 추가

### Migration Guide (0.3.x → 0.4.0)

#### Breaking Changes

**1. `signOut()` 반환 타입 변경**

```dart
// Before (0.3.x)
await kAuth.signOut();  // Future<void>

// After (0.4.0)
final result = await kAuth.signOut();  // Future<AuthResult>
if (result.success) {
  print('로그아웃 성공');
} else {
  print('로그아웃 실패: ${result.errorMessage}');
}
```

**2. `unlink()` 반환 타입 변경**

```dart
// Before (0.3.x)
await kAuth.unlink(AuthProvider.kakao);  // Future<void>

// After (0.4.0)
final result = await kAuth.unlink(AuthProvider.kakao);  // Future<AuthResult>
result.fold(
  onSuccess: (_) => print('연결 해제 완료'),
  onFailure: (error) => print('실패: $error'),
);
```

**3. `signOutAll()` 반환 타입 변경**

```dart
// Before (0.3.x)
await kAuth.signOutAll();  // Future<void>

// After (0.4.0)
final results = await kAuth.signOutAll();  // Future<List<AuthResult>>
for (final result in results) {
  print('${result.provider}: ${result.success ? '성공' : '실패'}');
}
```

#### 권장 마이그레이션

기존 코드가 단순히 `signOut()`을 호출만 하고 결과를 사용하지 않았다면, 코드 변경 없이 동작합니다. 하지만 에러 처리를 추가하는 것을 권장합니다:

```dart
// 최소 변경 (기존 코드 호환)
await kAuth.signOut();  // 여전히 동작함

// 권장 (에러 처리 추가)
final result = await kAuth.signOut();
if (!result.success) {
  // 에러 처리
}
```

## [0.3.3] - 2024-12

### Fixed

- **UI**: Google login button font weight consistency (w500 → w600)

## [0.3.2] - 2024-12

### Added

- **Documentation**: Comprehensive setup guides for all providers
- **Documentation**: Detailed platform configuration (iOS/Android)
- **Documentation**: Advanced usage examples (auto-login, backend integration)
- **Documentation**: Full app example (main, login, home screens)
- **Documentation**: Troubleshooting section with common errors

## [0.3.1] - 2024-12

### Changed

- **Documentation**: Complete overhaul of README and CHANGELOG

## [0.3.0] - 2024-12

### Changed

- **Dependencies**: Updated all dependencies to latest versions
  - `kakao_flutter_sdk`: ^1.10.0
  - `flutter_naver_login`: ^2.1.0
  - `google_sign_in`: ^7.2.0
  - `sign_in_with_apple`: ^7.0.0
  - `flutter_svg`: ^2.2.0
- **pub.dev**: Improved package score (English description, code formatting)

## [0.2.0] - 2024-12

### Added

- **Functional API**: `fold`, `when`, `onSuccess`, `onFailure`, `mapUser`, `mapUserOr`
- **State Management**: `authStateChanges` Stream, `currentUser`, `currentProvider`, `isSignedIn`
- **Auto Login**: `KAuthSessionStorage` interface, `initialize(autoRestore: true)`
- **Backend Integration**: `onSignIn`, `onSignOut` callbacks, `serverToken`
- **Token Refresh**: `refreshToken()`, `isExpired`, `isExpiringSoon()`
- **Diagnostics**: `KAuthDiagnostic.run()` for native configuration validation
- **Debug Logging**: `KAuthLogger`
- **SVG Icons**: Kakao, Naver, Google logos

### Changed

- `signOut()` provider argument now optional (uses current provider)
- `AuthResult` now supports JSON serialization

### Removed (Breaking)

- `AuthResult.userId`, `email`, `name`, `profileImageUrl` - use `user.*` instead
- Deprecated APIs (`collectPhone`, `withScopes()`, etc.)

## [0.1.0] - 2024-11

### Added

- Unified OAuth API for Kakao, Naver, Google, Apple
- `KAuthUser` standardized user model
- Korean error messages with hints
- Login button UI components

## [0.0.1] - 2024-11

- Initial release
