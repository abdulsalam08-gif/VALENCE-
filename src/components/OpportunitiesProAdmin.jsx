import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import {
  fetchAllOpportunities,
  manageOpportunity,
} from '../lib/opportunities';

// Existing opportunities.category vocabulary (matches live rows).
const LISTING_TYPES = [
  { id: 'Internships', label: 'Internship / Graduate Trainee' },
  { id: 'Scholarships', label: 'Scholarship / Exam Grant' },
  { id: 'Graduate Opportunities', label: 'Accounting / Audit Role' },
];

const AUDIENCE_TRACKS = [
  'All Candidates',
  'ATSWA Students',
  'ICAN Foundation & Skills',
  'ICAN Professional & ACA',
];

export default function OpportunitiesProAdmin({ onStatusChange }) {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [busyId, setBusyId] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  // Form state (mapped to existing opportunities columns)
  const [title, setTitle] = useState('');
  const [organization, setOrganization] = useState('');
  const [listingType, setListingType] = useState('Internships');
  const [audienceTrack, setAudienceTrack] = useState('All Candidates');
  const [location, setLocation] = useState('Lagos / Hybrid');
  const [applyUrl, setApplyUrl] = useState('');
  const [deadline, setDeadline] = useState('');
  const [summary, setSummary] = useState('');
  const [isActive, setIsActive] = useState(true);

  // NOTE: the opportunities table has no admin SELECT policy (only a public
  // SELECT for published rows), so direct table queries would be denied even
  // for admins. List + create + status changes go through the SECURITY DEFINER
  // RPCs (fetch_all_opportunities / manage_opportunity), matching the existing
  // OpportunitiesAdminPage data layer. Delete uses the admin DELETE policy.
  async function loadOpportunities() {
    setLoading(true);
    setErrorMsg('');
    try {
      const rows = await fetchAllOpportunities(100, 0);
      setItems(Array.isArray(rows) ? rows : []);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load opportunities.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadOpportunities();
  }, []);

  async function handleCreate(e) {
    e.preventDefault();
    setErrorMsg('');

    if (!title.trim() || !organization.trim()) {
      setErrorMsg('Please enter both a role/opportunity title and organization name.');
      return;
    }

    setSaving(true);
    try {
      const payload = {
        // RPC params -> existing opportunities columns:
        // title, organisation, category, eligibility, location,
        // application_link, deadline, description, status
        p_title: title.trim(),
        p_organisation: organization.trim(),
        p_category: listingType,
        p_eligibility: audienceTrack,
        p_location: location.trim() || 'Remote / Nigeria',
        p_application_link: applyUrl.trim(),
        p_deadline: deadline ? new Date(deadline).toISOString() : null,
        p_description: summary.trim(),
        p_status: isActive ? 'published' : 'draft',
      };

      const result = await manageOpportunity(payload);
      if (result?.opportunity_id) {
        await loadOpportunities();
        setTitle('');
        setOrganization('');
        setApplyUrl('');
        setSummary('');
        setIsActive(true);
        if (typeof onStatusChange === 'function') {
          onStatusChange(`Published "${payload.p_title}" (${payload.p_category})`);
        }
      } else {
        setErrorMsg('Opportunity was created but the server did not return an id.');
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Could not save opportunity.');
    } finally {
      setSaving(false);
    }
  }

  async function toggleActive(item) {
    setErrorMsg('');
    setBusyId(item.id);
    const nextStatus = item.status === 'published' ? 'draft' : 'published';
    try {
      await manageOpportunity({
        p_opportunity_id: item.id,
        p_status: nextStatus,
      });
      setItems((prev) =>
        prev.map((row) => (row.id === item.id ? { ...row, status: nextStatus } : row))
      );
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Updated status for "${item.title}" to ${nextStatus}`);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to update status.');
    } finally {
      setBusyId('');
    }
  }

  async function handleDelete(item) {
    setErrorMsg('');
    setBusyId(item.id);
    try {
      // Admin DELETE policy exists on the table, so this works for admins.
      const { error } = await supabase.from('opportunities').delete().eq('id', item.id);
      if (error) throw error;

      setItems((prev) => prev.filter((row) => row.id !== item.id));
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Removed "${item.title}"`);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to delete listing.');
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

      {/* Create Opportunity / PRO Listing Card */}
      <form
        onSubmit={handleCreate}
        className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4"
      >
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-base font-bold text-white">Publish Opportunity or PRO Campaign</h2>
            <p className="text-xs text-slate-400">
              Curate internships, audit placements, exam grants, and verified PRO partner listings.
            </p>
          </div>
          <span className="text-[11px] font-semibold px-2.5 py-1 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
            Opportunities &amp; PRO
          </span>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="md:col-span-2">
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Role / Opportunity Headline
            </label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="e.g., Audit & Assurance Graduate Trainee (2027 Intake)"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Organization / Sponsor
            </label>
            <input
              type="text"
              required
              value={organization}
              onChange={(e) => setOrganization(e.target.value)}
              placeholder="e.g., KPMG Nigeria / Partner Firm"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Listing Type
            </label>
            <select
              value={listingType}
              onChange={(e) => setListingType(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            >
              {LISTING_TYPES.map((t) => (
                <option key={t.id} value={t.id}>
                  {t.label}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Target Track
            </label>
            <select
              value={audienceTrack}
              onChange={(e) => setAudienceTrack(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            >
              {AUDIENCE_TRACKS.map((track) => (
                <option key={track} value={track}>
                  {track}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Location / Mode
            </label>
            <input
              type="text"
              value={location}
              onChange={(e) => setLocation(e.target.value)}
              placeholder="e.g., Lagos / Hybrid"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Application Deadline
            </label>
            <input
              type="date"
              value={deadline}
              onChange={(e) => setDeadline(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            />
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Application / Partner Link
            </label>
            <input
              type="url"
              value={applyUrl}
              onChange={(e) => setApplyUrl(e.target.value)}
              placeholder="https://..."
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Eligibility &amp; Summary
            </label>
            <input
              type="text"
              value={summary}
              onChange={(e) => setSummary(e.target.value)}
              placeholder="Key requirements, stipend/grant info, or PRO campaign note..."
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-4 pt-1">
          <div className="flex flex-wrap items-center gap-4">
            <label className="inline-flex items-center gap-2 text-xs text-slate-300 cursor-pointer">
              <input
                type="checkbox"
                checked={isActive}
                onChange={(e) => setIsActive(e.target.checked)}
                className="accent-[#16C784]"
              />
              Publish active immediately
            </label>
          </div>

          <button
            type="submit"
            disabled={saving}
            className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-5 py-2.5 text-xs transition cursor-pointer"
          >
            {saving ? 'Saving...' : 'Publish Listing'}
          </button>
        </div>
      </form>

      {/* Active Listings */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex items-center justify-between">
          <h3 className="text-sm font-bold text-white">
            Opportunities &amp; PRO Directory ({items.length})
          </h3>
          <button
            type="button"
            onClick={loadOpportunities}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh
          </button>
        </div>

        {loading ? (
          <p className="text-xs text-slate-400 py-4">Loading opportunities...</p>
        ) : items.length === 0 ? (
          <p className="text-xs text-slate-400 py-4">
            No opportunities published yet. Add your first listing above.
          </p>
        ) : (
          <div className="space-y-3">
            {items.map((item) => {
              const isBusy = busyId === item.id;
              return (
                <div
                  key={item.id}
                  className="rounded-xl bg-[#0B0E11] border border-slate-800 p-4 flex flex-col lg:flex-row lg:items-center justify-between gap-4"
                >
                  <div className="space-y-1.5 min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span
                        className={`text-[10px] uppercase font-semibold px-2.5 py-0.5 rounded-full ${
                          item.status === 'published'
                            ? 'bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30'
                            : 'bg-slate-800 text-slate-400'
                        }`}
                      >
                        {item.status === 'published' ? 'ACTIVE' : 'DRAFT'}
                      </span>
                      <span className="text-[11px] font-medium text-slate-300 uppercase">
                        {item.category || 'opportunity'}
                      </span>
                      {item.eligibility && (
                        <span className="text-[11px] text-slate-400">· {item.eligibility}</span>
                      )}
                    </div>

                    <h4 className="text-sm font-bold text-white">
                      {item.title}{' '}
                      <span className="font-normal text-slate-400">— {item.organisation}</span>
                    </h4>

                    <p className="text-xs text-slate-400">
                      {item.location || 'Nigeria'}
                      {item.deadline ? ` · Closes ${fmtDate(item.deadline)}` : ''}
                      {item.description ? ` · ${item.description}` : ''}
                    </p>
                  </div>

                  <div className="flex flex-wrap items-center gap-2 shrink-0">
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => toggleActive(item)}
                      className="rounded-lg border border-slate-700 hover:border-[#16C784] px-3 py-1.5 text-[11px] font-medium text-slate-200 cursor-pointer"
                    >
                      {item.status === 'published' ? 'Hide' : 'Activate'}
                    </button>
                    <button
                      type="button"
                      disabled={isBusy}
                      onClick={() => handleDelete(item)}
                      className="rounded-lg bg-rose-500/10 hover:bg-rose-500/20 border border-rose-500/30 px-3 py-1.5 text-[11px] font-medium text-rose-300 cursor-pointer"
                    >
                      Delete
                    </button>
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
