/**
 * VALENCE Phase 18 — Per-section admin credential provisioning & updates
 *
 * Super-admin-only Edge Function for managing section admins.
 *
 * Actions:
 *   create            — generate a strong random password (or use a provided
 *                       one), create the Auth user (email_confirm: true),
 *                       upsert profiles (role: 'section_admin',
 *                       must_change_password: true) and admin_section_assignments
 *                       for the chosen section_keys, and return the one-time
 *                       generated_password to the caller.
 *   update_credentials — update a section admin's email and/or password via
 *                       auth.admin.updateUserById, sync email on profiles and
 *                       admin_section_assignments, and set
 *                       must_change_password: true when a password is reset.
 *   assign_sections   — set the active section assignments for a section admin
 *                       (the provided section_keys become active; any active
 *                       assignments for the user not in the list are deactivated).
 *   toggle_section    — flip the active flag for a single (user, section).
 *
 * Security:
 *   - The caller's JWT is verified and is_super_admin() is confirmed before any
 *     privileged action. Non-super-admins get 403.
 *   - Passwords are never stored on profiles or admin_section_assignments and
 *     never logged. They live only in Auth (hashed by Supabase) and are returned
 *     to the caller exactly once (for create).
 *   - SUPABASE_SERVICE_ROLE_KEY is used only server-side and never exposed.
 */
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const supabase = createClient(supabaseUrl, supabaseServiceKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

const VALID_SECTIONS = [
  'overview',
  'cms',
  'queue',
  'verifications_hub',
  'exams',
  'competitions_podium',
  'moderation',
  'audit',
  'users',
  'comms_opportunities',
];

async function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

/** Generate a strong random password (20 chars, mixed classes). */
function generatePassword(length = 20) {
  const lower = 'abcdefghijkmnopqrstuvwxyz';
  const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  const digits = '23456789';
  const symbols = '!@#$%^&*()-_=+';
  const all = lower + upper + digits + symbols;
  const cryptoObj = globalThis.crypto;
  const bytes = new Uint32Array(length);
  cryptoObj.getRandomValues(bytes);
  let pass = '';
  // Guarantee at least one of each class
  pass += lower[bytes[0] % lower.length];
  pass += upper[bytes[1] % upper.length];
  pass += digits[bytes[2] % digits.length];
  pass += symbols[bytes[3] % symbols.length];
  for (let i = 4; i < length; i++) {
    pass += all[bytes[i] % all.length];
  }
  // Shuffle
  const arr = pass.split('');
  for (let i = arr.length - 1; i > 0; i--) {
    const j = bytes[i + 4] % (i + 1);
    [arr[i], arr[j]] = [arr[j], arr[i]];
  }
  return arr.join('');
}

/** Verify the caller's JWT and confirm they are a super admin. */
async function verifySuperAdmin(req) {
  const token = req.headers.get('Authorization')?.replace('Bearer ', '') || '';
  const { data: authData, error: authError } = await supabase.auth.getUser(token);
  if (authError || !authData?.user) {
    return { ok: false, status: 401, error: 'Unauthorized. Please sign in.' };
  }
  const uid = authData.user.id;
  // is_super_admin() checks profiles.role = 'super_admin' OR account_type = 'admin'
  const { data: prof, error: profErr } = await supabase
    .from('profiles')
    .select('role, account_type')
    .eq('user_id', uid)
    .maybeSingle();
  if (profErr) {
    return { ok: false, status: 500, error: profErr.message };
  }
  const isSuper =
    prof?.role === 'super_admin' || prof?.account_type === 'admin';
  if (!isSuper) {
    return { ok: false, status: 403, error: 'Super admin privileges required.' };
  }
  return { ok: true, uid, callerEmail: authData.user.email };
}

/** Upsert a profile for a user_id with role + must_change_password. */
async function upsertProfile(userId, email, role, mustChange) {
  // profiles.user_id is UNIQUE → safe upsert
  const { error } = await supabase.from('profiles').upsert(
    [
      {
        user_id: userId,
        email: email || null,
        role,
        must_change_password: mustChange,
        updated_at: new Date().toISOString(),
      },
    ],
    { onConflict: 'user_id' }
  );
  return error;
}

/** Upsert section assignments for a user (active = true). */
async function upsertAssignments(userId, email, sectionKeys, assignedBy) {
  const rows = (sectionKeys || []).map((k) => ({
    user_id: userId,
    email,
    section_key: k,
    active: true,
    assigned_by: assignedBy || null,
    updated_at: new Date().toISOString(),
  }));
  if (rows.length === 0) return null;
  const { error } = await supabase.from('admin_section_assignments').upsert(
    rows,
    { onConflict: 'user_id,section_key' }
  );
  return error;
}

async function handleCreate(body, callerUid) {
  const email = String(body?.email || '').trim().toLowerCase();
  const displayName = String(body?.display_name || body?.full_name || '').trim();
  const sectionKeys = Array.isArray(body?.section_keys)
    ? body.section_keys.filter((k) => VALID_SECTIONS.includes(k))
    : [];
  const providedPassword = body?.password ? String(body.password) : '';
  const password = providedPassword || generatePassword();

  if (!email || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
    return json({ error: 'A valid email address is required.' }, 400);
  }
  if (sectionKeys.length === 0) {
    return json({ error: 'Select at least one section for this admin.' }, 400);
  }

  // Create the Auth user with email confirmed
  const { data: created, error: createErr } = await supabase.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { full_name: displayName || email.split('@')[0] },
  });
  if (createErr) {
    return json({ error: createErr.message }, 400);
  }
  if (!created?.user) {
    return json({ error: 'Failed to create the auth user.' }, 500);
  }
  const userId = created.user.id;

  // Upsert profile + assignments (service role bypasses RLS)
  const profErr = await upsertProfile(userId, email, 'section_admin', true);
  if (profErr) return json({ error: `Profile sync failed: ${profErr.message}` }, 500);
  const asnErr = await upsertAssignments(userId, email, sectionKeys, callerUid);
  if (asnErr) return json({ error: `Assignment sync failed: ${asnErr.message}` }, 500);

  // Audit
  await supabase.from('audit_logs').insert({
    actor_user_id: callerUid,
    action: 'create_section_admin',
    entity_type: 'admin_section_assignments',
    entity_id: userId,
    details: { email, section_keys: sectionKeys },
  });

  return json({
    status: 'ok',
    user_id: userId,
    email,
    section_keys: sectionKeys,
    role: 'section_admin',
    must_change_password: true,
    generated_password: password,
    message: 'Section admin created. Copy the generated password now — it is shown only once.',
  });
}

async function handleUpdateCredentials(body) {
  const userId = body?.user_id ? String(body.user_id) : '';
  const newEmail = body?.email ? String(body.email).trim().toLowerCase() : null;
  const newPassword = body?.password ? String(body.password) : null;

  if (!userId && !newEmail) {
    return json({ error: 'A user_id or a new email is required.' }, 400);
  }

  // Resolve the target auth user
  let targetUser = null;
  if (userId) {
    const { data } = await supabase.auth.admin.getUserById(userId);
    targetUser = data?.user || null;
  } else if (newEmail) {
    const { data } = await supabase.auth.admin.listUsers({
      limit: 1000,
      offset: 0,
      sortBy: 'email:asc',
    });
    targetUser =
      (data?.users || []).find((u) => (u.email || '').toLowerCase() === newEmail) || null;
    if (!targetUser) {
      return json({ error: 'No auth user found for that email.' }, 404);
    }
  }
  if (!targetUser) {
    return json({ error: 'Target auth user not found.' }, 404);
  }
  const targetId = targetUser.id;

  // Update auth user
  const patch = {};
  if (newEmail) patch.email = newEmail;
  if (newPassword) patch.password = newPassword;
  if (Object.keys(patch).length === 0) {
    return json({ error: 'Provide a new email or password to update.' }, 400);
  }
  const { error: updErr } = await supabase.auth.admin.updateUserById(targetId, patch);
  if (updErr) {
    return json({ error: updErr.message }, 400);
  }

  const effectiveEmail = newEmail || targetUser.email || '';

  // Sync email on profiles + assignments, and force password change if reset
  const { error: profErr } = await supabase
    .from('profiles')
    .update({
      email: effectiveEmail || null,
      must_change_password: newPassword ? true : undefined,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', targetId);
  if (profErr) {
    return json({ error: `Profile sync failed: ${profErr.message}` }, 500);
  }
  const { error: asnErr } = await supabase
    .from('admin_section_assignments')
    .update({ email: effectiveEmail, updated_at: new Date().toISOString() })
    .eq('user_id', targetId);
  if (asnErr) {
    return json({ error: `Assignment sync failed: ${asnErr.message}` }, 500);
  }

  await supabase.from('audit_logs').insert({
    actor_user_id: body?.actor_user_id || null,
    action: 'update_section_admin_credentials',
    entity_type: 'admin_section_assignments',
    entity_id: targetId,
    details: { email: newEmail || null, password_reset: !!newPassword },
  });

  return json({
    status: 'ok',
    user_id: targetId,
    email: effectiveEmail,
    must_change_password: newPassword ? true : undefined,
    message: 'Credentials updated.',
  });
}

async function handleAssignSections(body, callerUid) {
  const userId = String(body?.user_id || '');
  const sectionKeys = Array.isArray(body?.section_keys)
    ? body.section_keys.filter((k) => VALID_SECTIONS.includes(k))
    : [];
  if (!userId) return json({ error: 'A user_id is required.' }, 400);

  // Verify the target exists
  const { data: prof } = await supabase
    .from('profiles')
    .select('id, user_id, email')
    .eq('user_id', userId)
    .maybeSingle();
  if (!prof) return json({ error: 'Target section admin not found.' }, 404);

  // Activate the provided keys (upsert)
  const asnErr = await upsertAssignments(userId, prof.email, sectionKeys, callerUid);
  if (asnErr) return json({ error: `Assignment update failed: ${asnErr.message}` }, 500);

  // Deactivate any active assignments for the user not in the provided list
  if (sectionKeys.length > 0) {
    const { error: deactErr } = await supabase
      .from('admin_section_assignments')
      .update({ active: false, updated_at: new Date().toISOString() })
      .eq('user_id', userId)
      .not('section_key', 'in', `(${sectionKeys.map((k) => `'${k}'`).join(',')})`);
    if (deactErr) {
      return json({ error: `Deactivation failed: ${deactErr.message}` }, 500);
    }
  }

  await supabase.from('audit_logs').insert({
    actor_user_id: callerUid,
    action: 'assign_sections',
    entity_type: 'admin_section_assignments',
    entity_id: userId,
    details: { section_keys: sectionKeys },
  });

  return json({ status: 'ok', user_id: userId, section_keys: sectionKeys });
}

async function handleToggleSection(body, callerUid) {
  const userId = String(body?.user_id || '');
  const sectionKey = String(body?.section_key || '');
  if (!userId || !VALID_SECTIONS.includes(sectionKey)) {
    return json({ error: 'A valid user_id and section_key are required.' }, 400);
  }
  const { data: existing } = await supabase
    .from('admin_section_assignments')
    .select('active')
    .eq('user_id', userId)
    .eq('section_key', sectionKey)
    .maybeSingle();
  if (!existing) return json({ error: 'No such section assignment.' }, 404);

  const next = !existing.active;
  const { error: updErr } = await supabase
    .from('admin_section_assignments')
    .update({ active: next, updated_at: new Date().toISOString() })
    .eq('user_id', userId)
    .eq('section_key', sectionKey);
  if (updErr) return json({ error: updErr.message }, 500);

  await supabase.from('audit_logs').insert({
    actor_user_id: callerUid,
    action: 'toggle_section',
    entity_type: 'admin_section_assignments',
    entity_id: userId,
    details: { section_key: sectionKey, active: next },
  });

  return json({ status: 'ok', user_id: userId, section_key: sectionKey, active: next });
}

Deno.serve(async (req) => {
  try {
    if (req.method !== 'POST') {
      return json({ error: 'Method not allowed' }, 405);
    }
    const auth = await verifySuperAdmin(req);
    if (!auth.ok) return json({ error: auth.error }, auth.status);

    const body = await req.json();
    const action = String(body?.action || '');

    switch (action) {
      case 'create':
        return await handleCreate(body, auth.uid);
      case 'update_credentials':
        return await handleUpdateCredentials({ ...body, actor_user_id: auth.uid });
      case 'assign_sections':
        return await handleAssignSections(body, auth.uid);
      case 'toggle_section':
        return await handleToggleSection(body, auth.uid);
      default:
        return json({ error: `Unknown action: ${action || '(none)'}` }, 400);
    }
  } catch (err) {
    return json({ error: err?.message || 'Unexpected server error' }, 500);
  }
});
