import React from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth, useCart, usePublicData } from '../context/PlatformContext';
import PortalGatewayPage from './PortalGatewayPage';
import AdminPortalPage from './AdminPortalPage';
import { ADMIN_ROLES } from '../lib/auth';

export default function AdminPortalRoute() {
  const { user, adminRoles, profile } = useAuth();
  const { isHydrating } = usePublicData();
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
  // Accept super admins (account_type 'admin' / user_roles) OR section admins
  // (profiles.role = 'section_admin', granted scoped portal access).
  const accountIsAdmin = user?.user_metadata?.account_type === 'admin';
  const profileIsSuperAdmin = profile?.role === 'super_admin' || profile?.account_type === 'admin';
  const profileIsSectionAdmin = profile?.role === 'section_admin';
  const isAdmin =
    accountIsAdmin ||
    profileIsSuperAdmin ||
    profileIsSectionAdmin ||
    adminRoles.some((r) => ADMIN_ROLES.some((ar) => ar.value === r));
  if (!isAdmin) return <Navigate to="/" replace />;

  return <AdminPortalPage />;
}
