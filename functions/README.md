# Cloud Functions

이 디렉터리는 Firebase Cloud Functions 배포용 설정입니다.

## Included functions

- `healthCheck`
  - callable function
  - 배포 후 연결 확인용
- `sendCommentNotification`
  - Firestore trigger
  - `journal_entries/{entryId}/comments/{commentId}` 생성 시 작성자에게 푸시 발송
- `sendTestNotification`
  - callable function
  - 현재 로그인 유저의 등록된 FCM 토큰으로 테스트 푸시 발송

## Install

```bash
npm --prefix functions install
```

## Deploy

```bash
firebase deploy --only functions
```

서울 리전을 사용하도록 `asia-northeast3`로 설정되어 있습니다.

런타임은 Firebase 권장 최신 지원 버전인 Node.js 22로 설정되어 있습니다.
