-- PHASE 3I-A — Login rate-limiting counter store
-- Staging project bbalabtjwztafugjhmau only.
-- Backs the GoTrue password_verification_attempt hook (Vercel Function),
-- which is the server-side authority for login brute-force / credential-stuffing
-- mitigation. The hook writes attempts here; no client counter is trusted.
--
-- Design:
--   * Sliding-window counts (queries count rows in the last N minutes).
--   * No permanent lockout: the window decays, so blocks are temporary.
--   * Scope keys: 'ip:<addr>' and 'account:<lower email>'.
--   * RLS enabled with a service-role-only policy so end users cannot read or
--     tamper with the counter; the hook authenticates with the service key.

CREATE TABLE IF NOT EXISTS valence_private.auth_login_attempts (
    id           bigserial    PRIMARY KEY,
    scope        text         NOT NULL,                 -- 'ip' | 'account'
    key          text         NOT NULL,                 -- ip string or lower(email)
    outcome      text         NOT NULL,                 -- 'allowed' | 'blocked'
    attempt_ts   timestamptz  NOT NULL DEFAULT now()
);

-- Sliding-window index (most recent attempts first).
CREATE INDEX IF NOT EXISTS idx_login_attempts_scope_key_ts
    ON valence_private.auth_login_attempts (scope, key, attempt_ts DESC);

ALTER TABLE valence_private.auth_login_attempts ENABLE ROW LEVEL SECURITY;

-- Service role only. The hook uses the Supabase service key (BYPASSRLS);
-- end users (authenticated role) are denied by default-deny + this policy.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'valence_private'
          AND tablename  = 'auth_login_attempts'
          AND policyname = 'p_login_attempts_service_only'
    ) THEN
        CREATE POLICY p_login_attempts_service_only
            ON valence_private.auth_login_attempts
            FOR ALL
            TO service_role
            USING (true)
            WITH CHECK (true);
    END IF;
END $$;

-- Grant the hook (service key) access. PostgREST connects as 'authenticator'
-- and SET ROLE to service_role, so grant to both; RLS keeps end users out.
GRANT USAGE ON SCHEMA valence_private TO authenticator, service_role;
GRANT SELECT, INSERT, UPDATE ON valence_private.auth_login_attempts TO authenticator, service_role;
GRANT USAGE, SELECT ON SEQUENCE valence_private.auth_login_attempts_id_seq TO authenticator, service_role;

-- ---------------------------------------------------------------------------
-- Server-side rate-limit RPCs (exposed via /rest/v1/rpc/), SECURITY DEFINER so
-- they run as the table owner and can read/write the private counter table.
-- Placed in `public` (matching the app's other RPCs) but EXECUTE is restricted
-- to the service role ONLY: end users must not be able to probe or inflate the
-- counter. The hook authenticates with the Supabase service key.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rl_count_attempts(p_scope text, p_key text, p_since timestamptz)
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = valence_private, public
AS $$
    SELECT count(*)::integer
    FROM valence_private.auth_login_attempts
    WHERE scope = p_scope AND key = p_key AND attempt_ts >= p_since;
$$;

CREATE OR REPLACE FUNCTION public.rl_record_attempt(p_scope text, p_key text, p_outcome text)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = valence_private, public
AS $$
    INSERT INTO valence_private.auth_login_attempts (scope, key, outcome)
    VALUES (p_scope, p_key, p_outcome);
$$;

-- Supabase auto-grants EXECUTE to the anon/authenticated roles; revoke explicitly
-- so only the service role (the hook) can call these RPCs.
REVOKE EXECUTE ON FUNCTION public.rl_count_attempts(text, text, timestamptz) FROM anon, authenticated, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.rl_record_attempt(text, text, text) FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.rl_count_attempts(text, text, timestamptz) TO service_role;
GRANT EXECUTE ON FUNCTION public.rl_record_attempt(text, text, text) TO service_role;
