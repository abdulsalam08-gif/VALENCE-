import React, { useEffect, useState } from 'react';
import { fetchAllPlatformSettings, savePlatformSetting } from '../lib/adminRbac';

const DEFAULT_SETTINGS = [
  {
    key: 'tuition_unlock_fee_ngn',
    label: 'Tuition Unlock & Cost Implication Fee (NGN)',
    category: 'pricing',
    value: '3000',
    description: 'One-time fee required to unlock full tuition schedules and cost breakdowns.',
  },
  {
    key: 'atswa_diet_status',
    label: 'ATSWA Diet Banner Status',
    category: 'platform',
    value: 'Registration Open · 2-Day Diet (Tue & Wed)',
    description: 'Shown on ATSWA programme headers and student portal diet cards.',
  },
  {
    key: 'ican_diet_status',
    label: 'ICAN Diet Banner Status',
    category: 'platform',
    value: 'Registration Open · 3-Day Diet (Tue–Thu)',
    description: 'Shown on ICAN programme headers and student portal diet cards.',
  },
  {
    key: 'result_countdown_notice',
    label: 'Top Ticker Result Countdown Notice',
    category: 'cms',
    value: 'Automatic 30-day post-exam result countdowns are maintained live by the VALENCE platform.',
    description: 'Displayed in the global top announcement ticker.',
  },
  {
    key: 'store_active_programmes',
    label: 'Active Store Programmes',
    category: 'cms',
    value: 'ATSWA, ICAN',
    description: 'Programmes enabled for direct past-question and material sales.',
  },
];

/** Coerce a stored jsonb setting_value into a display-friendly string. */
function coerceValue(v) {
  if (v === null || v === undefined) return '';
  if (typeof v === 'string') return v;
  if (typeof v === 'number' || typeof v === 'boolean') return String(v);
  return JSON.stringify(v);
}

/** Build the default label/category for a key not present in DEFAULT_SETTINGS. */
function describeKey(key) {
  const def = DEFAULT_SETTINGS.find((d) => d.key === key);
  return {
    label: def?.label || key,
    category: def?.category || 'cms',
    description: def?.description || '',
  };
}

export default function PlatformPricingAdmin({ onStatusChange }) {
  const [rows, setRows] = useState([]);
  const [draftValues, setDraftValues] = useState({});
  const [loading, setLoading] = useState(true);
  const [savingKey, setSavingKey] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  // New setting form
  const [newKey, setNewKey] = useState('');
  const [newLabel, setNewLabel] = useState('');
  const [newCategory, setNewCategory] = useState('pricing');
  const [newValue, setNewValue] = useState('');
  const [newDesc, setNewDesc] = useState('');

  async function loadSettings() {
    setLoading(true);
    setErrorMsg('');
    try {
      const data = await fetchAllPlatformSettings();
      const list = Array.isArray(data) ? data : [];

      if (list.length === 0) {
        setRows(DEFAULT_SETTINGS);
        const initialDrafts = {};
        DEFAULT_SETTINGS.forEach((item) => {
          initialDrafts[item.key] = item.value ?? '';
        });
        setDraftValues(initialDrafts);
        return;
      }

      const mapped = list.map((row) => {
        const { label, category, description } = describeKey(row.setting_key);
        return {
          key: row.setting_key,
          label,
          category,
          value: coerceValue(row.setting_value),
          description: row.description || description,
          updated_at: row.updated_at,
        };
      });
      setRows(mapped);

      const initialDrafts = {};
      mapped.forEach((item) => {
        initialDrafts[item.key] = item.value ?? '';
      });
      setDraftValues(initialDrafts);
    } catch (err) {
      setErrorMsg(err?.message || 'Failed to load platform settings from Supabase.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadSettings();
  }, []);

  async function handleSaveSetting(item) {
    setErrorMsg('');
    setSavingKey(item.key);
    try {
      const updatedValue = String(draftValues[item.key] ?? '').trim();
      await savePlatformSetting(item.key, updatedValue, item.description || null);

      setRows((prev) =>
        prev.some((r) => r.key === item.key)
          ? prev.map((r) => (r.key === item.key ? { ...r, value: updatedValue } : r))
          : [...prev, { ...item, value: updatedValue }]
      );
      if (typeof onStatusChange === 'function') {
        onStatusChange(`Saved "${item.label}" live`);
      }
    } catch (err) {
      setErrorMsg(err?.message || `Failed to save "${item.key}". Check RLS policies.`);
    } finally {
      setSavingKey('');
    }
  }

  async function handleAddSetting(e) {
    e.preventDefault();
    setErrorMsg('');
    const cleanKey = newKey
      .trim()
      .toLowerCase()
      .replace(/[^a-z0-9_]+/g, '_');

    if (!cleanKey || !newLabel.trim()) {
      setErrorMsg('Provide both a setting key and display label.');
      return;
    }

    setSavingKey('__new__');
    try {
      const value = newValue.trim();
      await savePlatformSetting(cleanKey, value, newDesc.trim() || null);

      const added = {
        key: cleanKey,
        label: newLabel.trim(),
        category: newCategory,
        value,
        description: newDesc.trim(),
        updated_at: new Date().toISOString(),
      };
      setRows((prev) => [...prev.filter((r) => r.key !== cleanKey), added]);
      setDraftValues((prev) => ({ ...prev, [cleanKey]: value }));
      setNewKey('');
      setNewLabel('');
      setNewValue('');
      setNewDesc('');

      if (typeof onStatusChange === 'function') {
        onStatusChange(`Added setting "${added.label}"`);
      }
    } catch (err) {
      setErrorMsg(err?.message || 'Could not add new setting.');
    } finally {
      setSavingKey('');
    }
  }

  return (
    <div className="space-y-6">
      {errorMsg && (
        <div className="rounded-xl border border-rose-500/40 bg-rose-500/10 px-4 py-3 text-xs text-rose-300">
          {errorMsg}
        </div>
      )}

      {/* Live Settings Editor */}
      <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-base font-bold text-white">Platform &amp; Pricing Controls</h2>
            <p className="text-xs text-slate-400">
              Update fees, diet banners, and CMS copy stored in Supabase <code className="text-slate-300">platform_settings</code>.
            </p>
          </div>
          <button
            type="button"
            onClick={loadSettings}
            className="text-xs text-[#16C784] hover:underline cursor-pointer"
          >
            Refresh
          </button>
        </div>

        {loading ? (
          <p className="text-xs text-slate-400 py-4">Loading platform &amp; pricing settings...</p>
        ) : (
          <div className="space-y-3">
            {rows.map((item) => {
              const currentVal = draftValues[item.key] ?? '';
              const isDirty = currentVal !== (item.value ?? '');
              const isSaving = savingKey === item.key;

              return (
                <div
                  key={item.key}
                  className="rounded-xl bg-[#0B0E11] border border-slate-800 p-4 space-y-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <div className="flex items-center gap-2">
                        <span className="text-sm font-bold text-white">{item.label}</span>
                        <span className="text-[10px] uppercase font-semibold px-2 py-0.5 rounded-full bg-[#16C784]/15 text-[#16C784] border border-[#16C784]/30">
                          {item.category || 'cms'}
                        </span>
                      </div>
                      <p className="text-[11px] font-mono text-slate-500 mt-0.5">{item.key}</p>
                    </div>

                    <button
                      type="button"
                      disabled={isSaving}
                      onClick={() => handleSaveSetting(item)}
                      className={`rounded-xl px-4 py-2 text-xs font-semibold transition cursor-pointer ${
                        isDirty
                          ? 'bg-[#16C784] hover:bg-[#13b074] text-[#0B0E11]'
                          : 'bg-slate-800 hover:bg-slate-700 text-slate-200'
                      }`}
                    >
                      {isSaving ? 'Saving...' : isDirty ? 'Save Live' : 'Sync'}
                    </button>
                  </div>

                  {item.description && (
                    <p className="text-xs text-slate-400">{item.description}</p>
                  )}

                  <input
                    type="text"
                    value={currentVal}
                    onChange={(e) =>
                      setDraftValues((prev) => ({ ...prev, [item.key]: e.target.value }))
                    }
                    className="w-full rounded-xl bg-[#11161C] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
                  />
                </div>
              );
            })}
          </div>
        )}
      </div>

      {/* Add New Key/Value Setting */}
      <form
        onSubmit={handleAddSetting}
        className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4"
      >
        <div>
          <h3 className="text-sm font-bold text-white">Add Custom CMS / Pricing Key</h3>
          <p className="text-xs text-slate-400">
            Create new pricing parameters or frontend copy blocks without redeploying.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">Config Key</label>
            <input
              type="text"
              required
              value={newKey}
              onChange={(e) => setNewKey(e.target.value)}
              placeholder="e.g., past_question_pack_price"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">Display Label</label>
            <input
              type="text"
              required
              value={newLabel}
              onChange={(e) => setNewLabel(e.target.value)}
              placeholder="e.g., Past Question Pack Price (NGN)"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">Category</label>
            <select
              value={newCategory}
              onChange={(e) => setNewCategory(e.target.value)}
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white focus:border-[#16C784] focus:outline-none"
            >
              <option value="pricing">Pricing</option>
              <option value="cms">CMS Copy</option>
              <option value="platform">Platform Config</option>
            </select>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">Value</label>
            <input
              type="text"
              required
              value={newValue}
              onChange={(e) => setNewValue(e.target.value)}
              placeholder="e.g., 1500"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-slate-300 mb-1.5">
              Helper Description (Optional)
            </label>
            <input
              type="text"
              value={newDesc}
              onChange={(e) => setNewDesc(e.target.value)}
              placeholder="Where this value appears on the frontend"
              className="w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>
        </div>

        <div className="flex justify-end">
          <button
            type="submit"
            disabled={savingKey === '__new__'}
            className="rounded-xl bg-[#16C784] hover:bg-[#13b074] disabled:opacity-60 text-[#0B0E11] font-semibold px-5 py-2.5 text-xs transition cursor-pointer"
          >
            {savingKey === '__new__' ? 'Saving...' : 'Add & Publish Setting'}
          </button>
        </div>
      </form>
    </div>
  );
}
