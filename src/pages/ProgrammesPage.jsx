import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowRight, Calendar, Scale } from 'lucide-react';
import { usePublicData } from '../context/PlatformContext';
import Badge from '../components/ui/Badge';

export default function ProgrammesPage({ focusTertiary = false }) {
  const { atswaLevels, icanLevels } = usePublicData();

  // Derive live stage/paper counts for the two central-exam bodies from the data layer.
  const atswaStages = atswaLevels.map((l) => l.code).join(' · ');
  const atswaPapers = atswaLevels.reduce((n, l) => n + (l.courses?.length || 0), 0);
  const icanStages = icanLevels.map((l) => l.shortName).join(' · ');
  const icanPapers = icanLevels.reduce((n, l) => n + (l.courses?.length || 0), 0);

  // Exact programme order: ATSWA → ICAN → ACCA → CIBN → CITN → CIPM → CIS.
  const PROGRAMMES = [
    {
      code: 'ATSWA',
      name: 'Accounting Technician Scheme West Africa',
      category: 'Accounting Technician',
      summary:
        'West Africa’s technician-level accounting qualification. Work through ATS 1–3 building bookkeeping, accounting and business competence, with official two-day diets each March and September and result countdowns tracked live by VALENCE’s Central Examination Authority.',
      meta: `${atswaPapers} courses · 3 levels · 2-Day Diet (Mar & Sep)`,
      primary: { to: '/programmes/atswa', label: 'Explore ATSWA' },
      secondary: { to: '/programmes/atswa', label: 'Diet Timetable' },
    },
    {
      code: 'ICAN',
      name: 'Institute of Chartered Accountants of Nigeria',
      category: 'Chartered Accountancy',
      summary:
        'Nigeria’s flagship chartered accountancy qualification across Foundation, Skills and Professional stages. Examined in three-day diets each May and November, with official timetables and 30-day result countdowns managed by the Central Examination Authority.',
      meta: `${icanPapers} papers · 3 stages · 3-Day Diet (May & Nov)`,
      primary: { to: '/programmes/ican', label: 'Explore ICAN' },
      secondary: { to: '/programmes/ican/exemptions', label: 'Check Exemptions' },
    },
    {
      code: 'ACCA',
      name: 'Association of Certified Chartered Accountants',
      category: 'Global Chartered Accountancy',
      summary:
        'A globally recognised chartered accountancy qualification. Enter via the Applied Knowledge stage or claim exemptions from relevant prior qualifications, then progress through nine papers across three stages toward full membership.',
      meta: '9 papers · 3 stages · Global',
      primary: { to: '/programmes/other/acca', label: 'Explore ACCA' },
      secondary: { to: '/exemption', label: 'Exemption Check' },
    },
    {
      code: 'CIBN',
      name: 'Chartered Institute of Bankers of Nigeria',
      category: 'Banking & Finance',
      summary:
        'The banking and finance professional certification of Nigeria. Entry routes for graduates and practising bankers, with exemption guidance for relevant prior study and experience.',
      meta: 'Certification · Banking & Finance',
      primary: { to: '/programmes/other/cibn', label: 'Explore CIBN' },
      secondary: { to: '/exemption', label: 'Exemption Check' },
    },
    {
      code: 'CITN',
      name: 'Chartered Institute of Taxation of Nigeria',
      category: 'Taxation',
      summary:
        'The taxation profession qualification (ACTI) for accountants, law graduates and practising tax professionals, with structured entry and exemption routes into the profession.',
      meta: 'ACTI Qualification · Taxation',
      primary: { to: '/programmes/other/citn', label: 'Explore CITN' },
      secondary: { to: '/exemption', label: 'Exemption Check' },
    },
    {
      code: 'CIPM',
      name: 'Chartered Institute of Personnel Management of Nigeria',
      category: 'People & HR',
      summary:
        'The chartered qualification for human resources and people management in Nigeria, with entry paths for HR practitioners and management graduates.',
      meta: 'Certification · HR & People',
      primary: { to: '/programmes/other/cipm', label: 'Explore CIPM' },
      secondary: { to: '/exemption', label: 'Exemption Check' },
    },
    {
      code: 'CIS',
      name: 'Chartered Institute of Stockbrokers',
      category: 'Securities & Brokerage',
      summary:
        'The qualification for chartered stockbrokers and securities practitioners, covering brokerage, trading and capital-market operations.',
      meta: 'Securities & Brokerage Qualification',
      primary: { to: '/programmes/other', label: 'Explore CIS' },
      secondary: null,
    },
  ];

  return (
    <div className="divide-y divide-white/[0.06]">
      {/* Header & Subheading */}
      <section className="bg-grid-fintech py-14 sm:py-18">
        <div className="v-container space-y-5">
          <h1 className="font-display text-3xl sm:text-5xl font-bold text-white max-w-4xl">
            VALENCE PROGRAMMES &amp; CENTRAL EXAM AUTHORITY
          </h1>
          <p className="text-sm sm:text-base text-[#9AA4B2] max-w-2xl">
            Programmes, Official Diet Timetables &amp; Result Countdowns.
          </p>
          <p className="text-xs sm:text-sm text-[#667085] max-w-2xl">
            A single, scannable catalogue of the seven professional programmes supported on VALENCE — each with its stages, official diet/exam schedule and the syllabus or exemption action you need to get started.
          </p>
        </div>
      </section>

      {/* Coursera-styled Programme Catalogue */}
      <section className="py-14 bg-[#0D1116]">
        <div className="v-container space-y-8">
          <div className="max-w-3xl space-y-2">
            <Badge variant="official">PROGRAMME CATALOGUE</Badge>
            <h2 className="font-display text-xl sm:text-2xl font-bold text-white">
              Seven Professional Programmes, One Clear Path
            </h2>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
            {PROGRAMMES.map((p) => (
              <div
                key={p.code}
                className="v-card-hover p-6 flex flex-col gap-4"
              >
                {/* Programme identity */}
                <div className="flex items-center justify-between gap-3">
                  <div className="h-12 w-12 rounded-xl bg-[#16C784]/15 border border-[#16C784]/30 flex items-center justify-center shrink-0">
                    <span className="font-display font-bold text-[#16C784] text-sm">{p.code}</span>
                  </div>
                  <span className="text-[10px] font-semibold uppercase tracking-wider text-[#9AA4B2] bg-[#0B0E11] border border-white/[0.06] rounded-full px-2.5 py-1">
                    {p.category}
                  </span>
                </div>

                {/* Acronym + full body name */}
                <div className="space-y-1">
                  <h3 className="font-display text-lg font-bold text-white">{p.code}</h3>
                  <p className="text-[11.5px] font-medium text-[#16C784]">{p.name}</p>
                </div>

                {/* Focus summary */}
                <p className="text-[11.5px] leading-relaxed text-[#9AA4B2]">{p.summary}</p>

                {/* Stages / papers / diet meta */}
                <div className="mt-1 flex items-center gap-2 rounded-xl bg-[#0B0E11] border border-white/[0.06] px-3 py-2">
                  {p.code === 'ATSWA' || p.code === 'ICAN' ? (
                    <Calendar className="h-3.5 w-3.5 text-[#16C784] shrink-0" />
                  ) : (
                    <Scale className="h-3.5 w-3.5 text-[#16C784] shrink-0" />
                  )}
                  <span className="text-[11px] font-semibold text-[#D5DBE3]">{p.meta}</span>
                </div>

                {/* Actions */}
                <div className="mt-auto pt-2 border-t border-white/[0.06] flex flex-wrap gap-2">
                  <Link to={p.primary.to} className="v-btn-primary text-[11px] py-2 px-3.5">
                    {p.primary.label} <ArrowRight className="h-3.5 w-3.5" />
                  </Link>
                  {p.secondary && (
                    <Link
                      to={p.secondary.to}
                      className="v-btn-secondary text-[11px] py-2 px-3.5"
                    >
                      {p.secondary.label}
                    </Link>
                  )}
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>
    </div>
  );
}
