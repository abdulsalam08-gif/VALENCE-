import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import {
  signIn,
  signUp,
  isSupabaseReady,
  portalPathForAccountType,
  fetchProfile,
} from '../lib/auth';

const MOTTO = 'Vita sine litteris mors est.';

const ACCOUNT_TYPES = [
  { value: 'student', label: 'Professional Student' },
  { value: 'tutor', label: 'Tutor' },
  { value: 'advertiser', label: 'Advertisement' },
  { value: 'general_learner', label: 'Undergraduate / General Learner' },
];

export default function SignInCard({ defaultEmail = '', onSuccess }) {
  const [searchParams] = useSearchParams();
  // Initialize in register mode when linked from `/signin?mode=register`
  // (e.g. the header "Create an Account" button); otherwise default to sign-in.
  const initialMode =
    searchParams.get('mode') === 'register' ? 'register' : 'signin';
  const [mode, setMode] = useState(initialMode); // 'signin' | 'register'
  // Keep in sync if the URL `mode` param changes while mounted (e.g. the user
  // navigates from /signin to /signin?mode=register). Depends on the resolved
  // string, not the searchParams object, so internal mode switches are never
  // reverted.
  const urlMode = searchParams.get('mode') === 'register' ? 'register' : 'signin';
  useEffect(() => {
    setMode((cur) => (cur === urlMode ? cur : urlMode));
  }, [urlMode]);
  const [email, setEmail] = useState(defaultEmail);
  const [password, setPassword] = useState('');
  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [accountType, setAccountType] = useState('student');
  const [loading, setLoading] = useState(false);
  const [errorMsg, setErrorMsg] = useState('');
  const [infoMsg, setInfoMsg] = useState('');

  const supabaseLive = isSupabaseReady();

  // Resolve the post-auth destination. School & Admin are profile-only roles
  // (not offered in the sign-in/create-account selector), so their dedicated
  // portals are honoured straight from the profile. For the four selectable
  // account types, the account type chosen on the form drives the routing so
  // users land on the portal they signed in as.
  async function resolveTargetPath(profile, fallbackUser, selectedAccountType) {
    const profileAcct =
      profile?.account_type || fallbackUser?.user_metadata?.account_type;
    if (profile?.role === 'super_admin' || profileAcct === 'admin') return '/portal/admin';
    if (profileAcct === 'school_rep') return '/portal/school';
    const acct = selectedAccountType || profileAcct || 'student';
    return portalPathForAccountType(acct);
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setErrorMsg('');
    setInfoMsg('');

    if (!email.trim() || !password) {
      setErrorMsg('Please enter both your email address and password.');
      return;
    }

    if (!supabaseLive) {
      setErrorMsg(
        'Missing VITE_SUPABASE_URL or VITE_SUPABASE_ANON_KEY in your environment variables.'
      );
      return;
    }

    setLoading(true);
    try {
      const { data, error } = await signIn(email.trim(), password);
      if (error) {
        setErrorMsg(typeof error === 'string' ? error : error.message || 'Sign in failed.');
        return;
      }

      const { data: profile } = await fetchProfile();
      const targetPath = await resolveTargetPath(profile, data?.user, accountType);

      setInfoMsg('Authenticated with Supabase. Redirecting...');
      // Defer navigation so the Supabase auth-state change (onAuthStateChange →
      // setUser) commits its route re-render first. Navigating in the same tick
      // races with that re-render and can make React's concurrent renderer throw
      // "The node to be removed is not a child of this node" during the
      // gateway → portal swap. By the time this macrotask runs, the route has
      // already swapped, so the navigation is a harmless no-op.
      if (typeof onSuccess === 'function') {
        const payload = { session: data?.session, user: data?.user, profile, targetPath };
        setTimeout(() => onSuccess(payload), 0);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Unexpected error during sign in.');
    } finally {
      setLoading(false);
    }
  }

  async function handleRegister(e) {
    e.preventDefault();
    setErrorMsg('');
    setInfoMsg('');

    if (!fullName.trim() || !email.trim() || !password) {
      setErrorMsg('Please enter your full name, email address, and password.');
      return;
    }

    if (!supabaseLive) {
      setErrorMsg(
        'Missing VITE_SUPABASE_URL or VITE_SUPABASE_ANON_KEY in your environment variables.'
      );
      return;
    }

    setLoading(true);
    try {
      const { error } = await signUp({
        email: email.trim(),
        password,
        fullName: fullName.trim(),
        phone: phone.trim() || null,
        accountType,
      });
      if (error) {
        setErrorMsg(typeof error === 'string' ? error : error.message || 'Registration failed.');
        return;
      }

      // Auto sign-in after registration (works when the project auto-confirms
      // email; otherwise we prompt the user to confirm and sign in).
      const signInRes = await signIn(email.trim(), password);
      if (signInRes.error) {
        setInfoMsg(
          'Account created successfully. Please check your inbox to confirm your email, then sign in.'
        );
        return;
      }

      const { data: profile } = await fetchProfile();
      const targetPath = await resolveTargetPath(profile, signInRes.data?.user, accountType);

      setInfoMsg('Account created. Redirecting...');
      // Defer navigation (see handleSubmit): let the auth-state re-render commit
      // before navigating to avoid a concurrent-renderer removeChild race.
      if (typeof onSuccess === 'function') {
        const payload = {
          session: signInRes.data?.session,
          user: signInRes.data?.user,
          profile,
          targetPath,
        };
        setTimeout(() => onSuccess(payload), 0);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Unexpected error during registration.');
    } finally {
      setLoading(false);
    }
  }

  const switchMode = (next) => {
    setMode(next);
    setErrorMsg('');
    setInfoMsg('');
  };

  return (
    <div className="w-full max-w-md mx-auto">
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-6 shadow-2xl">
        {/* Brand Header */}
        <div className="text-center mb-6">
          <h1 className="text-2xl font-bold tracking-wider text-white">VALENCE</h1>
          <p className="mt-1 text-xs italic text-slate-400">{MOTTO}</p>
        </div>

        {/* Mode Switcher */}
        <div className="grid grid-cols-2 gap-1 rounded-xl bg-[#0B0E11] p-1 border border-slate-800 mb-6">
          <button
            type="button"
            onClick={() => switchMode('signin')}
            className={`py-2 text-sm font-medium rounded-lg transition ${
              mode === 'signin'
                ? 'bg-[#16C784] text-[#0B0E11] font-semibold'
                : 'text-slate-400 hover:text-white'
            }`}
          >
            Sign In
          </button>
          <button
            type="button"
              onClick={() => switchMode('register')}
              className={`py-2 text-sm font-medium rounded-lg transition ${
                mode === 'register'
                  ? 'bg-[#16C784] text-[#0B0E11] font-semibold'
                  : 'text-slate-400 hover:text-white'
              }`}
            >
              Create an Account
            </button>
        </div>

        {/* Live Env Status Notice (only warns if env vars are actually missing) */}
        {!supabaseLive && (
          <div className="mb-4 rounded-xl border border-amber-500/40 bg-amber-500/10 px-3.5 py-2.5 text-xs text-amber-300">
            Supabase environment keys are not detected yet. Add{' '}
            <code className="font-mono">VITE_SUPABASE_URL</code> and{' '}
            <code className="font-mono">VITE_SUPABASE_ANON_KEY</code> to your{' '}
            <code className="font-mono">.env</code> file.
          </div>
        )}

        {errorMsg && (
          <div className="mb-4 rounded-xl border border-rose-500/40 bg-rose-500/10 px-3.5 py-2.5 text-xs text-rose-300">
            {errorMsg}
          </div>
        )}

        {infoMsg && (
          <div className="mb-4 rounded-xl border border-emerald-500/40 bg-emerald-500/10 px-3.5 py-2.5 text-xs text-emerald-300">
            {infoMsg}
          </div>
        )}

        {mode === 'signin' ? (
          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Email Address
              </label>
              <input
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="you@example.com"
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Account Type
              </label>
              <select
                value={accountType}
                onChange={(e) => setAccountType(e.target.value)}
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white focus:border-[#16C784] focus:outline-none"
              >
                {ACCOUNT_TYPES.map((opt) => (
                  <option key={opt.value} value={opt.value}>
                    {opt.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label className="block text-xs font-medium text-slate-300">Password</label>
                <span className="text-xs text-[#16C784] cursor-pointer hover:underline">
                  Forgot password?
                </span>
              </div>
              <input
                type="password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••••••"
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
              />
            </div>

            <button
              type="submit"
              disabled={loading}
              className="w-full rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold py-2.5 text-sm transition cursor-pointer"
            >
              {loading ? 'Signing In...' : 'Sign In'}
            </button>
          </form>
        ) : (
          <form onSubmit={handleRegister} className="space-y-4">
            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Full Name
              </label>
              <input
                type="text"
                required
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                placeholder="Surname & First Name"
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Email Address
              </label>
              <input
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="you@example.com"
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Phone Number <span className="text-slate-500">(optional)</span>
              </label>
              <input
                type="tel"
                value={phone}
                onChange={(e) => setPhone(e.target.value)}
                placeholder="+234 800 000 0000"
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Account Type
              </label>
              <select
                value={accountType}
                onChange={(e) => setAccountType(e.target.value)}
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white focus:border-[#16C784] focus:outline-none"
              >
                {ACCOUNT_TYPES.map((opt) => (
                  <option key={opt.value} value={opt.value}>
                    {opt.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs font-medium text-slate-300 mb-1.5">
                Password
              </label>
              <input
                type="password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Minimum 8 characters"
                className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
              />
            </div>

            <button
              type="submit"
              disabled={loading}
              className="w-full rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold py-2.5 text-sm transition cursor-pointer"
            >
              {loading ? 'Creating Account...' : 'Create an Account'}
            </button>
          </form>
        )}

        {/* Footer Legal & Auth Badge */}
        <div className="mt-6 pt-4 border-t border-slate-800/80 text-center space-y-2">
          <p className="text-[11px] leading-relaxed text-slate-500">
            By continuing, you agree to VALENCE&apos;s Terms of Service and NDPA Privacy Policy.
          </p>
          <p className="text-[11px] font-medium text-slate-400">
            Supabase Auth · Role-Isolation RLS · Live Session
          </p>
        </div>
      </div>
    </div>
  );
}
