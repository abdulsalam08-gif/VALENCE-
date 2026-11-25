import React, { useEffect, useState } from 'react';
import {
  fetchCompetitions,
  manageCompetition,
} from '../lib/competitions';

const PROGRAMMES = ['ATSWA', 'ICAN Foundation', 'ICAN Skills', 'ICAN Professional', 'Open / All'];
// Status vocabulary matches the existing competitions table (draft / active / closed).
const STATUSES = ['draft', 'active', 'closed'];

export default function CompetitionsAdmin({ onStatusChange }) {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [busyId, setBusyId] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  // Form state (mapped to existing competitions columns)
  const [title, setTitle] = useState('');
  const [programme, setProgramme] = useState('ATSWA');
  const [description, setDescription] = useState('');
  const [durationMinutes, setDurationMinutes] = useState('90');
  const [startsAt, setStartsAt] = useState('');
  const [endsAt, setEndsAt] = useState('');
  const [status, setStatus] = useState('draft');

  // NOTE: the `competitions` table has no admin SELECT/DELETE RLS override, so
  // direct table queries would be filtered out even for admins. List + create +
  // status changes go through the SECURITY DEFINER RPCs (fetch_competitions /
  // manage_competition), matching the existing CompetitionAdminPage data layer.
  async function loadCompetitions() {
    setLoading(true);
    setErrorMsg('');
    try {
      const rows = await fetchCompetitions(100, 0);
      setItems(Array.isArray(rows) ? rows : []);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load competitions.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadCompetitions();
  }, []);

  async function handleCreate(e) {
    e.preventDefault();
    setErrorMsg('');

    if (!title.trim()) {
      setErrorMsg('Please enter a competition title.');
      return;
    }

    setSaving(true);
    try {
      const payload = {
        // RPC params -> existing competitions columns:
        // name, division, description, duration_minutes, exam_starts, exam_ends, status
        p_name: title.trim(),
        p_division: programme,
        p_description: description.trim(),
        p_duration_minutes: Number(durationMinutes) || 90,
        p_exam_starts: startsAt ? new Date(startsAt).toISOString() : null,
        p_exam_ends: endsAt ? new Date(endsAt).toISOString() : null,
        p_status: status,
      };

      const result = await manageCompetition(payload);
      const newId = result?.competition_id;
      if (newId) {
        // Re-load so the row reflects server-generated fields (created_by, etc.).
        await loadCompetitions();
        setTitle('');
        setDescription('');
        if (typeof onStatusChange === 'function') {
          onStatusChange(`Competition "${payload.p_name}" saved (${payload.p_status})`);
        }
      } else {
        setErrorMsg('Competition was created but the server did not return an id.');
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Could not create competition.');
    } finally {
      setSaving(false);
    }
  }

  async function handleStatusUpdate(item, nextStatus) {
    setErrorMsg('');
    setBusyId(item.competition_id);
    try {
      await manageCompetition({
        p_competition_id: item.competition_id,
        p_status: nextStatus,
      });
      setItems((prev) =>
        prev.map((row) => (row.competition_id === item.competition_id ? { ...row, status: nextStatus } : row))
      );
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Set "${item.name}" to ${nextStatus.toUpperCase()}`);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to update competition status.');
    } finally {
      setBusyId('');
    }
  }

  const fmtDate = (ts) =>
    ts ? new Date(ts).toLocaleString('en-NG', { dateStyle: 'medium', timeStyle: 'short' }) : '—';

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Create Competition Card */}
      <form
        onSubmit={handleCreate}
        className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4"
      >
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-base font-bold text-white">Create Competition / Diet Challenge</h2>
            <p className="text-xs text-slate-400">
              Schedule timed accounting challenges and sync them to the public Compete view.
            </p>
          </div>
          <span className="text-[11px] font-semibold px-2.5 py-1 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
            Competition Engine
          </span>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="md:col-span-2">
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Competition Title
            </label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="e.g., National ATSWA Part II Financial Accounting Speed Cup"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Programme Track (Division)
            </label>
            <select
              value={programme}
              onChange={(e) => setProgramme(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white focus:border-[#16C784] focus:outline-none"
            >
              {PROGRAMMES.map((p) => (
                <option key={p} value={p}>
                  {p}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div>
          <label className="block text-xs font-medium text-slate-300 mb-1.5">
            Rules &amp; Syllabus Scope
          </label>
          <textarea
            rows={2}
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            placeholder="Outline syllabus topics, tie-breaker speed rules, and eligibility..."
            className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Duration (Mins)
            </label>
            <input
              type="number"
              min="5"
              max="600"
              value={durationMinutes}
              onChange={(e) => setDurationMinutes(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Initial Status
            </label>
            <select
              value={status}
              onChange={(e) => setStatus(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            >
              {STATUSES.map((st) => (
                <option key={st} value={st}>
                  {st.toUpperCase()}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Exam Start (Optional)
            </label>
            <input
              type="datetime-local"
              value={startsAt}
              onChange={(e) => setStartsAt(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Exam End (Optional)
            </label>
            <input
              type="datetime-local"
              value={endsAt}
              onChange={(e) => setEndsAt(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            />
          </div>
        </div>

        <div className="flex justify-end pt-1">
          <button
            type="submit"
            disabled={saving}
            className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-5 py-2.5 text-xs transition cursor-pointer"
          >
            {saving ? 'Saving...' : 'Create Competition'}
          </button>
        </div>
      </form>

      {/* Existing Competitions List */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex items-center justify-between">
          <h3 className="text-sm font-bold text-white">
            Scheduled &amp; Live Competitions ({items.length})
          </h3>
          <button
            type="button"
            onClick={loadCompetitions}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh
          </button>
        </div>

        {loading ? (
          <p className="text-xs text-slate-400 py-4">Loading competitions...</p>
        ) : items.length === 0 ? (
          <p className="text-xs text-slate-400 py-4">
            No competitions found. Create your first diet challenge above.
          </p>
        ) : (
          <div className="space-y-3">
            {items.map((item) => {
              const isBusy = busyId === item.competition_id;
              return (
                <div
                  key={item.competition_id}
                  className="rounded-xl bg-[#0B0E11] border border-slate-800 p-4 flex flex-col lg:flex-row lg:items-center justify-between gap-4"
                >
                  <div className="space-y-1.5 min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span
                        className={`text-[10px] uppercase font-semibold px-2.5 py-0.5 rounded-full ${
                          item.status === 'active'
                            ? 'bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30'
                            : item.status === 'draft'
                            ? 'bg-amber-500/15 text-amber-300 border border-amber-500/30'
                            : 'bg-slate-700/60 text-slate-300'
                        }`}
                      >
                        {item.status || 'draft'}
                      </span>
                      <span className="text-[11px] font-medium text-slate-300">
                        {item.division || 'All'}
                      </span>
                      <span className="text-[11px] text-slate-400">
                        · {item.duration_minutes || 90} mins
                      </span>
                      <span className="text-[11px] text-slate-400">
                        · {fmtDate(item.exam_starts)} → {fmtDate(item.exam_ends)}
                      </span>
                    </div>

                    <h4 className="text-sm font-bold text-white">{item.name}</h4>
                    {item.description && (
                      <p className="text-xs text-slate-400 leading-relaxed">{item.description}</p>
                    )}
                  </div>

                  <div className="flex flex-wrap items-center gap-2 shrink-0">
                    {item.status !== 'active' && (
                      <button
                        type="button"
                        disabled={isBusy}
                        onClick={() => handleStatusUpdate(item, 'active')}
                        className="rounded-lg bg-[#16C784] hover:bg-[#13b074] text-[#0B0E11] font-semibold px-3 py-1.5 text-[11px] cursor-pointer"
                      >
                        Go Live
                      </button>
                    )}
                    {item.status !== 'closed' && (
                      <button
                        type="button"
                        disabled={isBusy}
                        onClick={() => handleStatusUpdate(item, 'closed')}
                        className="rounded-lg border border-slate-700 hover:border-slate-500 px-3 py-1.5 text-[11px] font-medium text-slate-200 cursor-pointer"
                      >
                        End
                      </button>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </div>
    </div>
  );
}
