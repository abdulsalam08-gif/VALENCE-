import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';

const QUEUE_TABS = [
  { id: 'all', label: 'All Submissions' },
  { id: 'tutor', label: 'Tutors (AAT / ACA)' },
  { id: 'advertiser', label: 'Centres, Authors & Vendors' },
];

const STATUS_FILTERS = ['pending', 'approved', 'rejected', 'all'];

export default function VerificationQueuesAdmin({ onStatusChange }) {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [queueFilter, setQueueFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('pending');
  const [reviewNotes, setReviewNotes] = useState({});
  const [processingId, setProcessingId] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  async function loadVerifications() {
    setLoading(true);
    setErrorMsg('');
    try {
      const { data, error } = await supabase
        .from('verification_requests')
        .select('*')
        .order('created_at', { ascending: false });

      if (error) throw error;
      const list = Array.isArray(data) ? data : [];
      setItems(list);

      const initialNotes = {};
      list.forEach((row) => {
        initialNotes[row.id] = row.admin_note || '';
      });
      setReviewNotes(initialNotes);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load verification requests from Supabase.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadVerifications();
  }, []);

  async function handleDecision(item, nextStatus) {
    setErrorMsg('');
    setProcessingId(item.id);
    try {
      const note = String(reviewNotes[item.id] ?? '').trim();
      const { data: userRes } = await supabase.auth.getUser();
      const reviewerUid = userRes?.user?.id || null;

      // reviewed_by references profiles(id), so resolve the reviewer's profile id
      // (auth.uid() is the user id, not the profile id).
      let reviewerProfileId = null;
      if (reviewerUid) {
        const { data: profileRes } = await supabase
          .from('profiles')
          .select('id')
          .eq('user_id', reviewerUid)
          .limit(1);
        reviewerProfileId = profileRes?.data?.[0]?.id || null;
      }

      const { data, error } = await supabase
        .from('verification_requests')
        .update({
          status: nextStatus,
          admin_note: note,
          reviewed_by: reviewerProfileId,
          reviewed_at: new Date().toISOString(),
        })
        .eq('id', item.id)
        .select()
        .single();

      if (error) throw error;

      // The verified badge itself is flipped by the existing specialised flows:
      // tutors via tutor_profiles.verification_status (Tutor Verification tab) and
      // advertisers via advertisers.verification_status (Ad Verification tab).
      // This unified queue records the audit decision (status + note + reviewer).

      setItems((prev) => prev.map((row) => (row.id === item.id ? data : row)));
      if (typeof onStatusChange === 'function') {
        onStatusChange(
          `${nextStatus === 'approved' ? 'Approved' : 'Rejected'} ${item.applicant_name || 'submission'}`
        );
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to update verification status. Check RLS policies.');
    } finally {
      setProcessingId('');
    }
  }

  const filteredItems = items.filter((item) => {
    const matchesType =
      queueFilter === 'all' ||
      (queueFilter === 'tutor' && item.entity_type === 'tutor') ||
      (queueFilter === 'advertiser' &&
        ['physical_centre', 'textbook_author', 'book_vendor', 'advertiser'].includes(
          item.entity_type
        ));

    const matchesStatus = statusFilter === 'all' || item.status === statusFilter;
    return matchesType && matchesStatus;
  });

  const pendingCount = items.filter((i) => i.status === 'pending').length;

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Header & Filter Controls */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <div className="flex items-center gap-2.5">
              <h2 className="text-base font-bold text-white">Verification Operations Queue</h2>
              <span className="text-[11px] font-semibold px-2.5 py-0.5 rounded-full bg-amber-500/15 text-amber-300 border border-amber-500/30">
                {pendingCount} Pending
              </span>
            </div>
            <p className="text-xs text-slate-400 mt-1">
              Authenticate AAT/ACA tutor credentials &amp; 20-question assessment scores, or review physical centres, textbook authors, and vendors before going live.
            </p>
          </div>

          <button
            type="button"
            onClick={loadVerifications}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh Queue
          </button>
        </div>

        {/* Queue Type + Status Tabs */}
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pt-1">
          <div className="flex flex-wrap gap-1.5">
            {QUEUE_TABS.map((t) => (
              <button
                key={t.id}
                type="button"
                onClick={() => setQueueFilter(t.id)}
                className={`px-3 py-1.5 rounded-xl text-xs font-medium transition cursor-pointer ${
                  queueFilter === t.id
                    ? 'bg-[#16C784] text-[#0B0E11] font-semibold'
                    : 'bg-[#0B0E11] text-slate-300 border border-slate-800 hover:border-slate-600'
                }`}
              >
                {t.label}
              </button>
            ))}
          </div>

          <div className="flex flex-wrap gap-1.5">
            {STATUS_FILTERS.map((st) => (
              <button
                key={st}
                type="button"
                onClick={() => setStatusFilter(st)}
                className={`px-2.5 py-1 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                  statusFilter === st
                    ? 'bg-slate-200 text-[#0B0E11]'
                    : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                }`}
              >
                {st}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Queue Items */}
      <div className="space-y-3">
        {loading ? (
          <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 text-xs text-slate-400">
            Loading verification queue...
          </div>
        ) : filteredItems.length === 0 ? (
          <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-6 text-center space-y-1">
            <p className="text-sm font-semibold text-white">No submissions in this view</p>
            <p className="text-xs text-slate-400">
              Switch filters above or wait for new tutor / advertiser verification requests.
            </p>
          </div>
        ) : (
          filteredItems.map((item) => {
            const isTutor = item.entity_type === 'tutor';
            const isBusy = processingId === item.id;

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
                          item.status === 'approved'
                            ? 'bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30'
                            : item.status === 'rejected'
                            ? 'bg-rose-500/15 text-rose-300 border border-rose-500/30'
                            : 'bg-amber-500/15 text-amber-300 border border-amber-500/30'
                        }`}
                      >
                        {item.status}
                      </span>
                      <span className="text-[11px] font-semibold text-slate-300 uppercase">
                        {item.entity_type?.replace('_', ' ') || 'submission'}
                      </span>
                      {item.programme_scope && (
                        <span className="text-[11px] text-slate-400">
                          · {item.programme_scope}
                        </span>
                      )}
                    </div>

                    <h3 className="text-base font-bold text-white">
                      {item.applicant_name || 'Unnamed Applicant'}
                    </h3>
                    <p className="text-xs text-slate-400">
                      {item.applicant_email}
                      {item.location_or_venue ? ` · ${item.location_or_venue}` : ''}
                    </p>
                  </div>

                  {/* Credential / Assessment Summary Pills */}
                  <div className="flex flex-wrap items-center gap-2">
                    {isTutor ? (
                      <>
                        <span className="text-xs font-medium px-3 py-1 rounded-xl bg-[#0B0E11] border border-slate-700 text-slate-200">
                          Certs: {item.credentials_summary || 'AAT / ACA'}
                        </span>
                        {item.assessment_score !== null &&
                          item.assessment_score !== undefined && (
                            <span className="text-xs font-semibold px-3 py-1 rounded-xl bg-[#16C784]/10 border border-[#16C784]/30 text-[#16C784]">
                              Test: {item.assessment_score}/20
                            </span>
                          )}
                      </>
                    ) : (
                      <span className="text-xs font-medium px-3 py-1 rounded-xl bg-[#0B0E11] border border-slate-700 text-slate-200">
                        {item.isbn_or_reg_no
                          ? `Reg/ISBN: ${item.isbn_or_reg_no}`
                          : 'Anti-Piracy & Venue Check'}
                      </span>
                    )}
                  </div>
                </div>

                {item.evidence_notes && (
                  <div className="rounded-xl bg-[#0B0E11] border border-slate-800 p-3 text-xs text-slate-300 leading-relaxed">
                    {item.evidence_notes}
                  </div>
                )}

                {item.document_url && (
                  <div>
                    <a
                      href={item.document_url}
                      target="_blank"
                      rel="noreferrer"
                      className="text-xs font-medium text-[#16C784] hover:underline"
                    >
                      Open Submitted Certificate / Verification Document →
                    </a>
                  </div>
                )}

                {/* Reviewer Note + Approve / Reject Controls */}
                <div className="flex flex-col sm:flex-row gap-3 pt-2 border-t border-slate-800/80">
                  <input
                    type="text"
                    value={reviewNotes[item.id] ?? ''}
                    onChange={(e) =>
                      setReviewNotes((prev) => ({ ...prev, [item.id]: e.target.value }))
                    }
                    placeholder="Admin audit note (e.g., ICAN membership number verified / missing ACA cert)..."
                    className="flex-1 rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
                  />

                  <div className="flex gap-2 shrink-0">
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => handleDecision(item, 'approved')}
                      className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-4 py-2 text-xs transition cursor-pointer"
                    >
                      {isBusy ? 'Working...' : 'Approve & Verify'}
                    </button>
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => handleDecision(item, 'rejected')}
                      className="rounded-xl bg-rose-500/10 hover:bg-rose-500/20 disabled:opacity-60 border border-rose-500/30 text-rose-300 font-semibold px-4 py-2 text-xs transition cursor-pointer"
                    >
                      Reject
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
