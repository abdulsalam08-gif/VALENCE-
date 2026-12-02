import React, { useEffect, useMemo, useState } from 'react';
import { supabase } from '../lib/supabase';
import {
  ADMIN_SECTIONS,
  manageSectionAdmin,
  fetchAdminSectionAssignments,
} from '../lib/adminRbac';
import {
  ShieldCheck,
  KeyRound,
  UserPlus,
  Save,
  Copy,
  CheckCircle2,
  AlertTriangle,
  Trash2,
  RefreshCw,
} from 'lucide-react';

// Group flat assignment rows into per-user groups for the management list.
function groupAssignments(rows) {
  const map = new Map();
  rows.forEach((r) => {
    if (!map.has(r.user_id)) {
      map.set(r.user_id, {
        user_id: r.user_id,
        profile_id: r.profile_id,
        email: r.email,
        assigned_by: r.assigned_by,
        created_at: r.created_at,
        sections: [],
      });
    }
    const g = map.get(r.user_id);
    g.sections.push({ section_key: r.section_key, active: r.active, id: r.id });
  });
  return Array.from(map.values()).sort((a, b) =>
    (a.email || '').localeCompare(b.email || '')
  );
}

export default function SectionAdminsAdmin({ onStatusChange }) {
  const [assignments, setAssignments] = useState([]);
  const [loading, setLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState('');
  const [busy, setBusy] = useState('');

  // Create form
  const [createForm, setCreateForm] = useState({
    email: '',
    display_name: '',
    password: '',
    section_keys: [],
  });
  const [created, setCreated] = useState(null); // { email, generated_password, section_keys }
  const [copied, setCopied] = useState(false);

  // Per-admin drafts for section toggling + credential edits
  const [drafts, setDrafts] = useState({}); // { [uid]: { section_keys: [], email: '' } }
  const [pwDrafts, setPwDrafts] = useState({}); // { [uid]: newPassword }

  async function load() {
    setLoading(true);
    setErrorMsg('');
    try {
      const rows = await fetchAdminSectionAssignments();
      setAssignments(rows);
      const d = {};
      rows.forEach((r) => {
        if (!d[r.user_id]) d[r.user_id] = { section_keys: [], email: r.email };
        if (r.active && !d[r.user_id].section_keys.includes(r.section_key)) {
          d[r.user_id].section_keys.push(r.section_key);
        }
      });
      setDrafts(d);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load section assignments.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

  const groups = useMemo(() => groupAssignments(assignments), [assignments]);

  function toggleCreateSection(key) {
    setCreateForm((prev) => ({
      ...prev,
      section_keys: prev.section_keys.includes(key)
        ? prev.section_keys.filter((k) => k !== key)
        : [...prev.section_keys, key],
    }));
  }

  function toggleDraftSection(uid, key) {
    setDrafts((prev) => {
      const cur = prev[uid]?.section_keys || [];
      const next = cur.includes(key)
        ? cur.filter((k) => k !== key)
        : [...cur, key];
      return { ...prev, [uid]: { ...prev[uid], section_keys: next } };
    });
  }

  async function handleCreate(e) {
    e.preventDefault();
    setErrorMsg('');
    setBusy('create');
    try {
      const res = await manageSectionAdmin('create', {
        email: createForm.email,
        display_name: createForm.display_name,
        password: createForm.password || undefined,
        section_keys: createForm.section_keys,
      });
      setCreated({
        email: res.email,
        generated_password: res.generated_password,
        section_keys: res.section_keys,
      });
      setCreateForm({ email: '', display_name: '', password: '', section_keys: [] });
      setCopied(false);
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Section admin created — ${res.email}. Copy the one-time password now.`);
      }
      await load();
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to create section admin.');
    } finally {
      setBusy('');
    }
  }

  async function copyPassword() {
    if (!created?.generated_password) return;
    try {
      await navigator.clipboard.writeText(created.generated_password);
      setCopied(true);
    } catch {
      setCopied(false);
    }
  }

  async function handleSaveSections(group) {
    setErrorMsg('');
    setBusy(`sections-${group.user_id}`);
    try {
      await manageSectionAdmin('assign_sections', {
        user_id: group.user_id,
        section_keys: drafts[group.user_id]?.section_keys || [],
      });
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Section access updated for ${group.email}.`);
      }
      await load();
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to update section access.');
    } finally {
      setBusy('');
    }
  }

  async function handleUpdateEmail(group) {
    setErrorMsg('');
    const nextEmail = (drafts[group.user_id]?.email || '').trim();
    if (!nextEmail || nextEmail === group.email) return;
    setBusy(`email-${group.user_id}`);
    try {
      await manageSectionAdmin('update_credentials', {
        user_id: group.user_id,
        email: nextEmail,
      });
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Email updated for ${group.email}.`);
      }
      await load();
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to update email.');
    } finally {
      setBusy('');
    }
  }

  async function handleResetPassword(group) {
    setErrorMsg('');
    const pw = pwDrafts[group.user_id] || '';
    if (!pw) {
      setErrorMsg('Enter a new password to reset.');
      return;
    }
    setBusy(`pw-${group.user_id}`);
    try {
      await manageSectionAdmin('update_credentials', {
        user_id: group.user_id,
        password: pw,
      });
      setPwDrafts((prev) => ({ ...prev, [group.user_id]: '' }));
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Password reset for ${group.email} — must_change_password set.`);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to reset password.');
    } finally {
      setBusy('');
    }
  }

  const sectionLabel = (key) =>
    ADMIN_SECTIONS.find((s) => s.key === key)?.label || key;

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* One-time password reveal */}
      {created && (
        <div className="rounded-2xl border border-amber-500/40 bg-amber-500/10 p-5 space-y-3">
          <div className="flex items-start justify-between gap-3">
            <div>
              <div className="flex items-center gap-2">
                <KeyRound className="h-4 w-4 text-amber-300" />
                <h3 className="text-sm font-bold text-white">
                  One-time password for {created.email}
                </h3>
              </div>
              <p className="text-xs text-amber-200/80 mt-1">
                This password is shown only once. Copy it now and share it securely with the admin.
              </p>
            </div>
            <button
              onClick={() => setCreated(null)}
              className="text-xs text-amber-300 hover:underline shrink-0"
            >
              Dismiss
            </button>
          </div>
          <div className="flex items-center gap-2 rounded-xl bg-[#0B0E11] border border-amber-500/30 px-4 py-3">
            <code className="flex-1 text-sm font-mono text-amber-200 break-all">
              {created.generated_password}
            </code>
            <button
              onClick={copyPassword}
              className="inline-flex items-center gap-1.5 rounded-lg bg-amber-500/20 border border-amber-500/40 px-3 py-1.5 text-xs font-semibold text-amber-200 hover:bg-amber-500/30 transition-colors"
            >
              {copied ? <CheckCircle2 className="h-3.5 w-3.5" /> : <Copy className="h-3.5 w-3.5" />}
              {copied ? 'Copied' : 'Copy'}
            </button>
          </div>
        </div>
      )}

      {/* Create form */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex items-center gap-2.5">
          <UserPlus className="h-4 w-4 text-[#16C784]" />
          <div>
            <h2 className="text-base font-bold text-white">Create Section Admin</h2>
            <p className="text-xs text-slate-400 mt-0.5">
              Generates a strong one-time password and provisions a <code>section_admin</code> profile with the chosen sections.
            </p>
          </div>
        </div>

        <form onSubmit={handleCreate} className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            <div>
              <label className="v-label">Email</label>
              <input
                type="email"
                required
                className="v-input py-2"
                placeholder="section.admin@example.com"
                value={createForm.email}
                onChange={(e) => setCreateForm((p) => ({ ...p, email: e.target.value }))}
              />
            </div>
            <div>
              <label className="v-label">Display name (optional)</label>
              <input
                className="v-input py-2"
                placeholder="Section Admin Name"
                value={createForm.display_name}
                onChange={(e) => setCreateForm((p) => ({ ...p, display_name: e.target.value }))}
              />
            </div>
          </div>

          <div>
            <label className="v-label">Set a password manually (optional — a strong one is generated if left blank)</label>
            <input
              type="password"
              className="v-input py-2"
              placeholder="Leave blank to auto-generate"
              value={createForm.password}
              onChange={(e) => setCreateForm((p) => ({ ...p, password: e.target.value }))}
            />
          </div>

          <div>
            <label className="v-label">Assign sections</label>
            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-2">
              {ADMIN_SECTIONS.map((s) => {
                const checked = createForm.section_keys.includes(s.key);
                return (
                  <button
                    type="button"
                    key={s.key}
                    onClick={() => toggleCreateSection(s.key)}
                    className={`rounded-lg border px-3 py-2 text-[11px] font-semibold text-left transition cursor-pointer ${
                      checked
                        ? 'bg-[#16C784]/15 border-[#16C784]/40 text-[#16C784]'
                        : 'bg-[#0B0E11] border-slate-700 text-slate-400 hover:text-white'
                    }`}
                  >
                    {s.label}
                  </button>
                );
              })}
            </div>
          </div>

          <div className="flex items-center justify-end">
            <button
              type="submit"
              disabled={!!busy}
              className="v-btn-primary px-4 py-2 text-xs"
            >
              <UserPlus className="h-3.5 w-3.5" />
              {busy === 'create' ? 'Creating…' : 'Create Section Admin'}
            </button>
          </div>
        </form>
      </div>

      {/* Existing section admins */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5">
        <div className="flex items-center justify-between gap-3 mb-4">
          <div className="flex items-center gap-2.5">
            <ShieldCheck className="h-4 w-4 text-[#16C784]" />
            <div>
              <h2 className="text-base font-bold text-white">Section Admins</h2>
              <p className="text-xs text-slate-400 mt-0.5">
                {groups.length} section admin(s) · manage sections, email &amp; passwords.
              </p>
            </div>
          </div>
          <button
            onClick={load}
            className="inline-flex items-center gap-1.5 text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            <RefreshCw className="h-3.5 w-3.5" /> Refresh
          </button>
        </div>

        {loading ? (
          <p className="text-xs text-slate-400 py-6 text-center">Loading section admins…</p>
        ) : groups.length === 0 ? (
          <div className="rounded-xl border border-white/[0.08] p-6 text-center space-y-1">
            <p className="text-sm font-semibold text-white">No section admins yet</p>
            <p className="text-xs text-slate-400">Create one above to grant scoped portal access.</p>
          </div>
        ) : (
          <div className="space-y-4">
            {groups.map((g) => {
              const draft = drafts[g.user_id] || { section_keys: [], email: g.email };
              const pwDraft = pwDrafts[g.user_id] || '';
              const activeCount = g.sections.filter((s) => s.active).length;
              return (
                <div key={g.user_id} className="rounded-xl bg-[#0B0E11] border border-slate-800 p-4 space-y-4">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div className="min-w-0">
                      <div className="flex items-center gap-2">
                        <span className="text-sm font-bold text-white truncate">{g.email}</span>
                        <span className="text-[10px] font-semibold px-2 py-0.5 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
                          section_admin · {activeCount} section(s)
                        </span>
                      </div>
                      <p className="text-[11px] text-[#667085] mt-0.5">
                        user: {String(g.user_id).slice(0, 8)}…
                      </p>
                    </div>
                  </div>

                  {/* Sections */}
                  <div>
                    <p className="text-[11px] font-semibold uppercase tracking-wider text-[#667085] mb-2">
                      Section access
                    </p>
                    <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-2">
                      {ADMIN_SECTIONS.map((s) => {
                        const checked = draft.section_keys.includes(s.key);
                        const isActive = g.sections.some(
                          (x) => x.section_key === s.key && x.active
                        );
                        return (
                          <button
                            type="button"
                            key={s.key}
                            onClick={() => toggleDraftSection(g.user_id, s.key)}
                            className={`rounded-lg border px-2.5 py-1.5 text-[11px] font-semibold text-left transition cursor-pointer ${
                              checked
                                ? 'bg-[#16C784]/15 border-[#16C784]/40 text-[#16C784]'
                                : 'bg-[#0B0E11] border-slate-700 text-slate-400 hover:text-white'
                            } ${isActive && !checked ? 'border-slate-600' : ''}`}
                          >
                            {s.label}
                          </button>
                        );
                      })}
                    </div>
                    <div className="flex justify-end mt-2">
                      <button
                        onClick={() => handleSaveSections(g)}
                        disabled={!!busy}
                        className="inline-flex items-center gap-1.5 rounded-lg bg-[#16C784]/15 border border-[#16C784]/40 px-3 py-1.5 text-xs font-semibold text-[#16C784] hover:bg-[#16C784]/25 transition-colors disabled:opacity-50"
                      >
                        <Save className="h-3.5 w-3.5" />
                        {busy === `sections-${g.user_id}` ? 'Saving…' : 'Save Access'}
                      </button>
                    </div>
                  </div>

                  {/* Email + password */}
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                    <div>
                      <label className="v-label">Email</label>
                      <div className="flex gap-2">
                        <input
                          className="v-input py-1.5"
                          value={draft.email || ''}
                          onChange={(e) =>
                            setDrafts((prev) => ({
                              ...prev,
                              [g.user_id]: { ...prev[g.user_id], email: e.target.value },
                            }))
                          }
                        />
                        <button
                          onClick={() => handleUpdateEmail(g)}
                          disabled={!!busy || !draft.email || draft.email === g.email}
                          className="shrink-0 rounded-lg bg-slate-800/70 border border-slate-700 px-3 py-1.5 text-xs font-semibold text-slate-200 hover:bg-slate-700 transition-colors disabled:opacity-40"
                        >
                          {busy === `email-${g.user_id}` ? '…' : 'Save'}
                        </button>
                      </div>
                    </div>
                    <div>
                      <label className="v-label">Reset password (forces change on next sign-in)</label>
                      <div className="flex gap-2">
                        <input
                          type="password"
                          className="v-input py-1.5"
                          placeholder="New password"
                          value={pwDraft}
                          onChange={(e) =>
                            setPwDrafts((prev) => ({ ...prev, [g.user_id]: e.target.value }))
                          }
                        />
                        <button
                          onClick={() => handleResetPassword(g)}
                          disabled={!!busy || !pwDraft}
                          className="shrink-0 inline-flex items-center gap-1.5 rounded-lg bg-amber-500/15 border border-amber-500/40 px-3 py-1.5 text-xs font-semibold text-amber-300 hover:bg-amber-500/25 transition-colors disabled:opacity-40"
                        >
                          <KeyRound className="h-3.5 w-3.5" />
                          {busy === `pw-${g.user_id}` ? '…' : 'Reset'}
                        </button>
                      </div>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </div>

      <div className="flex items-center gap-2 rounded-xl bg-[#0B0E11] border border-white/[0.08] px-4 py-3 text-[11px] text-[#667085]">
        <AlertTriangle className="h-3.5 w-3.5 shrink-0 text-amber-400" />
        Passwords are stored only in Supabase Auth (hashed) and never persisted on
        profiles or assignments. The generated password is revealed once at creation.
      </div>
    </div>
  );
}
