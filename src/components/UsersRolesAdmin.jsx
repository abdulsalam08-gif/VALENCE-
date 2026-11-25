import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';

const ACCOUNT_TYPES = [
  { id: 'student', label: 'Student / Candidate' },
  { id: 'tutor', label: 'Tutor' },
  { id: 'professional', label: 'Chartered Professional' },
  { id: 'advertiser', label: 'Advertiser / Centre / Vendor' },
  { id: 'admin', label: 'Admin' },
];

const ROLES = [
  { id: 'member', label: 'Member' },
  { id: 'moderator', label: 'Moderator' },
  { id: 'super_admin', label: 'Super Admin' },
];

export default function UsersRolesAdmin({ onStatusChange }) {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [drafts, setDrafts] = useState({});
  const [savingId, setSavingId] = useState('');
  const [currentUserId, setCurrentUserId] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  // NOTE: profiles has no admin SELECT override that includes email, and the
  // profiles_update_own policy only permits self-updates. Loading goes through
  // the SECURITY DEFINER fetch_admin_users RPC (profiles + auth.users email),
  // and role changes go through admin_update_user_role RPC.
  async function loadUsers() {
    setLoading(true);
    setErrorMsg('');
    try {
      const { data: authData } = await supabase.auth.getUser();
      setCurrentUserId(authData?.user?.id || '');

      const { data, error } = await supabase.rpc('fetch_admin_users', {
        p_limit: 200,
        p_offset: 0,
      });

      if (error) throw error;

      const list = Array.isArray(data) ? data : [];
      setUsers(list);

      const initialDrafts = {};
      list.forEach((u) => {
        const key = u.user_id || u.id;
        initialDrafts[key] = {
          account_type: u.account_type || 'student',
          role: u.role || (u.account_type === 'admin' ? 'super_admin' : 'member'),
        };
      });
      setDrafts(initialDrafts);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load user profiles from Supabase.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadUsers();
  }, []);

  async function handleSaveUserRole(profile) {
    setErrorMsg('');
    const targetUid = profile.user_id || profile.id;
    const nextDraft = drafts[targetUid] || {};
    const nextAccountType = nextDraft.account_type || profile.account_type || 'student';
    const nextRole = nextDraft.role || profile.role || 'member';

    if (targetUid === currentUserId && nextRole !== 'super_admin' && nextAccountType !== 'admin') {
      setErrorMsg('You cannot remove your own super_admin / admin access while logged in.');
      return;
    }

    setSavingId(targetUid);
    try {
      // SECURITY DEFINER RPC — bypasses the self-only profiles_update_own RLS
      // cleanly so verified super_admins can assign roles to other users.
      const { data, error } = await supabase.rpc('admin_update_user_role', {
        p_target_user_id: targetUid,
        p_account_type: nextAccountType,
        p_role: nextRole,
      });

      if (error) throw error;
      if (data?.error) throw new Error(data.error);

      setUsers((prev) =>
        prev.map((row) =>
          (row.user_id || row.id) === targetUid
            ? { ...row, account_type: nextAccountType, role: nextRole }
            : row
        )
      );

      if (typeof onStatusChange === 'function') {
        onStatusChange(
          `Updated ${profile.full_name || profile.email || 'user'} → ${nextAccountType} (${nextRole})`
        );
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to update user role. Check RLS policies or RPC.');
    } finally {
      setSavingId('');
    }
  }

  const filteredUsers = users.filter((u) => {
    const q = search.trim().toLowerCase();
    const matchesSearch =
      !q ||
      (u.full_name || '').toLowerCase().includes(q) ||
      (u.email || '').toLowerCase().includes(q) ||
      (u.account_type || '').toLowerCase().includes(q);

    const effectiveRole = u.role || (u.account_type === 'admin' ? 'super_admin' : 'member');
    const matchesRole =
      roleFilter === 'all' ||
      effectiveRole === roleFilter ||
      u.account_type === roleFilter;

    return matchesSearch && matchesRole;
  });

  const adminCount = users.filter(
    (u) => u.role === 'super_admin' || u.account_type === 'admin'
  ).length;

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Header & Search Controls */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <div className="flex items-center gap-2.5">
              <h2 className="text-base font-bold text-white">Users &amp; Role-Based Access</h2>
              <span className="text-[11px] font-semibold px-2.5 py-0.5 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
                {users.length} Users · {adminCount} Admins
              </span>
            </div>
            <p className="text-xs text-slate-400 mt-1">
              Manage account types (Student, Tutor, Professional, Advertiser, Admin) and platform privilege roles.
            </p>
          </div>

          <button
            type="button"
            onClick={loadUsers}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh Users
          </button>
        </div>

        <div className="flex flex-col sm:flex-row gap-3">
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by full name, email, or account type..."
            className="flex-1 rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />

          <select
            value={roleFilter}
            onChange={(e) => setRoleFilter(e.target.value)}
            className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
          >
            <option value="all">All Roles &amp; Types</option>
            <option value="super_admin">Super Admins</option>
            <option value="moderator">Moderators</option>
            <option value="tutor">Tutors</option>
            <option value="student">Students</option>
            <option value="advertiser">Advertisers</option>
          </select>
        </div>
      </div>

      {/* User Directory */}
      <div className="space-y-3">
        {loading ? (
          <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 text-xs text-slate-400">
            Loading user directory...
          </div>
        ) : filteredUsers.length === 0 ? (
          <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-6 text-center space-y-1">
            <p className="text-sm font-semibold text-white">No matching users found</p>
            <p className="text-xs text-slate-400">
              Clear your search filter or refresh the directory.
            </p>
          </div>
        ) : (
          filteredUsers.map((u) => {
            const uid = u.user_id || u.id;
            const currentDraft = drafts[uid] || {
              account_type: u.account_type || 'student',
              role: u.role || 'member',
            };
            const isDirty =
              currentDraft.account_type !== (u.account_type || 'student') ||
              currentDraft.role !== (u.role || (u.account_type === 'admin' ? 'super_admin' : 'member'));
            const isSaving = savingId === uid;
            const isSelf = uid === currentUserId;

            return (
              <div
                key={uid}
                className="rounded-2xl bg-[#11161C] border border-slate-800 p-4 flex flex-col lg:flex-row lg:items-center justify-between gap-4"
              >
                <div className="space-y-1 min-w-0">
                  <div className="flex flex-wrap items-center gap-2">
                    <h3 className="text-sm font-bold text-white truncate">
                      {u.full_name || u.display_name || 'Unnamed Member'}
                    </h3>
                    {isSelf && (
                      <span className="text-[10px] font-semibold px-2 py-0.5 rounded-full bg-sky-500/15 text-sky-300 border border-sky-500/30">
                        YOU
                      </span>
                    )}
                    {(u.role === 'super_admin' || u.account_type === 'admin') && (
                      <span className="text-[10px] font-semibold px-2 py-0.5 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
                        SUPER ADMIN
                      </span>
                    )}
                  </div>
                  <p className="text-xs text-slate-400 truncate">
                    {u.email || 'No email on profile'}
                    {u.programme ? ` · ${u.programme}` : ''}
                  </p>
                </div>

                <div className="flex flex-wrap items-center gap-2.5 shrink-0">
                  <select
                    value={currentDraft.account_type}
                    onChange={(e) =>
                      setDrafts((prev) => ({
                        ...prev,
                        [uid]: { ...currentDraft, account_type: e.target.value },
                      }))
                    }
                    className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-1.5 text-xs text-white focus:border-[#16C784] focus:outline-none"
                  >
                    {ACCOUNT_TYPES.map((at) => (
                      <option key={at.id} value={at.id}>
                        {at.label}
                      </option>
                    ))}
                  </select>

                  <select
                    value={currentDraft.role}
                    onChange={(e) =>
                      setDrafts((prev) => ({
                        ...prev,
                        [uid]: { ...currentDraft, role: e.target.value },
                      }))
                    }
                    className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-1.5 text-xs text-white focus:border-[#16C784] focus:outline-none"
                  >
                    {ROLES.map((r) => (
                      <option key={r.id} value={r.id}>
                        {r.label}
                      </option>
                    ))}
                  </select>

                  <button
                    type="button"
                    disabled={isSaving || !isDirty}
                    onClick={() => handleSaveUserRole(u)}
                    className={`rounded-xl px-4 py-1.5 text-xs font-semibold transition cursor-pointer ${
                      isDirty
                        ? 'bg-[#16C784] hover:bg-[#13b074] text-[#0B0E11]'
                        : 'bg-slate-800/70 text-slate-500 cursor-not-allowed'
                    }`}
                  >
                    {isSaving ? 'Saving...' : 'Save Role'}
                  </button>
                </div>
              </div>
            );
          })
        )}
      </div>
    </div>
  );
}
