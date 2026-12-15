import { createClient, type SupabaseClient } from '@supabase/supabase-js';

export type NotificationRow = {
  id: string;
  user_id: string;
  gamiya_id: string | null;
  type: string;
  status: string;
  attempts: number;
  data: Record<string, unknown>;
};

export type FcmPayload = {
  token: string;
  title: string;
  body: string;
  data: Record<string, string>;
};

type Copy = { title: string; body: string };

const TEMPLATES: Record<string, Record<string, Copy>> = {
  member_joined: {
    ar: { title: 'عضو جديد في جمعيتك', body: 'انضم عضو جديد إلى «{gamiya}».' },
    en: { title: 'New member joined', body: 'A new member joined “{gamiya}”.' },
  },
  payment_claimed: {
    ar: {
      title: 'تم الإعلان عن دفع',
      body: 'أعلن عضو عن دفع مساهمته في «{gamiya}».',
    },
    en: {
      title: 'Payment claimed',
      body: 'A member marked their contribution as paid in “{gamiya}”.',
    },
  },
  payment_confirmed: {
    ar: { title: 'تم تأكيد الدفع', body: 'تم تأكيد مساهمتك في «{gamiya}».' },
    en: {
      title: 'Payment confirmed',
      body: 'Your contribution in “{gamiya}” was confirmed.',
    },
  },
  payment_rejected: {
    ar: {
      title: 'تم رفض الدفع',
      body: 'رُفض إعلان الدفع في «{gamiya}». راجع التطبيق للتفاصيل.',
    },
    en: {
      title: 'Payment rejected',
      body: 'A payment claim in “{gamiya}” was rejected. Open the app for details.',
    },
  },
  round_started: {
    ar: {
      title: 'بدأت جولة جديدة',
      body: 'بدأت جولة استلام جديدة في «{gamiya}».',
    },
    en: {
      title: 'A new round started',
      body: 'A new payout round started in “{gamiya}”.',
    },
  },
  recipient_you: {
    ar: {
      title: 'دورك للاستلام الآن',
      body: 'أنت المستلم في الجولة الحالية في «{gamiya}».',
    },
    en: {
      title: 'It is your turn to receive',
      body: 'You are the recipient of the current round in “{gamiya}”.',
    },
  },
  due_reminder: {
    ar: {
      title: 'تذكير بالمساهمة',
      body: 'مساهمتك في «{gamiya}» تستحق {when}.',
    },
    en: {
      title: 'Contribution reminder',
      body: 'Your contribution in “{gamiya}” is due {when}.',
    },
  },
  overdue_organizer: {
    ar: {
      title: 'مساهمة متأخرة',
      body: 'توجد مساهمة مستحقة لم تُؤكَّد بعد في «{gamiya}».',
    },
    en: {
      title: 'Overdue contribution',
      body: 'An overdue contribution is still unconfirmed in “{gamiya}”.',
    },
  },
};

const DUE_WHEN: Record<string, Record<string, string>> = {
  d2: { ar: 'بعد يومين', en: 'in 2 days' },
  d1: { ar: 'غداً', en: 'tomorrow' },
  d0: { ar: 'اليوم', en: 'today' },
};

export function resolveLocale(locale: string | null | undefined): 'ar' | 'en' {
  return locale === 'en' ? 'en' : 'ar';
}

export function renderCopy(
  notification: NotificationRow,
  locale: string | null | undefined,
  gamiyaName: string | null,
): Copy {
  const resolved = resolveLocale(locale);
  const byLocale = TEMPLATES[notification.type];
  const copy = byLocale?.[resolved] ?? byLocale?.ar ?? {
    title: 'Gamiya',
    body: '',
  };
  let body = copy.body.replaceAll('{gamiya}', gamiyaName ?? '');
  if (notification.type === 'due_reminder') {
    const stage = typeof notification.data.stage === 'string'
      ? notification.data.stage
      : 'd0';
    const when = DUE_WHEN[stage]?.[resolved] ?? DUE_WHEN.d0[resolved];
    body = body.replaceAll('{when}', when);
  }
  return { title: copy.title, body };
}

export function buildFcmPayload(
  notification: NotificationRow,
  locale: string | null | undefined,
  gamiyaName: string | null,
  token: string,
): FcmPayload {
  const { title, body } = renderCopy(notification, locale, gamiyaName);
  const dataField = (key: string): string => {
    const value = notification.data[key];
    return typeof value === 'string' ? value : '';
  };
  return {
    token,
    title,
    body,
    data: {
      notification_id: notification.id,
      type: notification.type,
      gamiya_id: notification.gamiya_id ?? '',
      round_id: dataField('round_id'),
      contribution_id: dataField('contribution_id'),
    },
  };
}

/// Backoff before the next delivery retry, by attempt number (1-based
/// after increment). Null means terminal (stop retrying).
export function nextAttemptDelayMs(attempts: number): number | null {
  switch (attempts) {
    case 1:
      return 15 * 60_000;
    case 2:
      return 60 * 60_000;
    case 3:
      return 6 * 60 * 60_000;
    case 4:
      return 24 * 60 * 60_000;
    default:
      return null;
  }
}

export type SendFn = (
  accessToken: string,
  payload: FcmPayload,
) => Promise<{ ok: boolean; errorCode?: string; message?: string }>;

export type HandlerDeps = {
  serviceKey: string;
  supabaseUrl: string;
  serviceClient: SupabaseClient;
  verifyUser: (jwt: string) => Promise<string | null>;
  getAccessToken: () => Promise<string | null>;
  send: SendFn;
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

function base64UrlEncode(bytes: Uint8Array): string {
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');
}

function pemToDer(pem: string): Uint8Array {
  const normalized = pem.replaceAll('\\n', '\n');
  const b64 = normalized
    .replace('-----BEGIN PRIVATE KEY-----', '')
    .replace('-----END PRIVATE KEY-----', '')
    .replaceAll(/\s/g, '');
  const binary = atob(b64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

export async function fetchGoogleAccessToken(
  serviceAccountJson: string,
  fetchFn: typeof fetch = fetch,
): Promise<string | null> {
  let parsed: { client_email?: string; private_key?: string; token_uri?: string };
  try {
    parsed = JSON.parse(serviceAccountJson);
  } catch {
    return null;
  }
  if (!parsed.client_email || !parsed.private_key) return null;

  try {
    return await buildAccessToken(parsed, fetchFn);
  } catch {
    return null;
  }
}

async function buildAccessToken(
  parsed: { client_email?: string; private_key?: string; token_uri?: string },
  fetchFn: typeof fetch,
): Promise<string | null> {
  if (!parsed.client_email || !parsed.private_key) return null;
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(
    new TextEncoder().encode(JSON.stringify({ alg: 'RS256', typ: 'JWT' })),
  );
  const claims = base64UrlEncode(
    new TextEncoder().encode(
      JSON.stringify({
        iss: parsed.client_email,
        scope: 'https://www.googleapis.com/auth/firebase.messaging',
        aud: parsed.token_uri ?? 'https://oauth2.googleapis.com/token',
        exp: now + 3600,
        iat: now,
      }),
    ),
  );
  const signingInput = `${header}.${claims}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(parsed.private_key).buffer as ArrayBuffer,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(signature))}`;

  const response = await fetchFn(parsed.token_uri ?? 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });
  if (!response.ok) return null;
  const body = (await response.json()) as { access_token?: string };
  return body.access_token ?? null;
}

export async function handleRequest(req: Request, deps: HandlerDeps): Promise<Response> {
  const authHeader = req.headers.get('Authorization') ?? '';
  const bearer = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  if (!bearer) return jsonResponse({ error: 'missing_authorization' }, 401);

  const isServiceCaller = bearer === deps.serviceKey;
  let callerUserId: string | null = null;
  if (!isServiceCaller) {
    callerUserId = await deps.verifyUser(bearer);
    if (!callerUserId) return jsonResponse({ error: 'invalid_authorization' }, 401);
  }

  let body: { notification_id?: unknown; dry_run?: unknown };
  try {
    body = await req.json();
  } catch {
    return jsonResponse({ error: 'invalid_json' }, 400);
  }
  const notificationId = typeof body.notification_id === 'string'
    ? body.notification_id
    : null;
  if (!notificationId) return jsonResponse({ error: 'notification_id_required' }, 400);
  const dryRun = body.dry_run === true;

  const { data: notification, error: loadError } = await deps.serviceClient
    .from('notifications')
    .select('id, user_id, gamiya_id, type, status, attempts, data')
    .eq('id', notificationId)
    .maybeSingle();
  if (loadError || !notification) {
    return jsonResponse({ error: 'notification_not_found' }, 404);
  }
  const row = notification as unknown as NotificationRow;
  if (!isServiceCaller && callerUserId !== row.user_id) {
    return jsonResponse({ error: 'forbidden' }, 403);
  }

  const [{ data: profile }, { data: gamiya }, { data: tokens }] = await Promise.all([
    deps.serviceClient.from('profiles').select('locale').eq('id', row.user_id).maybeSingle(),
    row.gamiya_id
      ? deps.serviceClient.from('gamiyas').select('name').eq('id', row.gamiya_id).maybeSingle()
      : Promise.resolve({ data: null }),
    deps.serviceClient.from('device_tokens').select('token').eq('user_id', row.user_id),
  ]);
  const locale = (profile as { locale?: string } | null)?.locale ?? null;
  const gamiyaName = (gamiya as { name?: string } | null)?.name ?? null;
  const tokenList = ((tokens ?? []) as { token: string }[]).map((entry) => entry.token);
  const payloads = tokenList.map((token) =>
    buildFcmPayload(row, locale, gamiyaName, token)
  );

  if (dryRun) {
    return jsonResponse({ dry_run: true, notification_id: row.id, payloads });
  }

  // Real sends are service-to-service only (webhook / pg_net dispatch).
  if (!isServiceCaller) {
    return jsonResponse({ error: 'forbidden' }, 403);
  }
  if (row.status === 'sent') {
    return jsonResponse({ status: 'sent', delivered: 0, duplicate: true });
  }
  // Atomic claim: exactly one caller moves attempts forward; concurrent or
  // duplicate invocations lose the race and must not re-send.
  const { data: claimed, error: claimError } = await deps.serviceClient
    .from('notifications')
    .update({ attempts: row.attempts + 1 })
    .eq('id', row.id)
    .eq('attempts', row.attempts)
    .select('id');
  if (claimError || !claimed || claimed.length === 0) {
    return jsonResponse({ error: 'concurrent_delivery' }, 409);
  }

  const nowIso = () => new Date().toISOString();
  const nextAttemptAt = (attempts: number): string | null => {
    const delay = nextAttemptDelayMs(attempts);
    return delay == null ? null : new Date(Date.now() + delay).toISOString();
  };

  const markSkipped = async () => {
    await deps.serviceClient.from('notifications').update({
      status: 'skipped',
      attempts: row.attempts + 1,
      last_attempt_at: nowIso(),
      next_attempt_at: null,
      last_error: 'no_device_tokens',
    }).eq('id', row.id);
    return jsonResponse({ status: 'skipped', delivered: 0 });
  };
  if (payloads.length === 0) return markSkipped();

  const accessToken = await deps.getAccessToken();
  if (!accessToken) {
    // Missing/broken FCM configuration is an operator problem, not a
    // delivery attempt: retry hourly without burning the attempt budget,
    // so fixing the secret later still delivers (backlog included).
    await deps.serviceClient.from('notifications').update({
      status: 'failed',
      attempts: row.attempts,
      last_attempt_at: nowIso(),
      next_attempt_at: new Date(Date.now() + 60 * 60_000).toISOString(),
      last_error: 'fcm_not_configured',
    }).eq('id', row.id);
    return jsonResponse({ error: 'fcm_not_configured' }, 503);
  }

  let delivered = 0;
  const errors: string[] = [];
  const staleTokens: string[] = [];
  for (const payload of payloads) {
    const result = await deps.send(accessToken, payload);
    if (result.ok) {
      delivered += 1;
    } else {
      errors.push(result.errorCode ?? result.message ?? 'unknown_error');
      if (result.errorCode === 'UNREGISTERED' || result.errorCode === 'INVALID_ARGUMENT') {
        staleTokens.push(payload.token);
      }
    }
  }
  if (staleTokens.length > 0) {
    await deps.serviceClient.from('device_tokens').delete().in('token', staleTokens);
  }

  const sent = delivered > 0;
  await deps.serviceClient.from('notifications').update({
    status: sent ? 'sent' : 'failed',
    attempts: row.attempts + 1,
    last_attempt_at: nowIso(),
    next_attempt_at: sent ? null : nextAttemptAt(row.attempts + 1),
    sent_at: sent ? nowIso() : null,
    last_error: sent ? null : errors.join('; ').slice(0, 500),
  }).eq('id', row.id);

  return jsonResponse({
    status: sent ? 'sent' : 'failed',
    delivered,
    pruned: staleTokens.length,
  }, sent ? 200 : 502);
}

function projectIdFromServiceAccount(json: string): string | null {
  try {
    const parsed = JSON.parse(json) as { project_id?: string };
    return parsed.project_id ?? null;
  } catch {
    return null;
  }
}

if (import.meta.main) {
  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
  const serviceAccountJson = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_JSON') ?? '';
  const projectId = serviceAccountJson ? projectIdFromServiceAccount(serviceAccountJson) : null;

  const serviceClient = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  Deno.serve((req) => handleRequest(req, {
    serviceKey,
    supabaseUrl,
    serviceClient: serviceClient as unknown as SupabaseClient,
    verifyUser: async (jwt) => {
      const anonClient = createClient(supabaseUrl, Deno.env.get('SUPABASE_ANON_KEY') ?? '', {
        global: { headers: { Authorization: `Bearer ${jwt}` } },
        auth: { persistSession: false, autoRefreshToken: false },
      });
      const { data } = await anonClient.auth.getUser(jwt);
      return data.user?.id ?? null;
    },
    getAccessToken: () => (serviceAccountJson
      ? fetchGoogleAccessToken(serviceAccountJson)
      : Promise.resolve(null)),
    send: async (accessToken, payload) => {
      if (!projectId) return { ok: false, errorCode: 'FCM_NOT_CONFIGURED' };
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            message: {
              token: payload.token,
              notification: { title: payload.title, body: payload.body },
              data: payload.data,
              android: { priority: 'high' },
            },
          }),
        },
      );
      if (response.ok) return { ok: true };
      let errorCode: string | undefined;
      let message: string | undefined;
      try {
        const parsed = (await response.json()) as {
          error?: {
            status?: string;
            message?: string;
            details?: { errorCode?: string }[];
          };
        };
        // FCM reports e.g. UNREGISTERED in details[].errorCode while the
        // top-level status is NOT_FOUND; prefer the specific code.
        errorCode = parsed.error?.details?.find((d) => d.errorCode)?.errorCode ??
          parsed.error?.status;
        message = parsed.error?.message;
      } catch {
        // Non-JSON error body: fall through with the HTTP status only.
      }
      return { ok: false, errorCode: errorCode ?? `HTTP_${response.status}`, message };
    },
  }));
}
