import React from 'react';
import { ShieldCheck, Award, TrendingUp } from 'lucide-react';
import Badge from './ui/Badge';

/**
 * Verified Tutor Profile Card (Pattern 4 — Becker / ICAN E-Learning style).
 * Clean, scannable faculty card: name + verification tick, qualifications,
 * level(s) taught, and a teaching-effectiveness rate derived from the tutor's
 * qualifying assessment score.
 *
 * Props: { tutor }
 * tutor shape (from fetch_verified_tutors via mapVerifiedTutorRow):
 *   { id, name, initials, tier, credentials[], certificates[], assessment,
 *     verified_at, bio, courses[] }
 */
export default function VerifiedTutorCard({ tutor }) {
  if (!tutor) return null;

  const credentials = Array.isArray(tutor.credentials) ? tutor.credentials : [];
  const courses = Array.isArray(tutor.courses) ? tutor.courses : [];

  // Teaching-effectiveness rate: qualifying assessment score over 20.
  const assessment = tutor.assessment || null;
  const rawScore = assessment?.score;
  const hasScore =
    assessment?.passed && Number.isFinite(rawScore) && rawScore > 0;
  const effectiveness = hasScore ? Math.min(100, Math.round((rawScore / 20) * 100)) : null;

  return (
    <div className="v-card-hover group flex flex-col justify-between gap-4 p-5">
      {/* Header: avatar + name + verified shield */}
      <div className="space-y-3">
        <div className="flex items-center gap-3">
          <div className="h-11 w-11 shrink-0 rounded-2xl bg-[#16C784]/15 border border-[#16C784]/30 flex items-center justify-center font-display text-sm font-bold text-[#16C784]">
            {tutor.initials || (tutor.name || 'VT').slice(0, 2).toUpperCase()}
          </div>
          <div className="min-w-0 flex-1">
            <div className="flex items-center gap-1.5">
              <p className="text-sm font-bold text-white truncate">{tutor.name}</p>
              <ShieldCheck className="h-3.5 w-3.5 text-[#16C784] shrink-0" />
            </div>
            <p className="text-[11px] text-[#16C784] truncate">{tutor.tier}</p>
          </div>
        </div>

        {/* Verified status line */}
        <div className="flex items-center gap-2">
          <Badge variant="verified">VALENCE Verified</Badge>
        </div>

        {/* Qualifications */}
        {credentials.length > 0 && (
          <div className="space-y-1.5">
            <p className="text-[10px] font-semibold uppercase tracking-wider text-[#667085]">
              Qualifications
            </p>
            <div className="flex flex-wrap gap-1.5">
              {credentials.map((cred) => (
                <Badge key={cred} variant="green">
                  <Award className="h-3 w-3" />
                  {cred}
                </Badge>
              ))}
            </div>
          </div>
        )}

        {/* Level(s) taught */}
        {courses.length > 0 && (
          <div className="space-y-1.5">
            <p className="text-[10px] font-semibold uppercase tracking-wider text-[#667085]">
              Levels Taught
            </p>
            <div className="flex flex-wrap gap-1.5">
              {courses.map((c) => (
                <span
                  key={c}
                  className="rounded-md bg-[#0B0E11] border border-white/[0.08] px-2 py-0.5 text-[10.5px] font-display font-semibold text-[#D5DBE3]"
                >
                  {c}
                </span>
              ))}
            </div>
          </div>
        )}
      </div>

      {/* Teaching effectiveness rate */}
      <div className="border-t border-white/[0.06] pt-3">
        {effectiveness !== null ? (
          <div className="space-y-1.5">
            <div className="flex items-center justify-between">
              <span className="text-[10px] font-semibold uppercase tracking-wider text-[#667085] flex items-center gap-1">
                <TrendingUp className="h-3 w-3 text-[#16C784]" />
                Teaching Effectiveness
              </span>
              <span className="font-display font-bold text-[#16C784]">{effectiveness}%</span>
            </div>
            <div className="h-1.5 w-full rounded-full bg-white/[0.06] overflow-hidden">
              <div
                className="h-full rounded-full bg-[#16C784]"
                style={{ width: `${effectiveness}%` }}
              />
            </div>
          </div>
        ) : (
          <p className="text-[10.5px] text-[#667085]">
            Assessment verified by VALENCE
          </p>
        )}
      </div>
    </div>
  );
}
