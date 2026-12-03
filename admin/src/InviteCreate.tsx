import { useEffect, useRef, useState } from 'react';
import { httpsCallable, FunctionsError } from 'firebase/functions';
import { doc, getDoc, Timestamp } from 'firebase/firestore';
import { auth, db, functions } from './firebase';
import { col } from './collections';
import './InviteCreate.css';

type Lang = 'ko' | 'en';

interface InviteMeta {
  status: string;
  expiresAt: Date | null;
  usedByUid: string | null;
  usedAt: Date | null;
}

const STATUS_LABELS: Record<string, string> = {
  active: '사용 가능',
  used: '사용됨',
  invalidated: '만료/무효',
};

function fmtDate(d: Date | null): string {
  return d ? d.toLocaleString() : '-';
}

function isToday(value: unknown): boolean {
  if (!(value instanceof Timestamp)) return false;
  const d = value.toDate();
  const now = new Date();
  return (
    d.getFullYear() === now.getFullYear() &&
    d.getMonth() === now.getMonth() &&
    d.getDate() === now.getDate()
  );
}

const ERROR_LABELS: Record<string, string> = {
  daily_limit: '오늘은 이미 초대코드를 생성했어요. 내일 다시 시도해주세요.',
  creator_email_unverified: '관리자 계정의 이메일이 인증되지 않았어요.',
  creator_inactive: '관리자 계정이 활성 상태가 아니에요.',
  locked_invitees: '관리자 계정의 초대 권한이 비활성화되어 있어요.',
  missing_profile: '관리자 프로필 문서가 없어요.',
};

function translateError(err: unknown): string {
  if (err instanceof FunctionsError) {
    const detailCode =
      err.details && typeof err.details === 'object'
        ? (err.details as { code?: string }).code
        : undefined;
    if (detailCode && ERROR_LABELS[detailCode]) return ERROR_LABELS[detailCode];
    if (err.message && ERROR_LABELS[err.message]) return ERROR_LABELS[err.message];
    return err.message || '초대코드 생성에 실패했어요.';
  }
  return '초대코드 생성에 실패했어요.';
}

function buildEmailTemplateKo(code: string): string {
  return `안녕하세요, GratefulDay입니다.

요청해 주신 초대코드를 보내드립니다.

초대코드: ${code}

GratefulDay 앱에서 초대코드를 입력하시면 가입을 완료하실 수 있어요.
소중한 하루의 감사를 함께 나눌 수 있기를 기대합니다.

감사합니다.
— GratefulDay 팀`;
}

function buildEmailTemplateEn(code: string): string {
  return `Hello, this is GratefulDay.

Here is the invite code you requested.

Invite code: ${code}

Enter this code in the GratefulDay app to complete your sign-up.
We look forward to sharing daily gratitude with you.

Thank you,
— The GratefulDay Team`;
}

// Session cache so re-entering the menu shows the last result without re-reading.
let cachedCode: string | null = null;
let cachedMeta: InviteMeta | null = null;
let cachedTemplateKo = '';
let cachedTemplateEn = '';
let checkedOnce = false;

function InviteCreateView({
  refreshKey,
  onLoadingChange,
}: {
  refreshKey: number;
  onLoadingChange: (loading: boolean) => void;
}) {
  const [code, setCode] = useState<string | null>(cachedCode);
  const [meta, setMeta] = useState<InviteMeta | null>(cachedMeta);
  const [templateKo, setTemplateKo] = useState(cachedTemplateKo);
  const [templateEn, setTemplateEn] = useState(cachedTemplateEn);
  const [lang, setLang] = useState<Lang>('ko');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);
  const [checking, setChecking] = useState(!checkedOnce);
  const [busy, setBusy] = useState(false);

  function applyCode(c: string | null, m: InviteMeta | null) {
    cachedCode = c;
    cachedMeta = c ? m : null;
    cachedTemplateKo = c ? buildEmailTemplateKo(c) : '';
    cachedTemplateEn = c ? buildEmailTemplateEn(c) : '';
    setCode(cachedCode);
    setMeta(cachedMeta);
    setTemplateKo(cachedTemplateKo);
    setTemplateEn(cachedTemplateEn);
  }

  // Reads today's existing code (if any). Cached across mounts; only re-runs on
  // first entry or an explicit refresh.
  async function load() {
    const initial = !checkedOnce;
    if (initial) setChecking(true);
    setBusy(true);
    setError(null);
    const uid = auth.currentUser?.uid;
    if (!uid) {
      checkedOnce = true;
      setChecking(false);
      setBusy(false);
      return;
    }
    try {
      const snap = await getDoc(doc(db, col('invite_codes'), uid));
      const d = snap.data();
      if (snap.exists() && d && isToday(d.createdAt) && d.code) {
        applyCode(d.code as string, {
          status: typeof d.status === 'string' ? d.status : 'active',
          expiresAt: d.expiresAt instanceof Timestamp ? d.expiresAt.toDate() : null,
          usedByUid: typeof d.usedByUid === 'string' ? d.usedByUid : null,
          usedAt: d.usedAt instanceof Timestamp ? d.usedAt.toDate() : null,
        });
      } else {
        applyCode(null, null);
      }
      checkedOnce = true;
    } catch (err) {
      console.error('Failed to load existing invite code', err);
    } finally {
      setChecking(false);
      setBusy(false);
    }
  }

  useEffect(() => {
    if (!checkedOnce) {
      load();
    } else {
      setChecking(false);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Refresh button lives in the Dashboard header; it bumps refreshKey.
  const firstRender = useRef(true);
  useEffect(() => {
    if (firstRender.current) {
      firstRender.current = false;
      return;
    }
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [refreshKey]);

  useEffect(() => {
    onLoadingChange(busy);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [busy]);

  useEffect(() => {
    return () => onLoadingChange(false);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  async function generate() {
    setLoading(true);
    setError(null);
    setCode(null);
    setCopied(false);
    try {
      const res = await httpsCallable(
        functions,
        'generateInviteCode',
      )({ useDebugCollections: import.meta.env.DEV });
      const data = res.data as {
        code?: string;
        status?: string;
        expiresAt?: string | null;
        usedByUid?: string | null;
        usedAt?: string | null;
      };
      applyCode(data.code ?? '', {
        status: data.status ?? 'active',
        expiresAt: data.expiresAt ? new Date(data.expiresAt) : null,
        usedByUid: data.usedByUid ?? null,
        usedAt: data.usedAt ? new Date(data.usedAt) : null,
      });
      checkedOnce = true;
    } catch (err) {
      console.error('generateInviteCode failed', err);
      setError(translateError(err));
    } finally {
      setLoading(false);
    }
  }

  if (checking) {
    return <div className="invite-create">확인 중…</div>;
  }

  const currentTemplate = lang === 'ko' ? templateKo : templateEn;

  return (
    <div className="invite-create">
      {code ? (
        <>
          {meta && (
            <div className="invite-create-meta">
              <div className="invite-create-meta-row">
                <span className="invite-create-meta-label">상태</span>
                <span className="invite-create-meta-value">
                  {STATUS_LABELS[meta.status] ?? meta.status}
                </span>
              </div>
              <div className="invite-create-meta-row">
                <span className="invite-create-meta-label">사용한 UID</span>
                <span className="invite-create-meta-value">
                  {meta.usedByUid ?? '-'}
                </span>
              </div>
              <div className="invite-create-meta-row">
                <span className="invite-create-meta-label">사용일자</span>
                <span className="invite-create-meta-value">
                  {fmtDate(meta.usedAt)}
                </span>
              </div>
            </div>
          )}
        </>
      ) : (
        <>
          <p className="invite-create-desc">
            관리자 계정 명의로 초대코드를 생성합니다. (하루 1개)
          </p>
          <button
            className="invite-create-btn"
            onClick={generate}
            disabled={loading}
          >
            {loading ? '생성 중…' : '초대코드 생성'}
          </button>
        </>
      )}

      {error && <p className="invite-create-error">{error}</p>}

      {code && (
        <div className="invite-create-result">
          <div className="invite-create-code-row">
            <span className="invite-create-code">{code}</span>
            <button
              className="invite-create-copy"
              onClick={() => {
                navigator.clipboard.writeText(currentTemplate);
                setCopied(true);
              }}
            >
              {copied ? '복사됨' : '메일 내용 복사'}
            </button>
            {meta && (
              <span className="invite-create-expiry">
                만료 {fmtDate(meta.expiresAt)}
              </span>
            )}
          </div>
          <div className="invite-create-tabs">
            <button
              className={
                lang === 'ko'
                  ? 'invite-create-tab active'
                  : 'invite-create-tab'
              }
              onClick={() => {
                setLang('ko');
                setCopied(false);
              }}
            >
              한국어
            </button>
            <button
              className={
                lang === 'en'
                  ? 'invite-create-tab active'
                  : 'invite-create-tab'
              }
              onClick={() => {
                setLang('en');
                setCopied(false);
              }}
            >
              English
            </button>
          </div>
          <textarea
            className="invite-create-template"
            value={currentTemplate}
            onChange={(e) => {
              const v = e.target.value;
              if (lang === 'ko') {
                setTemplateKo(v);
                cachedTemplateKo = v;
              } else {
                setTemplateEn(v);
                cachedTemplateEn = v;
              }
              setCopied(false);
            }}
            rows={13}
          />
        </div>
      )}
    </div>
  );
}

export default InviteCreateView;
