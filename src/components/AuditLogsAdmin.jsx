import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { fetchAdminAuditLogs } from '../lib/adminRbac';

/**
 * Reusable helper you can import in other admin modules to record audit entries:
 * await logAdminAudit({ module: 'announcements', action: 'published', targetTitle: item.title, details: { id: item.id } });
 *
 * NOTE: the audit_logs table has no INSERT RLS policy, so this goes through the
 * SECURITY DEFINER log_admin_audit RPC. The real table stores the module in
 * entity_type, the target id in entity_id (uuid), and the target title + extra
 * payload inside the details jsonb.
 */
export async function logAdminAudit({
  module = 'admin',
  action = 'update',
  targetId = null,
  targetTitle = '',
  details = {},
}) {
  try {
    const { data, error } = await supabase.rpc('log_admin_audit', {
      p_module: module,
      p_action: action,
      p_target_id: targetId ? String(targetId) : null,
      p_target_title: targetTitle || '',
      p_details: details && typeof details === 'object' ? details : { note: String(details || '') },
    });
    if (error) {
      console.warn('Audit log insert skipped:', error.message);
    } else if (data?.error) {
      console.warn('Audit log insert skipped:', data.error);
    }
  } catch (err) {
    console.warn('Audit log helper error:', err?.message || err);
  }
}

const MODULE_FILTERS = [
  'all',
  'announcements',
  'cms',
  'verifications',
  'competitions',
  'opportunities',
  'users',
  'moderation',
  'system',
];

export default function AuditLogsAdmin({ onStatusChange }) {
  const [logs, setLogs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [moduleFilter, setModuleFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [expandedId, setExpandedId] = useState(null);
  const [errorMsg, setErrorMsg] = useState('');

  // Quick manual entry form
  const [manualModule, setManualModule] = useState('system');
  const [manualAction, setManualAction] = useState('checkpoint');
  const [manualTarget, setManualTarget] = useState('');
  const [manualNote, setManualNote] = useState('');
  const [recording, setRecording] = useState(false);

  async function loadAuditLogs() {
    setLoading(true);
    setErrorMsg('');
    try {
      const rows = await fetchAdminAuditLogs(200, 0);
      setLogs(Array.isArray(rows) ? rows : []);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load audit logs from Supabase.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadAuditLogs();
  }, []);

  async function handleRecordCheckpoint(e) {
    e.preventDefault();
    setErrorMsg('');
    if (!manualTarget.trim() && !manualNote.trim()) {
      setErrorMsg('Enter a target label or audit note before recording.');
      return;
    }

    setRecording(true);
    try {
      await logAdminAudit({
        module: manualModule,
        action: manualAction.trim() || 'checkpoint',
        targetTitle: manualTarget.trim() || 'Manual Admin Checkpoint',
        details: { note: manualNote.trim(), recorded_via: 'audit_logs_ui' },
      });

      setManualTarget('');
      setManualNote('');
      await loadAuditLogs();
      if (typeof onStatusChange === 'function') {
        onStatusChange('Recorded audit log checkpoint');
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to record audit log entry.');
    } finally {
      setRecording(false);
    }
  }

  const filteredLogs = logs.filter((entry) => {
    // The real table stores the module in entity_type.
    const module = entry.entity_type || entry.module || 'system';
    const matchesMod = moduleFilter === 'all' || module === moduleFilter;
    const q = search.trim().toLowerCase();
    const detailsStr = entry.details ? JSON.stringify(entry.details) : '';
    const targetTitle = entry.details?.target_title || entry.entity_type || '';
    const matchesSearch =
      !q ||
      (entry.action || '').toLowerCase().includes(q) ||
      module.toLowerCase().includes(q) ||
      targetTitle.toLowerCase().includes(q) ||
      (entry.actor_email || '').toLowerCase().includes(q) ||
      detailsStr.toLowerCase().includes(q);

    return matchesMod && matchesSearch;
  });

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Filter & Search Bar */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <div className="flex items-center gap-2.5">
              <h2 className="text-base font-bold text-white">Administrative Audit Trail</h2>
              <span className="text-[11px] font-semibold px-2.5 py-0.5 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
                {filteredLogs.length} Entries
              </span>
            </div>
            <p className="text-xs text-slate-400 mt-1">
              Chronological record of role updates, verifications, CMS changes, broadcasts, and moderation actions.
            </p>
          </div>

          <button
            type="button"
            onClick={loadAuditLogs}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh Logs
          </button>
        </div>

        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-3">
          <div className="flex flex-wrap gap-1.5">
            {MODULE_FILTERS.map((mod) => (
              <button
                key={mod}
                type="button"
                onClick={() => setModuleFilter(mod)}
                className={`px-3 py-1.5 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                  moduleFilter === mod
                    ? 'bg-[#16C784] text-[#0B0E11]'
                    : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                }`}
              >
                {mod}
              </button>
            ))}
          </div>

          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search actor, action, target, or payload..."
            className="lg:w-72 rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />
        </div>
      </div>

      {/* Log Entries */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-3">
        {loading ? (
          <p className="text-xs text-slate-400 py-4">Loading audit logs...</p>
        ) : filteredLogs.length === 0 ? (
          <p className="text-xs text-slate-400 py-4">
            No audit log entries match your current filter. Record a checkpoint below or trigger an admin action.
          </p>
        ) : (
          filteredLogs.map((entry) => {
            const isExpanded = expandedId === entry.id;
            const formattedDate = entry.created_at
              ? new Date(entry.created_at).toLocaleString()
              : 'Just now';
            const module = entry.entity_type || entry.module || 'system';
            const targetTitle = entry.details?.target_title || entry.entity_type || 'System Event';
            const targetId = entry.entity_id || entry.target_id || '';

            return (
              <div
                key={entry.id}
                className="rounded-xl bg-[#0B0E11] border border-slate-800 p-4 space-y-2.5"
              >
                <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-2 min-w-0">
                    <span className="text-[10px] uppercase font-semibold px-2 py-0.5 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
                      {module}
                    </span>
                    <span className="text-[11px] font-mono font-semibold text-amber-300">
                      {entry.action || 'action'}
                    </span>
                    <span className="text-sm font-bold text-white truncate">
                      {targetTitle}
                    </span>
                  </div>

                  <div className="flex items-center gap-3 shrink-0">
                    <span className="text-[11px] text-slate-400">{formattedDate}</span>
                    <button
                      type="button"
                      onClick={() => setExpandedId(isExpanded ? null : entry.id)}
                      className="text-[11px] text-[#16C784] hover:underline cursor-pointer"
                    >
                      {isExpanded ? 'Hide JSON' : 'Inspect'}
                    </button>
                  </div>
                </div>

                <p className="text-xs text-slate-400">
                  Actor: <span className="text-slate-200">{entry.actor_email || entry.actor_display_name || 'System'}</span>
                  {targetId ? ` · Target ID: ${targetId}` : ''}
                </p>

                {isExpanded && (
                  <pre className="rounded-lg bg-[#11161C] border border-slate-800 p-3 text-[11px] text-slate-300 overflow-x-auto">
                    {JSON.stringify(entry.details ?? {}, null, 2)}
                  </pre>
                )}
              </div>
            );
          })
        )}
      </div>

      {/* Manual Audit Checkpoint Form */}
      <form
        onSubmit={handleRecordCheckpoint}
        className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4"
      >
        <div>
          <h3 className="text-sm font-bold text-white">Record Manual Audit Checkpoint</h3>
          <p className="text-xs text-slate-400">
            Log an operational note, release verification, or manual review event into <code className="text-slate-300">audit_logs</code>.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
          <select
            value={manualModule}
            onChange={(e) => setManualModule(e.target.value)}
            className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-2 text-xs text-white focus:border-[#16C784] focus:outline-none"
          >
            {MODULE_FILTERS.filter((m) => m !== 'all').map((m) => (
              <option key={m} value={m}>
                {m}
              </option>
            ))}
          </select>

          <input
            type="text"
            value={manualAction}
            onChange={(e) => setManualAction(e.target.value)}
            placeholder="Action (e.g., verified_release)"
            className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />

          <input
            type="text"
            value={manualTarget}
            onChange={(e) => setManualTarget(e.target.value)}
            placeholder="Target title or item"
            className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />

          <input
            type="text"
            value={manualNote}
            onChange={(e) => setManualNote(e.target.value)}
            placeholder="Audit note or reason..."
            className="rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />
        </div>

        <div className="flex justify-end">
          <button
            type="submit"
            disabled={recording}
            className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-5 py-2 text-xs transition cursor-pointer"
          >
            {recording ? 'Recording...' : 'Record Audit Entry'}
          </button>
        </div>
      </form>
    </div>
  );
}
