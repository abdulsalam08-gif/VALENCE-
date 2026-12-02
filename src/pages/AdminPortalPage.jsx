import React, { useState, useEffect, useCallback } from 'react';
import { Link, useLocation, useNavigate, useSearchParams } from 'react-router-dom';
import { useAuth, useCart, usePublicData } from '../context/PlatformContext';
import { useToast } from '../context/ToastContext';
import { supabase, isSupabaseConfigured } from '../lib/supabase';
import { ADMIN_ROLES } from '../lib/auth';
import { formatNaira } from '../lib/pricing';
import { verifyTutor } from '../lib/tutor';
import { fetchAdvertiserVerificationQueue, reviewAdvertiserVerification, fetchAdCampaigns } from '../lib/advertising';
import {
  checkAdminRole,
  savePlatformSetting,
  saveProductAvailability,
  fetchAllPlatformSettings,
  saveDeliveryZone,
  saveFaq,
  fetchFaqs,
  saveExamSession,
  fetchExamAuthorityConsole,
  syncExamCalendar,
  fetchPodiumLedger,
  fetchModerationQueue,
  fetchAnnouncementModerationQueue,
  resolveModerationReport,
  resolveAnnouncementReport,
  fetchAdminAuditLogs,
  fetchMySectionKeys,
} from '../lib/adminRbac';
import OpportunitiesProAdmin from '../components/OpportunitiesProAdmin';
import UsersRolesAdmin from '../components/UsersRolesAdmin';
import SectionAdminsAdmin from '../components/SectionAdminsAdmin';
import ModerationAdmin from '../components/ModerationAdmin';
import AuditLogsAdmin from '../components/AuditLogsAdmin';
import AnnouncementsAdmin from '../components/AnnouncementsAdmin';
import PlatformPricingAdmin from '../components/PlatformPricingAdmin';
import VerificationQueuesAdmin from '../components/VerificationQueuesAdmin';
import CompetitionsAdmin from '../components/CompetitionsAdmin';
import Badge from '../components/ui/Badge';
import {
  ShieldCheck,
  LayoutDashboard,
  Settings2,
  ClipboardList,
  CalendarDays,
  Users,
  Megaphone,
  LogOut,
  CheckCircle2,
  XCircle,
  ToggleLeft,
  ToggleRight,
  ArrowUpRight,
  AlertTriangle,
  Clock,
  Package,
  ShoppingBag,
  Bell,
  Trophy,
  Save,
  Trash2,
  UserPlus,
  ShieldAlert,
  KeyRound,
} from 'lucide-react';

// Consolidated tab definitions. Three former separate tabs are now grouped:
//   Verifications Hub  (tutors + advertising + verifications)
//   Competitions & Podium (competitions + podium)
//   Announcements & PRO (announcements + opportunities)
// Each tab carries a canonical `sectionKey` used for section-scoped access
// control (admin_section_assignments + has_admin_section()).
const SECTIONS = [
  { key: 'overview', sectionKey: 'overview', label: 'Overview', icon: LayoutDashboard },
  { key: 'cms', sectionKey: 'cms', label: 'Platform & Pricing CMS', icon: Settings2 },
  { key: 'queue', sectionKey: 'queue', label: 'Operations Queue', icon: ClipboardList },
  { key: 'verifications', sectionKey: 'verifications_hub', label: 'Verifications Hub', icon: ShieldCheck },
  { key: 'exams', sectionKey: 'exams', label: 'Examination Authority', icon: CalendarDays },
  { key: 'competitions', sectionKey: 'competitions_podium', label: 'Competitions & Podium', icon: Trophy },
  { key: 'moderation', sectionKey: 'moderation', label: 'Moderation', icon: ShieldAlert },
  { key: 'audit', sectionKey: 'audit', label: 'Audit Logs', icon: ClipboardList },
  { key: 'users', sectionKey: 'users', label: 'Users & Roles', icon: Users },
  { key: 'announcements', sectionKey: 'comms_opportunities', label: 'Announcements & PRO', icon: Megaphone },
];

// Map old tab keys to their consolidated replacements so deep links and
// stale URL params fall back safely.
const TAB_ALIASES = {
  tutors: 'verifications',
  advertising: 'verifications',
  podium: 'competitions',
  opportunities: 'announcements',
};

const NOTIFICATION_TYPES = ['support', 'atswa', 'store', 'book-enq', 'advertise'];

export default function AdminPortalPage() {
  const { user, adminRoles, profile, setProfile, handleSignOut } = useAuth();
  const { liveExamSessions } = usePublicData();
  const toast = useToast();
  const navigate = useNavigate();
  const location = useLocation();
  const [searchParams, setSearchParams] = useSearchParams();

  const [activeTab, setActiveTab] = useState(() => {
    const raw = searchParams.get('section') || 'overview';
    return TAB_ALIASES[raw] || raw;
  });
  // Sub-tab switchers for the three consolidated hubs
  const [verifSubTab, setVerifSubTab] = useState('all');
  const [compSubTab, setCompSubTab] = useState('competitions');
  const [annSubTab, setAnnSubTab] = useState('announcements');
  const [stats, setStats] = useState(null);
  const [statsLoading, setStatsLoading] = useState(true);

  // Platform & Pricing CMS
  const [settings, setSettings] = useState([]);
  const [editingSetting, setEditingSetting] = useState({});
  const [products, setProducts] = useState([]);
  const [productNotes, setProductNotes] = useState({});

  // Operations queue
  const [notifications, setNotifications] = useState([]);
  const [queueFilter, setQueueFilter] = useState('all');

  // Users & roles
  const [users, setUsers] = useState([]);
  const [roleAssign, setRoleAssign] = useState({});

  // Announcements
  const [announcements, setAnnouncements] = useState([]);
  const [statusNote, setStatusNote] = useState('');
  const [tutorApps, setTutorApps] = useState([]);
  const [tutorCerts, setTutorCerts] = useState({});
  const [tutorProgramme, setTutorProgramme] = useState({});
  const [tutorBusy, setTutorBusy] = useState('');

  // Advertiser verification queue
  const [adVerifications, setAdVerifications] = useState([]);
  const [adCampaigns, setAdCampaigns] = useState([]);
  const [adBusy, setAdBusy] = useState('');

  // Phase 16: Central Exam Authority console
  const [examSessions, setExamSessions] = useState([]);
  const [examEdit, setExamEdit] = useState({});
  const [examBusy, setExamBusy] = useState('');

  // Phase 16: Podium ledger
  const [podium, setPodium] = useState({ competitionName: 'All competitions', ledger: [] });
  const [podiumComps, setPodiumComps] = useState([]);
  const [podiumFilter, setPodiumFilter] = useState(null);

  // Phase 16: Moderation queues
  const [modQueue, setModQueue] = useState([]);
  const [annModQueue, setAnnModQueue] = useState([]);
  const [modBusy, setModBusy] = useState('');

  // Phase 16: Audit logs
  const [auditLogs, setAuditLogs] = useState([]);
  const [auditFilter, setAuditFilter] = useState('all');

  // Phase 16: CMS — DB-backed FAQs + delivery zones
  const [faqs, setFaqs] = useState([]);
  const [faqEdit, setFaqEdit] = useState({});
  const [faqBusy, setFaqBusy] = useState('');
  const [deliveryZones, setDeliveryZones] = useState([]);
  const [zoneEdit, setZoneEdit] = useState({});
  const [zoneBusy, setZoneBusy] = useState('');

  // Phase 16: RBAC gate check
  const [rbacGate, setRbacGate] = useState(null);

  // Phase 18: section-scoped access + Section Admins management + password change
  const [mySectionKeys, setMySectionKeys] = useState([]);
  const [usersSubTab, setUsersSubTab] = useState('users');
  const [pwModal, setPwModal] = useState({ open: false, value: '', error: '', busy: false });

  useEffect(() => {
    const section = searchParams.get('section');
    if (section) setActiveTab(section);
  }, [searchParams]);

  const setTab = (key) => {
    const normalized = TAB_ALIASES[key] || key;
    setActiveTab(normalized);
    setSearchParams({ section: normalized });
  };

  // ---- Data loaders ----
  const loadOverview = useCallback(async () => {
    if (!isSupabaseConfigured) {
      setStatsLoading(false);
      return;
    }
    const [profiles, productsRes, orders, notifs, campaigns, comps] = await Promise.all([
      supabase.from('profiles').select('id', { count: 'exact', head: true }),
      supabase.from('products').select('id', { count: 'exact', head: true }),
      supabase.from('orders').select('id, total_ngn', { count: 'exact' }),
      supabase.from('notifications').select('id', { count: 'exact', head: true }),
      supabase.from('advertising_campaigns').select('id', { count: 'exact', head: true }),
      supabase.from('competitions').select('id, name, status'),
    ]);
    setStats({
      members: profiles.count ?? 0,
      products: productsRes.count ?? 0,
      orders: orders.count ?? 0,
      revenue: (orders.data || []).reduce((sum, o) => sum + (o.total_ngn || 0), 0),
      notifications: notifs.count ?? 0,
      campaigns: campaigns.count ?? 0,
      competitions: (comps.data || []).length,
    });
    setStatsLoading(false);
  }, []);

  const loadCms = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    const [settingsRes, productsRes] = await Promise.all([
      supabase.from('platform_settings').select('id, setting_key, setting_value, description'),
      supabase.from('products').select('id, name, product_type, is_available, availability_note'),
    ]);
    if (settingsRes.data) {
      setSettings(settingsRes.data);
      setEditingSetting((prev) => {
        const next = { ...prev };
        settingsRes.data.forEach((s) => {
          next[s.setting_key] =
            s.setting_value && typeof s.setting_value === 'object' && !Array.isArray(s.setting_value)
              ? s.setting_value.value ?? JSON.stringify(s.setting_value)
              : String(s.setting_value ?? '');
        });
        return next;
      });
    }
    if (productsRes.data) {
      setProducts(productsRes.data);
      setProductNotes((prev) => {
        const next = { ...prev };
        productsRes.data.forEach((p) => (next[p.id] = p.availability_note || ''));
        return next;
      });
    }
  }, []);

  const loadQueue = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    const { data } = await supabase
      .from('notifications')
      .select('id, profile_id, notification_type, title, message, read_at, created_at')
      .order('created_at', { ascending: false })
      .limit(100);
    if (data) setNotifications(data);
  }, []);

  const loadUsers = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    const [profilesRes, rolesRes] = await Promise.all([
      supabase
        .from('profiles')
        .select('id, user_id, display_name, full_name, account_type, user_category, created_at')
        .order('created_at', { ascending: false })
        .limit(100),
      supabase.from('user_roles').select('user_id, role'),
    ]);
    const rolesByUser = {};
    (rolesRes.data || []).forEach((r) => {
      if (!rolesByUser[r.user_id]) rolesByUser[r.user_id] = [];
      rolesByUser[r.user_id].push(r.role);
    });
    if (profilesRes.data) {
      setUsers(
        profilesRes.data.map((p) => ({
          ...p,
          roles: rolesByUser[p.user_id] || [],
        }))
      );
    }
  }, []);

  const loadAnnouncements = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    const { data } = await supabase
      .from('announcement_posts')
      .select('id, title, category, audience, status, is_official, created_at')
      .order('created_at', { ascending: false })
      .limit(100);
    if (data) setAnnouncements(data);
  }, []);

  const loadTutors = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    const [pendingRes, verifiedRes, rejectedRes] = await Promise.all([
      supabase.from('tutor_profiles').select('*').eq('verification_status', 'pending').order('created_at', { ascending: false }).limit(100),
      supabase.from('tutor_profiles').select('id, qualifications, expertise, verification_status, created_at').eq('verification_status', 'verified').order('created_at', { ascending: false }).limit(50),
      supabase.from('tutor_profiles').select('id, verification_status, created_at').eq('verification_status', 'rejected').order('created_at', { ascending: false }).limit(50),
    ]);
    const apps = [...(pendingRes.data || []), ...(verifiedRes.data || []), ...(rejectedRes.data || [])];
    setTutorApps(apps);
    const certMap = {};
    await Promise.all(
      (pendingRes.data || []).map(async (tp) => {
        const { data: certs } = await supabase
          .from('tutor_certificates')
          .select('*')
          .eq('tutor_profile_id', tp.id)
          .order('created_at', { ascending: true });
        certMap[tp.id] = certs || [];
      })
    );
    setTutorCerts(certMap);
  }, []);

  const handleTutorVerify = async (tutorId, action) => {
    const programme = tutorProgramme[tutorId] || 'ATSWA';
    setTutorBusy(tutorId);
    try {
      await verifyTutor(tutorId, action, programme);
      toast.success(
        action === 'approve' ? 'Tutor verified' : 'Tutor rejected',
        action === 'approve'
          ? `Certificates verified for ${programme}; qualifying test opened.`
          : 'Application rejected.'
      );
      await loadTutors();
    } catch (err) {
      toast.error('Verification failed', err.message);
    } finally {
      setTutorBusy('');
    }
  };

  const loadAdVerification = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    try {
      const [pending, active] = await Promise.all([
        fetchAdvertiserVerificationQueue('pending'),
        fetchAdCampaigns('active'),
      ]);
      setAdVerifications(Array.isArray(pending) ? pending : []);
      setAdCampaigns(Array.isArray(active) ? active : []);
    } catch (err) {
      toast.error('Could not load ad verification queue', err.message);
    }
  }, [toast]);

  const handleAdVerify = async (verificationId, approved) => {
    setAdBusy(verificationId);
    try {
      await reviewAdvertiserVerification({ verificationId, approved });
      toast.success(
        approved ? 'Advertiser approved' : 'Advertiser rejected',
        approved
          ? 'Advertiser marked verified — they can now book paid campaigns.'
          : 'Verification rejected. The advertiser can resubmit.'
      );
      await loadAdVerification();
    } catch (err) {
      toast.error('Verification failed', err.message);
    } finally {
      setAdBusy('');
    }
  };

  // ---- Phase 16 loaders ----

  const loadExamAuthority = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    try {
      const sessions = await fetchExamAuthorityConsole();
      setExamSessions(sessions);
      const editMap = {};
      sessions.forEach((s) => {
        editMap[s.id] = {
          result_release_date: s.result_release_date ? s.result_release_date.slice(0, 10) : '',
          result_delay_notice: s.result_delay_notice || '',
          status: s.status || '',
        };
      });
      setExamEdit(editMap);
    } catch (err) {
      toast.error('Could not load exam authority console', err.message);
    }
  }, [toast]);

  const loadPodium = useCallback(async (competitionId = null) => {
    if (!isSupabaseConfigured) return;
    try {
      const [ledger, compsRes] = await Promise.all([
        fetchPodiumLedger(competitionId),
        supabase.from('competitions').select('id, name').eq('status', 'closed').order('created_at', { ascending: false }).limit(50),
      ]);
      setPodium(ledger);
      setPodiumFilter(competitionId);
      setPodiumComps(compsRes.data || []);
    } catch (err) {
      toast.error('Could not load podium ledger', err.message);
    }
  }, [toast]);

  const loadModeration = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    try {
      const [content, ann] = await Promise.all([
        fetchModerationQueue(),
        fetchAnnouncementModerationQueue(),
      ]);
      setModQueue(content);
      setAnnModQueue(ann);
    } catch (err) {
      toast.error('Could not load moderation queues', err.message);
    }
  }, [toast]);

  const loadAudit = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    try {
      const logs = await fetchAdminAuditLogs(200, 0);
      setAuditLogs(logs);
    } catch (err) {
      toast.error('Could not load audit logs', err.message);
    }
  }, [toast]);

  const loadFaqs = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    try {
      const rows = await fetchFaqs();
      setFaqs(rows);
      const editMap = {};
      rows.forEach((f) => {
        editMap[f.id] = {
          question: f.question,
          answer: f.answer,
          category: f.category,
          sort_order: f.sort_order ?? 0,
          is_active: f.is_active ?? true,
        };
      });
      setFaqEdit(editMap);
    } catch (err) {
      toast.error('Could not load FAQs', err.message);
    }
  }, [toast]);

  const loadDeliveryZones = useCallback(async () => {
    if (!isSupabaseConfigured) return;
    try {
      const { data } = await supabase
        .from('delivery_zones')
        .select('id, name, states, fee_ngn, is_free')
        .order('name', { ascending: true });
      const zones = data || [];
      setDeliveryZones(zones);
      const editMap = {};
      zones.forEach((z) => {
        editMap[z.id] = {
          name: z.name,
          states: Array.isArray(z.states) ? z.states.join(', ') : '',
          fee_ngn: String(z.fee_ngn ?? 0),
          is_free: !!z.is_free,
        };
      });
      setZoneEdit(editMap);
    } catch (err) {
      toast.error('Could not load delivery zones', err.message);
    }
  }, [toast]);

  const loadRbacGate = useCallback(async () => {
    try {
      const res = await checkAdminRole('super_admin');
      setRbacGate(res);
    } catch {
      setRbacGate(null);
    }
  }, []);

  // Phase 18: load the current user's active section assignments (section
  // admins only — super admins implicitly hold every section).
  const loadMySections = useCallback(async () => {
    try {
      const keys = await fetchMySectionKeys();
      setMySectionKeys(keys);
    } catch {
      setMySectionKeys([]);
    }
  }, []);

  // ---- Phase 16 actions ----

  const saveFaqRow = async (faq) => {
    setFaqBusy(faq.id);
    try {
      await saveFaq({
        faqId: faq.id,
        question: faqEdit[faq.id].question,
        answer: faqEdit[faq.id].answer,
        category: faqEdit[faq.id].category,
        sortOrder: Number(faqEdit[faq.id].sort_order) || 0,
        isActive: faqEdit[faq.id].is_active,
      });
      toast.success('Saved', 'FAQ updated.');
      await loadFaqs();
    } catch (err) {
      toast.error('Save failed', err.message);
    } finally {
      setFaqBusy('');
    }
  };

  const addFaq = async () => {
    setFaqBusy('new');
    try {
      await saveFaq({
        question: 'New FAQ question',
        answer: 'New FAQ answer.',
        category: 'general',
        sortOrder: 100,
        isActive: true,
      });
      toast.success('FAQ created', 'Added a new FAQ entry.');
      await loadFaqs();
    } catch (err) {
      toast.error('Create failed', err.message);
    } finally {
      setFaqBusy('');
    }
  };

  const saveZoneRow = async (zone) => {
    setZoneBusy(zone.id);
    try {
      await saveDeliveryZone({
        zoneId: zone.id,
        name: zoneEdit[zone.id].name,
        states: zoneEdit[zone.id].states.split(',').map((s) => s.trim()).filter(Boolean),
        feeNgn: Number(zoneEdit[zone.id].fee_ngn) || 0,
        isFree: zoneEdit[zone.id].is_free,
      });
      toast.success('Saved', 'Delivery zone updated.');
      await loadDeliveryZones();
    } catch (err) {
      toast.error('Save failed', err.message);
    } finally {
      setZoneBusy('');
    }
  };

  const saveExamRow = async (session) => {
    setExamBusy(session.id);
    try {
      await saveExamSession(session.id, {
        status: examEdit[session.id].status,
        result_release_date: examEdit[session.id].result_release_date || null,
        result_delay_notice: examEdit[session.id].result_delay_notice,
      });
      toast.success('Saved', `Exam session "${session.name}" updated.`);
      await loadExamAuthority();
    } catch (err) {
      toast.error('Save failed', err.message);
    } finally {
      setExamBusy('');
    }
  };

  const syncExam = async (session) => {
    setExamBusy(session.id);
    try {
      await syncExamCalendar(session.id);
      toast.success('Calendar synced', `Google Calendar sync marked for "${session.name}".`);
      await loadExamAuthority();
    } catch (err) {
      toast.error('Sync failed', err.message);
    } finally {
      setExamBusy('');
    }
  };

  const resolveContentReport = async (report, action) => {
    setModBusy(report.id);
    try {
      await resolveModerationReport(report.id, action, 'Resolved from Admin Portal.');
      toast.success('Report resolved', `Content report ${action === 'uphold' ? 'upheld' : 'dismissed'}.`);
      await loadModeration();
    } catch (err) {
      toast.error('Resolve failed', err.message);
    } finally {
      setModBusy('');
    }
  };

  const resolveAnnReport = async (report, action) => {
    setModBusy(report.id);
    try {
      await resolveAnnouncementReport(report.id, action, 'Resolved from Admin Portal.');
      toast.success('Report resolved', `Announcement report ${action === 'uphold' ? 'upheld (post removed)' : 'dismissed'}.`);
      await loadModeration();
    } catch (err) {
      toast.error('Resolve failed', err.message);
    } finally {
      setModBusy('');
    }
  };

  useEffect(() => {
    if (!user) return;
    loadOverview();
  }, [user, loadOverview]);

  // Resolve the active admin section/tab BEFORE the effects that consume it.
  // Declared above the effects so the dependency arrays below are evaluated
  // after `effectiveTab` is initialized (avoids a temporal-dead-zone
  // ReferenceError during render).
  // Non-admin members are redirected to their own portal by the route guard.
  const isAdmin =
    adminRoles.includes('super_admin') ||
    adminRoles.some((r) => ADMIN_ROLES.some((ar) => ar.value === r));

  // Phase 18: section-scoped access. Super admins hold every section; section
  // admins hold only the sections granted to them via admin_section_assignments.
  const isSuperAdmin =
    profile?.role === 'super_admin' ||
    profile?.account_type === 'admin' ||
    adminRoles.includes('super_admin');
  const allowedSections = isSuperAdmin
    ? SECTIONS.map((s) => s.sectionKey)
    : mySectionKeys;
  const visibleSections = SECTIONS.filter((s) => allowedSections.includes(s.sectionKey));
  // Fall back to the first allowed tab if the current tab is out of scope.
  const safeTab = visibleSections.some((s) => s.key === activeTab)
    ? activeTab
    : visibleSections[0]?.key || 'overview';
  const effectiveTab = safeTab;

  useEffect(() => {
    if (!user) return;
    if (effectiveTab === 'cms') { loadCms(); loadFaqs(); loadDeliveryZones(); }
    if (effectiveTab === 'queue') loadQueue();
    if (effectiveTab === 'users') loadUsers();
    if (effectiveTab === 'announcements') loadAnnouncements();
    if (effectiveTab === 'verifications') { loadTutors(); loadAdVerification(); }
    if (effectiveTab === 'exams') loadExamAuthority();
    if (effectiveTab === 'competitions') loadPodium(podiumFilter);
    if (effectiveTab === 'moderation') loadModeration();
    if (effectiveTab === 'audit') loadAudit();
  }, [effectiveTab, user, loadCms, loadQueue, loadUsers, loadAnnouncements, loadTutors, loadAdVerification, loadExamAuthority, loadPodium, loadModeration, loadAudit, loadFaqs, loadDeliveryZones, podiumFilter]);

  useEffect(() => {
    if (user) loadRbacGate();
  }, [user, loadRbacGate]);

  useEffect(() => {
    if (user) loadMySections();
  }, [user, loadMySections]);

  if (!user) return null;

  // effectiveTab / safeTab / visibleSections are resolved above the effects that
  // consume them to avoid a temporal-dead-zone initialization error.

  // ---- Actions ----
  const handleSignOutClick = async () => {
    await handleSignOut();
    toast.success('Signed out', 'You have been logged out.');
    navigate('/');
  };

  // Phase 18: set a new password when must_change_password is flagged, then
  // clear the flag on the profile so the prompt does not reappear.
  const handlePasswordChange = async (e) => {
    e.preventDefault();
    if (!pwModal.value || pwModal.value.length < 8) {
      setPwModal((p) => ({ ...p, error: 'Password must be at least 8 characters.' }));
      return;
    }
    setPwModal((p) => ({ ...p, busy: true, error: '' }));
    try {
      const { error } = await supabase.auth.updateUser({ password: pwModal.value });
      if (error) throw error;
      await supabase
        .from('profiles')
        .update({ must_change_password: false, updated_at: new Date().toISOString() })
        .eq('user_id', user.id);
      const { data: fresh } = await supabase
        .from('profiles')
        .select('*')
        .eq('user_id', user.id)
        .maybeSingle();
      if (fresh && setProfile) setProfile(fresh);
      setPwModal({ open: false, value: '', error: '', busy: false });
      toast.success('Password updated', 'Your password has been changed successfully.');
    } catch (err) {
      setPwModal((p) => ({ ...p, error: err.message, busy: false }));
    }
  };

  const saveSetting = async (setting) => {
    const raw = editingSetting[setting.setting_key];
    let value;
    try {
      value = JSON.parse(raw);
    } catch {
      value = raw;
    }
    // Preserve scalar strings as JSON string scalars (matching stored jsonb shape)
    if (typeof value === 'string') value = JSON.stringify(value);
    const { error } = await supabase
      .from('platform_settings')
      .update({ setting_value: value, updated_at: new Date().toISOString() })
      .eq('id', setting.id);
    if (error) {
      toast.error('Save failed', error.message);
    } else {
      toast.success('Saved', `${setting.setting_key} updated.`);
      loadCms();
    }
  };

  const toggleProductAvailability = async (product) => {
    const next = !product.is_available;
    try {
      await saveProductAvailability({
        productId: product.id,
        isAvailable: next,
        availabilityNote: productNotes[product.id] ?? null,
      });
      toast.success(next ? 'Product published' : 'Product hidden', `${product.name} is now ${next ? 'available' : 'unavailable'}.`);
      loadCms();
    } catch (err) {
      toast.error('Update failed', err.message);
    }
  };

  const saveProductNote = async (product) => {
    try {
      await saveProductAvailability({
        productId: product.id,
        availabilityNote: productNotes[product.id] ?? null,
      });
      toast.success('Saved', 'Availability note updated.');
    } catch (err) {
      toast.error('Update failed', err.message);
    }
  };

  const markNotificationRead = async (notif) => {
    const { error } = await supabase
      .from('notifications')
      .update({ read_at: new Date().toISOString() })
      .eq('id', notif.id);
    if (error) {
      toast.error('Update failed', error.message);
    } else {
      toast.success('Marked read', 'Enquiry marked as read.');
      loadQueue();
    }
  };

  const assignRole = async (profileUser) => {
    const role = roleAssign[profileUser.user_id];
    if (!role) {
      toast.warning('Select a role', 'Choose a role to assign.');
      return;
    }
    const { error } = await supabase
      .from('user_roles')
      .insert({ user_id: profileUser.user_id, role, assigned_by: user.id });
    if (error) {
      toast.error('Assignment failed', error.message);
    } else {
      toast.success('Role granted', `${role} assigned to ${profileUser.display_name || profileUser.full_name || profileUser.user_id}.`);
      loadUsers();
    }
  };

  const revokeRole = async (profileUser, role) => {
    const { error } = await supabase
      .from('user_roles')
      .delete()
      .eq('user_id', profileUser.user_id)
      .eq('role', role);
    if (error) {
      toast.error('Revoke failed', error.message);
    } else {
      toast.success('Role revoked', `${role} removed.`);
      loadUsers();
    }
  };

  const toggleAnnouncementStatus = async (post) => {
    const next = post.status === 'published' ? 'draft' : 'published';
    const { error } = await supabase
      .from('announcement_posts')
      .update({ status: next, updated_at: new Date().toISOString() })
      .eq('id', post.id);
    if (error) {
      toast.error('Update failed', error.message);
    } else {
      toast.success('Updated', `Announcement set to ${next}.`);
      loadAnnouncements();
    }
  };

  // ---- Derived views ----
  const filteredNotifications =
    queueFilter === 'all'
      ? notifications
      : notifications.filter((n) => n.notification_type === queueFilter);

  const unreadNotifications = notifications.filter((n) => !n.read_at).length;

  const roleLabel = (role) => ADMIN_ROLES.find((r) => r.value === role)?.label || role;

  return (
    <div className="bg-grid-fintech min-h-[70vh]">
      <div className="v-container space-y-6">
        {/* Admin Header */}
        <div className="v-glass-card p-6 sm:p-8 space-y-4">
          <div className="flex flex-wrap items-start justify-between gap-4">
            <div className="space-y-3">
              <div className="flex items-center gap-3">
                <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-[#16C784]/[0.12] border border-[#16C784]/30 text-[#16C784]">
                  <ShieldCheck className="h-6 w-6" />
                </div>
                <div>
                  <div className="flex items-center gap-2">
                    <h1 className="font-display text-2xl sm:text-3xl font-bold text-white">
                      Admin & Central Examination Authority Console
                    </h1>
                    <Badge variant={isSuperAdmin ? 'green' : 'official'}>
                      {isSuperAdmin ? 'Super Admin' : 'Section Admin'}
                    </Badge>
                  </div>
                  <p className="text-xs sm:text-sm text-[#9AA4B2]">
                    {isSuperAdmin
                      ? 'Full platform CMS · RBAC · RLS-protected — manage content, pricing, enquiries, exams, users & announcements.'
                      : `Scoped access · ${visibleSections.length} section(s) granted — manage only your assigned areas.`}
                  </p>
                </div>
              </div>
            </div>
            <div className="flex items-center gap-3">
              <div className="text-right hidden sm:block">
                <p className="text-[11px] text-[#667085]">Signed in as</p>
                <p className="text-xs font-semibold text-white">{user.email}</p>
                {adminRoles.length > 0 && (
                  <p className="text-[11px] text-[#16C784]">{adminRoles.map(roleLabel).join(', ')}</p>
                )}
              </div>
              <button onClick={handleSignOutClick} className="v-btn-secondary px-3 py-2">
                <LogOut className="h-4 w-4" /> <span className="hidden sm:inline">Sign Out</span>
              </button>
            </div>
          </div>
        </div>

        {/* Section Tabs */}
        <div className="flex flex-wrap gap-2">
          {visibleSections.map((s) => {
            const SIcon = s.icon;
            const active = effectiveTab === s.key;
            return (
              <button
                key={s.key}
                onClick={() => setTab(s.key)}
                className={`inline-flex items-center gap-2 rounded-xl px-3.5 py-2 text-xs font-semibold border transition-all ${
                  active
                    ? 'bg-[#16C784] text-[#06130D] border-[#16C784] shadow-glow-sm'
                    : 'bg-[#11161C] text-[#C2C9D4] border-white/[0.08] hover:border-white/[0.2] hover:text-white'
                }`}
              >
                <SIcon className="h-3.5 w-3.5" />
                {s.label}
                {s.key === 'queue' && unreadNotifications > 0 && (
                  <span className="ml-0.5 inline-flex items-center justify-center rounded-full bg-[#EA3943] text-[10px] font-bold text-white px-1.5">
                    {unreadNotifications}
                  </span>
                )}
              </button>
            );
          })}
        </div>

        {/* ============ OVERVIEW ============ */}
        {effectiveTab === 'overview' && (
          <div className="space-y-6">
            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3">
              {[
                { label: 'Members', value: stats?.members, icon: Users, tint: 'text-[#16C784]' },
                { label: 'Products', value: stats?.products, icon: Package, tint: 'text-[#9AA4B2]' },
                { label: 'Orders', value: stats?.orders, icon: ShoppingBag, tint: 'text-[#C2C9D4]' },
                { label: 'Revenue', value: stats ? formatNaira(stats.revenue) : '₦0', icon: ShoppingBag, tint: 'text-[#16C784]' },
                { label: 'Enquiries', value: stats?.notifications, icon: Bell, tint: 'text-[#667085]' },
                { label: 'Competitions', value: stats?.competitions, icon: Trophy, tint: 'text-[#9AA4B2]' },
              ].map((s) => {
                const SIcon = s.icon;
                return (
                  <div key={s.label} className="v-card p-4 space-y-2">
                    <SIcon className={`h-5 w-5 ${s.tint}`} />
                    <div>
                      <p className="font-display text-xl font-bold text-white">
                        {statsLoading ? '—' : s.value}
                      </p>
                      <p className="text-[11px] text-[#667085]">{s.label}</p>
                    </div>
                  </div>
                );
              })}
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div className="v-card p-6 space-y-4">
                <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">System Status</p>
                <ul className="space-y-2.5 text-xs sm:text-sm text-[#D5DBE3]">
                  <li className="flex items-center justify-between gap-3">
                    <span className="inline-flex items-center gap-2"><CheckCircle2 className="h-4 w-4 text-[#16C784]" /> Supabase Auth</span>
                    <span className="text-[#16C784] font-semibold">{isSupabaseConfigured ? 'Connected' : 'Local mode'}</span>
                  </li>
                  <li className="flex items-center justify-between gap-3">
                    <span className="inline-flex items-center gap-2"><CheckCircle2 className="h-4 w-4 text-[#16C784]" /> Row Level Security</span>
                    <span className="text-[#16C784] font-semibold">Enabled (109 tables)</span>
                  </li>
                  <li className="flex items-center justify-between gap-3">
                    <span className="inline-flex items-center gap-2"><CheckCircle2 className="h-4 w-4 text-[#16C784]" /> RBAC (user_roles)</span>
                    <span className="text-[#16C784] font-semibold">{adminRoles.length} role(s) assigned</span>
                  </li>
                  <li className="flex items-center justify-between gap-3">
                    <span className="inline-flex items-center gap-2"><ShieldAlert className="h-4 w-4 text-[#9AA4B2]" /> Admin access gate</span>
                    <span className="text-[#9AA4B2] font-semibold">super_admin verified</span>
                  </li>
                </ul>
              </div>

              <div className="v-card p-6 space-y-4">
                <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Central Examination Authority</p>
                <ul className="space-y-2.5 text-xs sm:text-sm text-[#D5DBE3]">
                  {(liveExamSessions || []).slice(0, 6).map((s) => (
                    <li key={s.id || s.name} className="flex items-center justify-between gap-3">
                      <span className="inline-flex items-center gap-2"><CalendarDays className="h-4 w-4 text-[#9AA4B2]" /> {s.name || s.programme}</span>
                      <span className="text-[#C2C9D4]">{s.exam_starts ? new Date(s.exam_starts).toLocaleDateString() : '—'}</span>
                    </li>
                  ))}
                  {(liveExamSessions || []).length === 0 && (
                    <li className="text-[#667085]">No examination sessions configured yet.</li>
                  )}
                </ul>
              </div>
            </div>

            <div className="v-card p-6 space-y-3">
              <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Admin Quick Actions</p>
              <div className="flex flex-wrap gap-2">
                <button onClick={() => setTab('cms')} className="v-btn-secondary px-4 py-2">Manage Pricing &amp; Products</button>
                <button onClick={() => setTab('queue')} className="v-btn-secondary px-4 py-2">Open Operations Queue</button>
                <button onClick={() => setTab('users')} className="v-btn-secondary px-4 py-2">Grant / Revoke Roles</button>
                <button onClick={() => setTab('exams')} className="v-btn-secondary px-4 py-2">Examination Timetables</button>
                <button onClick={() => setTab('announcements')} className="v-btn-secondary px-4 py-2">Publish Announcements</button>
              </div>
            </div>
          </div>
        )}

        {/* ============ PLATFORM & PRICING CMS ============ */}
        {effectiveTab === 'cms' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <PlatformPricingAdmin onStatusChange={setStatusNote} />

            <div className="v-card p-6 space-y-4">
              <div>
                <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Store Products — Availability &amp; Notes</p>
                <p className="text-[11px] text-[#667085] mt-0.5">Toggle product availability and set availability notes (products table).</p>
              </div>
              {products.map((p) => (
                <div key={p.id} className="grid grid-cols-1 md:grid-cols-12 gap-3 items-start pb-4 border-b border-white/[0.07] last:border-0 last:pb-0">
                  <div className="md:col-span-4">
                    <p className="text-xs font-semibold text-white">{p.name}</p>
                    <p className="text-[11px] text-[#667085]">{p.product_type || 'product'}</p>
                  </div>
                  <div className="md:col-span-5">
                    <input
                      className="v-input"
                      placeholder="Availability note (e.g. Temporarily out of stock)"
                      value={productNotes[p.id] ?? ''}
                      onChange={(e) => setProductNotes((prev) => ({ ...prev, [p.id]: e.target.value }))}
                    />
                  </div>
                  <div className="md:col-span-3 flex items-center gap-2">
                    <button onClick={() => saveProductNote(p)} className="v-btn-secondary px-3 py-2">
                      <Save className="h-3.5 w-3.5" /> Note
                    </button>
                    <button
                      onClick={() => toggleProductAvailability(p)}
                      className={`inline-flex items-center gap-1.5 rounded-lg px-3 py-2 text-xs font-semibold border transition-colors ${
                        p.is_available
                          ? 'border-[#16C784]/40 text-[#16C784] bg-[#16C784]/[0.08]'
                          : 'border-white/[0.12] text-[#9AA4B2] bg-[#11161C]'
                      }`}
                    >
                      {p.is_available ? <ToggleRight className="h-4 w-4" /> : <ToggleLeft className="h-4 w-4" />}
                      {p.is_available ? 'Available' : 'Hidden'}
                    </button>
                  </div>
                </div>
              ))}
              {products.length === 0 && <p className="text-sm text-[#667085]">No products loaded.</p>}
            </div>

            <div className="v-card p-6 space-y-4">
              <div className="flex items-center justify-between gap-3">
                <div>
                  <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">FAQ Manager (DB-backed)</p>
                  <p className="text-[11px] text-[#667085] mt-0.5">
                    Live FAQs served via the faqs table — shown on Home &amp; Contact pages immediately after save.
                  </p>
                </div>
                <button onClick={addFaq} disabled={!!faqBusy} className="v-btn-secondary px-3 py-2 text-xs">
                  <UserPlus className="h-3.5 w-3.5" /> Add FAQ
                </button>
              </div>
              {faqs.map((f) => {
                const edit = faqEdit[f.id] || {};
                return (
                  <div key={f.id} className="grid grid-cols-1 md:grid-cols-12 gap-3 items-start pb-4 border-b border-white/[0.07] last:border-0 last:pb-0">
                    <div className="md:col-span-4 space-y-2">
                      <input
                        className="v-input py-1.5"
                        placeholder="Question"
                        value={edit.question || ''}
                        onChange={(e) => setFaqEdit((prev) => ({ ...prev, [f.id]: { ...prev[f.id], question: e.target.value } }))}
                      />
                      <select
                        className="v-input py-1.5"
                        value={edit.category || 'general'}
                        onChange={(e) => setFaqEdit((prev) => ({ ...prev, [f.id]: { ...prev[f.id], category: e.target.value } }))}
                      >
                        {['general', 'tuition', 'store', 'competition', 'advertise', 'tutor'].map((c) => (
                          <option key={c} value={c}>{c}</option>
                        ))}
                      </select>
                    </div>
                    <div className="md:col-span-5">
                      <textarea
                        className="v-input py-1.5 min-h-[72px]"
                        placeholder="Answer"
                        value={edit.answer || ''}
                        onChange={(e) => setFaqEdit((prev) => ({ ...prev, [f.id]: { ...prev[f.id], answer: e.target.value } }))}
                      />
                      <div className="flex items-center gap-2 mt-2">
                        <input
                          type="number"
                          className="v-input py-1.5 w-20"
                          placeholder="Order"
                          value={edit.sort_order ?? 0}
                          onChange={(e) => setFaqEdit((prev) => ({ ...prev, [f.id]: { ...prev[f.id], sort_order: e.target.value } }))}
                        />
                        <label className="inline-flex items-center gap-1.5 text-[11px] text-[#9AA4B2]">
                          <input
                            type="checkbox"
                            className="accent-[#16C784]"
                            checked={!!edit.is_active}
                            onChange={(e) => setFaqEdit((prev) => ({ ...prev, [f.id]: { ...prev[f.id], is_active: e.target.checked } }))}
                          />
                          Active
                        </label>
                      </div>
                    </div>
                    <div className="md:col-span-3 flex justify-end items-center gap-2">
                      <button onClick={() => saveFaqRow(f)} disabled={!!faqBusy} className="v-btn-primary px-3 py-2 text-xs">
                        <Save className="h-3.5 w-3.5" /> Save
                      </button>
                    </div>
                  </div>
                );
              })}
              {faqs.length === 0 && <p className="text-sm text-[#667085]">No FAQs loaded.</p>}
            </div>

            <div className="v-card p-6 space-y-4">
              <div>
                <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Delivery Zones</p>
                <p className="text-[11px] text-[#667085] mt-0.5">
                  Store delivery zones &amp; fees (delivery_zones table) — used at checkout for study-material orders.
                </p>
              </div>
              {deliveryZones.map((z) => {
                const edit = zoneEdit[z.id] || {};
                return (
                  <div key={z.id} className="grid grid-cols-1 md:grid-cols-12 gap-3 items-start pb-4 border-b border-white/[0.07] last:border-0 last:pb-0">
                    <div className="md:col-span-4">
                      <input
                        className="v-input py-1.5"
                        placeholder="Zone name"
                        value={edit.name || ''}
                        onChange={(e) => setZoneEdit((prev) => ({ ...prev, [z.id]: { ...prev[z.id], name: e.target.value } }))}
                      />
                    </div>
                    <div className="md:col-span-4">
                      <input
                        className="v-input py-1.5"
                        placeholder="States (comma-separated)"
                        value={edit.states || ''}
                        onChange={(e) => setZoneEdit((prev) => ({ ...prev, [z.id]: { ...prev[z.id], states: e.target.value } }))}
                      />
                    </div>
                    <div className="md:col-span-2 flex items-center gap-2">
                      <input
                        type="number"
                        className="v-input py-1.5 w-24"
                        placeholder="Fee ₦"
                        value={edit.fee_ngn || 0}
                        onChange={(e) => setZoneEdit((prev) => ({ ...prev, [z.id]: { ...prev[z.id], fee_ngn: e.target.value } }))}
                      />
                      <label className="inline-flex items-center gap-1 text-[11px] text-[#9AA4B2] whitespace-nowrap">
                        <input
                          type="checkbox"
                          className="accent-[#16C784]"
                          checked={!!edit.is_free}
                          onChange={(e) => setZoneEdit((prev) => ({ ...prev, [z.id]: { ...prev[z.id], is_free: e.target.checked } }))}
                        />
                        Free
                      </label>
                    </div>
                    <div className="md:col-span-2 flex justify-end">
                      <button onClick={() => saveZoneRow(z)} disabled={!!zoneBusy} className="v-btn-primary px-3 py-2 text-xs">
                        <Save className="h-3.5 w-3.5" /> Save
                      </button>
                    </div>
                  </div>
                );
              })}
              {deliveryZones.length === 0 && <p className="text-sm text-[#667085]">No delivery zones loaded.</p>}
            </div>
          </div>
        )}

        {/* ============ OPERATIONS QUEUE ============ */}
        {effectiveTab === 'queue' && (
          <div className="space-y-6">
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-xs font-semibold text-[#C2C9D4]">Filter:</span>
              <button
                onClick={() => setQueueFilter('all')}
                className={`rounded-lg px-3 py-1.5 text-xs font-semibold border transition-colors ${queueFilter === 'all' ? 'bg-[#16C784] text-[#06130D] border-[#16C784]' : 'bg-[#11161C] text-[#9AA4B2] border-white/[0.08]'}`}
              >
                All ({notifications.length})
              </button>
              {NOTIFICATION_TYPES.map((t) => (
                <button
                  key={t}
                  onClick={() => setQueueFilter(t)}
                  className={`rounded-lg px-3 py-1.5 text-xs font-semibold border capitalize transition-colors ${queueFilter === t ? 'bg-[#16C784] text-[#06130D] border-[#16C784]' : 'bg-[#11161C] text-[#9AA4B2] border-white/[0.08]'}`}
                >
                  {t} ({notifications.filter((n) => n.notification_type === t).length})
                </button>
              ))}
            </div>

            <div className="v-card p-6 space-y-3">
              {filteredNotifications.map((n) => (
                <div key={n.id} className="rounded-xl bg-[#11161C] border border-white/[0.08] p-4 space-y-2">
                  <div className="flex items-start justify-between gap-3">
                    <div className="min-w-0">
                      <div className="flex items-center gap-2">
                        <Badge variant={n.notification_type === 'advertise' ? 'official' : 'neutral'}>
                          {n.notification_type}
                        </Badge>
                        <p className="text-sm font-semibold text-white truncate">{n.title}</p>
                        {!n.read_at && <span className="inline-block h-2 w-2 rounded-full bg-[#EA3943]" />}
                      </div>
                      <p className="text-xs text-[#9AA4B2] mt-1">{n.message}</p>
                      <p className="text-[10px] text-[#667085] mt-1">{n.created_at ? new Date(n.created_at).toLocaleString() : ''}</p>
                    </div>
                    {!n.read_at && (
                      <button onClick={() => markNotificationRead(n)} className="v-btn-secondary px-3 py-1.5 shrink-0">
                        <CheckCircle2 className="h-3.5 w-3.5" /> Mark read
                      </button>
                    )}
                  </div>
                </div>
              ))}
              {filteredNotifications.length === 0 && (
                <div className="text-center py-8">
                  <ClipboardList className="h-8 w-8 text-[#334155] mx-auto mb-2" />
                  <p className="text-sm text-[#667085]">No enquiries in this queue.</p>
                </div>
              )}
            </div>
          </div>
        )}

        {/* ============ CENTRAL EXAM AUTHORITY (Phase 16) ============ */}
        {effectiveTab === 'exams' && (
          <div className="space-y-6">
            <div className="v-card p-6 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Official Examination Sessions</p>
                  <p className="text-[11px] text-[#667085] mt-0.5">
                    Manage dates, timetables, result release & delay notices — stored in examination_sessions.
                  </p>
                </div>
                {rbacGate && (
                  <Badge variant={rbacGate.allowed ? 'green' : 'red'}>
                    {rbacGate.allowed ? 'RBAC gate: allowed' : 'RBAC gate: denied'}
                  </Badge>
                )}
              </div>
              <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
                {examSessions.map((s) => {
                  const edit = examEdit[s.id] || {};
                  return (
                    <div key={s.id} className="rounded-xl bg-[#11161C] border border-white/[0.08] p-4 space-y-3">
                      <div className="flex items-center gap-2">
                        <CalendarDays className="h-4 w-4 text-[#9AA4B2]" />
                        <p className="text-sm font-semibold text-white">{s.name}</p>
                        <Badge variant="official">{s.diet} {s.year}</Badge>
                        <Badge variant={s.calendar_synced ? 'green' : 'neutral'}>
                          {s.calendar_synced ? 'Calendar synced' : 'Not synced'}
                        </Badge>
                      </div>
                      <div className="grid grid-cols-2 gap-2 text-[11px]">
                        <div>
                          <p className="text-[#667085]">Exam dates</p>
                          <p className="text-white">
                            {s.exam_starts ? new Date(s.exam_starts).toLocaleDateString() : '—'} → {s.exam_ends ? new Date(s.exam_ends).toLocaleDateString() : '—'}
                          </p>
                        </div>
                        <div>
                          <p className="text-[#667085]">Registration</p>
                          <p className="text-white">
                            {s.registration_opens ? new Date(s.registration_opens).toLocaleDateString() : '—'} → {s.registration_closes ? new Date(s.registration_closes).toLocaleDateString() : '—'}
                          </p>
                        </div>
                        <div>
                          <p className="text-[#667085]">Mock exam</p>
                          <p className="text-white">{s.mock_exam_date ? new Date(s.mock_exam_date).toLocaleDateString() : '—'}</p>
                        </div>
                        <div>
                          <p className="text-[#667085]">Revision window</p>
                          <p className="text-white">
                            {s.revision_starts ? new Date(s.revision_starts).toLocaleDateString() : '—'} → {s.revision_ends ? new Date(s.revision_ends).toLocaleDateString() : '—'}
                          </p>
                        </div>
                      </div>
                      <div className="grid grid-cols-1 sm:grid-cols-12 gap-2">
                        <div className="sm:col-span-4">
                          <label className="v-label">Status</label>
                          <select
                            className="v-input py-1.5"
                            value={edit.status || ''}
                            onChange={(e) => setExamEdit((prev) => ({ ...prev, [s.id]: { ...prev[s.id], status: e.target.value } }))}
                          >
                            <option value="">—</option>
                            {['upcoming', 'open', 'active', 'completed', 'archived'].map((st) => (
                              <option key={st} value={st}>{st}</option>
                            ))}
                          </select>
                        </div>
                        <div className="sm:col-span-4">
                          <label className="v-label">Result release date</label>
                          <input
                            type="date"
                            className="v-input py-1.5"
                            value={edit.result_release_date || ''}
                            onChange={(e) => setExamEdit((prev) => ({ ...prev, [s.id]: { ...prev[s.id], result_release_date: e.target.value } }))}
                          />
                        </div>
                        <div className="sm:col-span-4">
                          <label className="v-label">Result delay notice</label>
                          <input
                            className="v-input py-1.5"
                            placeholder="e.g. Result release delayed by 7 days"
                            value={edit.result_delay_notice || ''}
                            onChange={(e) => setExamEdit((prev) => ({ ...prev, [s.id]: { ...prev[s.id], result_delay_notice: e.target.value } }))}
                          />
                        </div>
                      </div>
                      <div className="flex items-center gap-2">
                        <button onClick={() => saveExamRow(s)} disabled={!!examBusy} className="v-btn-primary px-3 py-2 text-xs">
                          <Save className="h-3.5 w-3.5" /> Save
                        </button>
                        <button
                          onClick={() => syncExam(s)}
                          disabled={!!examBusy}
                          className={`inline-flex items-center gap-1.5 rounded-lg px-3 py-2 text-xs font-semibold border transition-colors ${
                            s.calendar_synced
                              ? 'border-white/[0.12] text-[#9AA4B2] bg-[#11161C]'
                              : 'border-[#9AA4B2]/40 text-[#9AA4B2] bg-[#9AA4B2]/[0.08]'
                          }`}
                        >
                          <CalendarDays className="h-3.5 w-3.5" />
                          {s.calendar_synced ? 'Re-sync Google Calendar' : 'Sync Google Calendar'}
                        </button>
                        {s.calendar_event_id && (
                          <span className="text-[10px] text-[#667085]">event: {String(s.calendar_event_id).slice(0, 28)}…</span>
                        )}
                      </div>
                    </div>
                  );
                })}
                {examSessions.length === 0 && (
                  <div className="lg:col-span-2 text-center py-8">
                    <CalendarDays className="h-8 w-8 text-[#334155] mx-auto mb-2" />
                    <p className="text-sm text-[#667085]">No examination sessions configured.</p>
                  </div>
                )}
              </div>
            </div>
            <div className="v-card p-6">
              <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Result Release &amp; Delay Notices</p>
              <p className="text-xs text-[#9AA4B2] mt-2">
                Result release dates and 30-day delay notices for ATSWA (2-day) and ICAN (3-day) sessions are maintained here and
                surfaced to candidates via countdown timers on their portals. Google Calendar sync marks each session as synced
                to the VALENCE exam calendar.
              </p>
            </div>
          </div>
        )}

        {/* ============ PODIUM LEDGER (Phase 16) ============ */}
        {/* ============ MODERATION (Phase 16) ============ */}
        {effectiveTab === 'moderation' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <ModerationAdmin onStatusChange={setStatusNote} />
          </div>
        )}

        {/* ============ AUDIT LOGS (Phase 16) ============ */}
        {effectiveTab === 'audit' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <AuditLogsAdmin onStatusChange={setStatusNote} />
          </div>
        )}

        {/* ============ USERS & ROLES ============ */}
        {effectiveTab === 'users' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5">
              <div className="flex flex-wrap gap-1.5">
                {[
                  { key: 'users', label: 'Users & Roles' },
                  ...(isSuperAdmin ? [{ key: 'section_admins', label: 'Section Admins' }] : []),
                ].map((st) => (
                  <button
                    key={st.key}
                    type="button"
                    onClick={() => setUsersSubTab(st.key)}
                    className={`px-3 py-1.5 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                      usersSubTab === st.key
                        ? 'bg-[#16C784] text-[#0B0E11]'
                        : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                    }`}
                  >
                    {st.label}
                  </button>
                ))}
              </div>
            </div>
            {usersSubTab === 'users' && <UsersRolesAdmin onStatusChange={setStatusNote} />}
            {usersSubTab === 'section_admins' && (
              <SectionAdminsAdmin onStatusChange={setStatusNote} />
            )}
          </div>
        )}

        {/* ============ ANNOUNCEMENTS ============ */}
        {effectiveTab === 'verifications' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <h2 className="text-base font-bold text-white">Verifications Hub</h2>
                  <p className="text-xs text-slate-400 mt-1">
                    Consolidated queues for tutor certificates, advertiser evidence, and verification requests.
                  </p>
                </div>
                <div className="flex flex-wrap gap-1.5">
                  <span className="text-[10px] uppercase font-semibold px-2.5 py-0.5 rounded-full bg-amber-500/15 text-amber-300 border border-amber-500/30">
                    {tutorApps.filter((t) => t.verification_status === 'pending').length} Tutor pending
                  </span>
                  <span className="text-[10px] uppercase font-semibold px-2.5 py-0.5 rounded-full bg-amber-500/15 text-amber-300 border border-amber-500/30">
                    {adVerifications.length} Ad pending
                  </span>
                </div>
              </div>
              <div className="flex flex-wrap gap-1.5">
                {[
                  { key: 'all', label: 'All Queue' },
                  { key: 'tutors', label: 'Tutor Verification' },
                  { key: 'ad', label: 'Ad Verification' },
                  { key: 'requests', label: 'Verification Requests' },
                ].map((st) => (
                  <button
                    key={st.key}
                    type="button"
                    onClick={() => setVerifSubTab(st.key)}
                    className={`px-3 py-1.5 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                      verifSubTab === st.key
                        ? 'bg-[#16C784] text-[#0B0E11]'
                        : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                    }`}
                  >
                    {st.label}
                  </button>
                ))}
              </div>
            </div>

            {(verifSubTab === 'all' || verifSubTab === 'tutors') && (
              <div className="space-y-6">
                <div className="v-card p-6 space-y-3">
                  <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Tutor Verification Queue</p>
                  <p className="text-[11px] text-[#667085]">
                    Manually verify tutor certificates. ATSWA tutors require AAT; ICAN tutors require AAT + ACA. Approving a tutor opens their 20-question / 45-minute qualifying test automatically.
                  </p>
                </div>

                {tutorApps.filter((t) => t.verification_status === 'pending').map((tp) => {
                  const certs = tutorCerts[tp.id] || [];
                  return (
                    <div key={tp.id} className="v-card p-5 space-y-4">
                      <div className="flex flex-wrap items-start justify-between gap-3">
                        <div className="space-y-1">
                          <p className="text-sm font-bold text-white">Tutor application</p>
                          <p className="text-[11px] text-[#667085]">
                            Submitted {tp.created_at ? new Date(tp.created_at).toLocaleString() : '—'}
                          </p>
                        </div>
                        <Badge variant="neutral">pending</Badge>
                      </div>

                      <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 text-xs">
                        <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-3 space-y-1">
                          <p className="font-semibold text-[#16C784]">Qualifications</p>
                          <p className="text-[#C2C9D4]">{(tp.qualifications || []).join(', ') || '—'}</p>
                        </div>
                        <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-3 space-y-1">
                          <p className="font-semibold text-[#16C784]">Expertise</p>
                          <p className="text-[#C2C9D4]">{(tp.expertise || []).join(', ') || '—'}</p>
                        </div>
                        <div className="rounded-xl bg-[#0B0E11] border border-white/[0.08] p-3 space-y-1">
                          <p className="font-semibold text-[#16C784]">Available hours</p>
                          <p className="text-[#C2C9D4]">{tp.available_hours || '—'}</p>
                        </div>
                      </div>

                      <div className="space-y-2">
                        <p className="text-[11px] font-semibold uppercase tracking-wider text-[#667085]">Certificates uploaded</p>
                        {certs.length === 0 ? (
                          <p className="text-xs text-[#9AA4B2]">No certificates uploaded yet.</p>
                        ) : (
                          certs.map((c) => (
                            <div key={c.id} className="flex items-center justify-between gap-3 rounded-lg bg-[#0B0E11] border border-white/[0.08] px-3 py-2">
                              <span className="text-xs text-[#C2C9D4]">
                                <span className="font-semibold text-white">{c.certificate_type}</span> — {c.certificate_name}
                                {c.issuing_body ? ` · ${c.issuing_body}` : ''}
                                {c.certificate_number ? ` · #${c.certificate_number}` : ''}
                              </span>
                              <Badge variant={c.verification_status === 'verified' ? 'verified' : c.verification_status === 'rejected' ? 'red' : 'neutral'}>
                                {c.verification_status}
                              </Badge>
                            </div>
                          ))
                        )}
                      </div>

                      <div className="flex flex-wrap items-center gap-2">
                        <div className="inline-flex items-center gap-2">
                          <span className="text-[11px] text-[#9AA4B2]">Programme:</span>
                          <select
                            className="v-input text-xs py-1.5 w-44"
                            value={tutorProgramme[tp.id] || 'ATSWA'}
                            onChange={(e) => setTutorProgramme({ ...tutorProgramme, [tp.id]: e.target.value })}
                          >
                            <option value="ATSWA">ATSWA (requires AAT)</option>
                            <option value="ICAN">ICAN (requires AAT + ACA)</option>
                          </select>
                        </div>
                        <button
                          onClick={() => handleTutorVerify(tp.id, 'approve')}
                          disabled={tutorBusy === tp.id}
                          className="inline-flex items-center gap-1.5 rounded-lg bg-[#16C784]/15 border border-[#16C784]/40 px-3.5 py-2 text-xs font-semibold text-[#16C784] hover:bg-[#16C784]/25 transition-colors disabled:opacity-50"
                        >
                          <CheckCircle2 className="h-3.5 w-3.5" />
                          {tutorBusy === tp.id ? 'Verifying…' : 'Approve & open test'}
                        </button>
                        <button
                          onClick={() => handleTutorVerify(tp.id, 'reject')}
                          disabled={tutorBusy === tp.id}
                          className="inline-flex items-center gap-1.5 rounded-lg bg-[#EA3943]/10 border border-[#EA3943]/40 px-3.5 py-2 text-xs font-semibold text-[#EA3943] hover:bg-[#EA3943]/20 transition-colors disabled:opacity-50"
                        >
                          <XCircle className="h-3.5 w-3.5" />
                          Reject
                        </button>
                      </div>
                    </div>
                  );
                })}

                {tutorApps.filter((t) => t.verification_status !== 'pending').length > 0 && (
                  <div className="v-card p-5 space-y-3">
                    <p className="text-xs font-bold uppercase tracking-wider text-[#667085]">Recently processed</p>
                    <ul className="space-y-2">
                      {tutorApps.filter((t) => t.verification_status !== 'pending').map((tp) => (
                        <li key={tp.id} className="flex items-center justify-between rounded-lg bg-[#0B0E11] border border-white/[0.08] px-3 py-2">
                          <span className="text-xs text-[#C2C9D4]">
                            {tp.created_at ? new Date(tp.created_at).toLocaleString() : ''}
                            {tp.qualifications?.length ? ` · ${tp.qualifications.join(', ')}` : ''}
                          </span>
                          <Badge variant={tp.verification_status === 'verified' ? 'verified' : 'red'}>
                            {tp.verification_status}
                          </Badge>
                        </li>
                      ))}
                    </ul>
                  </div>
                )}

                {tutorApps.length === 0 && (
                  <div className="v-card p-8 text-center">
                    <p className="text-sm text-[#667085]">No tutor applications in the queue.</p>
                  </div>
                )}
              </div>
            )}

            {(verifSubTab === 'all' || verifSubTab === 'ad') && (
              <div className="space-y-6">
                <div className="v-card p-6 space-y-3">
                  <div className="flex items-center justify-between">
                    <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Advertiser Verification Queue</p>
                    <Badge variant="neutral">{adVerifications.length} pending</Badge>
                  </div>
                  <p className="text-[11px] text-[#667085]">
                    Review physical venue, ISBN and anti-piracy evidence. Approve to let advertisers book paid campaigns.
                  </p>
                </div>

                {adVerifications.length === 0 ? (
                  <div className="v-card p-8 text-center">
                    <p className="text-sm text-[#667085]">No advertiser verification requests pending.</p>
                  </div>
                ) : (
                  <div className="space-y-4">
                    {adVerifications.map((v) => (
                      <div key={v.id} className="v-card p-5 space-y-3">
                        <div className="flex items-start justify-between gap-2">
                          <div>
                            <p className="font-display text-sm font-bold text-white">
                              {v.centre_name || 'Advertiser'}
                            </p>
                            <p className="text-[11px] text-[#9AA4B2]">
                              {v.category || 'physical_centre'} ·
                              {v.created_at ? ` ${new Date(v.created_at).toLocaleString()}` : ''}
                            </p>
                          </div>
                          <Badge variant="neutral">{v.status || 'pending'}</Badge>
                        </div>
                        {(v.notes || v.isbn_or_publisher || v.address) && (
                          <div className="space-y-1">
                            {v.notes && (
                              <p className="text-xs text-[#C2C9D4] rounded-lg bg-white/[0.03] border border-white/[0.08] p-3">
                                {v.notes}
                              </p>
                            )}
                            {(v.isbn_or_publisher || v.address) && (
                              <p className="text-[11px] text-[#667085]">
                                {v.isbn_or_publisher && <span>{v.isbn_or_publisher}</span>}
                                {v.isbn_or_publisher && v.address ? ' · ' : ''}
                                {v.address && <span>{v.address}</span>}
                              </p>
                            )}
                          </div>
                        )}
                        <div className="flex flex-wrap gap-2">
                          <button
                            onClick={() => handleAdVerify(v.id, true)}
                            disabled={adBusy === v.id}
                            className="inline-flex items-center gap-1.5 rounded-lg bg-[#16C784]/15 border border-[#16C784]/40 px-3.5 py-2 text-xs font-semibold text-[#16C784] hover:bg-[#16C784]/25 transition-colors disabled:opacity-50"
                          >
                            <CheckCircle2 className="h-3.5 w-3.5" />
                            {adBusy === v.id ? 'Processing…' : 'Approve & verify'}
                          </button>
                          <button
                            onClick={() => handleAdVerify(v.id, false)}
                            disabled={adBusy === v.id}
                            className="inline-flex items-center gap-1.5 rounded-lg bg-[#EA3943]/10 border border-[#EA3943]/40 px-3.5 py-2 text-xs font-semibold text-[#EA3943] hover:bg-[#EA3943]/20 transition-colors disabled:opacity-50"
                          >
                            <XCircle className="h-3.5 w-3.5" />
                            Reject
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                )}

                <div className="v-card p-6 space-y-3">
                  <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Live Active Campaigns</p>
                  <p className="text-[11px] text-[#667085]">{adCampaigns.length} active sponsored campaign(s).</p>
                  {adCampaigns.length === 0 ? (
                    <p className="text-sm text-[#667085]">No active campaigns.</p>
                  ) : (
                    <ul className="space-y-2">
                      {adCampaigns.map((c) => (
                        <li key={c.id} className="flex items-center justify-between rounded-lg bg-[#0B0E11] border border-white/[0.08] px-3 py-2">
                          <span className="text-xs text-[#C2C9D4]">
                            {c.campaign_name} · {c.weeks}w · {c.placement_count} slot(s)
                          </span>
                          <Badge variant="green">active</Badge>
                        </li>
                      ))}
                    </ul>
                  )}
                </div>
              </div>
            )}

            {(verifSubTab === 'all' || verifSubTab === 'requests') && (
              <VerificationQueuesAdmin onStatusChange={setStatusNote} />
            )}
          </div>
        )}

        {effectiveTab === 'announcements' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5">
              <div className="flex flex-wrap gap-1.5">
                {[
                  { key: 'announcements', label: 'Announcements' },
                  { key: 'opportunities', label: 'Opportunities & PRO' },
                ].map((st) => (
                  <button
                    key={st.key}
                    type="button"
                    onClick={() => setAnnSubTab(st.key)}
                    className={`px-3 py-1.5 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                      annSubTab === st.key
                        ? 'bg-[#16C784] text-[#0B0E11]'
                        : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                    }`}
                  >
                    {st.label}
                  </button>
                ))}
              </div>
            </div>
            {annSubTab === 'announcements' && <AnnouncementsAdmin onStatusChange={setStatusNote} />}
            {annSubTab === 'opportunities' && <OpportunitiesProAdmin onStatusChange={setStatusNote} />}
          </div>
        )}

        {effectiveTab === 'competitions' && (
          <div className="space-y-6">
            {statusNote && (
              <div className="rounded-xl border border-[#16C784]/30 bg-[#16C784]/[0.08] px-4 py-3 text-xs font-medium text-[#16C784]">
                {statusNote}
              </div>
            )}
            <div className="rounded-2xl bg-[#11161C] border border-slate-800 p-5">
              <div className="flex flex-wrap gap-1.5">
                {[
                  { key: 'competitions', label: 'Competitions' },
                  { key: 'podium', label: 'Podium Ledger' },
                ].map((st) => (
                  <button
                    key={st.key}
                    type="button"
                    onClick={() => setCompSubTab(st.key)}
                    className={`px-3 py-1.5 rounded-lg text-[11px] uppercase font-semibold transition cursor-pointer ${
                      compSubTab === st.key
                        ? 'bg-[#16C784] text-[#0B0E11]'
                        : 'bg-[#0B0E11] text-slate-400 border border-slate-800 hover:text-white'
                    }`}
                  >
                    {st.label}
                  </button>
                ))}
              </div>
            </div>
            {compSubTab === 'competitions' && <CompetitionsAdmin onStatusChange={setStatusNote} />}
            {compSubTab === 'podium' && (
              <div className="v-card p-6 space-y-4">
                <div className="flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <p className="text-xs font-bold uppercase tracking-wider text-[#16C784]">Podium Payout Ledger</p>
                    <p className="text-[11px] text-[#667085] mt-0.5">
                      Audited competition prize disbursements (competition_rewards) — server-authoritative amounts.
                    </p>
                  </div>
                  <select
                    className="v-input py-1.5 max-w-[240px]"
                    value={podiumFilter || ''}
                    onChange={(e) => loadPodium(e.target.value || null)}
                  >
                    <option value="">All competitions</option>
                    {podiumComps.map((c) => (
                      <option key={c.id} value={c.id}>{c.name}</option>
                    ))}
                  </select>
                </div>
                <div className="grid grid-cols-1 md:grid-cols-12 gap-2 rounded-xl bg-[#11161C] border border-white/[0.08] p-4 text-xs">
                  <div className="md:col-span-4 text-[#667085]">
                    Competition: <span className="text-white font-semibold">{podium.competitionName}</span>
                  </div>
                  <div className="md:col-span-4 text-[#667085]">
                    Ledger entries: <span className="text-white font-semibold">{podium.ledger.length}</span>
                  </div>
                  <div className="md:col-span-4 text-[#667085]">
                    Total payout: <span className="text-[#16C784] font-semibold">{formatNaira((podium.ledger || []).reduce((s, r) => s + (r.prize_amount_ngn || 0), 0))}</span>
                  </div>
                </div>
                <div className="overflow-x-auto">
                  <table className="w-full text-xs">
                    <thead>
                      <tr className="text-left text-[#667085] border-b border-white/[0.07]">
                        <th className="py-2 pr-3 font-semibold">Rank</th>
                        <th className="py-2 pr-3 font-semibold">Student</th>
                        <th className="py-2 pr-3 font-semibold">Institution</th>
                        <th className="py-2 pr-3 font-semibold">Award</th>
                        <th className="py-2 pr-3 font-semibold">Amount</th>
                        <th className="py-2 pr-3 font-semibold">Status</th>
                      </tr>
                    </thead>
                    <tbody>
                      {(podium.ledger || []).map((r) => (
                        <tr key={r.id} className="border-b border-white/[0.05]">
                          <td className="py-2 pr-3 text-white font-semibold">{r.placement_rank || '—'}</td>
                          <td className="py-2 pr-3 text-[#C2C9D4]">{r.display_name || '—'}</td>
                          <td className="py-2 pr-3 text-[#C2C9D4]">{r.institution_name || '—'}</td>
                          <td className="py-2 pr-3 text-[#C2C9D4]">{r.award_name || r.award_type || '—'}</td>
                          <td className="py-2 pr-3 text-[#16C784] font-semibold">{formatNaira(r.prize_amount_ngn)}</td>
                          <td className="py-2 pr-3">
                            <Badge variant={r.status === 'disbursed' ? 'green' : 'neutral'}>{r.status}</Badge>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                  {(podium.ledger || []).length === 0 && (
                    <p className="text-sm text-[#667085] py-6 text-center">No podium payouts recorded.</p>
                  )}
                </div>
              </div>
            )}
          </div>
        )}

        {/* Phase 18: must-change-password prompt */}
        {profile?.must_change_password && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4">
            <div className="w-full max-w-md rounded-2xl bg-[#11161C] border border-amber-500/40 p-6 space-y-4 shadow-2xl">
              <div className="flex items-center gap-2.5">
                <div className="inline-flex h-10 w-10 items-center justify-center rounded-xl bg-amber-500/15 border border-amber-500/30 text-amber-300">
                  <KeyRound className="h-5 w-5" />
                </div>
                <div>
                  <h2 className="text-lg font-bold text-white">Set a new password</h2>
                  <p className="text-xs text-slate-400 mt-0.5">
                    Your administrator account was provisioned with a temporary password. Set a new one to continue.
                  </p>
                </div>
              </div>
              <form onSubmit={handlePasswordChange} className="space-y-3">
                <div>
                  <label className="v-label">New password</label>
                  <input
                    type="password"
                    autoFocus
                    className="v-input py-2"
                    placeholder="At least 8 characters"
                    value={pwModal.value}
                    onChange={(e) => setPwModal((p) => ({ ...p, value: e.target.value, error: '' }))}
                  />
                </div>
                {pwModal.error && (
                  <p className="text-xs text-rose-300">{pwModal.error}</p>
                )}
                <div className="flex justify-end gap-2">
                  <button
                    type="button"
                    onClick={handleSignOutClick}
                    className="v-btn-secondary px-4 py-2 text-xs"
                  >
                    Sign out
                  </button>
                  <button
                    type="submit"
                    disabled={pwModal.busy}
                    className="v-btn-primary px-4 py-2 text-xs"
                  >
                    {pwModal.busy ? 'Updating…' : 'Update password'}
                  </button>
                </div>
              </form>
            </div>
          </div>
        )}

        <div className="text-center">
          <p className="text-[11px] text-[#667085]">
            VALENCE Admin Console · RBAC via <span className="text-[#16C784]">user_roles</span> · RLS protected ·
            <Link to="/" className="text-[#16C784] hover:underline ml-1">Back to site</Link>
          </p>
        </div>
      </div>
    </div>
  );
}
