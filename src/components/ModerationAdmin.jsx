import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';

const STATUS_TABS = ['pending', 'resolved', 'dismissed', 'all'];

export default function ModerationAdmin({ onStatusChange }) {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [statusFilter, setStatusFilter] = useState('pending');
  const [search, setSearch] = useState('');
  const [notes, setNotes] = useState({});
  const [busyId, setBusyId] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  async function loadReports() {
    setLoading(true);
    setErrorMsg('');
    try {
      const { data, error } = await supabase
        .from('moderation_reports')
        .select('*')
        .order('created_at', { ascending: false });

      if (error) throw error;
      const list = Array.isArray(data) ? data : [];
      setItems(list);

      const initialNotes = {};
      list.forEach((row) => {
        initialNotes[row.id] = row.resolution_note || '';
      });
      setNotes(initialNotes);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load moderation queue from Supabase.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadReports();
  }, []);

  async function handleResolution(item, nextStatus) {
    setErrorMsg('');
    setBusyId(item.id);
    try {
      const note = String(notes[item.id] ?? '').trim();
      const { data: userRes } = await supabase.auth.getUser();
      const reviewerUid = userRes?.user?.id || null;

      let reviewerProfileId = null;
      if (reviewerUid) {
        const { data: profileRows } = await supabase
          .from('profiles')
          .select('id')
          .eq('user_id', reviewerUid)
          .limit(1);
        reviewerProfileId = profileRows?.[0]?.id || null;
      }

      const { data, error } = await supabase
        .from('moderation_reports')
        .update({
          status: nextStatus,
          resolution_note: note,
          resolved_by: reviewerProfileId,
          resolved_at: new Date().toISOString(),
        })
        .eq('id', item.id)
        .select()
        .single();

      if (error) throw error;

      setItems((prev) => prev.map((row) => (row.id === item.id ? data : row)));
      if (typeof onStatusChange === 'function') {
        onStatusChange(
          `Marked report "${item.target_title || item.reason || item.id}" as ${nextStatus}`
        );
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Could not update moderation report. Check RLS policies.');
    } finally {
      setBusyId('');
    }
  }

  async function handleDelete(item) {
    setErrorMsg('');
    setBusyId(item.id);
    try {
      const { error } = await supabase.from('moderation_reports').delete().eq('id', item.id);
      if (error) throw error;

      setItems((prev) => prev.filter((row) => row.id !== item.id));
      if (typeof onStatusChange === 'function') {
        onStatusChange('Deleted moderation report');
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to delete moderation report.');
    } finally {
      setBusyId('');
    }
  }

  const filtered = items.filter((row) => {
    const matchesStatus = statusFilter === 'all' || row.status === statusFilter;
    const q = search.trim().toLowerCase();
    const matchesSearch =
      !q ||
      (row.target_title || '').toLowerCase().includes(q) ||
      (row.reason || '').toLowerCase().includes(q) ||
      (row.target_type || '').toLowerCase().includes(q) ||
      (row.details || '').toLowerCase().includes(q);
    return matchesStatus && matchesSearch;
  });

  const pendingCount = items.filter((r) => r.status === 'pending').length;

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Header & Controls */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <div className="flex items-center gap-2.5">
              <h2 className="text-base font-bold text-white">Moderation &amp; Policy Queue</h2>
              <span className="text-[11px] font-semibold px-2.5 py-0.5 rounded-full bg-amber-500/15 text-amber-300 border border-amber-500/30">
                {pendingCount} Pending
              </span>
            </div>
            <p className="text-xs text-slate-400 mt-1">
              Review flagged community posts, listings, study materials, or policy reports and record audit resolutions.
            </p>
          </div>

          <button
            type="button"
            onClick={loadReports}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh Queue
          </button>
        </div>

        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div className="flex flex-wrap gap-1.5">
            {STATUS_TABS.map((st) => (
              <button
                key={st}
                type="button"
                onClick={() => setStatusFilter(st)}
                className={`px-3 py-1.5 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                  statusFilter === st
                    ? 'bg-[#16C784] text-[#0B0E11]'
                    : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                }`}
              >
                {st}
              </button>
            ))}
          </div>

          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search reason, target title, or type..."
            className="sm:w-72 rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />
        </div>
      </div>

      {/* Reports List */}
      <div className="space-y-3">
        {loading ? (
          <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 text-xs text-slate-400">
            Loading moderation queue...
          </div>
        ) : filtered.length === 0 ? (
          <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-6 text-center space-y-1">
            <p className="text-sm font-semibold text-white">No moderation items in this view</p>
            <p className="text-xs text-slate-400">
              Switch status filters or check back when new flags are submitted.
            </p>
          </div>
        ) : (
          filtered.map((item) => {
            const isBusy = busyId === item.id;
            return (
              <div
                key={item.id}
                className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4"
              >
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div className="space-y-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <span
                        className={`text-[10px] uppercase font-semibold px-2.5 py-0.5 rounded-full ${
                          item.status === 'resolved'
                            ? 'bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30'
                            : item.status === 'dismissed'
                            ? 'bg-slate-700/60 text-slate-300'
                            : 'bg-amber-500/15 text-amber-300 border border-amber-500/30'
                        }`}
                      >
                        {item.status || 'pending'}
                      </span>
                      <span className="text-[11px] font-semibold text-slate-300 uppercase">
                        {(item.target_type || 'content').replace('_', ' ')}
                      </span>
                      {item.reason && (
                        <span className="text-[11px] text-rose-300 font-medium">
                          · {item.reason}
                        </span>
                      )}
                    </div>

                    <h3 className="text-base font-bold text-white">
                      {item.target_title || 'Flagged Item'}
                    </h3>
                    {item.reporter_email && (
                      <p className="text-xs text-slate-400">Reported by: {item.reporter_email}</p>
                    )}
                  </div>
                </div>

                {item.details && (
                  <div className="rounded-xl bg-[#0B0E11] border border-slate-800 p-3 text-xs text-slate-300 leading-relaxed">
                    {item.details}
                  </div>
                )}

                <div className="flex flex-col sm:flex-row gap-3 pt-2 border-t border-slate-800/80">
                  <input
                    type="text"
                    value={notes[item.id] ?? ''}
                    onChange={(e) =>
                      setNotes((prev) => ({ ...prev, [item.id]: e.target.value }))
                    }
                    placeholder="Moderator resolution note (action taken, policy rule, or dismissal reason)..."
                    className="flex-1 rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
                  />

                  <div className="flex flex-wrap gap-2 shrink-0">
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => handleResolution(item, 'resolved')}
                      className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-4 py-2 text-xs transition cursor-pointer"
                    >
                      {isBusy ? 'Saving...' : 'Resolve'}
                    </button>
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => handleResolution(item, 'dismissed')}
                      className="rounded-xl border border-slate-700 hover:border-slate-500 disabled:opacity-60 text-slate-200 font-semibold px-4 py-2 text-xs transition cursor-pointer"
                    >
                      Dismiss
                    </button>
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => handleDelete(item)}
                      className="rounded-xl bg-rose-500/10 hover:bg-rose-500/20 disabled:opacity-60 border border-rose-500/30 text-rose-300 font-semibold px-3 py-2 text-xs transition cursor-pointer"
                    >
                      Delete
                    </button>
                  </div>
                </div>
              </div>
            );
          })
        )}
      </div>
    </div>
  );
}
