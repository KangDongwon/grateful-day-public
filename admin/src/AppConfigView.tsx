import { useCallback, useEffect, useState } from 'react';
import {
  collection,
  doc,
  getDoc,
  getDocs,
  updateDoc,
  type DocumentData,
} from 'firebase/firestore';
import { db } from './firebase';
import { useToast } from './Toast';
import './AppConfigView.css';
import { Timestamp } from 'firebase/firestore';

// 메뉴 전환으로 컴포넌트가 unmount 돼도 캐시는 모듈 레벨에서 살아있음 —
// 앱 설정 → 다른 메뉴 → 앱 설정 재진입 시 server read 안 발생.
const moduleCache = new Map<string, DocumentData>();
// 문서 id 목록 자체도 캐시. null = 아직 한 번도 fetch 안 함.
let moduleDocIds: string[] | null = null;

/// app_config 컬렉션의 doc 들을 좌측 리스트로 나열 + 우측에 doc 전용 에디터.
/// runtime / legal_documents 두 가지 doc 만 known 으로 지원, 나머지는
/// read-only 안내. rule 은 admin write 허용 — 클라이언트에서 직접 update.
///
/// 캐싱 정책:
/// - 부모 (AppConfigView) 가 docId 별 캐시 유지. 처음 진입 시만 server read,
///   같은 화면 내에서 doc 전환 후 재진입 시엔 캐시값 사용.
/// - 자식 에디터는 `key={selectedDocId}` 로 묶여 doc 전환 시 remount —
///   미저장 수정 사항은 자연스럽게 폐기됨.
/// - 저장 성공 시 자식이 부모 cache 도 함께 갱신해서 stale 해소.
function AppConfigView() {
  const [docIds, setDocIds] = useState<string[]>(() => moduleDocIds ?? []);
  const [listLoading, setListLoading] = useState(moduleDocIds === null);
  const [listError, setListError] = useState<string | null>(null);
  const [selectedDocId, setSelectedDocId] = useState<string | null>(null);

  // cacheVersion 은 cache 갱신 시 컴포넌트 rerender 트리거용. moduleCache 자체는
  // ref 같지 않아서 mutate 만으론 React 가 모름.
  const [cacheVersion, setCacheVersion] = useState(0);
  const [docLoadingId, setDocLoadingId] = useState<string | null>(null);
  const [docError, setDocError] = useState<string | null>(null);

  useEffect(() => {
    if (moduleDocIds !== null) return;
    let cancelled = false;
    (async () => {
      try {
        const snap = await getDocs(collection(db, 'app_config'));
        if (cancelled) return;
        const ids = snap.docs.map((d) => d.id).sort();
        moduleDocIds = ids;
        setDocIds(ids);
      } catch (err) {
        console.error('Failed to list app_config docs', err);
        if (!cancelled) setListError('목록을 불러오지 못했어요.');
      } finally {
        if (!cancelled) setListLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  // selectedDocId 변경 시 캐시 hit 이면 fetch 안 함, miss 면 1회 read 후 캐시.
  useEffect(() => {
    if (!selectedDocId) return;
    if (moduleCache.has(selectedDocId)) return;
    let cancelled = false;
    setDocLoadingId(selectedDocId);
    setDocError(null);
    (async () => {
      try {
        const snap = await getDoc(doc(db, 'app_config', selectedDocId));
        if (cancelled) return;
        const data = snap.exists() ? snap.data() : {};
        moduleCache.set(selectedDocId, data);
        setCacheVersion((v) => v + 1);
      } catch (err) {
        console.error('Failed to load app_config doc', err);
        if (!cancelled) setDocError('문서를 불러오지 못했어요.');
      } finally {
        if (!cancelled) setDocLoadingId(null);
      }
    })();
    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedDocId]);

  const updateCache = useCallback((docId: string, data: DocumentData) => {
    moduleCache.set(docId, data);
    setCacheVersion((v) => v + 1);
  }, []);

  function renderEditor() {
    if (!selectedDocId) {
      return <p className="app-config-state">왼쪽에서 문서를 선택하세요.</p>;
    }
    if (docLoadingId === selectedDocId) {
      return <p className="app-config-state">불러오는 중…</p>;
    }
    if (docError && !moduleCache.has(selectedDocId)) {
      return (
        <p className="app-config-state app-config-state-error">{docError}</p>
      );
    }
    const data = moduleCache.get(selectedDocId);
    if (data === undefined) {
      return <p className="app-config-state">불러오는 중…</p>;
    }
    if (selectedDocId === 'runtime') {
      return (
        <RuntimeEditor
          key={selectedDocId}
          initial={data}
          onSaved={(updated) => updateCache(selectedDocId, updated)}
        />
      );
    }
    if (selectedDocId === 'legal_documents') {
      return (
        <LegalDocumentsEditor
          key={selectedDocId}
          initial={data}
          onSaved={(updated) => updateCache(selectedDocId, updated)}
        />
      );
    }
    if (
      selectedDocId === 'public_journal_indexes' ||
      selectedDocId === 'zDebug_public_journal_indexes'
    ) {
      return (
        <PublicJournalIndexesViewer key={selectedDocId} initial={data} />
      );
    }
    return (
      <p className="app-config-state">
        이 문서 (<code>{selectedDocId}</code>) 는 전용 에디터가 없습니다.
      </p>
    );
  }

  return (
    <div className="app-config">
      <aside className="app-config-list">
        <header className="app-config-list-header">문서</header>
        {listLoading ? (
          <p className="app-config-state">불러오는 중…</p>
        ) : listError ? (
          <p className="app-config-state app-config-state-error">{listError}</p>
        ) : docIds.length === 0 ? (
          <p className="app-config-state">문서가 없습니다.</p>
        ) : (
          <ul className="app-config-list-items">
            {docIds.map((id) => (
              <li key={id}>
                <button
                  className={
                    id === selectedDocId
                      ? 'app-config-list-item active'
                      : 'app-config-list-item'
                  }
                  onClick={() => setSelectedDocId(id)}
                >
                  {id}
                </button>
              </li>
            ))}
          </ul>
        )}
      </aside>

      <section className="app-config-editor">{renderEditor()}</section>
    </div>
  );
}

/// app_config/runtime — appVersion 4개 필드 + aiInfo 읽기 전용 리스트.
function RuntimeEditor({
  initial,
  onSaved,
}: {
  initial: DocumentData;
  onSaved: (updated: DocumentData) => void;
}) {
  const showToast = useToast();
  const appVersion = (initial.appVersion ?? {}) as DocumentData;
  const initMin = String(appVersion.minRequiredBuild ?? '');
  const initRec = String(appVersion.recommendedBuild ?? '');
  const initAndroid = String(appVersion.androidStoreUrl ?? '');
  const initIos = String(appVersion.iosStoreUrl ?? '');

  const [minBuild, setMinBuild] = useState(initMin);
  const [recBuild, setRecBuild] = useState(initRec);
  const [androidUrl, setAndroidUrl] = useState(initAndroid);
  const [iosUrl, setIosUrl] = useState(initIos);
  const [saving, setSaving] = useState(false);

  const aiInfo = (() => {
    const map = (initial.aiInfo ?? {}) as Record<string, unknown>;
    return Object.entries(map)
      .map(([uid, value]) => {
        const profileUpdatedAt =
          value &&
            typeof value === 'object' &&
            'profileUpdatedAt' in value
            ? ((value as DocumentData).profileUpdatedAt as Timestamp)
            : null;
        return { uid, profileUpdatedAt };
      })
      .sort((a, b) => a.uid.localeCompare(b.uid));
  })();

  const dirty =
    minBuild !== initMin ||
    recBuild !== initRec ||
    androidUrl !== initAndroid ||
    iosUrl !== initIos;

  async function save() {
    if (saving || !dirty) return;
    const minNum = Number(minBuild);
    const recNum = Number(recBuild);
    if (!Number.isFinite(minNum) || !Number.isFinite(recNum)) {
      showToast('빌드 번호는 숫자여야 해요', 'error');
      return;
    }
    setSaving(true);
    try {
      await updateDoc(doc(db, 'app_config', 'runtime'), {
        'appVersion.minRequiredBuild': minNum,
        'appVersion.recommendedBuild': recNum,
        'appVersion.androidStoreUrl': androidUrl,
        'appVersion.iosStoreUrl': iosUrl,
      });
      // 부모 캐시 갱신 — 다른 필드 (aiInfo 등) 는 그대로, appVersion 만 새 값.
      onSaved({
        ...initial,
        appVersion: {
          ...appVersion,
          minRequiredBuild: minNum,
          recommendedBuild: recNum,
          androidStoreUrl: androidUrl,
          iosStoreUrl: iosUrl,
        },
      });
      showToast('저장되었어요', 'success');
    } catch (err) {
      console.error('Failed to save runtime doc', err);
      showToast(`저장 실패: ${formatFirestoreError(err)}`, 'error');
    } finally {
      setSaving(false);
    }
  }

  return (
    <>
      <header className="app-config-editor-header">
        <h2>
          app_config / <code>runtime</code>
        </h2>
      </header>
      <div className="app-config-body">
        <section className="app-config-section">
          <h3>앱 버전</h3>
          <FieldRow label="최소 빌드 번호" hint="이 미만 빌드는 강제 업데이트" wideLabel>
            <input
              className="app-config-input"
              type="number"
              value={minBuild}
              onChange={(e) => setMinBuild(e.target.value)}
            />
          </FieldRow>
          <FieldRow label="권장 빌드 번호" hint="이 미만 빌드는 권장 안내" wideLabel>
            <input
              className="app-config-input"
              type="number"
              value={recBuild}
              onChange={(e) => setRecBuild(e.target.value)}
            />
          </FieldRow>
          <FieldRow label="Android 스토어 URL" wideLabel>
            <input
              className="app-config-input"
              type="text"
              value={androidUrl}
              onChange={(e) => setAndroidUrl(e.target.value)}
              placeholder="https://play.google.com/..."
            />
          </FieldRow>
          <FieldRow label="iOS 스토어 URL" wideLabel>
            <input
              className="app-config-input"
              type="text"
              value={iosUrl}
              onChange={(e) => setIosUrl(e.target.value)}
              placeholder="https://apps.apple.com/..."
            />
          </FieldRow>
        </section>

        <section className="app-config-section">
          <h3>AI 프로필 (읽기 전용)</h3>
          {aiInfo.length === 0 ? (
            <p className="app-config-state">등록된 AI 가 없습니다.</p>
          ) : (
            <table className="app-config-table">
              <thead>
                <tr>
                  <th>UID</th>
                  <th className="app-config-table-num">profileUpdatedAt</th>
                </tr>
              </thead>
              <tbody>
                {aiInfo.map((p) => (
                  <tr key={p.uid}>
                    <td>
                      <code>{p.uid}</code>
                    </td>
                    <td className="app-config-table-num">{p.profileUpdatedAt?.toDate().toLocaleString('ko-KR')}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </section>
      </div>

      <div className="app-config-actions">
        <button
          className="app-config-primary"
          onClick={save}
          disabled={!dirty || saving}
        >
          {saving ? '저장 중…' : '저장'}
        </button>
      </div>
    </>
  );
}

/// app_config/legal_documents — termsOfServiceUrls / privacyPolicyUrls 언어별 URL.
function LegalDocumentsEditor({
  initial,
  onSaved,
}: {
  initial: DocumentData;
  onSaved: (updated: DocumentData) => void;
}) {
  const showToast = useToast();
  const initTos = normalizeStringMap(initial.termsOfServiceUrls);
  const initPp = normalizeStringMap(initial.privacyPolicyUrls);

  const [tos, setTos] = useState<Record<string, string>>(initTos);
  const [pp, setPp] = useState<Record<string, string>>(initPp);
  const [saving, setSaving] = useState(false);

  const dirty = !shallowEqual(tos, initTos) || !shallowEqual(pp, initPp);

  async function save() {
    if (saving || !dirty) return;
    setSaving(true);
    try {
      await updateDoc(doc(db, 'app_config', 'legal_documents'), {
        termsOfServiceUrls: tos,
        privacyPolicyUrls: pp,
      });
      onSaved({
        ...initial,
        termsOfServiceUrls: { ...tos },
        privacyPolicyUrls: { ...pp },
      });
      showToast('저장되었어요', 'success');
    } catch (err) {
      console.error('Failed to save legal_documents doc', err);
      showToast(`저장 실패: ${formatFirestoreError(err)}`, 'error');
    } finally {
      setSaving(false);
    }
  }

  return (
    <>
      <header className="app-config-editor-header">
        <h2>
          app_config / <code>legal_documents</code>
        </h2>
      </header>
      <div className="app-config-body">
        <UrlMapSection
          title="이용약관 URL"
          urls={tos}
          onChange={setTos}
        />
        <UrlMapSection
          title="개인정보처리방침 URL"
          urls={pp}
          onChange={setPp}
        />
      </div>

      <div className="app-config-actions">
        <button
          className="app-config-primary"
          onClick={save}
          disabled={!dirty || saving}
        >
          {saving ? '저장 중…' : '저장'}
        </button>
      </div>
    </>
  );
}

/// app_config/public_journal_indexes (또는 zDebug_) 읽기 전용 뷰어.
/// `current` 배열의 항목들을 테이블로 나열 + top-level 재구축 시각 표시.
function PublicJournalIndexesViewer({
  initial,
}: {
  initial: DocumentData;
}) {
  const showToast = useToast();
  const rebuildStartedAt =
    initial.rebuildStartedAt instanceof Timestamp
      ? initial.rebuildStartedAt
      : null;
  const lastRebuiltAt =
    initial.lastRebuiltAt instanceof Timestamp ? initial.lastRebuiltAt : null;
  const current = Array.isArray(initial.current) ? initial.current : [];

  function fmtTs(ts: Timestamp | null): string {
    if (!ts) return '-';
    return ts.toDate().toLocaleString();
  }

  function fmtCell(value: unknown): string {
    if (value == null) return '-';
    if (value instanceof Timestamp) return value.toDate().toLocaleString();
    return String(value);
  }

  async function copyEntryId(entryId: string) {
    try {
      await navigator.clipboard.writeText(entryId);
      showToast('entryId 가 복사되었어요', 'success');
    } catch (err) {
      console.error('Failed to copy entryId', err);
      showToast('복사에 실패했어요', 'error');
    }
  }

  return (
    <>
      <header className="app-config-editor-header">
        <h2>
          공개 일기 인덱스 <span className="app-config-editor-badge">읽기 전용</span>
        </h2>
      </header>
      <div className="app-config-body">
        <section className="app-config-section">
          <h3>재구축 시각</h3>
          <div className="app-config-row wide-label">
            <span className="app-config-label">rebuildStartedAt</span>
            <span className="app-config-value">{fmtTs(rebuildStartedAt)}</span>
          </div>
          <div className="app-config-row wide-label">
            <span className="app-config-label">lastRebuiltAt</span>
            <span className="app-config-value">{fmtTs(lastRebuiltAt)}</span>
          </div>
        </section>
        <section className="app-config-section">
          <h3>current ({current.length})</h3>
          {current.length === 0 ? (
            <p className="app-config-state">항목이 없습니다.</p>
          ) : (
            <div className="modal-journal-table-scroll">
              <table className="modal-journal-table">
                <thead>
                  <tr>
                    <th>entryId</th>
                    <th>contentLength</th>
                    <th>visibleUntil</th>
                    <th>updatedAt</th>
                  </tr>
                </thead>
                <tbody>
                  {current.map((raw, idx) => {
                    const item =
                      raw && typeof raw === 'object'
                        ? (raw as DocumentData)
                        : {};
                    const entryId =
                      typeof item.entryId === 'string'
                        ? item.entryId
                        : `?_${idx}`;
                    return (
                      <tr key={entryId}>
                        <td>
                          <code
                            className="modal-link"
                            title={`클릭하여 복사: ${entryId}`}
                            onClick={() => copyEntryId(entryId)}
                          >
                            {entryId.length > 5
                              ? `${entryId.slice(0, 5)}…`
                              : entryId}
                          </code>
                        </td>
                        <td>{fmtCell(item.contentLength)}</td>
                        <td>{fmtCell(item.visibleUntil)}</td>
                        <td>{fmtCell(item.updatedAt)}</td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </section>
      </div>
    </>
  );
}

function UrlMapSection({
  title,
  urls,
  onChange,
}: {
  title: string;
  urls: Record<string, string>;
  onChange: (next: Record<string, string>) => void;
}) {
  const [newLang, setNewLang] = useState('');

  function setUrl(lang: string, url: string) {
    onChange({ ...urls, [lang]: url });
  }
  function removeLang(lang: string) {
    const next = { ...urls };
    delete next[lang];
    onChange(next);
  }
  function addLang() {
    const lang = newLang.trim().toLowerCase();
    if (!lang) return;
    if (urls[lang] !== undefined) {
      setNewLang('');
      return;
    }
    onChange({ ...urls, [lang]: '' });
    setNewLang('');
  }

  const langs = Object.keys(urls).sort();

  return (
    <section className="app-config-section">
      <h3>{title}</h3>
      {langs.length === 0 ? (
        <p className="app-config-state">등록된 언어가 없습니다.</p>
      ) : (
        langs.map((lang) => (
          <FieldRow key={lang} label={lang}>
            <input
              className="app-config-input"
              type="text"
              value={urls[lang]}
              onChange={(e) => setUrl(lang, e.target.value)}
              placeholder="https://..."
            />
            <button
              className="app-config-row-remove"
              onClick={() => removeLang(lang)}
              type="button"
              title="이 언어 제거"
            >
              ✕
            </button>
          </FieldRow>
        ))
      )}
      <div className="app-config-add-row">
        <input
          className="app-config-input app-config-input-narrow"
          type="text"
          value={newLang}
          onChange={(e) => setNewLang(e.target.value)}
          placeholder="언어 코드 (예: en, ko, ja)"
          maxLength={5}
        />
        <button
          className="app-config-secondary"
          onClick={addLang}
          type="button"
          disabled={!newLang.trim()}
        >
          언어 추가
        </button>
      </div>
    </section>
  );
}

function FieldRow({
  label,
  hint,
  wideLabel,
  children,
}: {
  label: string;
  hint?: string;
  wideLabel?: boolean;
  children: React.ReactNode;
}) {
  return (
    <div
      className={wideLabel ? 'app-config-row wide-label' : 'app-config-row'}
    >
      <div className="app-config-row-label">
        <span>{label}</span>
        {hint && <span className="app-config-row-hint">{hint}</span>}
      </div>
      <div className="app-config-row-value">{children}</div>
    </div>
  );
}

function formatFirestoreError(err: unknown): string {
  if (err && typeof err === 'object') {
    const e = err as { code?: string; message?: string };
    if (e.code && e.message) return `${e.code} — ${e.message}`;
    if (e.code) return e.code;
    if (e.message) return e.message;
  }
  return String(err);
}

function normalizeStringMap(value: unknown): Record<string, string> {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return {};
  const result: Record<string, string> = {};
  for (const [k, v] of Object.entries(value)) {
    if (typeof v === 'string') result[k] = v;
  }
  return result;
}

function shallowEqual(
  a: Record<string, string>,
  b: Record<string, string>,
): boolean {
  const aKeys = Object.keys(a);
  const bKeys = Object.keys(b);
  if (aKeys.length !== bKeys.length) return false;
  for (const k of aKeys) {
    if (a[k] !== b[k]) return false;
  }
  return true;
}

export default AppConfigView;
