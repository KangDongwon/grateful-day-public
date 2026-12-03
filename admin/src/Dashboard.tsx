import { useEffect, useState } from 'react';
import { signOut, type User } from 'firebase/auth';
import {
  collection,
  getCountFromServer,
  getDocs,
  limit,
  orderBy,
  query,
  startAfter,
  where,
  Timestamp,
  type DocumentData,
  type QueryDocumentSnapshot,
} from 'firebase/firestore';
import { auth, db } from './firebase';
import { col } from './collections';
import { useToast } from './Toast';
import { isKstToday } from './aiToday';
import InviteCreateView from './InviteCreate';
import AppConfigView from './AppConfigView';
import { clearAdminSession } from './session';
import {
  AiAccountCreateModal,
  AiJournalEntryCreateModal,
  AiJournalsModal,
  AiUserDetailModal,
  EntryDetailModal,
  InviteRequestTextsModal,
  PurchaseDetailModal,
  StatusModal,
  StoreEventsModal,
  TextModal,
  UserDetailModal,
} from './modals';
import './Dashboard.css';

type MenuId = 'home' | 'reports' | 'invites' | 'support' | 'ai' | 'createInvite' | 'appConfig';

type StatusOption = { value: string; label: string };

interface Column {
  key: string;
  label: string;
  map?: Record<string, string>;
  click?:
  | 'entry'
  | 'user'
  | 'aiUser'
  | 'aiJournals'
  | 'status'
  | 'copy'
  | 'text'
  | 'inviteText'
  | 'purchase';
  truncate?: boolean;
}

type ModalState =
  | { kind: 'entry'; entryId: string }
  | { kind: 'user'; uid: string }
  | { kind: 'aiUser'; uid: string }
  | { kind: 'aiJournals'; uid: string }
  | { kind: 'createAi' }
  | { kind: 'createAiEntry'; uid: string; nickname?: string }
  | { kind: 'purchase'; purchaseId: string }
  | { kind: 'storeEvents'; purchaseId: string }
  | { kind: 'status'; reportId: string; status: string }
  | { kind: 'text'; title: string; content: string }
  | { kind: 'inviteText'; reason: string; introduction: string }
  | null;

interface MenuDef {
  id: Exclude<MenuId, 'home'>;
  label: string;
  collection: string;
  columns: Column[];
  // When set, the home count only includes docs matching [field, '==', value].
  countWhere?: [string, string];
  // When set, the list query filters by [field, '==', value]. Skips orderBy to
  // avoid composite index requirements; rows are sorted client-side by createdAt.
  listWhere?: [string, string | boolean | number];
  // Hide from home cards and home counts.
  hideFromHome?: boolean;
  statusOptions?: StatusOption[];
}

const REPORT_STATUS_OPTIONS: StatusOption[] = [
  { value: 'submitted', label: '접수됨' },
  { value: 'approved', label: '승인' },
  { value: 'rejected', label: '반려' },
];

const INVITE_STATUS_OPTIONS: StatusOption[] = [
  { value: 'pending', label: '접수됨' },
  { value: 'approved', label: '승인' },
  { value: 'rejected', label: '반려' },
];

const SUPPORT_STATUS_OPTIONS: StatusOption[] = [
  { value: 'submitted', label: '접수됨' },
  { value: 'processing', label: '처리중' },
  { value: 'completed', label: '처리완료' },
];

const STATUS_LABELS: Record<string, string> = {
  submitted: '접수됨',
  pending: '대기중',
  processing: '처리중',
  processed: '처리됨',
  resolved: '해결됨',
  completed: '처리완료',
  approved: '승인',
  rejected: '반려',
};

const REPORT_REASON_LABELS: Record<string, string> = {
  spam: '스팸 / 광고',
  abuse: '욕설 / 혐오 발언',
  sexual: '음란물 / 선정성',
  violence: '폭력 / 위협',
  falseInfo: '허위 정보',
  other: '기타',
};

const TARGET_TYPE_LABELS: Record<string, string> = {
  journal_entry: '일기',
  comment: '댓글',
};

const SUPPORT_TYPE_LABELS: Record<string, string> = {
  iap_purchase_recovery_failed: '인앱구매 복구 실패',
};

const MENUS: MenuDef[] = [
  {
    id: 'reports',
    label: '신고 처리',
    collection: 'reports',
    countWhere: ['status', 'submitted'],
    statusOptions: REPORT_STATUS_OPTIONS,
    columns: [
      { key: 'reason', label: '사유', map: REPORT_REASON_LABELS },
      { key: 'targetType', label: '대상', map: TARGET_TYPE_LABELS, click: 'entry' },
      { key: 'reporterUid', label: '신고자', click: 'user' },
      { key: 'createdAt', label: '접수일' },
      { key: 'status', label: '상태', map: STATUS_LABELS, click: 'status' },
    ],
  },
  {
    id: 'invites',
    label: '초대코드 요청',
    collection: 'invite_requests',
    countWhere: ['status', 'pending'],
    statusOptions: INVITE_STATUS_OPTIONS,
    columns: [
      { key: 'email', label: '이메일', click: 'copy' },
      { key: 'reason', label: '사유', click: 'inviteText' },
      { key: 'introduction', label: '소개', click: 'inviteText' },
      { key: 'createdAt', label: '신청일' },
      { key: 'status', label: '상태', map: STATUS_LABELS, click: 'status' },
    ],
  },
  {
    id: 'ai',
    label: 'AI 관리',
    collection: 'users',
    listWhere: ['isAI', true],
    hideFromHome: true,
    columns: [
      { key: 'nickname', label: '닉네임' },
      { key: 'countryCode', label: '국가' },
      { key: 'uid', label: 'UID', truncate: true, click: 'aiUser' },
      { key: 'journalWrittenCount', label: '일기 수', click: 'aiJournals' },
      { key: 'createdAt', label: '생성일' },
    ],
  },
  {
    id: 'support',
    label: '인앱구매 장애',
    collection: 'support_inquiries',
    countWhere: ['status', 'submitted'],
    statusOptions: SUPPORT_STATUS_OPTIONS,
    columns: [
      { key: 'type', label: '유형', map: SUPPORT_TYPE_LABELS },
      { key: 'entryId', label: '일기', truncate: true, click: 'entry' },
      { key: 'purchaseId', label: '구매ID', truncate: true, click: 'purchase' },
      { key: 'uid', label: '소유자', truncate: true, click: 'user' },
      { key: 'errorCode', label: '에러코드' },
      { key: 'createdAt', label: '접수일' },
      { key: 'status', label: '상태', map: STATUS_LABELS, click: 'status' },
    ],
  },
];

function formatValue(
  value: unknown,
  map?: Record<string, string>,
  truncate?: boolean,
): string {
  if (value == null) return '-';
  if (value instanceof Timestamp) {
    return value.toDate().toLocaleString();
  }
  if (typeof value === 'boolean') return value ? 'true' : 'false';
  if (typeof value === 'string' && map && map[value]) return map[value];
  const s = String(value);
  if (truncate && s.length > 4) return `${s.slice(0, 4)}…`;
  return s;
}

const INITIAL_LIMIT = 20;
const PAGE_SIZE = 10;

type CacheEntry = {
  rows: DocumentData[];
  lastDoc: QueryDocumentSnapshot<DocumentData> | null;
  hasMore: boolean;
};

function Dashboard({ user }: { user: User | null }) {
  const showToast = useToast();
  const [active, setActive] = useState<MenuId>('home');

  // Per-menu table cache (rows + pagination state).
  const [cache, setCache] = useState<Partial<Record<MenuId, CacheEntry>>>({});
  const [loadingId, setLoadingId] = useState<MenuId | null>(null);
  const [loadingMoreId, setLoadingMoreId] = useState<MenuId | null>(null);
  const [error, setError] = useState<string | null>(null);

  // Home counts cache.
  const [counts, setCounts] = useState<Record<string, number> | null>(null);
  const [countsLoading, setCountsLoading] = useState(false);
  const [countsError, setCountsError] = useState<string | null>(null);

  const [modal, setModal] = useState<ModalState>(null);

  // 초대코드 생성 화면 새로고침 트리거/로딩 상태.
  const [inviteRefreshKey, setInviteRefreshKey] = useState(0);
  const [inviteRefreshing, setInviteRefreshing] = useState(false);

  function updateRowStatus(reportId: string, status: string) {
    setCache((prev) => {
      const entry = prev[active];
      if (!entry) return prev;
      return {
        ...prev,
        [active]: {
          ...entry,
          rows: entry.rows.map((r) =>
            r.id === reportId ? { ...r, status } : r,
          ),
        },
      };
    });
  }

  const current = MENUS.find((m) => m.id === active);
  const rows = current ? (cache[active]?.rows ?? []) : [];
  const isLoading = loadingId === active;
  const isLoaded = !!current && cache[active] !== undefined;
  const isLoadingMore = loadingMoreId === active;
  const hasMore = cache[active]?.hasMore ?? false;

  async function load(menu: MenuDef) {
    setLoadingId(menu.id);
    setError(null);
    try {
      const base = collection(db, col(menu.collection));
      // AI menu loads all (up to 50) without pagination to avoid composite
      // index; other menus paginate via orderBy createdAt + startAfter.
      const lim = menu.listWhere ? 50 : INITIAL_LIMIT;
      const q = menu.listWhere
        ? query(base, where(menu.listWhere[0], '==', menu.listWhere[1]), limit(lim))
        : query(base, orderBy('createdAt', 'desc'), limit(lim));
      const snap = await getDocs(q);
      const rows: DocumentData[] = snap.docs.map((d) => ({
        id: d.id,
        ...d.data(),
      }));
      if (menu.listWhere) {
        rows.sort((a, b) => {
          const at = a.createdAt instanceof Timestamp ? a.createdAt.toMillis() : 0;
          const bt = b.createdAt instanceof Timestamp ? b.createdAt.toMillis() : 0;
          return bt - at;
        });
      }
      if (menu.id === 'ai') {
        for (const r of rows) {
          r._hasTodayEntry = isKstToday(r.lastJournalWrittenAt);
        }
      }
      const lastDoc =
        snap.docs.length > 0 ? snap.docs[snap.docs.length - 1] : null;
      const hasMore = !menu.listWhere && snap.docs.length === lim;
      setCache((prev) => ({
        ...prev,
        [menu.id]: { rows, lastDoc, hasMore },
      }));
    } catch (err) {
      console.error('Failed to load collection', menu.collection, err);
      setError('데이터를 불러오지 못했어요.');
    } finally {
      setLoadingId((prev) => (prev === menu.id ? null : prev));
    }
  }

  async function loadMore(menu: MenuDef) {
    if (menu.listWhere) return; // AI menu: no pagination.
    const entry = cache[menu.id];
    if (!entry || !entry.hasMore || !entry.lastDoc) return;
    if (loadingMoreId === menu.id) return;
    setLoadingMoreId(menu.id);
    setError(null);
    try {
      const base = collection(db, col(menu.collection));
      const q = query(
        base,
        orderBy('createdAt', 'desc'),
        startAfter(entry.lastDoc),
        limit(PAGE_SIZE),
      );
      const snap = await getDocs(q);
      const more: DocumentData[] = snap.docs.map((d) => ({
        id: d.id,
        ...d.data(),
      }));
      const lastDoc =
        snap.docs.length > 0 ? snap.docs[snap.docs.length - 1] : entry.lastDoc;
      const hasMore = snap.docs.length === PAGE_SIZE;
      setCache((prev) => {
        const prevEntry = prev[menu.id];
        if (!prevEntry) return prev;
        return {
          ...prev,
          [menu.id]: {
            rows: [...prevEntry.rows, ...more],
            lastDoc,
            hasMore,
          },
        };
      });
    } catch (err) {
      console.error('Failed to load more', menu.collection, err);
      setError('추가 데이터를 불러오지 못했어요.');
    } finally {
      setLoadingMoreId((prev) => (prev === menu.id ? null : prev));
    }
  }

  function handleBodyScroll(e: React.UIEvent<HTMLElement>) {
    if (!current || current.listWhere) return;
    const el = e.currentTarget;
    if (el.scrollHeight - el.scrollTop - el.clientHeight < 200) {
      loadMore(current);
    }
  }

  async function loadCounts() {
    setCountsLoading(true);
    setCountsError(null);
    try {
      const entries = await Promise.all(
        MENUS.filter((m) => !m.hideFromHome).map(async (m) => {
          const base = collection(db, col(m.collection));
          const ref = m.countWhere
            ? query(base, where(m.countWhere[0], '==', m.countWhere[1]))
            : base;
          const snap = await getCountFromServer(ref);
          return [m.id, snap.data().count] as const;
        }),
      );
      setCounts(Object.fromEntries(entries));
    } catch (err) {
      console.error('Failed to load counts', err);
      setCountsError('건수를 불러오지 못했어요.');
    } finally {
      setCountsLoading(false);
    }
  }

  // Auto-load on first visit per view; afterwards keep the cache and require an
  // explicit refresh.
  useEffect(() => {
    if (active === 'home') {
      if (counts === null && !countsLoading) loadCounts();
    } else if (current && cache[active] === undefined && loadingId !== active) {
      load(current);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [active]);

  const navItems: { id: MenuId; label: string }[] = [
    { id: 'home', label: '홈' },
    ...MENUS.map((m) => ({ id: m.id as MenuId, label: m.label })),
    { id: 'createInvite', label: '초대코드 생성' },
    { id: 'appConfig', label: '앱 설정' },
  ];

  return (
    <>
      <div className="admin-shell">
        <aside className="admin-sidebar">
          <div className="admin-brand">GratefulDay 관리자</div>
          <nav className="admin-nav">
            {navItems.map((item) => (
              <button
                key={item.id}
                className={
                  item.id === active ? 'admin-nav-item active' : 'admin-nav-item'
                }
                onClick={() => setActive(item.id)}
              >
                {item.label}
              </button>
            ))}
          </nav>
          <div className="admin-sidebar-footer">
            <span className="admin-email">{user?.email}</span>
            <button
              className="admin-signout"
              onClick={async () => {
                if (user) {
                  await clearAdminSession(user.uid);
                }
                await signOut(auth);
              }}
            >
              로그아웃
            </button>
          </div>
        </aside>

        <main className="admin-content">
          {active === 'home' ? (
            <>
              <header className="admin-content-header">
                <h1>홈</h1>
                {countsError && (
                  <span className="admin-header-error">{countsError}</span>
                )}
                <button
                  className="admin-refresh"
                  onClick={loadCounts}
                  disabled={countsLoading}
                >
                  {countsLoading ? '새로고침 중…' : '새로고침'}
                </button>
              </header>
              <section className="admin-content-body">
                {counts === null && countsLoading ? (
                  <div className="admin-state">불러오는 중…</div>
                ) : counts === null && countsError ? (
                  <div className="admin-state admin-state-error">
                    {countsError}
                  </div>
                ) : (
                  <div className="admin-cards">
                    {MENUS.filter((m) => !m.hideFromHome).map((m) => (
                      <button
                        key={m.id}
                        className="admin-card"
                        onClick={() => setActive(m.id)}
                      >
                        <span className="admin-card-label">{m.label}</span>
                        <span className="admin-card-count">
                          {countsLoading
                            ? '…'
                            : (counts?.[m.id] ?? '-')}
                        </span>
                      </button>
                    ))}
                  </div>
                )}
              </section>
            </>
          ) : active === 'createInvite' ? (
            <>
              <header className="admin-content-header">
                <h1>초대코드 생성</h1>
                <button
                  className="admin-refresh"
                  onClick={() => setInviteRefreshKey((k) => k + 1)}
                  disabled={inviteRefreshing}
                >
                  {inviteRefreshing ? '새로고침 중…' : '새로고침'}
                </button>
              </header>
              <section className="admin-content-body">
                <InviteCreateView
                  refreshKey={inviteRefreshKey}
                  onLoadingChange={setInviteRefreshing}
                />
              </section>
            </>
          ) : active === 'appConfig' ? (
            <>
              <header className="admin-content-header">
                <h1>앱 설정</h1>
                <code className="admin-collection">app_config</code>
              </header>
              <section className="admin-content-body">
                <AppConfigView />
              </section>
            </>
          ) : (
            <>
              <header className="admin-content-header">
                <h1>{current!.label}</h1>
                <code className="admin-collection">
                  {col(current!.collection)}
                </code>
                {isLoaded && <span className="admin-count">{rows.length}건</span>}
                {error && <span className="admin-header-error">{error}</span>}
                <div className="admin-header-actions">
                  {active === 'ai' && (
                    <button
                      className="admin-secondary-btn"
                      onClick={() => setModal({ kind: 'createAi' })}
                    >
                      신규 AI 계정 생성
                    </button>
                  )}
                  <button
                    className="admin-refresh"
                    onClick={() => load(current!)}
                    disabled={isLoading}
                  >
                    {isLoading ? '새로고침 중…' : '새로고침'}
                  </button>
                </div>
              </header>
              <section
                className="admin-content-body"
                onScroll={handleBodyScroll}
              >
                {!isLoaded && isLoading ? (
                  <div className="admin-state">불러오는 중…</div>
                ) : !isLoaded && error ? (
                  <div className="admin-state admin-state-error">{error}</div>
                ) : rows.length === 0 ? (
                  <div className="admin-state">데이터가 없습니다.</div>
                ) : (
                  <div className="admin-table-wrap">
                    <table className="admin-table">
                      <thead>
                        <tr>
                          {current!.columns.map((c) => (
                            <th key={c.key}>{c.label}</th>
                          ))}
                          {active === 'ai' && (
                            <th className="admin-cell-action"></th>
                          )}
                        </tr>
                      </thead>
                      <tbody>
                        {rows.map((row) => (
                          <tr key={row.id as string}>
                            {current!.columns.map((c) => {
                              let onClick: (() => void) | undefined;
                              if (
                                c.click === 'entry'
                              ) {
                                // reports: targetType column carries entry in
                                // targetEntryId (journal_entry only).
                                // support: entryId column carries it directly.
                                const entryId =
                                  c.key === 'targetType'
                                    ? row.targetType === 'journal_entry'
                                      ? row.targetEntryId
                                      : null
                                    : row[c.key];
                                if (entryId) {
                                  onClick = () =>
                                    setModal({
                                      kind: 'entry',
                                      entryId: entryId as string,
                                    });
                                }
                              } else if (c.click === 'user' && row[c.key]) {
                                onClick = () =>
                                  setModal({
                                    kind: 'user',
                                    uid: row[c.key] as string,
                                  });
                              } else if (c.click === 'aiUser' && row[c.key]) {
                                onClick = () =>
                                  setModal({
                                    kind: 'aiUser',
                                    uid: row[c.key] as string,
                                  });
                              } else if (c.click === 'aiJournals' && row.uid) {
                                onClick = () =>
                                  setModal({
                                    kind: 'aiJournals',
                                    uid: row.uid as string,
                                  });
                              } else if (c.click === 'purchase' && row[c.key]) {
                                onClick = () =>
                                  setModal({
                                    kind: 'purchase',
                                    purchaseId: row[c.key] as string,
                                  });
                              } else if (c.click === 'status') {
                                onClick = () =>
                                  setModal({
                                    kind: 'status',
                                    reportId: row.id as string,
                                    status: (row.status as string) ?? '',
                                  });
                              } else if (c.click === 'copy' && row[c.key]) {
                                onClick = async () => {
                                  try {
                                    await navigator.clipboard.writeText(
                                      String(row[c.key]),
                                    );
                                    showToast('이메일이 복사되었어요', 'success');
                                  } catch {
                                    showToast('복사하지 못했어요', 'error');
                                  }
                                };
                              } else if (c.click === 'text' && row[c.key]) {
                                onClick = () =>
                                  setModal({
                                    kind: 'text',
                                    title: c.label,
                                    content: String(row[c.key]),
                                  });
                              } else if (c.click === 'inviteText' && row[c.key]) {
                                onClick = () =>
                                  setModal({
                                    kind: 'inviteText',
                                    reason: String(row.reason ?? ''),
                                    introduction: String(row.introduction ?? ''),
                                  });
                              }
                              return (
                                <td
                                  key={c.key}
                                  className={
                                    onClick ? 'admin-cell-clickable' : undefined
                                  }
                                  onClick={onClick}
                                >
                                  {row[c.key] instanceof Timestamp ? (
                                    <div className="admin-datetime">
                                      <span>
                                        {(row[c.key] as Timestamp)
                                          .toDate()
                                          .toLocaleDateString()}
                                      </span>
                                      <span className="admin-time">
                                        {(row[c.key] as Timestamp)
                                          .toDate()
                                          .toLocaleTimeString()}
                                      </span>
                                    </div>
                                  ) : (
                                    formatValue(row[c.key], c.map, c.truncate)
                                  )}
                                </td>
                              );
                            })}
                            {active === 'ai' && (
                              <td className="admin-cell-action">
                                <button
                                  className="admin-row-btn"
                                  onClick={() =>
                                    setModal({
                                      kind: 'createAiEntry',
                                      uid: row.uid as string,
                                      nickname: row.nickname as
                                        | string
                                        | undefined,
                                    })
                                  }
                                >
                                  {row._hasTodayEntry
                                    ? '오늘 일기 수정'
                                    : '오늘 일기 생성'}
                                </button>
                              </td>
                            )}
                          </tr>
                        ))}
                      </tbody>
                    </table>
                    {isLoadingMore && (
                      <div className="admin-load-more">불러오는 중…</div>
                    )}
                    {isLoaded && !hasMore && rows.length > 0 && !current!.listWhere && (
                      <div className="admin-load-more admin-load-more-end">
                        끝
                      </div>
                    )}
                  </div>
                )}
              </section>
            </>
          )}
        </main>
      </div>

      {modal?.kind === 'entry' && (
        <EntryDetailModal
          entryId={modal.entryId}
          onClose={() => setModal(null)}
        />
      )}
      {modal?.kind === 'user' && (
        <UserDetailModal uid={modal.uid} onClose={() => setModal(null)} />
      )}
      {modal?.kind === 'aiUser' && (
        <AiUserDetailModal
          uid={modal.uid}
          data={
            (cache.ai?.rows ?? []).find((r) => r.uid === modal.uid) ?? null
          }
          onClose={() => setModal(null)}
          onSaved={(updates) => {
            setCache((prev) => {
              const entry = prev.ai;
              if (!entry) return prev;
              return {
                ...prev,
                ai: {
                  ...entry,
                  rows: entry.rows.map((r) =>
                    r.uid === modal.uid
                      ? {
                        ...r,
                        nickname: updates.nickname,
                        countryCode: updates.countryCode,
                        bio: updates.bio,
                        aiStyle: updates.aiStyle,
                      }
                      : r,
                  ),
                },
              };
            });
          }}
          onDeleted={(deletedUid) => {
            setCache((prev) => {
              const entry = prev.ai;
              if (!entry) return prev;
              return {
                ...prev,
                ai: {
                  ...entry,
                  rows: entry.rows.filter((r) => r.uid !== deletedUid),
                },
              };
            });
          }}
        />
      )}
      {modal?.kind === 'aiJournals' && (
        <AiJournalsModal uid={modal.uid} onClose={() => setModal(null)} />
      )}
      {modal?.kind === 'createAi' && (
        <AiAccountCreateModal
          onClose={() => setModal(null)}
          onCreated={() => {
            const aiMenu = MENUS.find((m) => m.id === 'ai');
            if (aiMenu) load(aiMenu);
          }}
        />
      )}
      {modal?.kind === 'createAiEntry' && (
        <AiJournalEntryCreateModal
          uid={modal.uid}
          nickname={modal.nickname}
          onClose={() => setModal(null)}
          onCreated={() => {
            const aiMenu = MENUS.find((m) => m.id === 'ai');
            if (aiMenu) load(aiMenu);
          }}
        />
      )}
      {modal?.kind === 'purchase' && (
        <PurchaseDetailModal
          purchaseId={modal.purchaseId}
          onClose={() => setModal(null)}
          onShowEvents={() =>
            setModal({ kind: 'storeEvents', purchaseId: modal.purchaseId })
          }
        />
      )}
      {modal?.kind === 'storeEvents' && (
        <StoreEventsModal
          purchaseId={modal.purchaseId}
          onClose={() => setModal(null)}
        />
      )}
      {modal?.kind === 'status' && current && (
        <StatusModal
          collectionName={current.collection}
          reportId={modal.reportId}
          currentStatus={modal.status}
          options={current.statusOptions ?? REPORT_STATUS_OPTIONS}
          onClose={() => setModal(null)}
          onChanged={(s) => updateRowStatus(modal.reportId, s)}
        />
      )}
      {modal?.kind === 'text' && (
        <TextModal
          title={modal.title}
          content={modal.content}
          onClose={() => setModal(null)}
        />
      )}
      {modal?.kind === 'inviteText' && (
        <InviteRequestTextsModal
          reason={modal.reason}
          introduction={modal.introduction}
          onClose={() => setModal(null)}
        />
      )}
    </>
  );
}

export default Dashboard;
