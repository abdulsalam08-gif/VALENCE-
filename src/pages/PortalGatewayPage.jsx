import React, { useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { Database } from 'lucide-react';
import { isSupabaseConfigured } from '../lib/supabase';
import { usePublicData } from '../context/PlatformContext';
import SignInCard from '../components/SignInCard';

export default function PortalGatewayPage() {
  const [searchParams] = useSearchParams();
  const { universityCounts } = usePublicData();
  const navigate = useNavigate();
  const [email, setEmail] = useState('');

  const applyForTuition = searchParams.get('apply') === 'tuition';

  // SignInCard performs the Supabase sign-in / account creation and reports
  // the profile-based destination; navigate there so the user lands cleanly
  // on their portal/experience (student, tutor, advertiser, school or admin).
  const handleSignInSuccess = ({ targetPath }) => {
    navigate(targetPath || '/portal/student');
  };

  return (
    <div className="bg-grid-fintech min-h-screen py-10 sm:py-16">
      <div className="v-container space-y-6 max-w-3xl">
        {applyForTuition && (
          <div className="rounded-2xl bg-[#16C784]/10 border border-[#16C784]/35 p-4 text-xs text-[#E5E9F0] space-y-1">
            <p className="font-bold text-[#16C784]">
              Tuition Application &amp; Cost Implication Selected (₦3,000 One-Time Unlock)
            </p>
            <p className="text-[#C2C9D4]">
              Sign in or create your free account below to unlock your selected level’s
              personalised tuition cost implication via Paystack. (If you do not want
              tuition, no ₦3,000 payment is required.)
            </p>
          </div>
        )}

        {!isSupabaseConfigured && (
          <div className="rounded-2xl bg-[#11161C] border border-[#16C784]/25 p-4 flex items-start gap-3 text-xs text-[#C2C9D4]">
            <Database className="h-4 w-4 text-[#16C784] shrink-0 mt-0.5" />
            <div>
              <p className="font-semibold text-white">Supabase Auth &amp; Database Binding Ready</p>
              <p className="text-[#9AA4B2] mt-0.5">
                Live database provisioning (including all {universityCounts.total} accredited
                Nigerian universities, polytechnics &amp; colleges, Central Exam Authority
                tables, ₦3,000 tuition unlock records &amp; ₦500,000 podium reward ledgers)
                connects directly in Phase 2 &amp; Phase 3.
              </p>
            </div>
          </div>
        )}

        {/* Focused Sign In / Create an Account card */}
        <SignInCard defaultEmail={email} onSuccess={handleSignInSuccess} />
      </div>
    </div>
  );
}
