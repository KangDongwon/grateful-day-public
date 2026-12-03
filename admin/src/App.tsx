import { useEffect, useState, type FormEvent } from 'react';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
  type User,
} from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { auth, db } from './firebase';
import { col } from './collections';
import { recordAdminSession } from './session';
import Dashboard from './Dashboard';
import './App.css';

type AuthState = 'loading' | 'signed-out' | 'admin';

// Same message for wrong email, wrong password, and missing admin claim so the
// page never reveals whether an account exists or has admin rights.
const LOGIN_ERROR = '이메일 또는 비밀번호를 확인해주세요.';

function App() {
  const [state, setState] = useState<AuthState>('loading');
  const [user, setUser] = useState<User | null>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    return onAuthStateChanged(auth, async (u) => {
      if (!u) {
        setUser(null);
        setState('signed-out');
        return;
      }
      // Refresh the token so a freshly-granted admin claim is picked up.
      const token = await u.getIdTokenResult(true);
      // Require BOTH the admin claim and a user_private/{uid} doc whose
      // role field is 'Admin'.
      let isAdmin = token.claims.admin === true;
      if (isAdmin) {
        try {
          const profileSnap = await getDoc(
            doc(db, col('user_private'), u.uid),
          );
          isAdmin = profileSnap.exists() && profileSnap.data()?.role === 'Admin';
        } catch (err) {
          console.error('Failed to load admin profile doc', err);
          isAdmin = false;
        }
      }
      if (isAdmin) {
        setUser(u);
        setState('admin');
        try {
          await recordAdminSession(u.uid);
        } catch (err) {
          console.error('Failed to record admin session', err);
        }
      } else {
        // Not a fully provisioned admin: sign out and show the same message.
        setError(LOGIN_ERROR);
        await signOut(auth);
      }
    });
  }, []);

  async function handleLogin(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      await signInWithEmailAndPassword(auth, email.trim(), password);
    } catch (err) {
      console.error('login failed', err);
      setError(LOGIN_ERROR);
    } finally {
      setSubmitting(false);
    }
  }

  if (state === 'loading') {
    return <div className="center">로딩 중…</div>;
  }

  if (state === 'signed-out') {
    return (
      <div className="center">
        <form className="card" onSubmit={handleLogin}>
          <h1>GratefulDay 관리자</h1>
          <input
            type="email"
            placeholder="이메일"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            autoComplete="username"
            required
          />
          <input
            type="password"
            placeholder="비밀번호"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            autoComplete="current-password"
            required
          />
          {error && <p className="error">{error}</p>}
          <button type="submit" disabled={submitting}>
            {submitting ? '로그인 중…' : '로그인'}
          </button>
        </form>
      </div>
    );
  }

  return <Dashboard user={user} />;
}

export default App;
