import React, { useState } from 'react';
import {
  X,
  Calendar,
  FileQuestion,
  Video,
  CheckCircle2,
  Play,
  Star,
  ShieldCheck,
  Clock,
} from 'lucide-react';
import Badge from './ui/Badge';

/** A representative sample past-question snippet (accounting). */
const SAMPLE_QUESTION = {
  code: 'BAPS',
  q: 'Which of the following is the primary purpose of a bank reconciliation statement?',
  options: [
    'To explain and reconcile differences between the cash book and bank statement balances',
    'To prepare the profit and loss account for the period',
    'To record all credit sales made on credit',
    'To correct arithmetic errors in the general ledger',
  ],
  answer: 0,
  explanation:
    'A bank reconciliation statement reconciles the cash book balance with the bank statement balance, identifying uncleared cheques, deposits in transit and bank charges — ensuring the completeness and accuracy of cash records.',
};

/** A representative verified-tutor intro (credential badges surfaced Tuteria-style). */
const SAMPLE_TUTOR = {
  name: 'A. Ogunleye',
  initials: 'AO',
  tier: 'Verified VALENCE Faculty',
  credentials: ['AAT Certified', 'ACA Certified', 'Passed VALENCE 20-Question Assessment'],
  bio: 'Manually verified ATSWA & ICAN tutor teaching live in-app classes. Uploaded AAT and ACA certificates to private storage and cleared VALENCE\u2019s timed 20-question, 45-minute qualifying assessment before teaching.',
  courses: ['BAPS', 'MA', 'CBL'],
};

const TABS = [
  { id: 'timetable', label: 'Sample Timetable', icon: Calendar },
  { id: 'question', label: 'Past-Question Snippet', icon: FileQuestion },
  { id: 'tutor', label: 'Tutor Intro', icon: Video },
];

/**
 * Syllabus "Taster" Preview Drawer (ICAN E-Learning / Becker style).
 * Lets prospective students inspect a sample timetable, a past-question
 * snippet and a tutor intro BEFORE paying the ₦3,000 tuition unlock fee.
 */
export default function TasterDrawer({ open, onClose, programme, level, session }) {
  const [tab, setTab] = useState('timetable');

  if (!open || !level) return null;

  const courses = level.courses || [];
  const isAtswa = programme === 'ATSWA';
  const days = isAtswa ? 2 : 3;

  // Build a sample diet timetable by distributing the level's papers across days.
  const dayAssignments = Array.from({ length: days }, (_, d) =>
    courses.filter((_, i) => i % days === d)
  );
  const examWindow = session?.examWindow || (isAtswa ? '2-Day Diet (Tue & Wed)' : '3-Day Diet (Tue–Thu)');
  const sampleCode = courses[0]?.code || SAMPLE_QUESTION.code;

  return (
    <div
      className="fixed inset-0 z-50 flex items-end sm:items-center justify-center p-0 sm:p-4"
      role="dialog"
      aria-modal="true"
      aria-label={`Taster preview for ${level.name}`}
    >
      {/* Backdrop */}
      <div
        className="absolute inset-0 bg-black/70 backdrop-blur-sm animate-fade-up"
        onClick={onClose}
      />

      {/* Drawer panel */}
      <div className="relative w-full sm:max-w-2xl max-h-[92vh] overflow-y-auto rounded-t-3xl sm:rounded-3xl bg-[#11161C] border border-white/[0.12] shadow-2xl animate-fade-up">
        {/* Header */}
        <div className="sticky top-0 z-10 bg-[#11161C]/95 backdrop-blur border-b border-white/[0.1] px-6 py-4">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <span
                  className="inline-flex items-center rounded-md px-2 py-0.5 text-[10.5px] font-display font-bold text-[#06130D]"
                  style={{ backgroundColor: isAtswa ? '#16C784' : '#3B82F6' }}
                >
                  {programme}
                </span>
                <Badge variant="green">Free Taster Preview</Badge>
              </div>
              <h2 className="mt-1.5 font-display text-lg font-bold text-white truncate">
                {level.name}
              </h2>
              <p className="text-[11px] text-[#9AA4B2]">
                Preview before you unlock tuition · {examWindow}
              </p>
            </div>
            <button
              type="button"
              onClick={onClose}
              aria-label="Close taster preview"
              className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-[#9AA4B2] hover:bg-white/[0.06] hover:text-white transition-colors"
            >
              <X className="h-4 w-4" />
            </button>
          </div>

          {/* Tabs */}
          <div className="mt-4 flex gap-1.5 rounded-xl bg-[#0B0E11] p-1 border border-white/[0.07]">
            {TABS.map((t) => {
              const active = tab === t.id;
              return (
                <button
                  key={t.id}
                  type="button"
                  onClick={() => setTab(t.id)}
                  className={`flex-1 inline-flex items-center justify-center gap-1.5 rounded-lg px-3 py-2 text-xs font-semibold transition-all ${
                    active
                      ? 'bg-[#16C784] text-[#06130D] shadow-glow-sm'
                      : 'text-[#9AA4B2] hover:text-white'
                  }`}
                >
                  <t.icon className="h-3.5 w-3.5" />
                  {t.label}
                </button>
              );
            })}
          </div>
        </div>

        {/* Body */}
        <div className="p-6 space-y-5">
          {/* TAB 1: Sample Timetable */}
          {tab === 'timetable' && (
            <div className="space-y-4 animate-fade-up">
              <div>
                <h3 className="font-display text-base font-bold text-white">
                  Sample Exam Diet Timetable
                </h3>
                <p className="text-xs text-[#9AA4B2] mt-1">
                  A representative layout of how this level&apos;s papers are scheduled across the
                  official exam days.
                </p>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {dayAssignments.map((papers, d) => (
                  <div
                    key={d}
                    className="rounded-xl border border-white/[0.08] bg-white/[0.02] p-4 space-y-2.5"
                  >
                    <div className="flex items-center gap-2">
                      <Calendar className="h-4 w-4 text-[#16C784]" />
                      <h4 className="text-sm font-bold text-white">
                        Day {d + 1}
                        <span className="ml-auto text-[11px] font-normal text-[#9AA4B2]">
                          {isAtswa ? 'Tuesday' : d === 2 ? 'Thursday' : ['Tuesday', 'Wednesday', 'Thursday'][d]}
                        </span>
                      </h4>
                    </div>
                    {papers.length === 0 ? (
                      <p className="text-xs text-[#667085]">No papers scheduled</p>
                    ) : (
                      <ul className="space-y-1.5">
                        {papers.map((c, i) => (
                          <li
                            key={c.id}
                            className="flex items-center justify-between rounded-lg bg-[#0B0E11] border border-white/[0.06] px-3 py-2 text-xs"
                          >
                            <span className="text-[#D5DBE3]">
                              {String(i + 1).padStart(2, '0')}. {c.title}
                            </span>
                            <span className="font-display font-bold text-[#16C784]">{c.code}</span>
                          </li>
                        ))}
                      </ul>
                    )}
                  </div>
                ))}
              </div>

              <div className="rounded-xl bg-[#16C784]/[0.06] border border-[#16C784]/20 p-3.5 flex items-start gap-2.5 text-xs text-[#9AA4B2]">
                <Clock className="h-4 w-4 text-[#16C784] shrink-0 mt-0.5" />
                <p>
                  This is a sample timetable for guidance. The official diet, paper order and exam
                  windows are published and updated by the examination authority on the programmes
                  page.
                </p>
              </div>
            </div>
          )}

          {/* TAB 2: Past-Question Snippet */}
          {tab === 'question' && (
            <div className="space-y-4 animate-fade-up">
              <div>
                <h3 className="font-display text-base font-bold text-white">
                  Past-Question Snippet
                </h3>
                <p className="text-xs text-[#9AA4B2] mt-1">
                  A taste of the past-question format used in VALENCE study packs. Full packs are
                  available in the store.
                </p>
              </div>

              <div className="rounded-xl border border-white/[0.08] bg-white/[0.02] p-5 space-y-4">
                <div className="flex items-center gap-2">
                  <span className="inline-flex items-center rounded-md bg-[#16C784]/15 px-2 py-0.5 text-[10.5px] font-display font-bold text-[#16C784]">
                    {sampleCode} · Past Question
                  </span>
                  <span className="inline-flex items-center gap-1 text-[11px] text-[#9AA4B2]">
                    <Star className="h-3 w-3 fill-[#F5A623] text-[#F5A623]" /> Sample
                  </span>
                </div>

                <p className="text-sm font-medium text-white leading-relaxed">
                  {SAMPLE_QUESTION.q}
                </p>

                <div className="space-y-2">
                  {SAMPLE_QUESTION.options.map((opt, idx) => {
                    const correct = idx === SAMPLE_QUESTION.answer;
                    return (
                      <div
                        key={idx}
                        className={`flex items-start gap-2.5 rounded-lg border px-3.5 py-2.5 text-xs ${
                          correct
                            ? 'border-[#16C784]/45 bg-[#16C784]/[0.08]'
                            : 'border-white/[0.07] bg-[#0B0E11]'
                        }`}
                      >
                        <span
                          className={`inline-flex h-5 w-5 shrink-0 items-center justify-center rounded-md text-[10px] font-bold ${
                            correct ? 'bg-[#16C784] text-[#06130D]' : 'bg-white/[0.06] text-[#9AA4B2]'
                          }`}
                        >
                          {String.fromCharCode(65 + idx)}
                        </span>
                        <span className={correct ? 'text-[#D5DBE3] font-semibold' : 'text-[#9AA4B2]'}>
                          {opt}
                        </span>
                        {correct && <CheckCircle2 className="h-4 w-4 text-[#16C784] ml-auto shrink-0" />}
                      </div>
                    );
                  })}
                </div>

                <div className="rounded-lg bg-[#0B0E11] border border-[#16C784]/25 p-3 space-y-1.5">
                  <p className="text-[10.5px] font-bold uppercase tracking-wider text-[#16C784]">
                    Explanation
                  </p>
                  <p className="text-xs text-[#9AA4B2] leading-relaxed">{SAMPLE_QUESTION.explanation}</p>
                </div>
              </div>

              <p className="text-[11px] text-[#667085]">
                Full past-question packs for every paper are available in the VALENCE store.
              </p>
            </div>
          )}

          {/* TAB 3: Tutor Intro */}
          {tab === 'tutor' && (
            <div className="space-y-4 animate-fade-up">
              <div>
                <h3 className="font-display text-base font-bold text-white">Tutor Intro</h3>
                <p className="text-xs text-[#9AA4B2] mt-1">
                  Meet a VALENCE-verified tutor who would teach this level live in-app.
                </p>
              </div>

              {/* Video placeholder */}
              <div className="relative h-40 rounded-xl bg-gradient-to-br from-[#16C784]/20 to-[#0B0E11] border border-white/[0.08] overflow-hidden">
                <div
                  aria-hidden="true"
                  className="absolute -top-8 right-6 h-28 w-28 rounded-full blur-2xl bg-[#16C784]/30"
                />
                <button
                  type="button"
                  className="absolute inset-0 flex flex-col items-center justify-center gap-2"
                  aria-label="Tutor intro video"
                >
                  <span className="inline-flex h-14 w-14 items-center justify-center rounded-full bg-[#16C784]/90 text-[#06130D]">
                    <Play className="h-6 w-6 fill-current" />
                  </span>
                  <span className="text-xs font-semibold text-white">Tutor intro video</span>
                </button>
              </div>

              {/* Tutor card */}
              <div className="rounded-xl border border-white/[0.08] bg-white/[0.02] p-5 space-y-3">
                <div className="flex items-center gap-3">
                  <div className="h-11 w-11 rounded-2xl bg-[#16C784]/15 border border-[#16C784]/30 flex items-center justify-center font-display text-sm font-bold text-[#16C784]">
                    {SAMPLE_TUTOR.initials}
                  </div>
                  <div className="min-w-0">
                    <p className="text-sm font-bold text-white truncate">{SAMPLE_TUTOR.name}</p>
                    <p className="text-[11px] text-[#16C784]">{SAMPLE_TUTOR.tier}</p>
                  </div>
                  <ShieldCheck className="ml-auto h-4 w-4 text-[#16C784] shrink-0" />
                </div>

                <div className="flex flex-wrap gap-1.5">
                  {SAMPLE_TUTOR.credentials.map((cred) => (
                    <Badge key={cred} variant="verified">
                      {cred}
                    </Badge>
                  ))}
                </div>

                <p className="text-xs text-[#9AA4B2] leading-relaxed">{SAMPLE_TUTOR.bio}</p>

                <div className="flex flex-wrap gap-1.5 border-t border-white/[0.06] pt-3">
                  {SAMPLE_TUTOR.courses.map((c) => (
                    <span
                      key={c}
                      className="rounded-md bg-[#0B0E11] border border-white/[0.08] px-2 py-0.5 text-[10.5px] font-display font-semibold text-[#D5DBE3]"
                    >
                      {c}
                    </span>
                  ))}
                </div>
              </div>
            </div>
          )}
        </div>

        {/* Footer CTA */}
        <div className="sticky bottom-0 bg-[#11161C]/95 backdrop-blur border-t border-white/[0.1] px-6 py-4">
          <div className="flex items-center justify-between gap-3">
            <p className="text-[11px] text-[#9AA4B2]">
              Ready to unlock full tuition &amp; cost implication?
            </p>
            <button type="button" onClick={onClose} className="v-btn-primary text-xs">
              Close &amp; Continue
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
