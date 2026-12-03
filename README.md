# GratefulDay

`하루감사`는 Flutter와 Firebase로 만든 감사 기록 커뮤니티 앱입니다. 익명 로그인으로 시작한 뒤 초대코드 기반 가입, 프로필 설정, 감사일기 작성, 공개 피드 탐색, 댓글과 리액션, 신고, 계정 관리, 로컬 알림, 이메일 링크 인증, 인앱결제 기반 공개 기간 연장까지 한 저장소에서 함께 관리합니다.

## What The App Does

- 익명 로그인 후 초대코드를 입력해 가입을 완료합니다.
- 닉네임, 국가, 소개, 프로필 사진을 포함한 프로필을 설정합니다.
- 오늘의 감사일기를 작성하고 수정하거나 삭제합니다.
- 공개 감사 피드에서 다른 사용자의 글을 읽고 댓글, 답글, 리액션, 북마크, 신고를 할 수 있습니다.
- 초대코드를 생성하고 공유하며, 초대 이력과 잠금 상태를 확인합니다.
- 이메일 링크 인증으로 계정을 업그레이드하고 계정 잠금 또는 복구 플로우를 처리합니다.
- 로컬 알림과 FCM 토큰을 사용해 리마인더 및 푸시 기반 기능을 준비합니다.
- 인앱결제로 공개 일기 노출 기간을 연장합니다.

## Main User Flow

1. `SplashScreen`에서 인증 상태와 프로필 상태를 확인합니다.
2. 로그인 화면에서 익명 로그인을 시작합니다.
3. 가입 전 사용자는 초대코드를 입력합니다.
4. 프로필 설정을 마치면 메인 앱 셸로 진입합니다.
5. 하단 탭에서 공개 피드, 작성, 초대 관리, 프로필을 오갑니다.
6. 프로필 화면에서 이메일 링크 인증, 설정, 내 공개 프로필, 로컬 저장 글 목록 등을 확인합니다.

## Implemented Areas

### Flutter app

- `lib/main.dart`
  - Firebase 초기화
  - 세로 고정
  - FCM 백그라운드 핸들러 등록

- `lib/app/app.dart`
  - Riverpod 의존성 주입
  - 인증 상태 기반 초기 라우팅
  - 이메일 링크 handoff 처리
  - App Check, FCM, 알림 설정 연결

- `lib/app/screens/`
  - `splash_screen.dart`, `login_screen.dart`: 스플래시, 로그인 진입
  - `auth/`: 시작 소개, 이메일 등록, 이메일 로그인 진입
  - `onboarding/`: 초대코드, 프로필 설정, 계정 잠금, 복구, 재활성화
  - `main/`: 공개 피드, 글 작성, 초대코드 관리, 프로필, 설정, 신고/법률 문서, 로컬 글 목록

### Core services

- `lib/app/services/auth_service.dart`
  - 익명 로그인
  - 이메일 링크 전송 및 완료
  - 로그아웃과 계정 삭제

- `lib/app/services/journal_service.dart`
  - 오늘의 글 CRUD
  - 공개 피드 페이지 조회
  - 댓글, 답글 연동
  - 로컬 캐시 동기화
  - 오늘 자정 만료 예정 글 실시간 감시

- `lib/app/services/gratitude_sharing_service.dart`
  - 공개 피드 리액션(공감) 추가 및 실시간 구독
  - 나눔 피드 presence 상태 관리

- `lib/app/services/public_journal_bookmark_service.dart`
  - 로컬 북마크 저장 및 실시간 구독

- `lib/app/services/invite_code_service.dart`
  - 초대코드 생성
  - 사용 가능 여부 확인
  - 초대 이력/대시보드 조회

- `lib/app/services/account_status_service.dart`
  - 계정 상태 판정
  - 잠금 및 복구 관련 데이터 처리

- `lib/app/services/reminder_settings_service.dart`
  - 알림 권한 확인
  - 매일 리마인더 시간 저장
  - 로컬 알림 예약

- `lib/app/services/journal_iap_service.dart`
  - 스토어 상품 조회
  - 결제 시작/복구
  - 미완료 결제 상태 저장
  - 공개 기간 연장 결제 적용

### Firebase and backend

- `firebase.json`
  - Firestore rules/indexes
  - Realtime Database rules
  - Functions source
  - Hosting rewrites

- `functions/index.js`
  - Firestore 트리거
  - Callable/HTTP 함수
  - 스케줄러와 Pub/Sub 처리
  - App Store / Google Play 결제 검증 보조 로직

- `hosting/index.html`
  - `/finishSignIn` 이메일 링크 fallback 페이지
  - 앱 handoff용 정적 엔트리

## Tech Stack

- Flutter
- Riverpod
- Firebase Auth
- Cloud Firestore
- Firebase Realtime Database
- Firebase Storage
- Firebase Messaging
- Firebase App Check
- Cloud Functions for Firebase
- Firebase Hosting
- In-App Purchase

## Repository Layout

```text
grateful-day-app/
  android/
  assets/
  functions/
  hosting/
  ios/
  lib/
    app/
      config/
      l10n/
      models/
      providers/
      screens/
      services/
      theme/
      widgets/
    firebase_options.dart
    l10n/
    main.dart
  test/
  web/
  firebase.json
  firestore.rules
  firestore.indexes.json
  database.rules.json
  pubspec.yaml
```

## Firebase Project

- Project ID: `gratefulday-a7554`
- Android config: [android/app/google-services.json](/Users/dongwon/projects/grateful-day/grateful-day-app/android/app/google-services.json)
- iOS config: [ios/Runner/GoogleService-Info.plist](/Users/dongwon/projects/grateful-day/grateful-day-app/ios/Runner/GoogleService-Info.plist)
- FlutterFire output: [lib/firebase_options.dart](/Users/dongwon/projects/grateful-day/grateful-day-app/lib/firebase_options.dart)
- CLI project alias: [.firebaserc](/Users/dongwon/projects/grateful-day/grateful-day-app/.firebaserc)

## Local Setup

### Flutter app

```bash
flutter pub get
flutter run
```

### Cloud Functions

```bash
cd functions
npm install
```

### Useful checks

```bash
flutter analyze
flutter test
```

## Notable Product Details From The Current Code

- 앱은 세로 모드만 지원합니다.
- 한국어와 영어 로컬라이제이션이 포함되어 있습니다.
- 공개 피드는 페이지 단위 로딩과 읽기 유도 애니메이션을 사용합니다.
- 초대코드는 일일 생성 제한과 잠금 조건을 가집니다.
- 프로필 탭에는 공개 프로필, 로컬 저장 글, 규칙/법률 문서, 알림/설정 진입점이 있습니다.
- 인앱결제 UI가 활성화되어 있으며 공개 기간 연장 UX는 세 가지 타이밍으로 구성됩니다: 작성 중 400자 도달 시 힌트 배너, 제출 직후 바텀시트, 오늘 자정 만료 예정 글 감지 시 앱바 나비 오버레이.

## Deployment Notes

- Firebase Hosting의 `public` 디렉터리는 `hosting/`입니다.
- `/finishSignIn` 경로는 `hosting/index.html`로 rewrite 됩니다.
- Functions 런타임은 `nodejs22`입니다.
- iOS와 Android 모두 Firebase 설정 파일이 저장소에 포함되어 있습니다.

## Verification Status

이 README는 `2026-05-16` 기준 현재 코드 구조를 읽고 갱신했습니다 (인앱결제 UX 구현 반영). 명령 실행 결과는 작업 시점의 실제 `flutter analyze`와 `flutter test` 결과를 따르며, README 안에는 별도의 통과 보장을 적어두지 않았습니다.
