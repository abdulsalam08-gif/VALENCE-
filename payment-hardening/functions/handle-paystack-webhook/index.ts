/**
 * VALENCE Phase 2B — Paystack Webhook Edge Function
 *
 * Receives Paystack server-to-server webhook events (charge.success,
 * charge.failed, etc.) and applies payment state transitions server-side.
 *
 * SECURITY MODEL
 * ---------------
 * - The webhook is authenticated by HMAC-SHA512 signature verification using
 *   the raw request body + the PAYSTACK_SECRET_KEY. Paystack is the only
 *   valid sender; a forged request cannot pass signature validation.
 * - The secret key is read from the Edge Function environment
 *   (PAYSTACK_SECRET_KEY). It is NEVER logged, printed, or returned.
 * - If the secret is absent, the function fails closed (HTTP 503) before any
 *   state transition — no payment is confirmed without verification.
 * - The raw request body text is used for signature validation BEFORE JSON
 *   parsing, so the HMAC covers the exact bytes Paystack signed.
 * - Signature comparison is constant-time.
 * - Processing is idempotent: events are deduplicated by event_id and each
 *   payment transition re-checks the current state before granting, so
 *   repeated or out-of-order events cannot grant duplicate entitlements.
 * - Payment status is taken from the signed Paystack payload, NOT from any
 *   client-supplied value.
 * - Error responses never expose internal details (no stack traces, no secret
 *   material, no internal table state).
 *
 * ENTITLEMENT COVERAGE
 * ---------------------
 * charge.success triggers server-authoritative transitions for:
 *   - Store orders    → orders.status = 'paid', payments + receipts
 *   - Advertising     → advertising_payments.status = 'succeeded',
 *                       advertising_campaigns.status = 'active'
 *   - Level/tuition   → payment_transactions.status = 'successful',
 *                       student_fee_unlocks + payment_receipts
 * charge.failed marks the corresponding transaction(s) failed.
 *
 * NOTE: This endpoint is NOT deployed to production (Phase 2B staging only).
 */
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const supabase = createClient(supabaseUrl, supabaseServiceKey);

async function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

/**
 * Constant-time string comparison to prevent timing attacks on the signature.
 */
function timingSafeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string') return false;
  const ba = new TextEncoder().encode(a);
  const bb = new TextEncoder().encode(b);
  if (ba.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < ba.length; i++) diff |= ba[i] ^ bb[i];
  return diff === 0;
}

/**
 * Compute HMAC-SHA512 hex of the raw body using the secret.
 */
async function computeHmac(rawBody, secret) {
  const keyData = new TextEncoder().encode(secret);
  const cryptoKey = await crypto.subtle.importKey(
    'raw',
    keyData,
    { name: 'HMAC', hash: 'SHA-512' },
    false,
    ['sign']
  );
  const sig = await crypto.subtle.sign('HMAC', cryptoKey, new TextEncoder().encode(rawBody));
  const bytes = Array.from(new Uint8Array(sig));
  return bytes.map((b) => b.toString(16).padStart(2, '0')).join('');
}

/**
 * Generate a receipt number (mirrors store-verify-payment format).
 */
function generateReceiptNumber() {
  const d = new Date();
  const stamp = `${d.getUTCFullYear()}${String(d.getUTCMonth() + 1).padStart(2, '0')}${String(
    d.getUTCDate()
  ).padStart(2, '0')}`;
  const rand = Math.random().toString(36).slice(2, 8).toUpperCase();
  return `VLR-${stamp}-${rand}`;
}

Deno.serve(async (req) => {
  try {
    // Webhooks are POSTed by Paystack.
    if (req.method !== 'POST') {
      return jsonResponse({ error: 'Method not allowed' }, 405);
    }

    // Fail-closed: the secret MUST be configured before any processing.
    const secretKey = Deno.env.get('PAYSTACK_SECRET_KEY');
    if (!secretKey || secretKey.length < 10) {
      return jsonResponse(
        { error: 'Paystack webhook verification is not configured.' },
        503
      );
    }

    // Read the RAW body text for signature validation. This exact byte string
    // is what Paystack signed; JSON parsing happens only after validation.
    const rawBody = await req.text();
    const signature =
      req.headers.get('X-Paystack-Signature') || req.headers.get('x-paystack-signature') || '';

    if (!signature) {
      return jsonResponse({ error: 'Missing webhook signature.' }, 401);
    }

    // Verify the HMAC-SHA512 signature against the raw body.
    const expectedSignature = await computeHmac(rawBody, secretKey);
    if (!timingSafeEqual(expectedSignature.toLowerCase(), signature.toLowerCase())) {
      return jsonResponse({ error: 'Invalid webhook signature.' }, 401);
    }

    // Now parse the verified payload.
    let payload;
    try {
      payload = JSON.parse(rawBody);
    } catch {
      return jsonResponse({ error: 'Invalid webhook payload.' }, 400);
    }

    // Validate event structure.
    const eventId = payload?.event_id;
    const eventType = payload?.event;
    if (!eventId || !eventType) {
      return jsonResponse({ error: 'Invalid webhook event.' }, 400);
    }

    const eventData = payload?.data || {};
    const reference = eventData.reference || payload.reference;
    if (!reference) {
      return jsonResponse({ error: 'Webhook event missing transaction reference.' }, 400);
    }

    // ---- Deduplication: check if this event was already processed ----
    const { data: existingEvent } = await supabase
      .from('paystack_webhook_events')
      .select('id, processed')
      .eq('event_id', eventId)
      .maybeSingle();

    if (existingEvent) {
      // Idempotent: already seen this event_id.
      return jsonResponse(
        { status: 'duplicate', event_id: eventId, message: 'Webhook event already processed.' },
        200
      );
    }

    // Record the event before processing (dedup + audit trail).
    const { error: insertErr } = await supabase.from('paystack_webhook_events').insert({
      event_id: eventId,
      event_type: eventType,
      payload,
      signature,
      processed: false,
    });
    if (insertErr) {
      // A concurrent insert of the same event_id is treated as a duplicate.
      return jsonResponse(
        { status: 'duplicate', event_id: eventId, message: 'Webhook event already processed.' },
        200
      );
    }

    const nowIso = new Date().toISOString();
    const paystackStatus = eventData.status || null;
    const paystackAmount = eventData.amount != null ? Number(eventData.amount) : null; // kobo
    const paystackCurrency = eventData.currency || 'NGN';

    /**
     * Mark the webhook event as processed (finally block handles this).
     * We process, then mark processed=true.
     */

    // ---- charge.success: grant entitlements server-authoritatively ----
    if (eventType === 'charge.success') {
      // Only proceed if Paystack reports the charge as successful.
      if (paystackStatus !== 'success' && paystackStatus !== 'completed') {
        await markProcessed(eventId);
        return jsonResponse(
          { status: 'ignored', event_id: eventId, message: 'Charge not in success state.' },
          200
        );
      }

      let result = await handleStoreOrderSuccess(reference, paystackAmount, paystackCurrency, nowIso);
      if (!result) result = await handleAdvertisingSuccess(reference, paystackAmount, paystackCurrency, nowIso);
      if (!result) result = await handleLevelUnlockSuccess(reference, paystackAmount, paystackCurrency, nowIso);

      await markProcessed(eventId);
      return jsonResponse(
        { status: 'processed', event_id: eventId, event_type: eventType, ...result },
        200
      );
    }

    // ---- charge.failed: mark the corresponding transaction failed ----
    if (eventType === 'charge.failed') {
      let result = await handleStoreOrderFailure(reference, paystackAmount, nowIso);
      if (!result) result = await handleAdvertisingFailure(reference, nowIso);
      if (!result) result = await handleLevelUnlockFailure(reference, nowIso);

      await markProcessed(eventId);
      return jsonResponse(
        { status: 'processed', event_id: eventId, event_type: eventType, ...result },
        200
      );
    }

    // Other event types: record only.
    await markProcessed(eventId);
    return jsonResponse(
      { status: 'processed', event_id: eventId, event_type: eventType, message: 'Webhook recorded.' },
      200
    );
  } catch (err) {
    // Never expose internal error details.
    return jsonResponse({ error: 'Webhook processing error.' }, 500);
  }
});

/** Mark a webhook event as processed. */
async function markProcessed(eventId) {
  await supabase
    .from('paystack_webhook_events')
    .update({ processed: true, updated_at: new Date().toISOString() })
    .eq('event_id', eventId);
}

/** Validate amount (kobo → ngn) and currency for a transaction. */
function validateAmountCurrency(paystackAmount, paystackCurrency, expectedAmountNgn) {
  if (paystackAmount == null) return false;
  if (paystackAmount !== expectedAmountNgn * 100) return false;
  if (paystackCurrency && paystackCurrency !== 'NGN') return false;
  return true;
}

// ---------------------------------------------------------------------------
// Store order success: mark order paid, create payment + receipt (idempotent).
// ---------------------------------------------------------------------------
async function handleStoreOrderSuccess(reference, paystackAmount, paystackCurrency, nowIso) {
  const { data: order, error: err } = await supabase
    .from('orders')
    .select('id, profile_id, total_ngn, status, paystack_reference')
    .eq('paystack_reference', reference)
    .maybeSingle();
  if (err || !order) return null;

  // Validate amount/currency against the order total.
  if (!validateAmountCurrency(paystackAmount, paystackCurrency, order.total_ngn)) return null;

  // Idempotency: if already paid, do not re-grant.
  if (order.status === 'paid') {
    return { message: 'Store order already paid; entitlement not re-granted.' };
  }

  // Check if a payment row already exists for this reference (idempotent).
  const { data: existingPayment } = await supabase
    .from('payments')
    .select('id')
    .eq('paystack_reference', reference)
    .maybeSingle();

  let paymentId = existingPayment?.id;
  if (!paymentId) {
    const { data: payment, error: pErr } = await supabase.from('payments').insert({
      profile_id: order.profile_id,
      amount_ngn: order.total_ngn,
      currency: 'NGN',
      reference,
      paystack_reference: reference,
      payment_type: 'store_order',
      status: 'succeeded',
      payload: { order_id: order.id, webhook_verified: true },
      verified_at: nowIso,
    }).select('id').single();
    if (pErr) return null;
    paymentId = payment.id;
  }

  // Mark the order paid.
  const { error: updErr } = await supabase
    .from('orders')
    .update({ status: 'paid', paystack_reference: reference, paid_at: nowIso })
    .eq('id', order.id);
  if (updErr) return null;

  // Create a receipt if one does not already exist for this order.
  const { data: existingReceipt } = await supabase
    .from('receipts')
    .select('id')
    .eq('order_id', order.id)
    .maybeSingle();
  if (!existingReceipt) {
    await supabase.from('receipts').insert({
      profile_id: order.profile_id,
      order_id: order.id,
      receipt_number: generateReceiptNumber(),
      amount_ngn: order.total_ngn,
      receipt_url: null,
    });
  }

  return {
    message: 'Store order payment confirmed and order marked paid.',
    order_id: order.id,
  };
}

// ---------------------------------------------------------------------------
// Advertising success: mark payment succeeded, activate campaign (idempotent).
// ---------------------------------------------------------------------------
async function handleAdvertisingSuccess(reference, paystackAmount, paystackCurrency, nowIso) {
  const { data: payment, error: err } = await supabase
    .from('advertising_payments')
    .select('id, campaign_id, amount_ngn, status, paystack_reference')
    .eq('paystack_reference', reference)
    .maybeSingle();
  if (err || !payment) return null;

  if (!validateAmountCurrency(paystackAmount, paystackCurrency, payment.amount_ngn)) return null;

  if (payment.status === 'succeeded') {
    return { message: 'Advertising payment already verified; campaign not re-activated.' };
  }

  const { error: payErr } = await supabase
    .from('advertising_payments')
    .update({ status: 'succeeded', verified_at: nowIso, paystack_verify_job: null })
    .eq('id', payment.id);
  if (payErr) return null;

  const { error: campErr } = await supabase
    .from('advertising_campaigns')
    .update({
      status: 'active',
      paystack_reference: reference,
      payment_verified_at: nowIso,
      updated_at: nowIso,
    })
    .eq('id', payment.campaign_id);
  if (campErr) return null;

  return { message: 'Advertising payment verified and campaign activated.', campaign_id: payment.campaign_id };
}

// ---------------------------------------------------------------------------
// Level/tuition unlock success: mark transaction successful, grant unlock
// + receipt (idempotent).
// ---------------------------------------------------------------------------
async function handleLevelUnlockSuccess(reference, paystackAmount, paystackCurrency, nowIso) {
  const { data: txn, error: err } = await supabase
    .from('payment_transactions')
    .select('id, profile_id, amount_ngn, status, reference, paystack_reference, payload')
    .eq('reference', reference)
    .maybeSingle();
  if (err || !txn) return null;

  if (!validateAmountCurrency(paystackAmount, paystackCurrency, txn.amount_ngn)) return null;

  if (txn.status === 'successful') {
    return { message: 'Level unlock transaction already verified; entitlement not re-granted.' };
  }

  const { error: txnErr } = await supabase
    .from('payment_transactions')
    .update({ status: 'successful', paystack_reference: reference, verified_at: nowIso, updated_at: nowIso })
    .eq('id', txn.id);
  if (txnErr) return null;

  // Grant the fee unlock idempotently (check by profile + level + reference).
  // The create_level_unlock_payment RPC stores the payload as
  // { level_id, amount_ngn } — the key is "level_id", NOT "examination_level_id",
  // and programme_id is NOT stored in the payload. We read level_id from the
  // payload and look up the programme_id from the examination_levels table.
  const levelId = txn.payload?.level_id || txn.payload?.examination_level_id;
  let programmeId = txn.payload?.programme_id;
  if (levelId && !programmeId) {
    // Look up the programme_id from the examination_levels table.
    const { data: levelRow } = await supabase
      .from('examination_levels')
      .select('programme_id')
      .eq('id', levelId)
      .maybeSingle();
    programmeId = levelRow?.programme_id;
  }
  if (levelId && programmeId) {
    const { data: existingUnlock } = await supabase
      .from('student_fee_unlocks')
      .select('id')
      .eq('profile_id', txn.profile_id)
      .eq('examination_level_id', levelId)
      .eq('paystack_reference', reference)
      .maybeSingle();
    if (!existingUnlock) {
      await supabase.from('student_fee_unlocks').insert({
        profile_id: txn.profile_id,
        programme_id: programmeId,
        examination_level_id: levelId,
        amount_paid_ngn: txn.amount_ngn,
        paystack_reference: reference,
        payment_status: 'successful',
        payment_verified_at: nowIso,
      });
    }
  }

  // Create a receipt idempotently.
  const { data: existingReceipt } = await supabase
    .from('payment_receipts')
    .select('id')
    .eq('transaction_id', txn.id)
    .maybeSingle();
  if (!existingReceipt) {
    await supabase.from('payment_receipts').insert({
      profile_id: txn.profile_id,
      transaction_id: txn.id,
      receipt_number: generateReceiptNumber(),
      amount_ngn: txn.amount_ngn,
      receipt_url: null,
    });
  }

  return { message: 'Level unlock payment verified and entitlement granted.', transaction_id: txn.id };
}

// ---------------------------------------------------------------------------
// Failure handlers: mark the corresponding transaction(s) failed.
// ---------------------------------------------------------------------------
async function handleStoreOrderFailure(reference, paystackAmount, nowIso) {
  const { data: order, error: err } = await supabase
    .from('orders')
    .select('id, status')
    .eq('paystack_reference', reference)
    .maybeSingle();
  if (err || !order) return null;
  if (order.status === 'paid') return null; // Don't revert a paid order on a late failed event.
  await supabase.from('orders').update({ status: 'payment_failed', updated_at: nowIso }).eq('id', order.id);
  return { message: 'Store order marked payment_failed.' };
}

async function handleAdvertisingFailure(reference, nowIso) {
  const { data: payment, error: err } = await supabase
    .from('advertising_payments')
    .select('id, status')
    .eq('paystack_reference', reference)
    .maybeSingle();
  if (err || !payment) return null;
  if (payment.status === 'succeeded') return null;
  await supabase.from('advertising_payments').update({ status: 'failed', updated_at: nowIso }).eq('id', payment.id);
  return { message: 'Advertising payment marked failed.' };
}

async function handleLevelUnlockFailure(reference, nowIso) {
  const { data: txn, error: err } = await supabase
    .from('payment_transactions')
    .select('id, status')
    .eq('reference', reference)
    .maybeSingle();
  if (err || !txn) return null;
  if (txn.status === 'successful') return null;
  await supabase.from('payment_transactions').update({ status: 'failed', updated_at: nowIso }).eq('id', txn.id);
  return { message: 'Level unlock transaction marked failed.' };
}
