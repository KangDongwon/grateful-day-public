import { useEffect, useRef, useState } from 'react';
import {
  collection,
  deleteField,
  doc,
  getDoc,
  getDocs,
  limit,
  orderBy,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  startAfter,
  updateDoc,
  where,
  writeBatch,
  Timestamp,
  type DocumentData,
  type QueryDocumentSnapshot,
} from 'firebase/firestore';
import { FunctionsError, httpsCallable } from 'firebase/functions';
import { db, functions } from './firebase';
import { col } from './collections';
import { useToast } from './Toast';
import { buildAiTodayEntryId } from './aiToday';
import './modals.css';

const AI_FACE_STYLES: { value: string; label: string }[] = [
  { value: '', label: '(없음 — 이름 첫 글자 표시)' },
  { value: 'ahmugae', label: '아무개' },
  { value: 'huckleberryFinn', label: '허클베리 핀 (미국 소년)' },
];

function fmt(value: unknown): string {
  if (value == null) return '-';
  if (value instanceof Timestamp) return value.toDate().toLocaleString();
  return String(value);
}

function ModalShell({
  title,
  onClose,
  children,
  large = false,
}: {
  title: string;
  onClose: () => void;
  children: React.ReactNode;
  large?: boolean;
}) {
  return (
    <div className="modal-overlay" onClick={onClose}>
      <div
        className={large ? 'modal-card modal-card-large' : 'modal-card'}
        onClick={(e) => e.stopPropagation()}
      >
        <div className="modal-header">
          <h2>{title}</h2>
          <button className="modal-close" onClick={onClose}>
            ✕
          </button>
        </div>
        <div className="modal-body">{children}</div>
      </div>
    </div>
  );
}

function Field({ label, value }: { label: string; value: string }) {
  return (
    <div className="modal-field">
      <span className="modal-field-label">{label}</span>
      <span className="modal-field-value">{value}</span>
    </div>
  );
}

// Session-level cache for already-fetched journal entry docs.
const entryDocCache = new Map<string, DocumentData | null>(); // null = missing

/// Simplified journal entry view for report review.
export function EntryDetailModal({
  entryId,
  onClose,
}: {
  entryId: string;
  onClose: () => void;
}) {
  const cached = entryDocCache.has(entryId)
    ? entryDocCache.get(entryId) ?? null
    : undefined;
  const [data, setData] = useState<DocumentData | null>(cached ?? null);
  const [loading, setLoading] = useState(cached === undefined);
  const [missing, setMissing] = useState(cached === null);

  useEffect(() => {
    if (entryDocCache.has(entryId)) return;
    let cancelled = false;
    (async () => {
      try {
        const snap = await getDoc(doc(db, col('public_journal_entries'), entryId));
        if (cancelled) return;
        if (!snap.exists()) {
          entryDocCache.set(entryId, null);
          setMissing(true);
        } else {
          const d = snap.data();
          entryDocCache.set(entryId, d);
          setData(d);
        }
      } catch (err) {
        console.error('Failed to load entry', err);
        if (!cancelled) setMissing(true);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [entryId]);

  return (
    <ModalShell title="일기 정보" onClose={onClose}>
      {loading ? (
        <p>불러오는 중…</p>
      ) : missing || !data ? (
        <p>일기를 찾을 수 없습니다 (이미 만료/삭제되었을 수 있어요).</p>
      ) : (
        <>
          <Field label="작성자" value={fmt(data.authorNickname)} />
          <Field label="국가" value={fmt(data.authorCountryCode)} />
          <Field label="작성일" value={fmt(data.writtenAt)} />
          <Field label="공개 종료" value={fmt(data.visibleUntil)} />
          <div className="modal-field modal-field-block">
            <span className="modal-field-label">내용</span>
            <p className="modal-content-text">{fmt(data.content)}</p>
          </div>
        </>
      )}
    </ModalShell>
  );
}

// Session-level cache for already-fetched user docs. Cleared on browser refresh.
const userDocCache = new Map<string, DocumentData | null>(); // null = missing

/// Simplified reporter info for report review.
export function UserDetailModal({
  uid,
  onClose,
}: {
  uid: string;
  onClose: () => void;
}) {
  const cached = userDocCache.has(uid) ? userDocCache.get(uid) ?? null : undefined;
  const [data, setData] = useState<DocumentData | null>(cached ?? null);
  const [loading, setLoading] = useState(cached === undefined);
  const [missing, setMissing] = useState(cached === null);
  const [showPrivate, setShowPrivate] = useState(false);

  useEffect(() => {
    if (userDocCache.has(uid)) return;
    let cancelled = false;
    (async () => {
      try {
        const snap = await getDoc(doc(db, col('users'), uid));
        if (cancelled) return;
        if (!snap.exists()) {
          userDocCache.set(uid, null);
          setMissing(true);
        } else {
          const d = snap.data();
          userDocCache.set(uid, d);
          setData(d);
        }
      } catch (err) {
        console.error('Failed to load user', err);
        if (!cancelled) setMissing(true);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [uid]);

  return (
    <>
      <ModalShell title="신고자 정보" onClose={onClose}>
        {loading ? (
          <p>불러오는 중…</p>
        ) : missing || !data ? (
          <p>사용자를 찾을 수 없습니다.</p>
        ) : (
          <>
            <div className="modal-detail-action">
              <button
                type="button"
                className="modal-secondary-button"
                onClick={() => setShowPrivate(true)}
              >
                신고자 상세
              </button>
            </div>
            <div className="modal-field">
              <span className="modal-field-label">프로필사진</span>
              {data.photoPath ? (
                <img
                  className="modal-avatar"
                  src={String(data.photoPath)}
                  alt=""
                  onError={(e) => {
                    (e.currentTarget as HTMLImageElement).style.display = 'none';
                  }}
                />
              ) : (
                <span className="modal-field-value">-</span>
              )}
            </div>
            <Field label="닉네임" value={fmt(data.nickname)} />
            <Field label="국가" value={fmt(data.countryCode)} />
            <Field label="UID" value={uid} />
            <Field label="자기소개" value={fmt(data.bio)} />
          </>
        )}
      </ModalShell>
      {showPrivate && (
        <UserPrivateDetailModal uid={uid} onClose={() => setShowPrivate(false)} />
      )}
    </>
  );
}

// Session-level cache for user_private docs.
const userPrivateDocCache = new Map<string, DocumentData | null>();

/// Reporter private info — opens from "신고자 상세" button on UserDetailModal.
function UserPrivateDetailModal({
  uid,
  onClose,
}: {
  uid: string;
  onClose: () => void;
}) {
  const cached = userPrivateDocCache.has(uid)
    ? userPrivateDocCache.get(uid) ?? null
    : undefined;
  const [data, setData] = useState<DocumentData | null>(cached ?? null);
  const [loading, setLoading] = useState(cached === undefined);
  const [missing, setMissing] = useState(cached === null);

  useEffect(() => {
    if (userPrivateDocCache.has(uid)) return;
    let cancelled = false;
    (async () => {
      try {
        const snap = await getDoc(doc(db, col('user_private'), uid));
        if (cancelled) return;
        if (!snap.exists()) {
          userPrivateDocCache.set(uid, null);
          setMissing(true);
        } else {
          const d = snap.data();
          userPrivateDocCache.set(uid, d);
          setData(d);
        }
      } catch (err) {
        console.error('Failed to load user_private', err);
        if (!cancelled) setMissing(true);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [uid]);

  return (
    <ModalShell title="신고자 상세" onClose={onClose}>
      {loading ? (
        <p>불러오는 중…</p>
      ) : missing || !data ? (
        <p>비공개 정보를 찾을 수 없습니다.</p>
      ) : (
        <>
          <Field label="이메일" value={fmt(data.email)} />
          <Field label="가입수단" value={fmt(data.provider)} />
          <Field label="익명" value={data.isAnonymous ? '예' : '아니오'} />
          <Field label="이메일 인증" value={data.emailVerified ? '예' : '아니오'} />
          <Field label="상태" value={fmt(data.status)} />
          <Field label="권한" value={fmt(data.role)} />
          <Field label="일기 수" value={fmt(data.journalWrittenCount)} />
          <Field label="댓글 수" value={fmt(data.replyWrittenCount)} />
          <Field label="초대 수" value={fmt(data.inviteCount)} />
          <Field label="스트릭" value={fmt(data.streakBalance)} />
          <Field label="가입일" value={fmt(data.createdAt)} />
          <Field label="UID" value={uid} />
        </>
      )}
    </ModalShell>
  );
}

/// Simplified purchase record view (iap_purchases) for inquiry review.
export function PurchaseDetailModal({
  purchaseId,
  onClose,
  onShowEvents,
}: {
  purchaseId: string;
  onClose: () => void;
  onShowEvents: () => void;
}) {
  const [data, setData] = useState<DocumentData | null>(null);
  const [loading, setLoading] = useState(true);
  const [missing, setMissing] = useState(false);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const snap = await getDoc(doc(db, col('iap_purchases'), purchaseId));
        if (cancelled) return;
        if (!snap.exists()) setMissing(true);
        else setData(snap.data());
      } catch (err) {
        console.error('Failed to load purchase', err);
        if (!cancelled) setMissing(true);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [purchaseId]);

  return (
    <ModalShell title="구매 정보" onClose={onClose}>
      {loading ? (
        <p>불러오는 중…</p>
      ) : missing || !data ? (
        <p>구매 기록을 찾을 수 없습니다.</p>
      ) : (
        <>
          <Field label="스토어" value={fmt(data.store)} />
          <Field label="상품" value={fmt(data.productId)} />
          <Field label="연장일수" value={fmt(data.extensionDays)} />
          <Field label="환경" value={fmt(data.environment)} />
          <Field label="구매일" value={fmt(data.purchaseDate)} />
          <Field label="환불상태" value={fmt(data.refundStatus)} />
          <div className="modal-field">
            <span className="modal-field-label">구매ID</span>
            <span
              className="modal-field-value modal-link"
              onClick={onShowEvents}
            >
              {purchaseId}
            </span>
          </div>
        </>
      )}
    </ModalShell>
  );
}

/// Store webhook events linked to a purchase (matchedPurchaseId).
export function StoreEventsModal({
  purchaseId,
  onClose,
}: {
  purchaseId: string;
  onClose: () => void;
}) {
  const [events, setEvents] = useState<DocumentData[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const snap = await getDocs(
          query(
            collection(db, col('iap_store_events')),
            where('matchedPurchaseId', '==', purchaseId),
            limit(50),
          ),
        );
        if (cancelled) return;
        const rows: DocumentData[] = snap.docs.map((d) => ({
          id: d.id,
          ...d.data(),
        }));
        rows.sort((a, b) => {
          const at = a.createdAt instanceof Timestamp ? a.createdAt.toMillis() : 0;
          const bt = b.createdAt instanceof Timestamp ? b.createdAt.toMillis() : 0;
          return bt - at;
        });
        setEvents(rows);
      } catch (err) {
        console.error('Failed to load store events', err);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [purchaseId]);

  return (
    <ModalShell title="스토어 이벤트" onClose={onClose}>
      {loading ? (
        <p>불러오는 중…</p>
      ) : events.length === 0 ? (
        <p>연결된 스토어 이벤트가 없습니다.</p>
      ) : (
        <div className="modal-event-list">
          {events.map((ev) => (
            <div key={ev.id as string} className="modal-event">
              <div className="modal-event-top">
                <span className="modal-event-type">
                  {fmt(ev.notificationType ?? ev.eventType)}
                </span>
                <span className="modal-event-status">{fmt(ev.status)}</span>
              </div>
              <div className="modal-event-meta">
                {ev.subtype ? `${fmt(ev.subtype)} · ` : ''}
                {fmt(ev.createdAt)}
              </div>
              {ev.reason ? (
                <div className="modal-event-reason">{fmt(ev.reason)}</div>
              ) : null}
            </div>
          ))}
        </div>
      )}
    </ModalShell>
  );
}

/// Invite request: show 사유 and 소개 together regardless of which cell was tapped.
export function InviteRequestTextsModal({
  reason,
  introduction,
  onClose,
}: {
  reason: string;
  introduction: string;
  onClose: () => void;
}) {
  return (
    <ModalShell title="신청 내용" onClose={onClose} large>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">사유</span>
        <p className="modal-content-text">{reason || '-'}</p>
      </div>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">소개</span>
        <p className="modal-content-text">{introduction || '-'}</p>
      </div>
    </ModalShell>
  );
}

/// Simple read-only full-text viewer (for long reason / introduction fields).
export function TextModal({
  title,
  content,
  onClose,
}: {
  title: string;
  content: string;
  onClose: () => void;
}) {
  return (
    <ModalShell title={title} onClose={onClose}>
      <p className="modal-content-text">{content || '-'}</p>
    </ModalShell>
  );
}

/// AI account view with editable bio. Data is provided by the caller (AI list
/// row) — no extra fetch needed.
export function AiUserDetailModal({
  uid,
  data,
  onClose,
  onSaved,
  onDeleted,
}: {
  uid: string;
  data: DocumentData | null;
  onClose: () => void;
  onSaved?: (updates: {
    nickname: string;
    countryCode: string;
    bio: string;
    aiStyle: string;
  }) => void;
  onDeleted?: (uid: string) => void;
}) {
  const [nickname, setNickname] = useState(
    typeof data?.nickname === 'string' ? data!.nickname : '',
  );
  const [countryCode, setCountryCode] = useState(
    typeof data?.countryCode === 'string' ? data!.countryCode : '',
  );
  const [bio, setBio] = useState(
    typeof data?.bio === 'string' ? data!.bio : '',
  );
  const [bioUS, setBioUS] = useState(
    typeof data?.bio_US === 'string' ? data!.bio_US : '',
  );
  const [bioJP, setBioJP] = useState(
    typeof data?.bio_JP === 'string' ? data!.bio_JP : '',
  );
  const [bioKR, setBioKR] = useState(
    typeof data?.bio_KR === 'string' ? data!.bio_KR : '',
  );
  const [bioLang, setBioLang] = useState<'default' | 'US' | 'JP' | 'KR'>(
    'default',
  );
  const [aiStyle, setAiStyle] = useState(
    typeof data?.aiStyle === 'string' ? data!.aiStyle : '',
  );
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const showToast = useToast();

  const bioValue =
    bioLang === 'default'
      ? bio
      : bioLang === 'US'
        ? bioUS
        : bioLang === 'JP'
          ? bioJP
          : bioKR;
  const setBioValue = (v: string) => {
    if (bioLang === 'default') setBio(v);
    else if (bioLang === 'US') setBioUS(v);
    else if (bioLang === 'JP') setBioJP(v);
    else setBioKR(v);
  };

  async function save() {
    if (saving) return;
    setSaving(true);
    try {
      // users doc + app_config/runtime 의 aiInfo 를 한 트랜잭션으로 묶음.
      // version 은 트랜잭션 안에서 read → +1 → 두 곳 동일하게 write.
      await runTransaction(db, async (tx) => {
        const userRef = doc(db, col('users'), uid);
        const runtimeRef = doc(db, 'app_config', 'runtime');
        await tx.get(userRef);
        tx.update(userRef, {
          nickname,
          countryCode,
          bio,
          bio_US: bioUS,
          bio_JP: bioJP,
          bio_KR: bioKR,
          aiStyle: aiStyle ? aiStyle : deleteField(),
          updatedAt: serverTimestamp(),
        });
        tx.set(
          runtimeRef,
          { aiInfo: { [uid]: { profileUpdatedAt: serverTimestamp() } } },
          { merge: true },
        );
      });
      showToast('저장되었어요', 'success');
      onSaved?.({ nickname, countryCode, bio, aiStyle });
      onClose();
    } catch (err) {
      console.error('Failed to update AI user', err);
      showToast('저장에 실패했어요', 'error');
      setSaving(false);
    }
  }

  async function deleteAccount() {
    if (deleting || saving) return;
    // 비가역 — 일지 + user_private + users doc 까지 모두 삭제됨.
    const confirmed = window.confirm(
      `정말 이 AI 계정을 삭제할까요?\n\n` +
      `· UID: ${uid}\n` +
      `· 공개 일지, 보관 일지, 계정 문서까지 모두 삭제됩니다.\n` +
      `· 되돌릴 수 없습니다.`,
    );
    if (!confirmed) return;

    setDeleting(true);
    try {
      await httpsCallable(
        functions,
        'deleteAiAccountByAdmin',
      )({
        uid,
        useDebugCollections: import.meta.env.DEV,
      });
      showToast('삭제되었어요', 'success');
      onDeleted?.(uid);
      onClose();
    } catch (err) {
      console.error('deleteAiAccountByAdmin failed', err);
      const msg =
        err instanceof FunctionsError
          ? err.message || '삭제에 실패했어요.'
          : '삭제에 실패했어요.';
      showToast(msg, 'error');
      setDeleting(false);
    }
  }

  return (
    <ModalShell title="AI 계정 정보" onClose={onClose} large>
      {!data ? (
        <p>사용자를 찾을 수 없습니다.</p>
      ) : (
        <>
          <div className="modal-field-stats">
            UID {uid} · 일지 {fmt(data.journalWrittenCount)}
          </div>
          <div className="modal-field">
            <span className="modal-field-label">닉네임</span>
            <input
              className="modal-field-input"
              type="text"
              value={nickname}
              onChange={(e) => setNickname(e.target.value)}
            />
          </div>
          <div className="modal-field">
            <span className="modal-field-label">국가</span>
            <input
              className="modal-field-input"
              type="text"
              value={countryCode}
              onChange={(e) => setCountryCode(e.target.value)}
              placeholder="예: KR"
            />
          </div>
          <div className="modal-field">
            <span className="modal-field-label">스타일</span>
            <select
              className="modal-field-select"
              value={aiStyle}
              onChange={(e) => setAiStyle(e.target.value)}
            >
              {AI_FACE_STYLES.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          </div>
          <div className="modal-field modal-field-block modal-field-grow">
            <span className="modal-field-label">소개</span>
            <div className="modal-bio-lang-tabs">
              {(
                [
                  { value: 'default', label: '기본' },
                  { value: 'US', label: '영어' },
                  { value: 'JP', label: '일본어' },
                  { value: 'KR', label: '한국어' },
                ] as const
              ).map((opt) => (
                <button
                  key={opt.value}
                  type="button"
                  className={
                    bioLang === opt.value
                      ? 'modal-bio-lang-tab active'
                      : 'modal-bio-lang-tab'
                  }
                  onClick={() => setBioLang(opt.value)}
                >
                  {opt.label}
                </button>
              ))}
            </div>
            <textarea
              className="modal-bio-textarea"
              value={bioValue}
              onChange={(e) => setBioValue(e.target.value)}
            />
          </div>
          <div className="modal-actions-split">
            <button
              className="modal-danger-btn"
              onClick={deleteAccount}
              disabled={saving || deleting}
            >
              {deleting ? '삭제 중…' : '삭제'}
            </button>
            <button
              className="modal-primary-btn"
              onClick={save}
              disabled={saving || deleting}
            >
              {saving ? '저장 중…' : '저장'}
            </button>
          </div>
        </>
      )}
    </ModalShell>
  );
}

function truncate(s: string, n: number): string {
  if (s.length <= n) return s;
  return s.slice(0, n) + '…';
}

const AI_JOURNALS_PAGE_SIZE = 5;

type CachedAiJournals = {
  rows: DocumentData[];
  lastDoc: QueryDocumentSnapshot | null;
  hasMore: boolean;
};

// AI 별 아카이브 일기 리스트 세션 캐시. 브라우저 새로고침 시 clear.
// rows + Firestore 커서 (lastDoc) + hasMore 를 함께 보관 → 팝업 재open 시
// 다음 페이지부터 이어서 fetch 가능.
const aiJournalsCache = new Map<string, CachedAiJournals>();

/// AI account's journal entries — writtenAt desc, page size 5, sentinel 로 무한
/// 스크롤. Firestore 커서 기반 → 세션 캐시에 마지막 커서 보관.
export function AiJournalsModal({
  uid,
  onClose,
}: {
  uid: string;
  onClose: () => void;
}) {
  const cached = aiJournalsCache.get(uid);
  const [rows, setRowsInternal] = useState<DocumentData[]>(cached?.rows ?? []);
  const [lastDoc, setLastDocInternal] = useState<QueryDocumentSnapshot | null>(
    cached?.lastDoc ?? null,
  );
  const [hasMore, setHasMoreInternal] = useState(cached?.hasMore ?? true);
  const [loading, setLoading] = useState(cached === undefined);
  const [loadingMore, setLoadingMore] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [selected, setSelected] = useState<DocumentData | null>(null);
  const sentinelRef = useRef<HTMLDivElement | null>(null);

  // state 3개 (rows/lastDoc/hasMore) 를 한 번에 갱신 + 캐시 동기화.
  const commit = (
    nextRows: DocumentData[],
    nextLastDoc: QueryDocumentSnapshot | null,
    nextHasMore: boolean,
  ) => {
    setRowsInternal(nextRows);
    setLastDocInternal(nextLastDoc);
    setHasMoreInternal(nextHasMore);
    aiJournalsCache.set(uid, {
      rows: nextRows,
      lastDoc: nextLastDoc,
      hasMore: nextHasMore,
    });
  };

  // rows 만 갱신 시 (편집/삭제) — 커서/hasMore 은 유지.
  const setRows = (
    updater: DocumentData[] | ((prev: DocumentData[]) => DocumentData[]),
  ) => {
    setRowsInternal((prev) => {
      const next = typeof updater === 'function' ? updater(prev) : updater;
      aiJournalsCache.set(uid, {
        rows: next,
        lastDoc,
        hasMore,
      });
      return next;
    });
  };

  const loadPage = async (cursor: QueryDocumentSnapshot | null) => {
    const baseCol = collection(db, col('users'), uid, 'archive_journal_entries');
    const snap = await getDocs(
      cursor
        ? query(
            baseCol,
            orderBy('writtenAt', 'desc'),
            startAfter(cursor),
            limit(AI_JOURNALS_PAGE_SIZE),
          )
        : query(
            baseCol,
            orderBy('writtenAt', 'desc'),
            limit(AI_JOURNALS_PAGE_SIZE),
          ),
    );
    const newRows: DocumentData[] = snap.docs.map((d) => ({
      id: d.id,
      ...d.data(),
    }));
    const newLastDoc = snap.docs[snap.docs.length - 1] ?? null;
    const newHasMore = snap.docs.length === AI_JOURNALS_PAGE_SIZE;
    return { newRows, newLastDoc, newHasMore };
  };

  useEffect(() => {
    if (aiJournalsCache.has(uid)) return;
    let cancelled = false;
    (async () => {
      try {
        const { newRows, newLastDoc, newHasMore } = await loadPage(null);
        if (cancelled) return;
        commit(newRows, newLastDoc, newHasMore);
      } catch (err) {
        console.error('Failed to load AI archive entries', err);
        if (!cancelled) setError('일기를 불러오지 못했어요.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [uid]);

  // Sentinel 이 보이면 다음 페이지 fetch.
  useEffect(() => {
    const node = sentinelRef.current;
    if (!node) return;
    if (!hasMore || loading || loadingMore) return;
    const observer = new IntersectionObserver(
      (entries) => {
        if (!entries.some((e) => e.isIntersecting)) return;
        setLoadingMore(true);
        (async () => {
          try {
            const { newRows, newLastDoc, newHasMore } = await loadPage(lastDoc);
            commit([...rows, ...newRows], newLastDoc, newHasMore);
          } catch (err) {
            console.error('Failed to load more AI archive entries', err);
          } finally {
            setLoadingMore(false);
          }
        })();
      },
      { root: node.parentElement, rootMargin: '0px', threshold: 0.1 },
    );
    observer.observe(node);
    return () => observer.disconnect();
  }, [hasMore, loading, loadingMore, lastDoc, rows]);

  const visibleRows = rows;

  return (
    <>
      <ModalShell title="AI 일기 목록" onClose={onClose} large>
        {loading ? (
          <p>불러오는 중…</p>
        ) : error ? (
          <p className="modal-error">{error}</p>
        ) : rows.length === 0 ? (
          <p>일기가 없습니다.</p>
        ) : (
          <div className="modal-journal-table-scroll">
            <table className="modal-journal-table">
              <thead>
                <tr>
                  <th className="modal-journal-th-date">날짜</th>
                  <th>내용</th>
                </tr>
              </thead>
              <tbody>
                {visibleRows.map((r) => (
                  <tr
                    key={r.id as string}
                    className="modal-journal-row"
                    onClick={() => setSelected(r)}
                  >
                    <td className="modal-journal-td-date">{fmt(r.writtenAt)}</td>
                    <td className="modal-journal-td-content">
                      {truncate(String(r.content ?? ''), 80)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            {hasMore && (
              <div ref={sentinelRef} className="modal-journal-sentinel">
                {loadingMore ? '불러오는 중…' : ''}
              </div>
            )}
          </div>
        )}
      </ModalShell>
      {selected && (
        <AiJournalEntryDetailModal
          aiUid={uid}
          entry={selected}
          onClose={() => setSelected(null)}
          onSaved={(entryId, updates) => {
            setRows((current) =>
              current.map((r) => (r.id === entryId ? { ...r, ...updates } : r)),
            );
          }}
          onDeleted={(entryId) => {
            setRows((current) => current.filter((r) => r.id !== entryId));
          }}
        />
      )}
    </>
  );
}

/// Full-entry view for a single AI archive entry (row tap target).
/// 오늘 일기인 경우에만 삭제 버튼 노출 — deleteAiJournalEntryByAdmin CF 는
/// 서버 기준 오늘의 entry 만 지움.
function AiJournalEntryDetailModal({
  aiUid,
  entry,
  onClose,
  onSaved,
  onDeleted,
}: {
  aiUid: string;
  entry: DocumentData;
  onClose: () => void;
  onSaved?: (entryId: string, updates: { content: string; contentLength: number; score: number }) => void;
  onDeleted?: (entryId: string) => void;
}) {
  const [content, setContent] = useState(String(entry.content ?? ''));
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const showToast = useToast();

  async function saveEntry() {
    if (saving || deleting) return;
    const trimmed = content.trim();
    if (!trimmed) {
      showToast('내용을 입력해주세요.', 'error');
      return;
    }
    const entryId = String(entry.id ?? '');
    if (!entryId) {
      showToast('entry id 를 찾을 수 없어요.', 'error');
      return;
    }
    const writtenAt = entry.writtenAt instanceof Timestamp
      ? entry.writtenAt.toDate()
      : null;
    if (!writtenAt) {
      showToast('writtenAt 을 찾을 수 없어요.', 'error');
      return;
    }

    setSaving(true);
    try {
      const contentLength = [...trimmed].length;
      const commentCount = typeof entry.commentCount === 'number'
        ? entry.commentCount
        : 0;
      const score = commentCount * 20 + Math.min(contentLength, 300) * 0.1;

      const yearId = String(writtenAt.getUTCFullYear());
      const monthKey = String(writtenAt.getUTCMonth() + 1).padStart(2, '0');
      const dayKey = String(writtenAt.getUTCDate()).padStart(2, '0');

      const batch = writeBatch(db);
      batch.update(
        doc(db, col('users'), aiUid, 'archive_journal_entries', entryId),
        {
          content: trimmed,
          contentLength,
          score,
          updatedAt: serverTimestamp(),
        },
      );
      // journal_dates 갱신 — 앱은 이 값으로 캐시 stale 판정. year doc 이 없으면
      // set(merge) 로 자동 생성됨.
      batch.set(
        doc(db, col('users'), aiUid, 'journal_dates', yearId),
        {
          year: yearId,
          months: {
            [monthKey]: {
              [dayKey]: {
                updatedAt: serverTimestamp(),
              },
            },
          },
        },
        { merge: true },
      );
      // dates 캐시 무효화 신호 — 클라의 ensureAiJournalDatesCached 가 감지.
      batch.set(
        doc(db, 'app_config', 'runtime'),
        {
          aiInfo: {
            [aiUid]: {
              journalDatesUpdatedAt: serverTimestamp(),
            },
          },
        },
        { merge: true },
      );
      await batch.commit();

      showToast('저장되었어요', 'success');
      onSaved?.(entryId, { content: trimmed, contentLength, score });
      onClose();
    } catch (err) {
      console.error('AiJournalEntryDetailModal.saveEntry failed', err);
      showToast('저장에 실패했어요', 'error');
      setSaving(false);
    }
  }

  async function deleteEntry() {
    if (saving || deleting) return;
    const confirmed = window.confirm(
      `이 일기를 삭제할까요?\n\n` +
      `· AI 계정: ${aiUid}\n` +
      `· entry: ${String(entry.id ?? '')}\n` +
      `· 되돌릴 수 없습니다.`,
    );
    if (!confirmed) return;
    setDeleting(true);
    try {
      // TODO: 백엔드 연동 — 아카이브 entry 삭제 CF.
      // 지금은 UI placeholder.
      await new Promise((resolve) => setTimeout(resolve, 300));
      onDeleted?.(String(entry.id ?? ''));
      onClose();
    } finally {
      setDeleting(false);
    }
  }

  return (
    <ModalShell title="일기 전체 보기" onClose={onClose} large>
      <div className="modal-journal-date">{fmt(entry.writtenAt)}</div>
      <div className="modal-field modal-field-block modal-field-grow">
        <span className="modal-field-label">내용 *</span>
        <textarea
          className="modal-bio-textarea"
          value={content}
          onChange={(e) => setContent(e.target.value)}
        />
      </div>
      <div className="modal-actions-split">
        <button
          className="modal-danger-btn"
          onClick={deleteEntry}
          disabled={saving || deleting}
        >
          {deleting ? '삭제 중…' : '삭제'}
        </button>
        <button
          className="modal-primary-btn"
          onClick={saveEntry}
          disabled={saving || deleting}
        >
          {saving ? '저장 중…' : '저장'}
        </button>
      </div>
    </ModalShell>
  );
}

/// Status change for a report / invite request.
export function StatusModal({
  collectionName,
  reportId,
  currentStatus,
  options,
  onClose,
  onChanged,
}: {
  collectionName: string;
  reportId: string;
  currentStatus: string;
  options: { value: string; label: string }[];
  onClose: () => void;
  onChanged: (status: string) => void;
}) {
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function apply(status: string) {
    if (saving || status === currentStatus) {
      if (status === currentStatus) onClose();
      return;
    }
    setSaving(true);
    setError(null);
    try {
      await updateDoc(doc(db, col(collectionName), reportId), {
        status,
        updatedAt: serverTimestamp(),
      });
      onChanged(status);
      onClose();
    } catch (err) {
      console.error('Failed to update status', err);
      setError('상태 변경에 실패했어요.');
      setSaving(false);
    }
  }

  return (
    <ModalShell title="상태 변경" onClose={onClose}>
      <div className="modal-status-list">
        {options.map((opt) => (
          <button
            key={opt.value}
            className={
              opt.value === currentStatus
                ? 'modal-status-item current'
                : 'modal-status-item'
            }
            onClick={() => apply(opt.value)}
            disabled={saving}
          >
            {opt.label}
            {opt.value === currentStatus && ' (현재)'}
          </button>
        ))}
      </div>
      {error && <p className="modal-error">{error}</p>}
    </ModalShell>
  );
}

const JOURNAL_CREATE_ERROR_LABELS: Record<string, string> = {
  content_required: '내용을 입력해주세요.',
  entry_already_exists: '이 AI 계정은 오늘 이미 일기를 생성했어요.',
  user_not_found: 'AI 계정을 찾을 수 없습니다.',
  not_an_ai_user: '해당 계정은 AI 계정이 아닙니다.',
};

/// Admin-only form: create or edit today's public journal entry for an AI account.
export function AiJournalEntryCreateModal({
  uid,
  nickname,
  onClose,
  onCreated,
}: {
  uid: string;
  nickname?: string;
  onClose: () => void;
  onCreated: () => void;
}) {
  const [content, setContent] = useState('');
  const [loading, setLoading] = useState(true);
  const [editing, setEditing] = useState(false);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const showToast = useToast();

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const entryId = await buildAiTodayEntryId(uid);
        const snap = await getDoc(
          doc(db, col('public_journal_entries'), entryId),
        );
        if (cancelled) return;
        if (snap.exists()) {
          setContent(String(snap.data()?.content ?? ''));
          setEditing(true);
        }
      } catch (err) {
        console.error('Failed to load today entry', err);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [uid]);

  async function submit() {
    if (saving || deleting) return;
    if (!content.trim()) {
      setError('내용을 입력해주세요.');
      return;
    }
    setSaving(true);
    setError(null);
    try {
      await httpsCallable(
        functions,
        'createAiJournalEntryByAdmin',
      )({
        uid,
        content: content.trim(),
        useDebugCollections: import.meta.env.DEV,
      });
      showToast(
        editing ? '오늘 일기가 수정되었어요' : '오늘 일기가 생성되었어요',
        'success',
      );
      onCreated();
      onClose();
    } catch (err) {
      console.error('createAiJournalEntryByAdmin failed', err);
      let msg = editing ? '수정에 실패했어요.' : '생성에 실패했어요.';
      if (err instanceof FunctionsError) {
        const code = err.message;
        msg = JOURNAL_CREATE_ERROR_LABELS[code] ?? err.message ?? msg;
      }
      setError(msg);
      setSaving(false);
    }
  }

  async function deleteEntry() {
    if (saving || deleting) return;
    const confirmed = window.confirm(
      `오늘 일기를 삭제할까요?\n\n` +
      `· AI 계정: ${nickname ? `${nickname} (${uid})` : uid}\n` +
      `· 되돌릴 수 없습니다.`,
    );
    if (!confirmed) return;
    setDeleting(true);
    setError(null);
    try {
      await httpsCallable(
        functions,
        'deleteAiJournalEntryByAdmin',
      )({
        uid,
        useDebugCollections: import.meta.env.DEV,
      });
      showToast('오늘 일기가 삭제되었어요', 'success');
      onCreated();
      onClose();
    } catch (err) {
      console.error('deleteAiJournalEntryByAdmin failed', err);
      let msg = '삭제에 실패했어요.';
      if (err instanceof FunctionsError) {
        const code = err.message;
        msg = JOURNAL_CREATE_ERROR_LABELS[code] ?? err.message ?? msg;
      }
      setError(msg);
      setDeleting(false);
    }
  }

  const title = editing ? '오늘 일기 수정' : '오늘 일기 생성';
  const submitLabel = editing
    ? saving
      ? '수정 중…'
      : '수정'
    : saving
      ? '생성 중…'
      : '생성';

  return (
    <ModalShell title={title} onClose={onClose} large>
      <div className="modal-field">
        <span className="modal-field-label">대상</span>
        <span className="modal-field-value">
          {nickname ? `${nickname} (${uid})` : uid}
        </span>
      </div>
      {loading ? (
        <p>불러오는 중…</p>
      ) : (
        <>
          <div className="modal-field modal-field-block modal-field-grow">
            <span className="modal-field-label">내용 *</span>
            <textarea
              className="modal-bio-textarea"
              value={content}
              onChange={(e) => setContent(e.target.value)}
              placeholder="오늘의 일기 내용"
            />
          </div>
          {error && <p className="modal-error">{error}</p>}
          {editing ? (
            <div className="modal-actions-split">
              <button
                className="modal-danger-btn"
                onClick={deleteEntry}
                disabled={saving || deleting}
              >
                {deleting ? '삭제 중…' : '삭제'}
              </button>
              <button
                className="modal-primary-btn"
                onClick={submit}
                disabled={saving || deleting}
              >
                {submitLabel}
              </button>
            </div>
          ) : (
            <div className="modal-actions">
              <button
                className="modal-primary-btn"
                onClick={submit}
                disabled={saving}
              >
                {submitLabel}
              </button>
            </div>
          )}
        </>
      )}
    </ModalShell>
  );
}

/// Admin-only form to create a new AI user account.
export function AiAccountCreateModal({
  onClose,
  onCreated,
}: {
  onClose: () => void;
  onCreated: () => void;
}) {
  const [nickname, setNickname] = useState('');
  const [countryCode, setCountryCode] = useState('');
  const [bio, setBio] = useState('');
  const [photoPath, setPhotoPath] = useState('');
  const [aiStyle, setAiStyle] = useState('');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const showToast = useToast();

  async function submit() {
    if (saving) return;
    if (!nickname.trim()) {
      setError('닉네임을 입력해주세요.');
      return;
    }
    setSaving(true);
    setError(null);
    try {
      await httpsCallable(
        functions,
        'createAiAccountByAdmin',
      )({
        nickname: nickname.trim(),
        countryCode: countryCode.trim(),
        bio: bio.trim(),
        photoPath: photoPath.trim(),
        aiStyle,
        useDebugCollections: import.meta.env.DEV,
      });
      showToast('AI 계정이 생성되었어요', 'success');
      onCreated();
      onClose();
    } catch (err) {
      console.error('createAiAccountByAdmin failed', err);
      const msg =
        err instanceof FunctionsError
          ? err.message || '생성에 실패했어요.'
          : '생성에 실패했어요.';
      setError(msg);
      setSaving(false);
    }
  }

  return (
    <ModalShell title="신규 AI 계정 생성" onClose={onClose}>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">닉네임 *</span>
        <input
          className="modal-input"
          value={nickname}
          onChange={(e) => setNickname(e.target.value)}
        />
      </div>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">국가코드 (예: KR)</span>
        <input
          className="modal-input"
          value={countryCode}
          onChange={(e) => setCountryCode(e.target.value.toUpperCase())}
          maxLength={2}
        />
      </div>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">프로필 사진 경로</span>
        <input
          className="modal-input"
          value={photoPath}
          onChange={(e) => setPhotoPath(e.target.value)}
        />
      </div>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">스타일</span>
        <select
          className="modal-input"
          value={aiStyle}
          onChange={(e) => setAiStyle(e.target.value)}
        >
          {AI_FACE_STYLES.map((opt) => (
            <option key={opt.value} value={opt.value}>
              {opt.label}
            </option>
          ))}
        </select>
      </div>
      <div className="modal-field modal-field-block">
        <span className="modal-field-label">소개</span>
        <textarea
          className="modal-bio-textarea"
          value={bio}
          onChange={(e) => setBio(e.target.value)}
          rows={4}
        />
      </div>
      {error && <p className="modal-error">{error}</p>}
      <div className="modal-actions">
        <button
          className="modal-primary-btn"
          onClick={submit}
          disabled={saving}
        >
          {saving ? '생성 중…' : '생성'}
        </button>
      </div>
    </ModalShell>
  );
}
