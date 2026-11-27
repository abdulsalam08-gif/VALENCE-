import React, { useEffect, useState } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth, usePublicData } from '../context/PlatformContext';
import PortalGatewayPage from './PortalGatewayPage';
import AdminPortalPage from './AdminPortalPage';
import { ADMIN_ROLES } from '../lib/auth';
import { fetchMySectionKeys } from '../lib/adminRbac';

export default function AdminPortalRoute() {
  const { user, adminRoles, profile } = useAuth();
  const { isHydrating } = usePublicData();
  // Server-verified section-admin check (admin_section_assignments via RLS).
  // The decision never trusts client metadata or user-editable profile fields.
  const [hasSectionAccess, setHasSectionAccess] = useState(false);

  useEffect(() => {
    let cancelled = false;
    if (!user) {
      setHasSectionAccess(false);
      return undefined;
    }
    fetchMySectionKeys()
      .then((keys) => {
        if (!cancelled) setHasSectionAccess(Array.isArray(keys) && keys.length > 0);
      })
      .catch(() => {
        if (!cancelled) setHasSectionAccess(false);
      });
    return () => {
      cancelled = true;
    };
  }, [user]);

  if (isHydrating) {
    return (
      <div className="min-h-[60vh] flex items-center justify-center">
        <div className="v-card p-6 text-center text-[#9AA4B2] text-sm">
          Loading your session...
        </div>
      </div>
    );
  }

  // Not signed in → show the admin sign-in gateway
  if (!user) return <PortalGatewayPage defaultPortal="admin" />;

  // Signed in but not an admin → back to the public site.
  // Admin access is decided ONLY from server-verified sources:
  //   - user_roles rows (adminRoles, read through RLS)
  //   - admin_section_assignments rows for this user (hasSectionAccess)
  // Client metadata (user_metadata.account_type) and user-editable profile
  // fields (profiles.role / account_type) are deliberately NOT trusted.
  const isAdmin =
    adminRoles.some((r) => ADMIN_ROLES.some((ar) => ar.value === r)) ||
    hasSectionAccess;

  if (!isAdmin) return <Navigate to="/" replace />;

  return <AdminPortalPage />;
}
