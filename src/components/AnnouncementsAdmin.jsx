import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';

const AUDIENCES = [
  { id: 'all', label: 'All Members & Visitors' },
  { id: 'atswa', label: 'ATSWA Candidates' },
  { id: 'ican', label: 'ICAN Candidates' },
  { id: 'tutors', label: 'Verified Tutors' },
  { id: 'centres', label: 'Physical Centres & Vendors' },
];

export default function AnnouncementsAdmin({ onStatusChange }) {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [errorMsg, setErrorMsg] = useState('');

  // Form state
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [audience, setAudience] = useState('all');
  const [tag, setTag] = useState('Official Notice');
  const [pinned, setPinned] = useState(false);
  const [published, setPublished] = useState(true);

  async function loadAnnouncements() {
    setLoading(true);
    setErrorMsg('');
    try {
      const { data, error } = await supabase
        .from('announcements')
        .select('*')
        .order('pinned', { ascending: false })
        .order('created_at', { ascending: false });

      if (error) throw error;
      setItems(Array.isArray(data) ? data : []);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load announcements from Supabase.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadAnnouncements();
  }, []);

  async function handleCreate(e) {
    e.preventDefault();
    setErrorMsg('');

    if (!title.trim() || !body.trim()) {
      setErrorMsg('Please enter both a headline and announcement message.');
      return;
    }

    setSaving(true);
    try {
      const payload = {
        title: title.trim(),
        body: body.trim(),
        audience,
        tag: tag.trim() || 'Official Notice',
        pinned,
        published,
      };

      const { data, error } = await supabase
        .from('announcements')
        .insert([payload])
        .select()
        .single();

      if (error) throw error;

      setItems((prev) => [data, ...prev]);
      setTitle('');
      setBody('');
      setPinned(false);
      if (typeof onStatusChange === 'function') {
        onStatusChange(published ? 'Announcement published live' : 'Saved as draft');
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Could not save announcement. Check RLS policies.');
    } finally {
      setSaving(false);
    }
  }

  async function toggleField(item, field) {
    setErrorMsg('');
    const nextValue = !item[field];
    try {
      const { error } = await supabase
        .from('announcements')
        .update({ [field]: nextValue })
        .eq('id', item.id);

      if (error) throw error;

      setItems((prev) =>
        prev.map((row) => (row.id === item.id ? { ...row, [field]: nextValue } : row))
      );
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Updated ${field} for "${item.title}"`);
      }
    } catch (err) {
      setErrorMsg(err?.message || `Failed to update ${field}.`);
    }
  }

  async function handleDelete(item) {
    setErrorMsg('');
    try {
      const { error } = await supabase.from('announcements').delete().eq('id', item.id);
      if (error) throw error;

      setItems((prev) => prev.filter((row) => row.id !== item.id));
      if (typeof onStatusChange === 'function') {
        onStatusChange('Announcement deleted');
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to delete announcement.');
    }
  }

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Composer Card */}
      <form
        onSubmit={handleCreate}
        className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4"
      >
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-base font-bold text-white">Broadcast New Announcement</h2>
            <p className="text-xs text-slate-400">
              Published notices sync immediately to public feeds and member portals.
            </p>
          </div>
          <span className="text-[11px] font-semibold px-2.5 py-1 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
            Live Sync
          </span>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="md:col-span-2">
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Headline
            </label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="e.g., March 2027 ATSWA Diet Registration & Timetable Update"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Target Audience
            </label>
            <select
              value={audience}
              onChange={(e) => setAudience(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white focus:border-[#16C784] focus:outline-none"
            >
              {AUDIENCES.map((a) => (
                <option key={a.id} value={a.id}>
                  {a.label}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div>
          <label className="block text-xs font-medium text-slate-300 mb-1.5">
            Announcement Details
          </label>
          <textarea
            rows={3}
            required
            value={body}
            onChange={(e) => setBody(e.target.value)}
            placeholder="Write the full announcement message shown to students and members..."
            className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />
        </div>

        <div className="flex flex-wrap items-center justify-between gap-4 pt-1">
          <div className="flex flex-wrap items-center gap-4">
            <input
              type="text"
              value={tag}
              onChange={(e) => setTag(e.target.value)}
              placeholder="Badge label"
              className="w-40 rounded-xl bg-[#0B0E11] border border-slate-700 px-3 py-1.5 text-xs text-white focus:border-[#16C784] focus:outline-none"
            />

            <label className="inline-flex items-center gap-2 text-xs text-slate-300 cursor-pointer">
              <input
                type="checkbox"
                checked={pinned}
                onChange={(e) => setPinned(e.target.checked)}
                className="accent-[#16C784]"
              />
              Pin to top
            </label>

            <label className="inline-flex items-center gap-2 text-xs text-slate-300 cursor-pointer">
              <input
                type="checkbox"
                checked={published}
                onChange={(e) => setPublished(e.target.checked)}
                className="accent-[#16C784]"
              />
              Publish immediately
            </label>
          </div>

          <button
            type="submit"
            disabled={saving}
            className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-5 py-2.5 text-xs transition cursor-pointer"
          >
            {saving ? 'Saving...' : published ? 'Publish Announcement' : 'Save Draft'}
          </button>
        </div>
      </form>

      {/* Existing Announcements List */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex items-center justify-between">
          <h3 className="text-sm font-bold text-white">
            All Announcements ({items.length})
          </h3>
          <button
            type="button"
            onClick={loadAnnouncements}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh
          </button>
        </div>

        {loading ? (
          <p className="text-xs text-slate-400 py-4">Loading announcements...</p>
        ) : items.length === 0 ? (
          <p className="text-xs text-slate-400 py-4">
            No announcements yet. Use the form above to publish your first notice.
          </p>
        ) : (
          <div className="space-y-3">
            {items.map((item) => (
              <div
                key={item.id}
                className="rounded-xl bg-[#0B0E11] border border-slate-800 p-4 flex flex-col sm:flex-row sm:items-start justify-between gap-4"
              >
                <div className="space-y-1.5 min-w-0">
                  <div className="flex flex-wrap items-center gap-2">
                    <span
                      className={`text-[10px] font-semibold px-2 py-0.5 rounded-full ${
                        item.published
                          ? 'bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30'
                          : 'bg-slate-800 text-slate-400'
                      }`}
                    >
                      {item.published ? 'LIVE' : 'DRAFT'}
                    </span>
                    {item.pinned && (
                      <span className="text-[10px] font-semibold px-2 py-0.5 rounded-full bg-amber-500/15 text-amber-300 border border-amber-500/30">
                        PINNED
                      </span>
                    )}
                    <span className="text-[11px] text-slate-400">
                      {item.tag || 'Notice'} · {item.audience || 'all'}
                    </span>
                  </div>
                  <h4 className="text-sm font-bold text-white">{item.title}</h4>
                  <p className="text-xs text-slate-400 leading-relaxed">{item.body}</p>
                </div>

                <div className="flex sm:flex-col gap-2 shrink-0">
                  <button
                    type="button"
                    onClick={() => toggleField(item, 'published')}
                    className="rounded-lg border border-slate-700 hover:border-[#16C784] px-3 py-1.5 text-[11px] font-medium text-slate-200 cursor-pointer"
                  >
                    {item.published ? 'Unpublish' : 'Publish'}
                  </button>
                  <button
                    type="button"
                    onClick={() => toggleField(item, 'pinned')}
                    className="rounded-lg border border-slate-700 hover:border-amber-400 px-3 py-1.5 text-[11px] font-medium text-slate-200 cursor-pointer"
                  >
                    {item.pinned ? 'Unpin' : 'Pin'}
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDelete(item)}
                    className="rounded-lg bg-rose-500/10 hover:bg-rose-500/20 border border-rose-500/30 px-3 py-1.5 text-[11px] font-medium text-rose-300 cursor-pointer"
                  >
                    Delete
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
