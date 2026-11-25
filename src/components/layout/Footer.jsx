import React from 'react';
import { Link } from 'react-router-dom';
import { Mail, Phone, Clock, ExternalLink, MapPin } from 'lucide-react';
import BrandLogo from '../ui/BrandLogo';
import { usePublicData } from '../../context/PlatformContext';

export default function Footer() {
  const { settings } = usePublicData();

  return (
    <footer className="border-t border-white/[0.07] bg-[#080B0E] pb-24 lg:pb-10">
      <div className="v-container pt-16 pb-12">
        <div className="grid grid-cols-1 gap-10 md:grid-cols-2 lg:grid-cols-12">
          {/* Brand Intro Block */}
          <div className="lg:col-span-5 space-y-4">
            <BrandLogo size="lg" showSubtext />
            <p className="text-sm leading-relaxed text-[#9AA4B2] max-w-sm">
              Nigeria’s complete accounting education, professional networking, inter-school competition, marketplace and career ecosystem connecting ATSWA &amp; ICAN candidates, 5+ Nigerian universities, polytechnics &amp; colleges, verified partners and chartered accountants.
            </p>
          </div>

          {/* Contact & Official Links */}
          <div className="lg:col-span-7 space-y-3">
            <h4 className="text-xs font-semibold uppercase tracking-widest text-[#F4F6F9]">
              Contact &amp; Official Links
            </h4>
            <ul className="space-y-2.5 text-xs text-[#9AA4B2]">
              <li className="flex items-start gap-2">
                <Phone className="h-3.5 w-3.5 text-[#16C784] mt-0.5 shrink-0" />
                <span>
                  Support: {(settings.supportNumbers || [])[0] || '—'}
                  <span className="block text-[10.5px] text-[#667085]">Official support line · enquiries &amp; assistance</span>
                </span>
              </li>
              <li className="flex items-center gap-2">
                <Mail className="h-3.5 w-3.5 text-[#16C784] shrink-0" />
                <a href={`mailto:${settings.email}`} className="hover:text-[#16C784] transition-colors">
                  {settings.email}
                </a>
              </li>
              <li className="flex items-center gap-2">
                <Clock className="h-3.5 w-3.5 text-[#16C784] shrink-0" />
                <span>Operating hours: {settings.operatingHours}</span>
              </li>
              <li className="flex items-start gap-2">
                <MapPin className="h-3.5 w-3.5 text-[#16C784] mt-0.5 shrink-0" />
                <span>
                  Past Qs: Same-day Lagos, 1-day outside Lagos (free: LASU, Ojo, UNILAG, YABATECH, FCE &amp; Yaba) · Study Packs: When available
                </span>
              </li>
            </ul>

            <div className="pt-2 space-y-1.5 border-t border-white/[0.06]">
              <a
                href={settings.officialLinks.atswaSoftCopy}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 text-[11px] text-[#9AA4B2] hover:text-[#16C784] transition-colors"
              >
                Official ICAN ATSWA Resources <ExternalLink className="h-3 w-3" />
              </a>
              <br />
              <a
                href={settings.officialLinks.icanSyllabus2026}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 text-[11px] text-[#9AA4B2] hover:text-[#16C784] transition-colors"
              >
                ICAN 2026 Official Syllabus (PDF) <ExternalLink className="h-3 w-3" />
              </a>
              <br />
              <a
                href={settings.officialLinks.icanAccreditedInstitutions}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 text-[11px] text-[#9AA4B2] hover:text-[#16C784] transition-colors"
              >
                ICAN Accredited Institutions (PDF) <ExternalLink className="h-3 w-3" />
              </a>
              <br />
              <a
                href={settings.officialLinks.icanMcatiInstitutions}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 text-[11px] text-[#9AA4B2] hover:text-[#16C784] transition-colors"
              >
                ICAN MCATI Institutions List (PDF) <ExternalLink className="h-3 w-3" />
              </a>
            </div>
          </div>
        </div>

        {/* Policy Links & Copyright */}
        <div className="mt-12 pt-6 border-t border-white/[0.06] space-y-4 text-[11px] text-[#667085]">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[#9AA4B2]">
              <Link to="/legal/terms" className="hover:text-[#16C784] transition-colors">
                Terms of Service
              </Link>
              <Link to="/legal/privacy" className="hover:text-[#16C784] transition-colors">
                Privacy Policy (NDPA)
              </Link>
              <Link to="/legal/refunds" className="hover:text-[#16C784] transition-colors">
                Refund &amp; Delivery Policy
              </Link>
              <Link to="/legal/advertising" className="hover:text-[#16C784] transition-colors">
                Advertising &amp; Anti-Piracy Policy
              </Link>
            </div>
          </div>
          <p className="text-[#667085]">© 2026 VALENCE. All rights reserved.</p>
        </div>
      </div>
    </footer>
  );
}
