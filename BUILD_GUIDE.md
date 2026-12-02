# VALENCE — Traditional Build Guide

VALENCE is a Vite + React SPA for finance/management-professional exams (ATS, ICAN, ACCA, CIBN, CITN, CIPM), targeting Nigeria. All code is real and committed to GitHub.

## Prerequisites
- Node.js 20+ (project uses Node 26 on Vercel; 20+ works locally)
- npm

## 1. Clone
```bash
git clone https://github.com/abdulsalam08-gif/VALENCE-.git
cd VALENCE-
```

## 2. Install
```bash
npm install
```

## 3. Configure environment
```bash
cp .env.example .env
```

Edit `.env` with your keys:
```bash
VITE_SUPABASE_URL=https://<your-ref>.supabase.co
VITE_SUPABASE_ANON_KEY=<your-anon-key>
VITE_PAYSTACK_PUBLIC_KEY=<your-paystack-pk>
```

## 4. Run
```bash
npm run dev      # http://localhost:5173
npm run build    # outputs to dist/
npm run preview  # preview the production build
```

## Project structure
```
src/
├── App.jsx                      # Router + all route definitions
├── index.css                    # Tailwind + theme tokens
├── components/
│   ├── layout/                  # PublicLayout, Navbar, Footer, MobileBottomNav
│   ├── guards/                  # RequireAuth
│   └── ui/                      # Badge, Button, Toast, AvatarUploader, etc.
├── context/
│   ├── PlatformContext.jsx      # PublicDataProvider — all shared data + useUi
│   └── ToastContext.jsx         # Toast notifications
├── data/
│   └── platformConfig.js        # ALL reference data: levels, courses, exemption
│                                # rules, registration, FAQs, timelines for every body
├── lib/
│   ├── pricing.js               # evaluateIcanExemptions + cost logic
│   ├── advertising.js           # ad campaign save (softcopy_url)
│   ├── paystack.js              # Paystack InlineJS v2
│   ├── opportunities.js         # Opportunities + admin functions
│   ├── auth.js                  # Supabase auth
│   ├── examSchedule.js          # exam timetable
│   └── whatsapp.js              # (modal handled via useUi)
└── pages/
    ├── OtherBodiesPage.jsx      # ACCA/CIBN/CITN/CIPM detail (5 tabs)
    ├── IcanPage.jsx             # ICAN detail (reference template)
    ├── AtswaPage.jsx            # ATSWA detail
    ├── ProgrammesPage.jsx       # Landing: ATS, ICAN, other bodies
    ├── StorePage.jsx            # ATS + ICAN materials only
    ├── StudentPortalPage.jsx    # student classes + ₦3,000 unlock + payment
    ├── TutorApplyPage.jsx       # tutor verification + assessment
    ├── TutorWorkspacePage.jsx   # tutor classes
    ├── AdminPortalRoute.jsx     # admin
    ├── AdvertiserHubRoute.jsx   # advertiser (softcopy link)
    ├── PartnersDirectoryPage.jsx# tuition centres + softcopy downloads
    └── ... (community, messaging, competitions, opportunities, legal, contact)
```

## Key data flow
1. `platformConfig.js` holds every body's `*_LEVELS`, `ALL_*_COURSES`, `*_EXEMPTION_RULES`, `*_REGISTRATION_PROCESS`, `*_COMPLETION_TIMELINES`, `*_CANDIDATE_FAQS`, and the `OTHER_BODIES` registry.
2. `PlatformContext.jsx` `PublicDataProvider` exposes them (e.g. `otherBodies`, `icanLevels`, `atswaLevels`, `exemptionRules`) via `usePublicData()`.
3. Pages consume via `usePublicData()` and render tabs, tables, and the interactive exemption tool.
4. Exemption evaluation: `evaluateIcanExemptions(input, allIcanCourses, exemptionRules)` in `lib/pricing.js` — the reference engine; `OtherBodiesPage` applies the same rule-matching pattern inline.

## Deploy
The repo is connected to Vercel (project `valence`, framework `vite`, build `npm run build`, output `dist/`). Push to `main` and create a production deployment.
