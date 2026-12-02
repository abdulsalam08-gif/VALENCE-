import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRight,
  ArrowUpRight,
  BookOpen,
  Trophy,
  ShoppingBag,
  Megaphone,
  Calendar,
  CheckCircle2,
  ChevronDown,
  ShieldCheck,
  MessageCircle,
  ExternalLink,
  MapPin,
  Clock,
  Scale,
  Building2,
  Briefcase,
} from 'lucide-react';
import { usePublicData } from '../context/PlatformContext';
import AnimatedCounter from '../components/ui/AnimatedCounter';
import CountdownTimer from '../components/ui/CountdownTimer';
import Badge from '../components/ui/Badge';
import VerifiedTutorCard from '../components/VerifiedTutorCard';
import { formatNaira } from '../lib/pricing';
import { getSessionLifecycle } from '../lib/examSchedule';

// Hero featured promo carousel (Coursera-style hero offer cards).
const HERO_PROMOS = [
  {
    id: 'atswa',
    eyebrow: 'ATSWA · March 2027 Diet',
    headline: 'ATSWA prep, structured around the official diet',
    body: 'ATS 1, ATS 2 & ATS 3 study packs, timetables and a live result clock — everything for the March 2027 sitting.',
    cta: 'Explore ATSWA Programmes',
    to: '/programmes/atswa',
    gradient: 'from-[#16C784]/25 to-[#0D1116]',
    accent: '#16C784',
  },
  {
    id: 'ican',
    eyebrow: 'ICAN · May 2027 Diet',
    headline: 'ICAN Foundation to Professional, one level at a time',
    body: 'Four Foundation, six Skills and five Professional papers with exemption guidance and verified in-app tuition.',
    cta: 'Explore ICAN Programmes',
    to: '/programmes/ican',
    gradient: 'from-[#3B82F6]/25 to-[#0D1116]',
    accent: '#3B82F6',
  },
  {
    id: 'competition',
    eyebrow: 'National Flagship Tournament',
    headline: 'Compete for the ₦500,000 podium prize pool',
    body: 'The VALENCE National Inter-School Challenge unites candidates across Nigerian universities for the top prizes.',
    cta: 'Register for the Challenge',
    to: '/competitions',
    gradient: 'from-[#F59E0B]/25 to-[#0D1116]',
    accent: '#F59E0B',
  },
];

// Professional bodies whose qualifications VALENCE prepares candidates for.
const BODIES_GRID = [
  { code: 'ATSWA', name: 'Association of Accountants and Tax Administrators', route: '/programmes/atswa', tint: '#16C784' },
  { code: 'ICAN', name: 'Institute of Chartered Accountants of Nigeria', route: '/programmes/ican', tint: '#16C784' },
  { code: 'ACCA', name: 'Association of Chartered Certified Accountants', route: '/programmes', tint: '#3B82F6' },
  { code: 'CIMA', name: 'Chartered Institute of Management Accountants', route: '/programmes', tint: '#F59E0B' },
  { code: 'CITN', name: 'Chartered Institute of Taxation of Nigeria', route: '/programmes', tint: '#8B5CF6' },
  { code: 'ICSAN', name: 'Institute of Chartered Secretaries & Administrators', route: '/programmes', tint: '#EC4899' },
];

// Bodies with a live VALENCE exemption checker (/exemption?body=<id>).
const EXEMPTION_BODIES = [
  { code: 'ICAN', id: 'ican' },
  { code: 'ACCA', id: 'acca' },
  { code: 'CIBN', id: 'cibn' },
  { code: 'CIPM', id: 'cipm' },
  { code: 'CITN', id: 'citn' },
];

export default function HomePage() {
  const {
    isHydrating,
    settings,
    sessions,
    tuitionCentres,
    tutors,
    opportunities,
    events,
    testimonials,
    statistics,
    faqs,
    candidateFaqs,
    competitionDivisions,
    competitionReward,
    universityCounts,
    products,
    announcements,
  } = usePublicData();

  // Hero promo carousel + live session clock
  const heroSessions = sessions.slice(0, 3);
  const [activeSessionIdx, setActiveSessionIdx] = useState(0);
  const [faqTab, setFaqTab] = useState('candidate');
  const [openFaq, setOpenFaq] = useState(0);
  const [promoIdx, setPromoIdx] = useState(0);
  const activeSession = heroSessions[activeSessionIdx] || heroSessions[0];
  const lifecycle = getSessionLifecycle(activeSession);
  const activePromo = HERO_PROMOS[promoIdx];

  // Ecosystem blocks — the wider VALENCE offerings, in one scannable section.
  const ecosystemBlocks = [
    {
      id: 'challenge',
      icon: Trophy,
      accent: '#F59E0B',
      title: 'National Inter-School Challenge',
      stat: `₦${competitionReward.totalPodiumPool.toLocaleString()} podium pool`,
      desc: `A national inter-school tournament across ${competitionDivisions.length} divisions testing accounting, finance, tax, audit and related fields — ₦${competitionReward.firstPrize.toLocaleString()} for 1st place.`,
      cta: { label: 'Join the Challenge', to: '/competitions' },
    },
    {
      id: 'store',
      icon: ShoppingBag,
      accent: '#16C784',
      title: 'Study Packs & Marketplace Store',
      stat: `${products.length} study items`,
      desc: `Per-course ATSWA past questions (₦${settings.atswaPastQuestionPerCourse.toLocaleString()}), ICAN Pathfinder papers (₦${settings.icanPastQuestionPerCourse.toLocaleString()}) and study packs with automatic discounts and campus delivery.`,
      cta: { label: 'Browse the Store', to: '/store' },
    },
    {
      id: 'careers',
      icon: Briefcase,
      accent: '#3B82F6',
      title: 'Career & Internship Opportunities',
      stat: `${opportunities.length} verified listings`,
      desc: 'Admin-verified scholarships, internships, NYSC placements, graduate trainee and audit, tax and finance roles with instant in-app deadline alerts.',
      cta: { label: 'Explore Opportunities', to: '/opportunities' },
    },
    {
      id: 'community',
      icon: MessageCircle,
      accent: '#8B5CF6',
      title: 'Community & Announcements',
      stat: `${announcements.length} official notices`,
      desc: 'Join subject forums, diet study groups and controlled announcement audiences, with official exam, store and competition updates posted live in-app.',
      cta: { label: 'Enter Community', to: '/community' },
    },
  ];

  const goPromo = (dir) => setPromoIdx((i) => (i + dir + HERO_PROMOS.length) % HERO_PROMOS.length);

  return (
    <div className="divide-y divide-white/[0.06]">
      {/* 1. HERO — broad finance & accounting ecosystem framing + featured promo card */}
      <section className="relative overflow-hidden bg-grid-fintech pt-10 pb-16 sm:pt-16 sm:pb-24">
        <div
          aria-hidden="true"
          className="pointer-events-none absolute -top-36 left-1/2 -translate-x-1/2 h-[420px] w-[780px] rounded-full bg-[#16C784]/[0.12] blur-[130px]"
        />
        <div
          aria-hidden="true"
          className="pointer-events-none absolute bottom-0 right-0 h-[260px] w-[380px] rounded-full bg-[#16C784]/[0.06] blur-[110px]"
        />

        <div className="v-container relative">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-12 items-center">
            {/* Left: headline + quick actions */}
            <div className="lg:col-span-6 max-w-2xl space-y-6 animate-fade-up">
              <h1 className="font-display text-3xl sm:text-5xl lg:text-[54px] font-bold leading-[1.08] tracking-tight text-white">
                The complete finance &amp; accounting ecosystem.{' '}
                <span className="text-[#16C784]">
                  Learning, opportunities, connection and careers all in one place.
                </span>
              </h1>

              <p className="text-sm sm:text-base lg:text-[17px] leading-relaxed text-[#9AA4B2] max-w-xl">
                VALENCE is a broad finance and accounting platform. Here, you can master financial
                accounting, management accounting, audit &amp; assurance, taxation and corporate
                finance and more, and also progress through professional qualifications including
                ATSWA and ICAN. compete nationally, connect with great opportunities and people, and
                build a real career.
              </p>

              <div className="flex flex-wrap items-center gap-3 pt-1">
                <Link to="/programmes" className="v-btn-primary px-5 py-3 text-xs sm:text-sm">
                  <BookOpen className="h-4 w-4" />
                  Browse Programmes
                  <ArrowRight className="h-4 w-4" />
                </Link>
                <Link to="/store" className="v-btn-secondary px-5 py-3 text-xs sm:text-sm">
                  <ShoppingBag className="h-4 w-4 text-[#16C784]" />
                  Browse the Store
                </Link>
                <Link to="/competitions" className="v-btn-secondary px-5 py-3 text-xs sm:text-sm">
                  <Trophy className="h-4 w-4 text-[#16C784]" />
                  Join the Challenge
                </Link>
              </div>
            </div>

            {/* Right: featured promo carousel */}
            <div className="lg:col-span-6">
              <div className="v-glass-card p-4 sm:p-5 space-y-4">
                <div className="flex items-center justify-between">
                  <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
                    Featured
                  </span>
                  <div className="flex items-center gap-1.5">
                    <button
                      type="button"
                      onClick={() => goPromo(-1)}
                      aria-label="Previous offer"
                      className="h-7 w-7 rounded-lg bg-[#0B0E11] border border-white/[0.08] text-[#9AA4B2] hover:text-white text-xs"
                    >
                      ‹
                    </button>
                    <button
                      type="button"
                      onClick={() => goPromo(1)}
                      aria-label="Next offer"
                      className="h-7 w-7 rounded-lg bg-[#0B0E11] border border-white/[0.08] text-[#9AA4B2] hover:text-white text-xs"
                    >
                      ›
                    </button>
                  </div>
                </div>

                <div
                  key={activePromo.id}
                  className="rounded-2xl bg-gradient-to-br border border-white/[0.08] overflow-hidden"
                >
                  <div
                    className={`relative h-32 bg-gradient-to-br ${activePromo.gradient} overflow-hidden`}
                  >
                    <div
                      aria-hidden="true"
                      className="pointer-events-none absolute -top-8 right-4 h-28 w-28 rounded-full blur-2xl"
                      style={{ backgroundColor: activePromo.accent, opacity: 0.3 }}
                    />
                    <div className="relative h-full flex flex-col justify-between p-5">
                      <span
                        className="inline-flex w-fit items-center justify-center rounded-full px-3 py-1 text-[11px] font-display font-bold text-[#06130D]"
                        style={{ backgroundColor: activePromo.accent }}
                      >
                        {activePromo.eyebrow}
                      </span>
                      {/* Live result clock on the ATSWA promo */}
                      {activePromo.id === 'atswa' && lifecycle.countdownTarget && (
                        <div className="flex items-center gap-2 text-[11px] text-white/90">
                          <CountdownTimer targetDate={lifecycle.countdownTarget} />
                        </div>
                      )}
                    </div>
                  </div>
                  <div className="p-5 space-y-3">
                    <h2 className="font-display text-lg font-bold leading-snug text-white">
                      {activePromo.headline}
                    </h2>
                    <p className="text-xs leading-relaxed text-[#9AA4B2]">{activePromo.body}</p>
                    <Link to={activePromo.to} className="v-btn-primary text-xs py-2.5 w-full">
                      {activePromo.cta}
                      <ArrowRight className="h-4 w-4" />
                    </Link>
                  </div>
                </div>

                <div className="flex justify-center gap-1.5">
                  {HERO_PROMOS.map((p, idx) => (
                    <button
                      key={p.id}
                      type="button"
                      onClick={() => setPromoIdx(idx)}
                      aria-label={`Offer ${idx + 1}`}
                      className={`h-1.5 rounded-full transition-all ${
                        promoIdx === idx ? 'w-6 bg-[#16C784]' : 'w-1.5 bg-white/20'
                      }`}
                    />
                  ))}
                </div>
              </div>
            </div>
          </div>

          {/* STATISTICS & ACHIEVEMENTS BAR */}
          <div className="mt-14 grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3.5">
            {statistics.map((stat) => (
              <div key={stat.id} className="v-card p-4 hover:border-white/[0.14]">
                <div className="text-2xl sm:text-3xl font-bold text-[#16C784]">
                  <AnimatedCounter value={stat.value} prefix={stat.prefix} suffix={stat.suffix} />
                </div>
                <p className="mt-1 text-xs font-semibold text-[#F4F6F9]">{stat.label}</p>
                <p className="mt-0.5 text-[11px] text-[#667085] leading-snug">{stat.detail}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* 2. THE VALENCE ECOSYSTEM — wider offerings in one scannable section */}
      <section id="ecosystem" className="py-16 sm:py-22 bg-[#0D1116]">
        <div className="v-container space-y-8">
          <div className="max-w-2xl space-y-2.5">
            <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
              THE VALENCE ECOSYSTEM
            </span>
            <h2 className="font-display text-2xl sm:text-4xl font-bold text-white">
              One platform, four pillars of opportunity
            </h2>
            <p className="text-sm sm:text-base text-[#9AA4B2]">
              Beyond exam tuition, VALENCE is a living ecosystem for learning, competing, buying
              study materials and building a finance career.
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
            {ecosystemBlocks.map((block) => {
              const Icon = block.icon;
              return (
                <Link
                  key={block.id}
                  to={block.cta.to}
                  className="v-card-hover p-6 flex flex-col justify-between gap-4 group"
                >
                  <div className="space-y-3">
                    <div className="flex items-center justify-between gap-2">
                      <span
                        className="inline-flex h-11 w-11 items-center justify-center rounded-xl border border-white/[0.08] bg-[#11161C]"
                        style={{ color: block.accent }}
                      >
                        <Icon className="h-5 w-5" />
                      </span>
                      <Badge variant="neutral">{block.stat}</Badge>
                    </div>
                    <h3 className="font-display text-lg font-bold text-white group-hover:text-[#16C784] transition-colors">
                      {block.title}
                    </h3>
                    <p className="text-xs leading-relaxed text-[#9AA4B2]">{block.desc}</p>
                  </div>
                  <span className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#F4F6F9] group-hover:text-[#16C784] transition-colors">
                    {block.cta.label} <ArrowUpRight className="h-3.5 w-3.5" />
                  </span>
                </Link>
              );
            })}
          </div>
        </div>
      </section>

      {/* 3. LEARN FROM PROFESSIONAL BODIES — professional qualification partners */}
      <section className="py-16 sm:py-22">
        <div className="v-container space-y-8">
          <div className="max-w-2xl space-y-2.5">
            <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
              PROFESSIONAL BODIES
            </span>
            <h2 className="font-display text-2xl sm:text-4xl font-bold text-white">
              Learn from Professional Bodies
            </h2>
            <p className="text-sm text-[#9AA4B2]">
              VALENCE prepares candidates for ATSWA and ICAN, and guides aspirants across
              international and specialist finance qualifications.
            </p>
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-4">
            {BODIES_GRID.map((body) => (
              <Link
                key={body.code}
                to={body.route}
                className="v-card-hover group p-5 flex flex-col items-center text-center gap-3"
              >
                <span
                  className="inline-flex h-12 w-12 items-center justify-center rounded-2xl font-display text-sm font-bold text-[#06130D]"
                  style={{ backgroundColor: body.tint }}
                >
                  {body.code.slice(0, 3)}
                </span>
                <span className="text-sm font-bold text-white group-hover:text-[#16C784] transition-colors">
                  {body.code}
                </span>
                <span className="text-[10.5px] leading-snug text-[#9AA4B2] line-clamp-2">
                  {body.name}
                </span>
              </Link>
            ))}
          </div>
        </div>
      </section>

      {/* 4. FEATURED VERIFIED TUTORS — Coursera instructor cards */}
      <section className="py-16 sm:py-22 bg-[#0D1116]">
        <div className="v-container space-y-12">
          <div className="space-y-6">
            <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-3">
              <div>
                <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
                  VERIFIED FACULTY
                </span>
                <h3 className="mt-1 font-display text-2xl font-bold text-white">
                  Top VALENCE Tutors
                </h3>
                <p className="text-xs text-[#9AA4B2] mt-1">
                  ATSWA tutors hold verified AAT+; ICAN tutors hold BOTH compulsory AAT &amp; ACA
                  certificates + pass our timed 20-question assessment.
                </p>
              </div>
              <Link to="/portal/tutor" className="v-btn-secondary text-xs self-start">
                Tutor Requirements <ArrowUpRight className="h-3.5 w-3.5" />
              </Link>
            </div>

            {tutors.length === 0 ? (
              <div className="v-card p-6 sm:p-7 flex flex-col lg:flex-row lg:items-center justify-between gap-5">
                <div className="space-y-2 max-w-2xl">
                  <Badge variant="green">FACULTY ONBOARDING OPEN</Badge>
                  <h4 className="font-display text-lg font-bold text-white">
                    Join VALENCE&apos;s Verified In-App Accounting Faculty
                  </h4>
                  <p className="text-xs text-[#9AA4B2] leading-relaxed">
                    Only real, manually verified tutors appear here. ATSWA tutors upload at least an
                    AAT certificate; ICAN tutors upload both AAT and ACA certificates to private
                    storage and complete our 20-question, 45-minute qualifying test before teaching
                    live in-app classes.
                  </p>
                </div>
                <Link
                  to="/portal/tutor?mode=register"
                  className="v-btn-primary text-xs shrink-0 self-start lg:self-center"
                >
                  Apply as a Verified Tutor <ArrowRight className="h-4 w-4" />
                </Link>
              </div>
            ) : (
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                {tutors.map((t) => (
                  <VerifiedTutorCard key={t.id} tutor={t} />
                ))}
              </div>
            )}
          </div>
        </div>
      </section>

      {/* 5. TUITION CENTRES & SPONSORED — Coursera location/partner cards */}
      <section className="py-16 sm:py-22">
        <div className="v-container space-y-8">
          <div className="flex flex-col lg:flex-row lg:items-end justify-between gap-5">
            <div className="space-y-2 max-w-2xl">
              <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
                PHYSICAL CENTRES, TEXTBOOK AUTHORS &amp; BOOK VENDORS · VALENCE ADVERTISE
              </span>
              <h2 className="font-display text-2xl sm:text-3xl font-bold text-white">
                Physical Tuition Centres, Author Textbooks &amp; Verified Book Vendors
              </h2>
              <p className="text-xs sm:text-sm text-[#9AA4B2]">
                Verified <strong className="text-white">physical (in-person) tuition centres</strong>,{' '}
                <strong className="text-white">accounting textbook authors</strong> and{' '}
                <strong className="text-white">verified textbook vendors</strong> advertise in-app at{' '}
                <strong className="text-[#16C784]">{formatNaira(settings.adWeeklyRate)}/week</strong>{' '}
                (all online tuition is taken directly in-app with VALENCE-verified tutors). Paid slots
                carry clear <strong className="text-[#EA3943]">Sponsored</strong> badges.
              </p>
            </div>
            <div className="flex flex-wrap gap-2.5">
              <Link to="/tuition-centres" className="v-btn-secondary text-xs">
                Centres &amp; Textbook Vendors
              </Link>
              <Link to="/advertise" className="v-btn-primary text-xs">
                <Megaphone className="h-3.5 w-3.5" /> Advertise In-App ({formatNaira(settings.adWeeklyRate)}/wk)
              </Link>
            </div>
          </div>

          {tuitionCentres.length === 0 ? (
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
              {[
                {
                  badge: 'Physical Centres · Custom Cost Schedule',
                  title: 'Verified Physical Tuition Centres',
                  desc: `List your in-person classroom venue by city and state at ${formatNaira(settings.adWeeklyRate)}/week and publish your verified tuition cost implication so students who unlock a level see your exact rates directly.`,
                },
                {
                  badge: 'In-App Enquiry + Checkout',
                  title: 'Accounting Textbook Authors',
                  desc: `Promote original ICAN, ATSWA, IFRS, tax, costing, and audit textbooks you publish at ${formatNaira(settings.adWeeklyRate)}/week, with built-in in-app student enquiries and optional Paystack checkout.`,
                },
                {
                  badge: 'Genuine Editions Only',
                  title: 'Verified Textbook Vendors & Bookshops',
                  desc: `Showcase authentic accounting textbooks to candidates nationwide at ${formatNaira(settings.adWeeklyRate)}/week, backed by in-app buyer enquiries, optional Paystack checkout, and zero-piracy protection.`,
                },
              ].map((slot) => (
                <div key={slot.title} className="v-card-hover p-6 flex flex-col justify-between gap-4">
                  <div className="space-y-2.5">
                    <Badge variant="green">{slot.badge}</Badge>
                    <h3 className="font-display text-lg font-bold text-white">{slot.title}</h3>
                    <p className="text-xs leading-relaxed text-[#9AA4B2]">{slot.desc}</p>
                  </div>
                  <Link
                    to="/advertise"
                    className="inline-flex items-center gap-1 text-xs font-semibold text-[#16C784] hover:underline pt-2 border-t border-white/[0.06]"
                  >
                    Apply In-App ({formatNaira(settings.adWeeklyRate)}/Week) <ArrowRight className="h-3.5 w-3.5" />
                  </Link>
                </div>
              ))}
            </div>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              {tuitionCentres.map((centre) => (
                <div key={centre.id} className="v-card-hover p-5 flex flex-col justify-between gap-4">
                  <div className="space-y-2.5">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div className="flex items-center gap-2">
                        {centre.verified && <Badge variant="verified">Verified Physical Centre</Badge>}
                        <Badge variant="neutral">{centre.schedule || centre.mode}</Badge>
                      </div>
                      {centre.sponsored && <Badge variant="sponsored">{centre.adLabel}</Badge>}
                    </div>
                    <div className="flex items-start gap-3">
                      <span className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#0B0E11] border border-white/[0.08] text-[#16C784]">
                        <Building2 className="h-5 w-5" />
                      </span>
                      <div>
                        <h3 className="font-display text-base font-bold text-white">{centre.name}</h3>
                        <p className="text-xs text-[#9AA4B2] inline-flex items-center gap-1">
                          <MapPin className="h-3 w-3 text-[#16C784]" /> {centre.location}
                        </p>
                      </div>
                    </div>
                    <p className="text-xs text-[#9AA4B2] leading-relaxed">{centre.description}</p>
                  </div>
                  <div className="flex flex-wrap items-center justify-between gap-2 border-t border-white/[0.06] pt-3">
                    <div className="flex flex-wrap gap-1.5">
                      {centre.programmes.map((p) => (
                        <span
                          key={p}
                          className="rounded-md bg-[#0B0E11] border border-white/[0.07] px-2 py-0.5 text-[10.5px] text-[#C2C9D4]"
                        >
                          {p}
                        </span>
                      ))}
                    </div>
                    <Link to="/tuition-centres" className="text-xs font-semibold text-[#16C784] hover:underline">
                      View Profile →
                    </Link>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </section>

      {/* 6. OPPORTUNITIES + UPCOMING CLASSES & EVENTS — two-column feed */}
      <section className="py-16 sm:py-22 bg-[#0D1116]">
        <div className="v-container grid grid-cols-1 lg:grid-cols-2 gap-8">
          <div className="space-y-5">
            <div className="flex items-end justify-between gap-3">
              <div>
                <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
                  FOR YOU
                </span>
                <h2 className="mt-1 font-display text-2xl font-bold text-white">
                  Scholarships, Internships &amp; Careers
                </h2>
              </div>
              <Link to="/opportunities" className="text-xs font-semibold text-[#16C784] hover:underline">
                See all →
              </Link>
            </div>
            <div className="space-y-3">
              {opportunities.length === 0 ? (
                <div className="v-card p-6 space-y-3">
                  <Badge variant="green">VERIFIED BOARD ONLY</Badge>
                  <h3 className="font-display text-base font-bold text-white">
                    Scholarships, Internships &amp; Graduate Audit Openings Publish Here Live
                  </h3>
                  <p className="text-xs leading-relaxed text-[#9AA4B2]">
                    Every scholarship, undergraduate internship, NYSC placement, workshop, and
                    graduate accounting role is reviewed by VALENCE administrators before
                    publication, with instant in-app alerts for members.
                  </p>
                  <div className="flex flex-wrap gap-2.5 pt-1">
                    <Link to="/opportunities" className="v-btn-secondary text-xs py-2 px-3">
                      Explore Categories
                    </Link>
                  </div>
                </div>
              ) : (
                opportunities.map((opp) => (
                  <Link key={opp.id} to="/opportunities" className="v-card-hover p-4 block space-y-2">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <Badge variant="green">{opp.category}</Badge>
                      <Badge variant="red">Deadline: {opp.deadline}</Badge>
                    </div>
                    <h3 className="font-display text-sm sm:text-base font-bold text-white">
                      {opp.title}
                    </h3>
                    <p className="text-xs text-[#C2C9D4]">{opp.organisation}</p>
                    <p className="text-[11.5px] text-[#9AA4B2] line-clamp-2">{opp.eligibility}</p>
                  </Link>
                ))
              )}
            </div>
          </div>

          <div className="space-y-5">
            <div className="flex items-end justify-between gap-3">
              <div>
                <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
                  ACADEMIC CALENDAR
                </span>
                <h2 className="mt-1 font-display text-2xl font-bold text-white">
                  Upcoming Classes, Webinars &amp; Events
                </h2>
              </div>
              <Link to="/programmes" className="text-xs font-semibold text-[#16C784] hover:underline">
                Diet timetables →
              </Link>
            </div>
            <div className="space-y-3">
              {events.map((ev) => (
                <div key={ev.id} className="v-card p-4 space-y-2">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <Badge variant="neutral">{ev.type}</Badge>
                    <span className="text-xs font-medium text-[#16C784] inline-flex items-center gap-1">
                      <Calendar className="h-3.5 w-3.5" /> {ev.date}
                    </span>
                  </div>
                  <h3 className="font-display text-sm sm:text-base font-bold text-white">
                    {ev.title}
                  </h3>
                  <div className="flex flex-wrap items-center justify-between gap-2 text-[11.5px] text-[#9AA4B2]">
                    <span>
                      {ev.programme} · {ev.mode}
                    </span>
                    <span className="text-[#C2C9D4] font-medium">{ev.access}</span>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      </section>

      {/* 7. THE VALENCE STANDARD — testimonials / learner stories */}
      <section className="py-16 sm:py-20">
        <div className="v-container space-y-8">
          <div className="max-w-xl">
            <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
              THE VALENCE STANDARD
            </span>
            <h2 className="mt-1 font-display text-2xl sm:text-3xl font-bold text-white">
              Built on Transparency, Verification &amp; Trust
            </h2>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-5">
            {testimonials.map((item) => (
              <div key={item.id} className="v-card p-6 flex flex-col justify-between gap-5">
                <p className="text-sm leading-relaxed text-[#D5DBE3]">{item.quote}</p>
                <div className="border-t border-white/[0.06] pt-3.5">
                  <p className="font-display text-sm font-bold text-white">{item.name}</p>
                  <p className="text-xs text-[#16C784]">{item.role}</p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* 8. FAQ — candidate guide + platform FAQs */}
      <section id="faq" className="py-16 sm:py-22 bg-[#0D1116]">
        <div className="v-container max-w-4xl space-y-8">
          <div className="text-center space-y-3">
            <span className="text-xs font-semibold uppercase tracking-widest text-[#16C784]">
              FREQUENTLY ASKED QUESTIONS
            </span>
            <h2 className="font-display text-2xl sm:text-4xl font-bold text-white">
              Candidate Guide &amp; Platform FAQs
            </h2>
            <div className="inline-flex flex-wrap justify-center rounded-2xl bg-[#11161C] border border-white/[0.08] p-1.5 gap-1">
              <button
                type="button"
                onClick={() => {
                  setFaqTab('candidate');
                  setOpenFaq(0);
                }}
                className={`rounded-xl px-4 py-2 text-xs font-display font-bold transition-all ${
                  faqTab === 'candidate'
                    ? 'bg-[#16C784] text-[#06130D] shadow-glow-sm'
                    : 'text-[#9AA4B2] hover:text-white'
                }`}
              >
                ICAN Programme: 10 Candidate FAQs
              </button>
              <button
                type="button"
                onClick={() => {
                  setFaqTab('platform');
                  setOpenFaq(0);
                }}
                className={`rounded-xl px-4 py-2 text-xs font-display font-bold transition-all ${
                  faqTab === 'platform'
                    ? 'bg-[#16C784] text-[#06130D] shadow-glow-sm'
                    : 'text-[#9AA4B2] hover:text-white'
                }`}
              >
                VALENCE Platform, Schedules &amp; Rewards ({faqs.length})
              </button>
            </div>
          </div>

          <div className="space-y-3">
            {(faqTab === 'candidate' ? candidateFaqs : faqs).map((item, idx) => {
              const isOpen = openFaq === idx;
              return (
                <div key={item.q} className="v-card overflow-hidden">
                  <button
                    type="button"
                    onClick={() => setOpenFaq(isOpen ? -1 : idx)}
                    aria-expanded={isOpen}
                    className="w-full flex items-center justify-between gap-4 px-5 py-4 text-left hover:bg-white/[0.02] transition-colors"
                  >
                    <span className="font-display text-sm sm:text-base font-semibold text-[#F4F6F9]">
                      {item.num ? `${item.num}. ${item.q}` : item.q}
                    </span>
                    <ChevronDown
                      className={`h-4 w-4 shrink-0 text-[#16C784] transition-transform duration-200 ${
                        isOpen ? 'rotate-180' : ''
                      }`}
                    />
                  </button>
                  {isOpen && (
                    <div className="px-5 pb-5 text-xs sm:text-sm leading-relaxed text-[#9AA4B2] border-t border-white/[0.05] pt-3 space-y-2.5">
                      <p>{item.a}</p>
                      {item.bullets && (
                        <ul className="space-y-1.5 text-[#D5DBE3]">
                          {item.bullets.map((b) => (
                            <li key={b} className="flex items-start gap-2 text-xs sm:text-sm">
                              <CheckCircle2 className="h-4 w-4 text-[#16C784] shrink-0 mt-0.5" />
                              <span>{b}</span>
                            </li>
                          ))}
                        </ul>
                      )}
                      {item.links && (
                        <div className="flex flex-wrap gap-2.5 pt-1">
                          {item.links.map((lnk) => (
                            <a
                              key={lnk.url}
                              href={lnk.url}
                              target="_blank"
                              rel="noopener noreferrer"
                              className="inline-flex items-center gap-1.5 rounded-xl bg-[#0B0E11] border border-[#16C784]/35 hover:border-[#16C784] px-3.5 py-2 text-xs font-semibold text-[#16C784] transition-colors"
                            >
                              {lnk.label} <ExternalLink className="h-3.5 w-3.5" />
                            </a>
                          ))}
                        </div>
                      )}
                      {item.tagline && (
                        <p className="font-display text-sm sm:text-base font-bold italic text-[#16C784] pt-1">
                          {item.tagline}
                        </p>
                      )}
                    </div>
                  )}
                </div>
              );
            })}
          </div>

          <div className="flex flex-wrap items-center justify-center gap-3 pt-1">
            <Link to="/programmes/ican/guide" className="v-btn-secondary text-xs">
              Open Full Candidate Guide Page <ArrowRight className="h-3.5 w-3.5 text-[#16C784]" />
            </Link>
            <Link to="/exemption" className="v-btn-primary text-xs">
              <Scale className="h-3.5 w-3.5" />
              Check My Starting Level &amp; Exemptions
            </Link>
          </div>

          <div className="flex flex-wrap items-center justify-center gap-2 pt-2">
            <span className="text-[11px] font-semibold uppercase tracking-wider text-[#667085]">
              Exemption pathways across
            </span>
            {EXEMPTION_BODIES.map((b) => (
              <Link
                key={b.id}
                to={`/exemption?body=${b.id}`}
                className="inline-flex items-center gap-1.5 rounded-lg bg-[#0B0E11] border border-white/[0.08] px-2.5 py-1 text-[11px] font-display font-semibold text-[#C2C9D4] hover:border-[#16C784]/50 hover:text-[#16C784] transition-colors"
              >
                {b.code}
              </Link>
            ))}
          </div>
        </div>
      </section>

      {/* 9. CONTACT & CTA */}
      <section className="py-16 sm:py-20">
        <div className="v-container">
          <div className="rounded-3xl bg-gradient-to-br from-[#131B23] via-[#11161C] to-[#0B0E11] border border-[#16C784]/25 p-7 sm:p-12 shadow-glow">
            <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center">
              <div className="lg:col-span-7 space-y-4">
                <p className="font-display text-xs italic text-[#16C784]">{settings.tagline}</p>
                <h2 className="font-display text-2xl sm:text-4xl font-bold text-white">
                  Join VALENCE Free Today
                </h2>
                <p className="text-sm text-[#9AA4B2] max-w-xl">
                  Connect with peers across {universityCounts.total}+ Nigerian universities, prepare
                  for ATSWA or ICAN diets, compete for the ₦500,000 podium prize pool, browse study
                  packs in the marketplace, or explore finance careers — all in one place.
                </p>
                <div className="flex flex-wrap gap-4 text-xs text-[#C2C9D4] pt-1">
                  <span className="inline-flex items-center gap-1.5">
                    <MapPin className="h-4 w-4 text-[#16C784]" />
                    Lagos, Nigeria
                  </span>
                  <span className="inline-flex items-center gap-1.5">
                    <Clock className="h-4 w-4 text-[#16C784]" />
                    Hours: {settings.operatingHours}
                  </span>
                  <span className="inline-flex items-center gap-1.5">
                    <ShieldCheck className="h-4 w-4 text-[#16C784]" />
                    {settings.email}
                  </span>
                </div>
              </div>

              <div className="lg:col-span-5 flex flex-col sm:flex-row lg:flex-col gap-3">
                <div className="grid grid-cols-2 gap-3 w-full">
                  <Link to="/contact" className="v-btn-secondary py-2.5 text-xs">
                    Contact Desk
                  </Link>
                  <a href={`mailto:${settings.email}`} className="v-btn-secondary py-2.5 text-xs">
                    <MessageCircle className="h-3.5 w-3.5 text-[#16C784]" />
                    Email Support
                  </a>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
