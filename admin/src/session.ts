import {
  collection,
  doc,
  serverTimestamp,
  setDoc,
} from 'firebase/firestore';
import { db } from './firebase';
import { col } from './collections';

const SESSION_KEY = 'adminSessionId';

/// Records an admin login session under {user_private}/{uid}/sessions, mirroring
/// the mobile app's session shape (zDebug_ prefix in dev). localStorage 에
/// session id 를 영구 저장 — 탭/창 다시 열어도 동일 세션 재사용. 재활용 시엔
/// lastSeenAt/updatedAt 만 갱신. 로그아웃 시 `clearAdminSession` 로 정리.
export async function recordAdminSession(uid: string): Promise<void> {
  const existingId = localStorage.getItem(SESSION_KEY);
  if (existingId) {
    // 기존 세션 재사용 — lastSeenAt/updatedAt 만 갱신 (flutter 와 일관).
    await setDoc(
      doc(db, col('user_private'), uid, 'sessions', existingId),
      {
        lastSeenAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    );
    return;
  }
  const sessionRef = doc(collection(db, col('user_private'), uid, 'sessions'));
  await setDoc(sessionRef, {
    sessionId: sessionRef.id,
    uid,
    platform: 'web',
    deviceLabel: 'Admin Web Console',
    appVersion: 'admin',
    osVersion: navigator.userAgent,
    model: 'browser',
    startedAt: serverTimestamp(),
    lastSeenAt: serverTimestamp(),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    endedAt: null,
  });
  localStorage.setItem(SESSION_KEY, sessionRef.id);
}

/// 로그아웃 시 호출 — Firestore 의 세션 doc 에 endedAt 찍어서 종료 표시 +
/// localStorage 키 제거. doc 자체는 보존 (감사 로그 용도).
export async function clearAdminSession(uid: string): Promise<void> {
  const sessionId = localStorage.getItem(SESSION_KEY);
  localStorage.removeItem(SESSION_KEY);
  if (!sessionId) return;
  try {
    await setDoc(
      doc(db, col('user_private'), uid, 'sessions', sessionId),
      {
        endedAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    );
  } catch (err) {
    // 세션 doc 갱신 실패는 로그아웃 자체를 막지 않음.
    console.warn('Failed to mark admin session ended', err);
  }
}
