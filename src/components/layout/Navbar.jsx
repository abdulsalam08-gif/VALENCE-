import React, { useEffect, useRef, useState } from 'react';
import { Link, NavLink, useLocation, useNavigate } from 'react-router-dom';
import {
  ChevronDown,
  Menu,
  X,
  BookOpen,
  Scale,
  Megaphone,
  Award,
  Trophy,
  Settings as SettingsIcon,
  GraduationCap,
  LogOut,
  User as UserIcon,
} from 'lucide-react';
import BrandLogo from '../ui/BrandLogo';
import WisdomTicker from '../ui/WisdomTicker';
import { useAuth } from '../../context/PlatformContext';
import { useToast } from '../../context/ToastContext';
import { portalPathForAccountType } from '../../lib/auth';

/* Hamburger / slide-over drawer — these 7 items. */
const HAMBURGER_ITEMS = [
  { label: 'Student Portal', to: '/portal/student', icon: GraduationCap },
  { label: 'Programmes', to: '/programmes', icon: BookOpen },
  { label: 'Exemption', to: '/programmes/ican/exemptions', icon: Scale },
  { label: 'Advertise', to: '/advertise', icon: Megaphone },
  { label: 'Apply as a Tutor', to: '/portal/tutor/apply', icon: Award },
  { label: 'Interschool Challenge', to: '/competitions', icon: Trophy },
  { label: 'Settings', to: '/profile', icon: SettingsIcon },
];

// Solid opaque dropdown panel surface (zero bleed-through from page content behind)
const DROPDOWN_PANEL_CLASS =
  'rounded-2xl bg-[#0D1218] border border-white/[0.15] p-2.5 shadow-[0_24px_64px_rgba(0,0,0,0.95)] ring-1 ring-black z-[70] animate-fade-up';

// Lightweight media-query hook (no external dependency). Used to keep the
// header on a single row on small screens: the brand tagline is dropped below
// the md breakpoint so the Sign In / Create an Account buttons + hamburger fit.
function useMediaQuery(query) {
  const [matches, setMatches] = useState(() =>
    typeof window !== 'undefined' && window.matchMedia
      ? window.matchMedia(query).matches
      : false
  );
  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return undefined;
    const mql = window.matchMedia(query);
    const handler = (e) => setMatches(e.matches);
    setMatches(mql.matches);
    mql.addEventListener('change', handler);
    return () => mql.removeEventListener('change', handler);
  }, [query]);
  return matches;
}

export default function Navbar() {
  const { user, handleSignOut, profile } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const location = useLocation();
  const [openDropdown, setOpenDropdown] = useState(null);
  const [mobileOpen, setMobileOpen] = useState(false);
  const navRef = useRef(null);
  // Drop the brand tagline below md so the header stays on one row.
  const isDesktop = useMediaQuery('(min-width: 768px)');

  useEffect(() => {
    setOpenDropdown(null);
    setMobileOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    const onClickOutside = (e) => {
      if (navRef.current && !navRef.current.contains(e.target)) {
        setOpenDropdown(null);
      }
    };
    const onKeyDown = (e) => {
      if (e.key === 'Escape') {
        setOpenDropdown(null);
        setMobileOpen(false);
      }
    };
    document.addEventListener('mousedown', onClickOutside);
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onClickOutside);
      document.removeEventListener('keydown', onKeyDown);
    };
  }, []);

  const navLinkClass = ({ isActive }) =>
    `px-3 py-2 rounded-lg text-[13px] font-medium transition-colors ${
      isActive
        ? 'text-[#16C784] bg-[#16C784]/10'
        : 'text-[#C2C9D4] hover:text-white hover:bg-white/[0.04]'
    }`;

  return (
    <header
      ref={navRef}
      className="sticky top-0 z-50 w-full bg-[#0B0E11] border-b border-white/[0.08]"
    >
      {/* Non-intrusive Scrolling Life & Wisdom Quote Ribbon (Never Blocks Any Page View) */}
      <WisdomTicker />

      {/* Main Navigation Bar */}
      <div className="v-container flex h-16 items-center justify-between gap-3">
        <BrandLogo size="md" showSubtext={isDesktop} />

        {/* Primary Navigation — ONLY Home, Messages, Community, Announcements, Store */}
        <nav className="hidden xl:flex items-center gap-0.5" aria-label="Primary Navigation">
          <NavLink to="/" end className={navLinkClass}>
            Home
          </NavLink>
          <NavLink to="/messages" className={navLinkClass}>
            Messages
          </NavLink>
          <NavLink to="/community" className={navLinkClass}>
            Community
          </NavLink>
          <NavLink to="/announcements" className={navLinkClass}>
            Announcements
          </NavLink>
          <NavLink to="/store" className={navLinkClass}>
            Store
          </NavLink>
        </nav>

        <div className="flex items-center gap-2">
          {user ? (
            <div className="relative hidden sm:block">
              <button
                type="button"
                onClick={() => setOpenDropdown(openDropdown === 'account' ? null : 'account')}
                aria-expanded={openDropdown === 'account'}
                className="inline-flex items-center gap-2 rounded-xl border border-white/[0.12] bg-[#161D26] pl-1.5 pr-2.5 py-1.5 hover:border-[#16C784]/40 transition-colors"
              >
                <span className="inline-flex h-6 w-6 items-center justify-center rounded-lg bg-[#16C784]/20 text-[#16C784] text-xs font-bold">
                  {(profile?.full_name || user.email).charAt(0).toUpperCase()}
                </span>
                <span className="text-xs font-semibold text-[#F4F6F9] max-w-[120px] truncate">
                  {profile?.full_name || user.email.split('@')[0]}
                </span>
                <ChevronDown
                  className={`h-3.5 w-3.5 text-[#9AA4B2] transition-transform ${
                    openDropdown === 'account' ? 'rotate-180 text-[#16C784]' : ''
                  }`}
                />
              </button>
              {openDropdown === 'account' && (
                <div
                  style={{ backgroundColor: '#0D1218' }}
                  className={`absolute right-0 mt-2 w-56 ${DROPDOWN_PANEL_CLASS}`}
                >
                  <div className="px-3 py-2.5 border-b border-white/[0.08]">
                    <p className="text-xs font-bold text-white truncate">{profile?.full_name || user.email}</p>
                    <p className="text-[10px] text-[#9AA4B2] truncate">{user.email}</p>
                  </div>
                  <div className="p-1.5 space-y-0.5">
                    <Link
                      to={portalPathForAccountType(user?.user_metadata?.account_type)}
                      className="flex items-center gap-2.5 rounded-lg px-3 py-2 text-xs font-medium text-[#C2C9D4] hover:bg-[#18212C] hover:text-[#16C784] transition-colors"
                    >
                      <GraduationCap className="h-4 w-4" /> My Portal
                    </Link>
                    <Link
                      to="/profile"
                      className="flex items-center gap-2.5 rounded-lg px-3 py-2 text-xs font-medium text-[#C2C9D4] hover:bg-[#18212C] hover:text-[#16C784] transition-colors"
                    >
                      <UserIcon className="h-4 w-4" /> Profile &amp; Settings
                    </Link>
                    <button
                      type="button"
                      onClick={async () => {
                        await handleSignOut();
                        toast.success('Signed out', 'You have been logged out.');
                        navigate('/');
                        setOpenDropdown(null);
                      }}
                      className="flex w-full items-center gap-2.5 rounded-lg px-3 py-2 text-xs font-medium text-[#C2C9D4] hover:bg-[#EA3943]/10 hover:text-[#EA3943] transition-colors"
                    >
                      <LogOut className="h-4 w-4" /> Sign out
                    </button>
                  </div>
                </div>
              )}
            </div>
          ) : (
            /* Signed-out: Sign In + Create an Account sit directly beside the
               hamburger on both mobile and desktop (never hidden behind
               hidden sm:block). */
            <div className="flex items-center gap-2">
              <Link
                to="/signin"
                className="inline-flex h-9 items-center rounded-xl border border-white/[0.12] bg-[#141A22] px-3 text-xs font-semibold text-[#F4F6F9] hover:border-[#16C784]/50 hover:text-[#16C784] transition-colors shrink-0"
              >
                Sign In
              </Link>
              <Link
                to="/signin?mode=register"
                className="inline-flex h-9 items-center rounded-xl bg-[#16C784] px-3 text-xs font-semibold text-[#0B0E11] hover:bg-[#13b074] transition-colors shrink-0"
              >
                Create an Account
              </Link>
            </div>
          )}

          <button
            type="button"
            onClick={() => setMobileOpen((v) => !v)}
            aria-label={mobileOpen ? 'Close navigation menu' : 'Open navigation menu'}
            aria-expanded={mobileOpen}
            className="xl:hidden inline-flex h-9 w-9 items-center justify-center rounded-xl bg-[#141A22] border border-white/[0.09] text-[#F4F6F9]"
          >
            {mobileOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>
      </div>

      {/* Solid Opaque Mobile Drawer — the 7 hamburger items */}
      {mobileOpen && (
        <div
          style={{ backgroundColor: '#0B0E11' }}
          className="xl:hidden border-t border-white/[0.1] bg-[#0B0E11] max-h-[calc(100vh-6rem)] overflow-y-auto pb-24 shadow-2xl"
        >
          <div className="v-container py-5">
            <p className="text-[10px] font-semibold uppercase tracking-widest text-[#16C784] mb-3">
              Menu
            </p>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
              {HAMBURGER_ITEMS.map((item) => {
                const Icon = item.icon;
                return (
                  <NavLink
                    key={item.to}
                    to={item.to}
                    className={({ isActive }) =>
                      `flex items-center gap-2.5 rounded-xl px-3.5 py-2.5 text-xs font-semibold border transition-colors ${
                        isActive
                          ? 'bg-[#16C784]/15 text-[#16C784] border-[#16C784]/30'
                          : 'bg-[#11161C] text-[#F4F6F9] border-white/[0.08] hover:border-[#16C784]/40'
                      }`
                    }
                  >
                    <Icon className="h-4 w-4 shrink-0" />
                    {item.label}
                  </NavLink>
                );
              })}
            </div>
          </div>
        </div>
      )}
    </header>
  );
}
