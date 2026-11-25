import React from 'react';
import {
  X,
  ShieldCheck,
  CheckCircle2,
  Award,
  FileBadge,
  Calendar,
  Clock,
  Hash,
  Building2,
} from 'lucide-react';
import Badge from './ui/Badge';

/**
 * Tutor Credential Drawer (Pattern 4 — Becker / ICAN E-Learning style).
 * Opens from a VerifiedTutorCard to show the full verification record: each
 * verified certificate (name, issuing body, number, date), the qualifying
 * assessment result, and the tutor's verified expertise — the proof behind
 * the "VALENCE Verified" badge.
 *
 * Props: { open, onClose, tutor }
 */
export default function TutorCredentialDrawer({ open, onClose, tutor }) {
  if (!open || !tutor) return null;

  const certificates = Array.isArray(tutor.certificates) ? tutor.certificates : [];
  const assessment = tutor.assessment || null;
  const courses = Array.isArray(tutor.courses) ? tutor.courses : [];
  const credentials = Array.isArray(tutor.credentials) ? tutor.credentials : [];

  const verifiedAt = tutor.verified_at
    ? new Date(tutor.verified_at).toLocaleDateString('en-NG', {
        day: 'numeric',
        month: 'long',
        year: 'numeric',
      })
    : null;

  const assessmentDate = assessment?.assessment_date
    ? new Date(assessment.assessment_date).toLocaleDateString('en-NG', {
        day: 'numeric',
        month: 'long',
        year: 'numeric',
      })
    : null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-end sm:items-center justify-center p-0 sm:p-4"
      role="dialog"
      aria-modal="true"
      aria-label={`Verified credentials for ${tutor.name}`}
    >
      {/* Backdrop */}
      <div
        className="absolute inset-0 bg-black/70 backdrop-blur-sm animate-fade-up"
        onClick={onClose}
      />

      {/* Drawer panel */}
      <div className="relative w-full sm:max-w-lg max-h-[92vh] overflow-y-auto rounded-t-3xl sm:rounded-3xl bg-[#11161C] border border-white/[0.12] shadow-2xl animate-fade-up">
        {/* Header */}
        <div className="sticky top-0 z-10 bg-[#11161C]/95 backdrop-blur border-b border-white/[0.1] px-6 py-4">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <Badge variant="verified">VALENCE Verified</Badge>
                <Badge variant="green">Credential Proof</Badge>
              </div>
              <h2 className="mt-1.5 font-display text-lg font-bold text-white truncate">
                {tutor.name}
              </h2>
              <p className="text-[11px] text-[#9AA4B2] truncate">{tutor.tier}</p>
            </div>
            <button
              type="button"
              onClick={onClose}
              aria-label="Close credentials"
              className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-[#9AA4B2] hover:bg-white/[0.06] hover:text-white transition-colors"
            >
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        <div className="px-6 py-5 space-y-6">
          {/* Verified status banner */}
          <div className="flex items-start gap-3 rounded-xl border border-[#16C784]/25 bg-[#16C784]/[0.06] p-4">
            <ShieldCheck className="h-5 w-5 text-[#16C784] shrink-0 mt-0.5" />
            <div className="min-w-0">
              <p className="text-sm font-bold text-white">Manually verified VALENCE tutor</p>
              <p className="text-xs text-[#9AA4B2] leading-relaxed mt-0.5">
                Every certificate below was uploaded to private storage and checked by a VALENCE
                administrator. Only verified tutors who also clear the timed qualifying assessment
                teach live in-app classes.
              </p>
              {verifiedAt && (
                <p className="text-[10.5px] text-[#16C784] mt-1.5">Last verified {verifiedAt}</p>
              )}
            </div>
          </div>

          {/* Verified certificates */}
          <section className="space-y-3">
            <div className="flex items-center gap-2">
              <FileBadge className="h-4 w-4 text-[#16C784]" />
              <h3 className="font-display text-sm font-bold text-white">Verified certificates</h3>
              <span className="ml-auto text-[11px] text-[#667085]">{certificates.length}</span>
            </div>

            {certificates.length === 0 ? (
              <p className="text-xs text-[#667085]">No certificate records found.</p>
            ) : (
              <div className="space-y-2.5">
                {certificates.map((cert, idx) => (
                  <div
                    key={`${cert.name}-${idx}`}
                    className="rounded-xl border border-white/[0.08] bg-white/[0.02] p-4 space-y-2"
                  >
                    <div className="flex items-start gap-2.5">
                      <CheckCircle2 className="h-4 w-4 text-[#16C784] shrink-0 mt-0.5" />
                      <div className="min-w-0 flex-1">
                        <p className="text-sm font-bold text-white">{cert.name}</p>
                        <p className="text-[11px] text-[#9AA4B2]">{cert.issuing_body}</p>
                      </div>
                    </div>
                    <div className="flex flex-wrap gap-x-4 gap-y-1 border-t border-white/[0.06] pt-2 text-[11px]">
                      {cert.certificate_number && (
                        <span className="inline-flex items-center gap-1 text-[#9AA4B2]">
                          <Hash className="h-3 w-3 text-[#667085]" />
                          {cert.certificate_number}
                        </span>
                      )}
                      {cert.verified_at && (
                        <span className="inline-flex items-center gap-1 text-[#9AA4B2]">
                          <Calendar className="h-3 w-3 text-[#667085]" />
                          {new Date(cert.verified_at).toLocaleDateString('en-NG', {
                            day: 'numeric',
                            month: 'short',
                            year: 'numeric',
                          })}
                        </span>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>

          {/* Qualifying assessment */}
          {assessment && (
            <section className="space-y-3">
              <div className="flex items-center gap-2">
                <CheckCircle2 className="h-4 w-4 text-[#16C784]" />
                <h3 className="font-display text-sm font-bold text-white">
                  Qualifying assessment
                </h3>
                {assessment.passed ? (
                  <Badge variant="green">Passed</Badge>
                ) : (
                  <Badge variant="red">Not passed</Badge>
                )}
              </div>
              <div className="rounded-xl border border-white/[0.08] bg-white/[0.02] p-4 space-y-2">
                <div className="flex items-baseline gap-2">
                  <span className="font-display text-2xl font-bold text-[#16C784]">
                    {assessment.score}
                  </span>
                  <span className="text-sm text-[#9AA4B2]">/ 20</span>
                  <span className="ml-auto text-[11px] text-[#667085]">
                    pass mark {assessment.pass_score ?? 15}/20
                  </span>
                </div>
                <div className="flex flex-wrap gap-x-4 gap-y-1 border-t border-white/[0.06] pt-2 text-[11px]">
                  <span className="inline-flex items-center gap-1 text-[#9AA4B2]">
                    <Clock className="h-3 w-3 text-[#667085]" />
                    {assessment.duration_minutes ?? 45} minutes
                  </span>
                  {assessmentDate && (
                    <span className="inline-flex items-center gap-1 text-[#9AA4B2]">
                      <Calendar className="h-3 w-3 text-[#667085]" />
                      {assessmentDate}
                    </span>
                  )}
                </div>
              </div>
            </section>
          )}

          {/* Credentials summary */}
          {credentials.length > 0 && (
            <section className="space-y-3">
              <div className="flex items-center gap-2">
                <Award className="h-4 w-4 text-[#16C784]" />
                <h3 className="font-display text-sm font-bold text-white">Qualifications</h3>
              </div>
              <div className="flex flex-wrap gap-1.5">
                {credentials.map((cred) => (
                  <Badge key={cred} variant="verified">
                    {cred}
                  </Badge>
                ))}
              </div>
            </section>
          )}

          {/* Expertise */}
          {courses.length > 0 && (
            <section className="space-y-3">
              <div className="flex items-center gap-2">
                <Building2 className="h-4 w-4 text-[#16C784]" />
                <h3 className="font-display text-sm font-bold text-white">Expertise</h3>
              </div>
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
            </section>
          )}

          {tutor.bio && (
            <p className="text-xs text-[#9AA4B2] leading-relaxed border-t border-white/[0.06] pt-4">
              {tutor.bio}
            </p>
          )}
        </div>

        {/* Footer */}
        <div className="sticky bottom-0 bg-[#11161C]/95 backdrop-blur border-t border-white/[0.1] px-6 py-4">
          <div className="flex items-center justify-between gap-3">
            <p className="text-[11px] text-[#9AA4B2]">
              Only verified tutors teach live in-app VALENCE classes.
            </p>
            <button type="button" onClick={onClose} className="v-btn-primary text-xs">
              Close
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
