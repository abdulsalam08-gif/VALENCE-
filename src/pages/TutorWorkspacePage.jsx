import React, { useEffect, useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  BookOpenCheck,
  ShieldCheck,
  ShieldAlert,
  Loader2,
  ArrowRight,
  FileText,
  CheckCircle2,
  Clock,
  Award,
  ListChecks,
  Video,
  Copy,
  Calendar,
  Plus,
  X,
  ChevronDown,
  Users,
  Link2,
  Trash2,
  Check,
} from 'lucide-react';
import { useAuth } from '../context/PlatformContext';
import { useToast } from '../context/ToastContext';
import Badge from '../components/ui/Badge';
import BrandLogo from '../components/ui/BrandLogo';
import {
  fetchAssessmentAttempts,
  fetchTutorAssessment,
  fetchTutorCertificates,
  fetchMyTutorProfile,
} from '../lib/tutor';

const SESSIONS_KEY = 'valence_tutor_sessions_v1';

const PROGRAMMES = ['ATSWA', 'ICAN', 'ACCA', 'CIBN', 'CITN', 'CIPM'];

const STATUS_STYLE = {
  Upcoming: { variant: 'green', label: 'Upcoming' },
  'Live Soon': { variant: 'official', label: 'Live Soon' },
  Completed: { variant: 'neutral', label: 'Completed' },
};

function uid() {
  return `sess-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}

/** Derive display status from the explicit completed flag + scheduled time. */
function computeStatus(session) {
  if (session.completed) return 'Completed';
  const t = new Date(session.scheduledAt).getTime();
  if (Number.isFinite(t) && t <= Date.now() + 15 * 60 * 1000) return 'Live Soon';
  return 'Upcoming';
}

function toLocalInput(iso) {
  if (!iso) return '';
  const d = new Date(iso);
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(
    d.getHours()
  )}:${pad(d.getMinutes())}`;
}

function fromLocalInput(val) {
  if (!val) return null;
  const d = new Date(val);
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}

function loadSessions() {
  try {
    const raw = localStorage.getItem(SESSIONS_KEY);
    if (raw) return JSON.parse(raw);
  } catch {
    /* ignore corrupt storage */
  }
  // Seed a few demonstrable sessions on first run so the workspace is
  // populated end-to-end; tutors can edit, re-assign or delete them freely.
  const now = Date.now();
  const seed = [
    {
      id: uid(),
      title: 'ICAN Skills — Financial Reporting (FR)',
      programme: 'ICAN',
      level: 'Skills',
      course: 'FR',
      topic: 'IFRS 15 Revenue & consolidated group reporting',
      scheduledAt: new Date(now + 2 * 60 * 60 * 1000).toISOString(),
      meetLink: 'https://meet.google.com/abc-defg-hij',
      cohortCount: 12,
      completed: false,
      prepNotes:
        'Walk through IFRS 15 five-step model; prepare consolidated reporting worksheet with two group examples.',
      handoutReference: 'ICAN FR Study Pack v2026 · pp. 40–60',
    },
    {
      id: uid(),
      title: 'ATSWA ATS 2 — Cost Accounting',
      programme: 'ATSWA',
      level: 'ATS 2',
      course: 'Cost Accounting',
      topic: 'Job costing & process costing',
      scheduledAt: new Date(now + 2 * 24 * 60 * 60 * 1000).toISOString(),
      meetLink: '',
      cohortCount: 8,
      completed: false,
      prepNotes: 'Bring past-question walkthrough; highlight common cost-card errors.',
      handoutReference: 'ATSWA ATS 2 Past Questions (2024–2026)',
    },
    {
      id: uid(),
      title: 'ICAN Foundation — Corporate & Business Law',
      programme: 'ICAN',
      level: 'Foundation',
      course: 'CBL',
      topic: 'Company formation & agency',
      scheduledAt: new Date(now - 3 * 24 * 60 * 60 * 1000).toISOString(),
      meetLink: 'https://meet.google.com/xyz-stuv-wxyz',
      cohortCount: 15,
      completed: true,
      prepNotes: 'Completed — recorded session archived in the study pack.',
      handoutReference: 'ICAN CBL Study Pack v2026 · pp. 10–28',
    },
  ];
  try {
    localStorage.setItem(SESSIONS_KEY, JSON.stringify(seed));
  } catch {
    /* storage may be unavailable */
  }
  return seed;
}

function saveSessions(sessions) {
  try {
    localStorage.setItem(SESSIONS_KEY, JSON.stringify(sessions));
  } catch {
    /* storage may be unavailable */
  }
}

function StatusCard({ icon: Icon, tint, title, value, sub, children }) {
  return (
    <div className="v-card p-5 space-y-3">
      <div className="flex items-center justify-between">
        <div className="inline-flex h-9 w-9 items-center justify-center rounded-xl border border-white/[0.08] bg-[#11161C]">
          <Icon className={`h-4.5 w-4.5 ${tint}`} />
        </div>
        {children}
      </div>
      <div>
        <p className="text-[11px] uppercase tracking-wider text-[#667085]">{title}</p>
        <p className="font-display text-lg font-bold text-white">{value}</p>
        {sub && <p className="text-[11px] text-[#9AA4B2] mt-0.5">{sub}</p>}
      </div>
    </div>
  );
}

const VERIFICATION_STYLE = {
  pending: { variant: 'neutral', label: 'Pending admin review' },
  verified: { variant: 'verified', label: 'Verified' },
  rejected: { variant: 'red', label: 'Rejected' },
};

const ASSESSMENT_STYLE = {
  pending: { variant: 'neutral', label: 'Awaiting verification' },
  ready: { variant: 'green', label: 'Open — you can start the test' },
  passed: { variant: 'verified', label: 'Passed' },
  failed: { variant: 'red', label: 'Not passed — retake available' },
  rejected: { variant: 'red', label: 'Not applicable' },
};

/** A single class card: meet link controls, prep notes, complete toggle. */
function ClassCard({ session, onUpdate, onToggleComplete, onDelete }) {
  const toast = useToast();
  const status = computeStatus(session);
  const sStyle = STATUS_STYLE[status];

  const [meetDraft, setMeetDraft] = useState(session.meetLink || '');
  const [prepOpen, setPrepOpen] = useState(false);
  const [prepNotes, setPrepNotes] = useState(session.prepNotes || '');
  const [handout, setHandout] = useState(session.handoutReference || '');
  const [copied, setCopied] = useState(false);

  // Re-sync drafts when the underlying session changes (e.g. body switch).
  useEffect(() => {
    setMeetDraft(session.meetLink || '');
    setPrepNotes(session.prepNotes || '');
    setHandout(session.handoutReference || '');
  }, [session.id, session.meetLink, session.prepNotes, session.handoutReference]);

  const saveMeetLink = () => {
    onUpdate({ meetLink: meetDraft.trim() });
    toast.success('Meet link updated', 'The Google Meet link has been saved.');
  };

  const copyMeetLink = async () => {
    if (!session.meetLink) {
      toast.error('No link yet', 'Assign a Google Meet link first.');
      return;
    }
    try {
      await navigator.clipboard.writeText(session.meetLink);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
      toast.success('Meet link copied', 'Paste it into your calendar or cohort invite.');
    } catch {
      toast.error('Copy failed', 'Clipboard is not available in this browser.');
    }
  };

  const savePrep = () => {
    onUpdate({ prepNotes: prepNotes.trim(), handoutReference: handout.trim() });
    toast.success('Prep notes saved');
  };

  return (
    <div className="v-card p-5 space-y-4">
      {/* Header */}
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <h3 className="font-display text-sm sm:text-base font-bold text-white leading-snug">
            {session.title}
          </h3>
          <p className="text-[11px] text-[#9AA4B2] mt-1 flex flex-wrap items-center gap-x-2 gap-y-0.5">
            <span>{session.programme}</span>
            <span className="text-[#667085]">·</span>
            <span>{session.level}</span>
            <span className="text-[#667085]">·</span>
            <span>{session.course}</span>
          </p>
          <p className="text-[11px] text-[#C2C9D4] mt-1">Topic: {session.topic}</p>
        </div>
        <Badge variant={sStyle.variant}>{sStyle.label}</Badge>
      </div>

      {/* Meta */}
      <div className="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[11px] text-[#9AA4B2]">
        <span className="inline-flex items-center gap-1.5">
          <Calendar className="h-3.5 w-3.5 text-[#16C784]" />
          {new Date(session.scheduledAt).toLocaleString()}
        </span>
        <span className="inline-flex items-center gap-1.5">
          <Users className="h-3.5 w-3.5 text-[#16C784]" />
          {session.cohortCount ?? 0} students
        </span>
      </div>

      {/* Google Meet link */}
      <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-3 space-y-2.5">
        <p className="text-[10.5px] font-bold uppercase tracking-wider text-[#667085] flex items-center gap-1.5">
          <Video className="h-3.5 w-3.5" /> Assigned Google Meet Link
        </p>
        {session.meetLink ? (
          <div className="flex items-center gap-2">
            <a
              href={session.meetLink}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex flex-1 items-center gap-1.5 min-w-0 rounded-lg bg-[#11161C] border border-white/[0.08] px-2.5 py-1.5 text-[11px] font-semibold text-[#16C784] hover:border-[#16C784]/50 transition-colors truncate"
            >
              <Link2 className="h-3.5 w-3.5 shrink-0" />
              <span className="truncate">{session.meetLink}</span>
            </a>
            <a
              href={session.meetLink}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 rounded-lg bg-[#16C784] text-[#06130D] px-2.5 py-1.5 text-[11px] font-bold hover:bg-[#13b074] transition-colors shrink-0"
            >
              Join Meet
            </a>
            <button
              type="button"
              onClick={copyMeetLink}
              className="inline-flex items-center gap-1 rounded-lg bg-[#11161C] border border-white/[0.08] px-2.5 py-1.5 text-[11px] font-semibold text-[#C2C9D4] hover:border-[#16C784]/50 hover:text-[#16C784] transition-colors shrink-0"
            >
              {copied ? <Check className="h-3.5 w-3.5" /> : <Copy className="h-3.5 w-3.5" />}
              {copied ? 'Copied' : 'Copy'}
            </button>
          </div>
        ) : (
          <p className="text-[11px] text-[#667085]">No Meet link assigned yet.</p>
        )}

        {/* Inline assign / edit */}
        <div className="flex items-center gap-2">
          <input
            type="url"
            value={meetDraft}
            onChange={(e) => setMeetDraft(e.target.value)}
            placeholder="https://meet.google.com/..."
            className="flex-1 min-w-0 rounded-lg bg-[#0B0E11] border border-slate-700 px-2.5 py-1.5 text-[11px] text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
          />
          <button
            type="button"
            onClick={saveMeetLink}
            className="inline-flex items-center gap-1 rounded-lg bg-[#16C784]/15 border border-[#16C784]/40 px-2.5 py-1.5 text-[11px] font-semibold text-[#16C784] hover:bg-[#16C784]/25 transition-colors shrink-0"
          >
            <Check className="h-3.5 w-3.5" /> Save
          </button>
        </div>
      </div>

      {/* Actions */}
      <div className="flex flex-wrap items-center gap-2">
        {status !== 'Completed' ? (
          <button
            type="button"
            onClick={() => onToggleComplete(session.id)}
            className="inline-flex items-center gap-1.5 rounded-lg bg-[#16C784]/10 border border-[#16C784]/30 px-3 py-1.5 text-[11px] font-semibold text-[#16C784] hover:bg-[#16C784]/20 transition-colors"
          >
            <CheckCircle2 className="h-3.5 w-3.5" /> Mark Completed
          </button>
        ) : (
          <button
            type="button"
            onClick={() => onToggleComplete(session.id)}
            className="inline-flex items-center gap-1.5 rounded-lg bg-[#11161C] border border-white/[0.1] px-3 py-1.5 text-[11px] font-semibold text-[#C2C9D4] hover:text-white transition-colors"
          >
            <Clock className="h-3.5 w-3.5" /> Reopen
          </button>
        )}
        <button
          type="button"
          onClick={() => setPrepOpen((v) => !v)}
          className="inline-flex items-center gap-1.5 rounded-lg bg-[#11161C] border border-white/[0.1] px-3 py-1.5 text-[11px] font-semibold text-[#C2C9D4] hover:text-white transition-colors"
        >
          <FileText className="h-3.5 w-3.5" />
          Prep Notes
          <ChevronDown className={`h-3.5 w-3.5 transition-transform ${prepOpen ? 'rotate-180' : ''}`} />
        </button>
        <button
          type="button"
          onClick={() => onDelete(session.id)}
          className="ml-auto inline-flex items-center gap-1.5 rounded-lg bg-[#11161C] border border-white/[0.1] px-3 py-1.5 text-[11px] font-semibold text-[#EA3943] hover:border-[#EA3943]/40 transition-colors"
        >
          <Trash2 className="h-3.5 w-3.5" /> Delete
        </button>
      </div>

      {/* Prep notes / handout */}
      {prepOpen && (
        <div className="space-y-3 rounded-xl bg-[#0B0E11] border border-white/[0.08] p-3.5 animate-fade-up">
          <div className="space-y-1.5">
            <label className="text-[10.5px] font-bold uppercase tracking-wider text-[#667085]">
              Session Prep Notes
            </label>
            <textarea
              value={prepNotes}
              onChange={(e) => setPrepNotes(e.target.value)}
              rows={3}
              placeholder="Objectives, key topics, questions to prepare…"
              className="w-full rounded-lg bg-[#0B0E11] border border-slate-700 px-2.5 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>
          <div className="space-y-1.5">
            <label className="text-[10.5px] font-bold uppercase tracking-wider text-[#667085]">
              Handout Reference
            </label>
            <input
              type="text"
              value={handout}
              onChange={(e) => setHandout(e.target.value)}
              placeholder="e.g. ICAN FR Study Pack v2026 · pp. 40–60"
              className="w-full rounded-lg bg-[#0B0E11] border border-slate-700 px-2.5 py-2 text-xs text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none"
            />
          </div>
          <button
            type="button"
            onClick={savePrep}
            className="inline-flex items-center gap-1.5 rounded-lg bg-[#16C784]/15 border border-[#16C784]/40 px-3 py-1.5 text-[11px] font-semibold text-[#16C784] hover:bg-[#16C784]/25 transition-colors"
          >
            <Check className="h-3.5 w-3.5" /> Save Prep Notes
          </button>
        </div>
      )}
    </div>
  );
}

export default function TutorWorkspacePage() {
  const { user } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [profile, setProfile] = useState(null);
  const [certificates, setCertificates] = useState([]);
  const [assessment, setAssessment] = useState(null);
  const [attempts, setAttempts] = useState([]);

  // Classes to be taken — persisted to localStorage (no backend sessions table).
  const [classes, setClasses] = useState(() => loadSessions());
  const [viewFilter, setViewFilter] = useState('upcoming'); // upcoming | completed | all
  const [levelFilter, setLevelFilter] = useState('All');
  const [addOpen, setAddOpen] = useState(false);

  useEffect(() => {
    saveSessions(classes);
  }, [classes]);

  const loadAll = async () => {
    try {
      const p = await fetchMyTutorProfile();
      if (!p) {
        setLoading(false);
        setProfile(null);
        return;
      }
      setProfile(p);
      const [certs, asm, atts] = await Promise.all([
        fetchTutorCertificates(p.id),
        fetchTutorAssessment(p.id),
        fetchAssessmentAttempts(p.id),
      ]);
      setCertificates(certs);
      setAssessment(asm);
      setAttempts(atts);
    } catch (err) {
      toast.error('Workspace load failed', err.message);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadAll();
  }, []);

  // --- Class session handlers ---
  const updateSession = (id, patch) => {
    setClasses((prev) => prev.map((s) => (s.id === id ? { ...s, ...patch } : s)));
  };

  const toggleComplete = (id) => {
    setClasses((prev) =>
      prev.map((s) => (s.id === id ? { ...s, completed: !s.completed } : s))
    );
    const target = classes.find((s) => s.id === id);
    toast.success(
      target?.completed ? 'Session reopened' : 'Session marked completed',
      target?.completed ? 'The class is back in your upcoming list.' : 'Moved to completed sessions.'
    );
  };

  const deleteSession = (id) => {
    setClasses((prev) => prev.filter((s) => s.id !== id));
    toast.success('Class removed');
  };

  // --- Derived metrics ---
  const metrics = useMemo(() => {
    const upcoming = classes.filter((s) => !s.completed).length;
    const withMeet = classes.filter((s) => s.meetLink).length;
    const completed = classes.filter((s) => s.completed).length;
    const effectiveness =
      assessment && assessment.status === 'passed' && assessment.score_achieved != null
        ? Math.min(100, Math.round((assessment.score_achieved / 20) * 100))
        : null;
    return { upcoming, withMeet, completed, effectiveness };
  }, [classes, assessment]);

  // --- Filtering ---
  const filteredClasses = useMemo(() => {
    return classes
      .filter((s) => {
        if (viewFilter === 'upcoming' && s.completed) return false;
        if (viewFilter === 'completed' && !s.completed) return false;
        if (levelFilter !== 'All') {
          return (
            s.programme === levelFilter ||
            s.level === levelFilter ||
            s.course === levelFilter
          );
        }
        return true;
      })
      .sort((a, b) => new Date(a.scheduledAt) - new Date(b.scheduledAt));
  }, [classes, viewFilter, levelFilter]);

  const filterOptions = useMemo(() => {
    const set = new Set();
    classes.forEach((s) => {
      if (s.programme) set.add(s.programme);
      if (s.level) set.add(s.level);
      if (s.course) set.add(s.course);
    });
    return ['All', ...Array.from(set).sort()];
  }, [classes]);

  if (loading) {
    return (
      <div className="bg-grid-fintech py-24 flex justify-center">
        <Loader2 className="h-6 w-6 text-[#16C784] animate-spin" />
      </div>
    );
  }

  if (!profile) {
    return (
      <div className="bg-grid-fintech py-12 sm:py-16">
        <div className="v-container space-y-8">
          <div className="flex items-center justify-between gap-3">
            <BrandLogo size="sm" showTagline={false} />
            <Link to="/portal/student" className="text-xs font-medium text-[#9AA4B2] hover:text-white">
              Back to portal
            </Link>
          </div>
          <div className="max-w-2xl mx-auto v-card p-10 text-center space-y-4">
            <div className="inline-flex h-14 w-14 items-center justify-center rounded-2xl bg-[#16C784]/[0.12] border border-[#16C784]/30 text-[#16C784]">
              <BookOpenCheck className="h-7 w-7" />
            </div>
            <h1 className="font-display text-2xl font-bold text-white">No tutor application yet</h1>
            <p className="text-sm text-[#9AA4B2]">
              Apply to become a verified VALENCE accounting tutor. ATSWA tutors require AAT; ICAN tutors require AAT + ACA — then pass the 20-question / 45-minute qualifying test.
            </p>
            <button onClick={() => navigate('/portal/tutor/apply')} className="v-btn-primary px-6 py-3">
              Apply to Teach <ArrowRight className="h-4 w-4" />
            </button>
          </div>
        </div>
      </div>
    );
  }

  const vStyle = VERIFICATION_STYLE[profile.verification_status] || VERIFICATION_STYLE.pending;
  const aStyle = assessment ? ASSESSMENT_STYLE[assessment.status] || ASSESSMENT_STYLE.pending : ASSESSMENT_STYLE.pending;
  const examOpen = assessment && (assessment.status === 'ready' || (assessment.status === 'failed' && profile.verification_status === 'verified'));

  return (
    <div className="bg-grid-fintech py-12 sm:py-16">
      <div className="v-container space-y-8">
        <div className="flex items-center justify-between gap-3">
          <BrandLogo size="sm" showTagline={false} />
          <div className="flex items-center gap-3">
            <Link to="/portal/student" className="text-xs font-medium text-[#9AA4B2] hover:text-white">
              Back to portal
            </Link>
            {!examOpen && profile.verification_status !== 'verified' && (
              <button onClick={() => navigate('/portal/tutor/apply')} className="v-btn-secondary px-4 py-2 text-xs">
                Manage certificates
              </button>
            )}
          </div>
        </div>

        <div className="flex items-center gap-3">
          <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-[#16C784]/[0.12] border border-[#16C784]/30 text-[#16C784]">
            <BookOpenCheck className="h-6 w-6" />
          </div>
          <div>
            <h1 className="font-display text-2xl sm:text-3xl font-bold text-white">Tutor Workspace</h1>
            <p className="text-sm text-[#9AA4B2]">{user?.email}</p>
          </div>
          <Badge variant={vStyle.variant} className="ml-auto">{vStyle.label}</Badge>
        </div>

        {/* Overview metrics */}
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <StatusCard
            icon={Clock}
            tint="text-[#16C784]"
            title="Upcoming Classes"
            value={metrics.upcoming}
            sub="Scheduled & live soon"
          />
          <StatusCard
            icon={Video}
            tint="text-[#16C784]"
            title="Assigned Meet Links"
            value={metrics.withMeet}
            sub={`of ${classes.length} sessions`}
          />
          <StatusCard
            icon={CheckCircle2}
            tint="text-[#9AA4B2]"
            title="Completed Sessions"
            value={metrics.completed}
            sub="Delivered classes"
          />
          <StatusCard
            icon={Award}
            tint={metrics.effectiveness != null ? 'text-[#16C784]' : 'text-[#9AA4B2]'}
            title="Teaching Effectiveness"
            value={metrics.effectiveness != null ? `${metrics.effectiveness}%` : '—'}
            sub={vStyle.label}
          />
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
          {/* Certificates */}
          <div className="v-card p-6 space-y-4">
            <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Certificates</p>
            {certificates.length === 0 ? (
              <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-4 flex items-center gap-2 text-xs text-[#9AA4B2]">
                <FileText className="h-4 w-4" />
                No certificates uploaded yet.
              </div>
            ) : (
              <ul className="space-y-2.5">
                {certificates.map((c) => (
                  <li key={c.id} className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-3.5 flex items-center justify-between gap-3">
                    <div className="flex items-center gap-2.5 min-w-0">
                      <FileText className="h-4 w-4 text-[#16C784] shrink-0" />
                      <div className="min-w-0">
                        <p className="text-xs font-semibold text-white truncate">{c.certificate_type} — {c.certificate_name}</p>
                        <p className="text-[11px] text-[#667085] truncate">
                          {c.issuing_body || 'Issuing body not set'}
                          {c.certificate_number ? ` · #${c.certificate_number}` : ''}
                        </p>
                      </div>
                    </div>
                    <Badge variant={c.verification_status === 'verified' ? 'verified' : c.verification_status === 'rejected' ? 'red' : 'neutral'}>
                      {c.verification_status}
                    </Badge>
                  </li>
                ))}
              </ul>
            )}
            {profile.verification_status === 'rejected' && (
              <div className="rounded-xl bg-[#EA3943]/10 border border-[#EA3943]/30 p-3 flex items-start gap-2 text-xs text-[#EA3943]">
                <ShieldAlert className="h-4 w-4 shrink-0 mt-0.5" />
                <span>Your application was rejected. You can apply again from the application page.</span>
              </div>
            )}
          </div>

          {/* Assessment */}
          <div className="v-card p-6 space-y-4">
            <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Qualification Assessment</p>
            {assessment?.status === 'passed' ? (
              <div className="rounded-xl bg-[#16C784]/10 border border-[#16C784]/30 p-4 space-y-2">
                <div className="flex items-center gap-2 text-[#16C784]">
                  <CheckCircle2 className="h-5 w-5" />
                  <p className="text-sm font-bold">Qualified — you're a verified VALENCE tutor</p>
                </div>
                <p className="text-xs text-[#C2C9D4]">
                  Final score {assessment.score_achieved}/20 (pass mark {assessment.pass_score}). Delivery controls activate in the tutor delivery workspace.
                </p>
              </div>
            ) : examOpen ? (
              <div className="space-y-3">
                <div className="rounded-xl bg-[#11161C] border border-white/[0.08] p-4 space-y-2 text-xs text-[#C2C9D4]">
                  <p className="flex items-center gap-2"><Clock className="h-4 w-4 text-[#16C784]" /> 20 questions · 45-minute timer · auto-submit at zero</p>
                  <p>Pass mark: {assessment.pass_score} / 20. Unanswered questions score zero. The server enforces the time limit.</p>
                </div>
                <button onClick={() => navigate('/portal/tutor/exam')} className="v-btn-primary w-full py-3">
                  {assessment.status === 'failed' ? 'Retake Qualifying Test' : 'Start Qualifying Test'} <ArrowRight className="h-4 w-4" />
                </button>
              </div>
            ) : (
              <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-4 flex items-center gap-2 text-xs text-[#9AA4B2]">
                <Clock className="h-4 w-4" />
                The qualifying test opens automatically once Admin verifies your certificates.
              </div>
            )}

            {attempts.length > 0 && (
              <div className="space-y-2">
                <p className="text-[11px] font-semibold uppercase tracking-wider text-[#667085]">Attempt History</p>
                <ul className="space-y-1.5">
                  {attempts.map((a) => (
                    <li key={a.id} className="flex items-center justify-between rounded-lg bg-[#0B0E11] border border-white/[0.08] px-3 py-2 text-xs">
                      <span className="text-[#C2C9D4]">{new Date(a.submitted_at || a.started_at).toLocaleString()}</span>
                      <span className={`font-semibold ${a.passed ? 'text-[#16C784]' : 'text-[#EA3943]'}`}>
                        {a.score}/20 · {a.passed ? 'Passed' : 'Failed'}
                      </span>
                    </li>
                  ))}
                </ul>
              </div>
            )}
          </div>
        </div>

        {/* Classes to Be Taken */}
        <div className="space-y-5">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2 className="font-display text-xl sm:text-2xl font-bold text-white">Classes to Be Taken</h2>
              <p className="text-xs text-[#9AA4B2] mt-0.5">
                Schedule, Google Meet links and prep notes for your tutoring sessions.
              </p>
            </div>
            <button
              type="button"
              onClick={() => setAddOpen(true)}
              className="v-btn-primary text-xs"
            >
              <Plus className="h-4 w-4" /> Schedule Class
            </button>
          </div>

          {/* Filters */}
          <div className="flex flex-wrap items-center gap-2.5">
            <div className="flex flex-wrap items-center gap-1 rounded-xl bg-[#11161C] border border-white/[0.08] p-1">
              {[
                { key: 'upcoming', label: 'Upcoming Classes' },
                { key: 'completed', label: 'Completed' },
                { key: 'all', label: 'All Sessions' },
              ].map((v) => (
                <button
                  key={v.key}
                  type="button"
                  onClick={() => setViewFilter(v.key)}
                  className={`rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors ${
                    viewFilter === v.key
                      ? 'bg-[#16C784] text-[#06130D]'
                      : 'text-[#9AA4B2] hover:text-white'
                  }`}
                >
                  {v.label}
                </button>
              ))}
            </div>
            <select
              value={levelFilter}
              onChange={(e) => setLevelFilter(e.target.value)}
              className="rounded-xl bg-[#11161C] border border-white/[0.08] px-3 py-2 text-xs font-semibold text-[#C2C9D4] focus:border-[#16C784] focus:outline-none"
            >
              {filterOptions.map((opt) => (
                <option key={opt} value={opt}>
                  {opt === 'All' ? 'Filter: All levels / courses' : opt}
                </option>
              ))}
            </select>
          </div>

          {/* List */}
          {filteredClasses.length === 0 ? (
            <div className="v-card p-10 text-center space-y-3">
              <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-[#16C784]/[0.12] border border-[#16C784]/30 text-[#16C784]">
                <Calendar className="h-6 w-6" />
              </div>
              <p className="font-display text-sm font-bold text-white">No classes in this view</p>
              <p className="text-xs text-[#9AA4B2]">
                {classes.length === 0
                  ? 'Schedule your first tutoring class to get started.'
                  : 'Try a different filter or view.'}
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
              {filteredClasses.map((session) => (
                <ClassCard
                  key={session.id}
                  session={session}
                  onUpdate={(patch) => updateSession(session.id, patch)}
                  onToggleComplete={toggleComplete}
                  onDelete={deleteSession}
                />
              ))}
            </div>
          )}
        </div>

        {profile.verification_status === 'verified' && assessment?.status === 'passed' && (
          <div className="v-glass-card p-6 flex items-center gap-4">
            <div className="inline-flex h-10 w-10 items-center justify-center rounded-xl bg-[#16C784]/15 border border-[#16C784]/30 text-[#16C784]">
              <Award className="h-5 w-5" />
            </div>
            <div className="flex-1">
              <p className="text-sm font-bold text-white">Verified tutor status active</p>
              <p className="text-xs text-[#9AA4B2]">Your profile, certificates and qualifying score are complete.</p>
            </div>
            <Link to="/portal/student" className="v-btn-secondary px-4 py-2 text-xs">Return to portal</Link>
          </div>
        )}
      </div>

      {/* Schedule Class drawer/panel */}
      {addOpen && (
        <AddClassPanel
          onClose={() => setAddOpen(false)}
          onAdd={(session) => {
            setClasses((prev) => [session, ...prev]);
            toast.success('Class scheduled', 'The new session is now in your Classes to Be Taken.');
            setAddOpen(false);
          }}
        />
      )}
    </div>
  );
}

/** Add / Schedule class form panel. */
function AddClassPanel({ onClose, onAdd }) {
  const [form, setForm] = useState({
    title: '',
    programme: 'ICAN',
    level: '',
    course: '',
    topic: '',
    scheduledAt: '',
    meetLink: '',
    cohortCount: 10,
    prepNotes: '',
    handoutReference: '',
  });

  const set = (k, v) => setForm((prev) => ({ ...prev, [k]: v }));

  const submit = (e) => {
    e.preventDefault();
    if (!form.title.trim() || !form.scheduledAt) {
      return;
    }
    const scheduledAt = fromLocalInput(form.scheduledAt);
    if (!scheduledAt) return;
    onAdd({
      id: uid(),
      title: form.title.trim(),
      programme: form.programme,
      level: form.level.trim() || '—',
      course: form.course.trim() || '—',
      topic: form.topic.trim() || form.title.trim(),
      scheduledAt,
      meetLink: form.meetLink.trim(),
      cohortCount: Number(form.cohortCount) || 0,
      completed: false,
      prepNotes: form.prepNotes.trim(),
      handoutReference: form.handoutReference.trim(),
    });
  };

  const field = (label, children) => (
    <div className="space-y-1.5">
      <label className="block text-xs font-medium text-slate-300">{label}</label>
      {children}
    </div>
  );

  const inputCls =
    'w-full rounded-xl bg-[#0B0E11] border border-slate-700 px-3.5 py-2.5 text-sm text-white placeholder-slate-500 focus:border-[#16C784] focus:outline-none';

  return (
    <div
      className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4"
      onClick={onClose}
    >
      <div
        className="w-full max-w-lg rounded-2xl bg-[#11161C] border border-white/[0.10] p-6 shadow-2xl space-y-5 animate-fade-up"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between">
          <h2 className="font-display text-lg font-bold text-white">Schedule a Class</h2>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1.5 text-[#9AA4B2] hover:bg-white/[0.06] hover:text-white"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        <form onSubmit={submit} className="space-y-4">
          {field('Class title / topic', (
            <input type="text" value={form.title} onChange={(e) => set('title', e.target.value)} placeholder="e.g. ICAN Skills — Financial Reporting (FR)" className={inputCls} />
          ))}
          <div className="grid grid-cols-2 gap-3">
            {field('Programme', (
              <select value={form.programme} onChange={(e) => set('programme', e.target.value)} className={inputCls}>
                {PROGRAMMES.map((p) => (
                  <option key={p} value={p}>{p}</option>
                ))}
              </select>
            ))}
            {field('Level', (
              <input type="text" value={form.level} onChange={(e) => set('level', e.target.value)} placeholder="e.g. Skills" className={inputCls} />
            ))}
          </div>
          <div className="grid grid-cols-2 gap-3">
            {field('Course / module', (
              <input type="text" value={form.course} onChange={(e) => set('course', e.target.value)} placeholder="e.g. FR" className={inputCls} />
            ))}
            {field('Topic', (
              <input type="text" value={form.topic} onChange={(e) => set('topic', e.target.value)} placeholder="e.g. IFRS 15 revenue" className={inputCls} />
            ))}
          </div>
          <div className="grid grid-cols-2 gap-3">
            {field('Date & time', (
              <input type="datetime-local" value={form.scheduledAt} onChange={(e) => set('scheduledAt', e.target.value)} className={inputCls} />
            ))}
            {field('Cohort size', (
              <input type="number" min="1" value={form.cohortCount} onChange={(e) => set('cohortCount', e.target.value)} className={inputCls} />
            ))}
          </div>
          {field('Google Meet link', (
            <input type="url" value={form.meetLink} onChange={(e) => set('meetLink', e.target.value)} placeholder="https://meet.google.com/..." className={inputCls} />
          ))}
          {field('Prep notes', (
            <textarea rows={2} value={form.prepNotes} onChange={(e) => set('prepNotes', e.target.value)} placeholder="Objectives, key topics…" className={inputCls} />
          ))}
          {field('Handout reference', (
            <input type="text" value={form.handoutReference} onChange={(e) => set('handoutReference', e.target.value)} placeholder="e.g. ICAN FR Study Pack · pp. 40–60" className={inputCls} />
          ))}

          <div className="flex items-center justify-end gap-2 pt-1">
            <button type="button" onClick={onClose} className="v-btn-secondary px-4 py-2 text-xs">
              Cancel
            </button>
            <button type="submit" className="v-btn-primary px-5 py-2 text-xs">
              <Plus className="h-4 w-4" /> Add Class
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
