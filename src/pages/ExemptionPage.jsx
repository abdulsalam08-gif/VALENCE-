import React, { useEffect, useMemo, useState } from 'react';
import { useSearchParams, Link } from 'react-router-dom';
import {
  Scale,
  GraduationCap,
  BookOpenCheck,
  Building2,
  Megaphone,
  ShieldCheck,
  Check,
  CheckCircle2,
  Award,
  ExternalLink,
  ArrowRight,
  Info,
} from 'lucide-react';
import { usePublicData } from '../context/PlatformContext';
import Badge from '../components/ui/Badge';

const BODY_ICONS = {
  ican: GraduationCap,
  acca: BookOpenCheck,
  cibn: Building2,
  citn: ShieldCheck,
  cipm: Megaphone,
};

const BODY_TINT = {
  ican: '#16C784',
  acca: '#3B82F6',
  cibn: '#F59E0B',
  citn: '#8B5CF6',
  cipm: '#EC4899',
};

/**
 * Programme-First Exemption Checker.
 * Students first pick the professional body / programme they want to write
 * (ICAN, ACCA, CIBN, CITN, CIPM), then choose their current qualification,
 * and get per-programme exemption results: recommended entry stage/level,
 * exempted papers, remaining requirements and official guidance.
 *
 * The selected body is mirrored to the ?body= query param so the homepage and
 * other pages can pre-select a body when linking in.
 */
export default function ExemptionPage() {
  const [searchParams, setSearchParams] = useSearchParams();
  const { settings, exemptionRules, allIcanCourses, otherBodies } = usePublicData();

  // Unified registry of every body VALENCE supports exemptions for.
  // OTHER_BODIES exposes exemptionRules / allCourses; normalise them to the
  // shared `rules` / `courses` keys used throughout this page.
  const bodies = useMemo(
    () => [
      {
        id: 'ican',
        name: 'ICAN',
        fullName: 'Institute of Chartered Accountants of Nigeria',
        rules: exemptionRules,
        courses: allIcanCourses,
        officialWebsite: settings.officialLinks?.icanWebsite || 'https://icanig.org/',
        badge: 'Nigeria · 3 Levels · 15 Papers',
        diets: 'May & November',
      },
      ...otherBodies.map((b) => ({
        ...b,
        rules: b.exemptionRules,
        courses: b.allCourses,
      })),
    ],
    [settings, exemptionRules, allIcanCourses, otherBodies]
  );

  const bodyParam = searchParams.get('body');
  const initialBodyId = bodies.some((b) => b.id === bodyParam)
    ? bodyParam
    : 'ican';
  const [selectedBodyId, setSelectedBodyId] = useState(initialBodyId);
  const body = bodies.find((b) => b.id === selectedBodyId) || bodies[0];
  const rules = body.rules || [];
  const courses = body.courses || [];

  // Keep the ?body= param in sync when the user switches bodies.
  const setBody = (id) => {
    setSelectedBodyId(id);
    const next = new URLSearchParams(searchParams);
    next.set('body', id);
    setSearchParams(next, { replace: true });
  };

  // Qualification = one of the body's exemption rules. Reset to the first rule
  // whenever the body changes.
  const [qualificationKey, setQualificationKey] = useState(rules[0]?.id);
  useEffect(() => {
    setQualificationKey(rules[0]?.id);
  }, [selectedBodyId]); // eslint-disable-line react-hooks/exhaustive-deps

  // Optional "already passed" refinement — resets when the body changes.
  const [priorPassed, setPriorPassed] = useState([]);
  useEffect(() => {
    setPriorPassed([]);
  }, [selectedBodyId]);

  const togglePrior = (code) => {
    setPriorPassed((prev) =>
      prev.includes(code) ? prev.filter((c) => c !== code) : [...prev, code]
    );
  };

  // Compute per-programme exemption results for the selected qualification.
  const results = useMemo(() => {
    const matchedRule =
      rules.find((r) => r.id === qualificationKey) || rules[rules.length - 1];
    if (!matchedRule) return null;
    const exemptedSet = new Set(matchedRule.exemptedCodes || []);
    const priorSet = new Set(priorPassed);
    const exemptedCourses = courses.filter((c) => exemptedSet.has(c.code));
    const passedCourses = courses.filter((c) => priorSet.has(c.code));
    const remainingCourses = courses.filter(
      (c) => !exemptedSet.has(c.code) && !priorSet.has(c.code)
    );
    return {
      rule: matchedRule,
      exemptedCourses,
      passedCourses,
      remainingCourses,
    };
  }, [qualificationKey, priorPassed, rules, courses]);

  const tint = BODY_TINT[body.id] || '#16C784';
  const Icon = BODY_ICONS[body.id] || Scale;

  return (
    <div className="bg-grid-fintech py-12 sm:py-16">
      <div className="v-container space-y-10 max-w-6xl">
        {/* Header */}
        <div className="space-y-3 text-center">
          <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
            EXEMPTIONS · ALL BODIES
          </span>
          <h1 className="font-display text-3xl sm:text-4xl font-bold text-white">
            Exemption &amp; Starting-Level Checker
          </h1>
          <p className="text-sm text-[#9AA4B2] max-w-2xl mx-auto leading-relaxed">
            Pick the professional body you want to write, choose your current
            qualification, and instantly see your recommended entry stage, exempted
            papers and remaining requirements across ICAN, ACCA, CIBN, CITN and
            CIPM.
          </p>
        </div>

        {/* Programme / body selector */}
        <div className="space-y-4">
          <p className="text-xs font-semibold uppercase tracking-wider text-[#667085]">
            1 · Choose your programme / professional body
          </p>
          <div className="flex flex-wrap items-center justify-center gap-2.5">
            {bodies.map((b) => {
              const BIcon = BODY_ICONS[b.id] || Scale;
              const active = selectedBodyId === b.id;
              return (
                <button
                  key={b.id}
                  type="button"
                  onClick={() => setBody(b.id)}
                  className={`inline-flex items-center gap-2 rounded-xl px-4 py-2.5 text-sm font-display font-semibold border transition-all ${
                    active
                      ? 'text-[#06130D] shadow-glow-sm'
                      : 'bg-[#11161C] text-[#C2C9D4] border-white/[0.08] hover:border-white/[0.2] hover:text-white'
                  }`}
                  style={active ? { backgroundColor: BODY_TINT[b.id], borderColor: BODY_TINT[b.id] } : undefined}
                >
                  <BIcon className="h-4 w-4" />
                  {b.name}
                </button>
              );
            })}
          </div>

          {/* Selected body context strip */}
          <div className="flex flex-wrap items-center justify-center gap-x-4 gap-y-1.5 text-xs text-[#9AA4B2]">
            <span className="inline-flex items-center gap-1.5">
              <span className="font-display font-bold text-white">{body.fullName}</span>
            </span>
            <span>· {body.badge}</span>
            <span>· Diets: {body.diets}</span>
          </div>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          {/* Left: qualification + prior-passed */}
          <div className="lg:col-span-6 space-y-8">
            <div className="space-y-4">
              <p className="text-xs font-semibold uppercase tracking-wider text-[#667085]">
                2 · Your current qualification
              </p>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {rules.map((rule) => {
                  const active = qualificationKey === rule.id;
                  return (
                    <button
                      key={rule.id}
                      type="button"
                      onClick={() => setQualificationKey(rule.id)}
                      className={`text-left rounded-2xl border p-4 transition-all ${
                        active
                          ? 'border-[#16C784]/60 bg-[#16C784]/[0.08]'
                          : 'border-white/[0.08] bg-[#11161C] hover:border-white/[0.2]'
                      }`}
                    >
                      <div className="flex items-start justify-between gap-2">
                        <span
                          className={`text-sm font-display font-bold ${active ? 'text-[#16C784]' : 'text-white'}`}
                        >
                          {rule.label}
                        </span>
                        {active && <Check className="h-4 w-4 text-[#16C784] shrink-0 mt-0.5" />}
                      </div>
                      <p className="text-[11px] text-[#9AA4B2] mt-1.5">
                        Starts at: <span className="text-[#C2C9D4] font-semibold">{rule.startingLevel}</span>
                      </p>
                    </button>
                  );
                })}
              </div>
            </div>

            {/* Optional already-passed refinement */}
            <div className="space-y-3">
              <p className="text-xs font-semibold uppercase tracking-wider text-[#667085]">
                3 · Papers you have already passed <span className="text-[#667085] font-normal">(optional)</span>
              </p>
              <p className="text-[11px] text-[#9AA4B2]">
                Tick any papers you have already passed to refine your remaining
                requirements. This refines the estimate only — the body confirms
                final exemptions.
              </p>
              <div className="flex flex-wrap gap-1.5">
                {courses.map((c) => {
                  const active = priorPassed.includes(c.code);
                  return (
                    <button
                      key={c.code}
                      type="button"
                      onClick={() => togglePrior(c.code)}
                      className={`inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1 text-[11px] font-display font-semibold transition-colors ${
                        active
                          ? 'border-[#16C784]/50 bg-[#16C784]/15 text-[#16C784]'
                          : 'border-white/[0.08] bg-[#0B0E11] text-[#C2C9D4] hover:border-white/[0.2]'
                      }`}
                    >
                      {active && <CheckCircle2 className="h-3 w-3" />}
                      {c.code}
                    </button>
                  );
                })}
              </div>
            </div>
          </div>

          {/* Right: results */}
          <div className="lg:col-span-6">
            <div className="rounded-2xl bg-[#11161C] border border-white/[0.10] p-6 sm:p-7 space-y-6 sticky top-6">
              {!results ? (
                <p className="text-sm text-[#9AA4B2]">
                  Select a qualification to see your exemption results.
                </p>
              ) : (
                <>
                  {/* Starting level */}
                  <div
                    className="rounded-2xl border p-5 space-y-2"
                    style={{ borderColor: `${tint}55`, backgroundColor: `${tint}12` }}
                  >
                    <div className="flex items-center gap-2">
                      <span
                        className="inline-flex h-9 w-9 items-center justify-center rounded-xl border"
                        style={{ borderColor: `${tint}55`, color: tint, backgroundColor: `${tint}15` }}
                      >
                        <Icon className="h-5 w-5" />
                      </span>
                      <div>
                        <p className="text-[10.5px] font-semibold uppercase tracking-wider" style={{ color: tint }}>
                          Recommended Entry
                        </p>
                        <p className="font-display text-lg font-bold text-white leading-tight">
                          {results.rule.startingLevel}
                        </p>
                      </div>
                    </div>
                    {results.rule.estimatedDuration && (
                      <p className="text-[11px] text-[#9AA4B2]">
                        Estimated duration: <span className="text-[#C2C9D4] font-semibold">{results.rule.estimatedDuration}</span>
                      </p>
                    )}
                    <Badge variant="verified">{body.name} Exemption Guidance</Badge>
                  </div>

                  {/* Exempted + remaining */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div className="rounded-xl bg-[#0B0E11] border border-[#16C784]/25 p-4 space-y-2">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#16C784] flex items-center gap-1.5">
                        <Award className="h-3.5 w-3.5" /> Exempted Papers
                      </p>
                      {results.exemptedCourses.length === 0 ? (
                        <p className="text-[11px] text-[#667085]">No automatic exemptions for this qualification.</p>
                      ) : (
                        <ul className="space-y-1.5">
                          {results.exemptedCourses.map((c) => (
                            <li key={c.code} className="flex items-center gap-2 text-xs text-[#D5DBE3]">
                              <CheckCircle2 className="h-3.5 w-3.5 text-[#16C784] shrink-0" />
                              <span className="font-display font-semibold text-[#16C784]">{c.code}</span>
                              <span className="text-[#9AA4B2]">· {c.title}</span>
                            </li>
                          ))}
                        </ul>
                      )}
                    </div>
                    <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-4 space-y-2">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#9AA4B2] flex items-center gap-1.5">
                        <Check className="h-3.5 w-3.5" /> Remaining Requirements
                      </p>
                      {results.remainingCourses.length === 0 ? (
                        <p className="text-[11px] text-[#667085]">
                          All papers covered — confirm final status with {body.name}.
                        </p>
                      ) : (
                        <ul className="space-y-1.5">
                          {results.remainingCourses.map((c) => (
                            <li key={c.code} className="flex items-center gap-2 text-xs text-[#D5DBE3]">
                              <span className="font-display font-semibold text-white">{c.code}</span>
                              <span className="text-[#9AA4B2]">· {c.title}</span>
                            </li>
                          ))}
                        </ul>
                      )}
                    </div>
                  </div>

                  {results.passedCourses.length > 0 && (
                    <p className="text-[11px] text-[#9AA4B2]">
                      Note: you marked <span className="font-semibold text-[#C2C9D4]">{results.passedCourses.length}</span> paper(s) as already passed — these are excluded from remaining requirements above.
                    </p>
                  )}

                  {/* Guidance */}
                  {results.rule.guidance && (
                    <div className="space-y-2">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#667085]">
                        Guidance
                      </p>
                      <p className="text-xs text-[#D5DBE3] leading-relaxed">{results.rule.guidance}</p>
                    </div>
                  )}

                  {/* Conditions / notes */}
                  {results.rule.conditions?.length > 0 && (
                    <div className="space-y-2">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#667085]">
                        Notes &amp; Requirements
                      </p>
                      <ul className="space-y-1.5">
                        {results.rule.conditions.map((cond, i) => (
                          <li key={i} className="flex items-start gap-2 text-xs text-[#D5DBE3]">
                            <Info className="h-3.5 w-3.5 text-[#16C784] shrink-0 mt-0.5" />
                            <span>{cond}</span>
                          </li>
                        ))}
                      </ul>
                    </div>
                  )}

                  {/* Official guidance + CTA */}
                  <div className="flex flex-wrap items-center justify-between gap-3 pt-2 border-t border-white/[0.08]">
                    <a
                      href={body.officialWebsite}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#16C784] hover:underline"
                    >
                      {body.name} official exemption guidance <ExternalLink className="h-3.5 w-3.5" />
                    </a>
                    <Link
                      to={body.id === 'ican' ? '/programmes/ican' : `/programmes/other/${body.id}`}
                      className="inline-flex items-center gap-1.5 v-btn-secondary text-xs"
                    >
                      Explore {body.name} programmes <ArrowRight className="h-3.5 w-3.5" />
                    </Link>
                  </div>

                  <p className="text-[10.5px] leading-relaxed text-[#667085]">
                    Advisory notice: this is an educational guidance estimate on
                    VALENCE. {body.name} ({body.fullName}) holds sole authority to
                    approve, modify or decline exemptions.
                  </p>
                </>
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
