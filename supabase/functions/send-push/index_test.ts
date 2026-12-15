import { assertEquals } from '@std/assert';

import {
  buildFcmPayload,
  handleRequest,
  nextAttemptDelayMs,
  renderCopy,
  resolveLocale,
  type HandlerDeps,
  type NotificationRow,
} from './index.ts';

function row(overrides: Partial<NotificationRow> = {}): NotificationRow {
  return {
    id: 'notif-1',
    user_id: 'user-1',
    gamiya_id: 'gamiya-1',
    type: 'payment_claimed',
    status: 'pending',
    attempts: 0,
    data: { round_id: 'round-1', contribution_id: 'contrib-1' },
    ...overrides,
  };
}

Deno.test('resolveLocale defaults unknown locales to Arabic', () => {
  assertEquals(resolveLocale('en'), 'en');
  assertEquals(resolveLocale('ar'), 'ar');
  assertEquals(resolveLocale(null), 'ar');
  assertEquals(resolveLocale('fr'), 'ar');
});

Deno.test('buildFcmPayload renders Arabic copy with gamiya name and data', () => {
  const payload = buildFcmPayload(row(), 'ar', 'جمعية الادخار', 'token-1');
  assertEquals(payload.title, 'تم الإعلان عن دفع');
  assertEquals(payload.body, 'أعلن عضو عن دفع مساهمته في «جمعية الادخار».');
  assertEquals(payload.data, {
    notification_id: 'notif-1',
    type: 'payment_claimed',
    gamiya_id: 'gamiya-1',
    round_id: 'round-1',
    contribution_id: 'contrib-1',
  });
});

Deno.test('buildFcmPayload renders English copy', () => {
  const payload = buildFcmPayload(row(), 'en', 'Savings Circle', 'token-1');
  assertEquals(payload.title, 'Payment claimed');
  assertEquals(payload.body, 'A member marked their contribution as paid in “Savings Circle”.');
});

Deno.test('due reminder stages render localized due wording', () => {
  const d2 = renderCopy(
    row({ type: 'due_reminder', data: { stage: 'd2' } }),
    'en',
    'Savings Circle',
  );
  assertEquals(d2.body, 'Your contribution in “Savings Circle” is due in 2 days.');
  const d0 = renderCopy(
    row({ type: 'due_reminder', data: { stage: 'd0' } }),
    'ar',
    'جمعية الادخار',
  );
  assertEquals(d0.body, 'مساهمتك في «جمعية الادخار» تستحق اليوم.');
});

Deno.test('unknown notification types fall back to generic copy', () => {
  const copy = renderCopy(row({ type: 'something_else' }), 'en', 'X');
  assertEquals(copy.title, 'Gamiya');
});

Deno.test('retry backoff grows then terminates', () => {
  assertEquals(nextAttemptDelayMs(1), 15 * 60_000);
  assertEquals(nextAttemptDelayMs(2), 60 * 60_000);
  assertEquals(nextAttemptDelayMs(3), 6 * 60 * 60_000);
  assertEquals(nextAttemptDelayMs(4), 24 * 60 * 60_000);
  assertEquals(nextAttemptDelayMs(5), null);
});

Deno.test('missing gamiya name renders empty quotes instead of placeholder', () => {
  const payload = buildFcmPayload(row(), 'en', null, 'token-1');
  assertEquals(payload.body.includes('{gamiya}'), false);
});

// --- Handler tests with a fake Supabase client ---------------------------

type StoredNotification = NotificationRow & { status: string };

class FakeQuery implements PromiseLike<{ data: unknown; error: null }> {
  constructor(
    private readonly store: {
      notification: StoredNotification | null;
      tokens: string[];
      updates: Record<string, unknown>[];
    },
    private readonly table: string,
    private readonly mode: 'select' | 'update' | 'delete' = 'select',
    private readonly patch: Record<string, unknown> = {},
    private readonly filters: Record<string, unknown> = {},
  ) {}

  select(): FakeQuery {
    return this;
  }

  eq(column: string, value: unknown): FakeQuery {
    return new FakeQuery(this.store, this.table, this.mode, this.patch, {
      ...this.filters,
      [column]: value,
    });
  }

  in(): FakeQuery {
    return this;
  }

  update(patch: Record<string, unknown>): FakeQuery {
    return new FakeQuery(this.store, this.table, 'update', patch, this.filters);
  }

  delete(): FakeQuery {
    return new FakeQuery(this.store, this.table, 'delete', this.filters);
  }

  maybeSingle(): Promise<{ data: unknown; error: null }> {
    return Promise.resolve({ data: this.single(), error: null });
  }

  private single(): unknown {
    if (this.table === 'notifications') return this.store.notification ? { ...this.store.notification } : null;
    if (this.table === 'profiles') return { locale: 'en' };
    if (this.table === 'gamiyas') return { name: 'Savings Circle' };
    return null;
  }

  then<TResult1, TResult2>(
    onfulfilled?: ((value: { data: unknown; error: null }) => TResult1 | PromiseLike<TResult1>) | null,
    onrejected?: ((reason: unknown) => TResult2 | PromiseLike<TResult2>) | null,
  ): PromiseLike<TResult1 | TResult2> {
    return Promise.resolve({ data: this.resolve(), error: null }).then(
      onfulfilled,
      onrejected,
    );
  }

  private resolve(): unknown {
    if (this.mode === 'update' && this.table === 'notifications') {
      const current = this.store.notification;
      if (!current) return [];
      if (
        'attempts' in this.filters &&
        current.attempts !== this.filters.attempts
      ) {
        return [];
      }
      Object.assign(current, this.patch);
      this.store.updates.push({ ...this.patch });
      return [{ id: current.id }];
    }
    if (this.mode === 'delete' && this.table === 'device_tokens') {
      this.store.tokens = [];
      return [];
    }
    if (this.table === 'device_tokens') {
      return this.store.tokens.map((token) => ({ token }));
    }
    return [];
  }
}

function fakeDeps(options: {
  notification?: StoredNotification | null;
  tokens?: string[];
  userId?: string | null;
  sendResult?: { ok: boolean; errorCode?: string };
  sentPayloads?: { token: string }[];
}): HandlerDeps {
  const store = {
    notification: options.notification ?? null,
    tokens: options.tokens ?? [],
    updates: [] as Record<string, unknown>[],
  };
  const client = {
    from: (table: string) => new FakeQuery(store, table),
  };
  return {
    serviceKey: 'service-key',
    supabaseUrl: 'https://example.supabase.co',
    serviceClient: client as unknown as HandlerDeps['serviceClient'],
    verifyUser: (jwt: string) => Promise.resolve(jwt === 'user-jwt' ? (options.userId ?? 'user-1') : null),
    getAccessToken: () => Promise.resolve('access-token'),
    send: (_token: string, payload: { token: string }) => {
      options.sentPayloads?.push({ token: payload.token });
      return Promise.resolve(options.sendResult ?? { ok: true });
    },
  };
}

function request(
  body: unknown,
  authorization?: string,
): Request {
  return new Request('https://example/functions/v1/send-push', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      ...(authorization ? { Authorization: authorization } : {}),
    },
    body: JSON.stringify(body),
  });
}

Deno.test('handler rejects missing and invalid authorization', async () => {
  const deps = fakeDeps({ notification: row() });
  assertEquals((await handleRequest(request({ notification_id: 'n1' }), deps)).status, 401);
  assertEquals(
    (await handleRequest(request({ notification_id: 'n1' }, 'Bearer bad'), deps)).status,
    401,
  );
});

Deno.test('handler dry-run is owner/service only and does not mutate', async () => {
  const notification = row({ status: 'pending' }) as StoredNotification;
  const sent: { token: string }[] = [];
  const deps = fakeDeps({ notification, tokens: ['tok'], sentPayloads: sent });
  const body = { notification_id: 'notif-1', dry_run: true };

  const outsider = await handleRequest(request(body, 'Bearer user-jwt'), {
    ...deps,
    verifyUser: () => Promise.resolve('someone-else'),
  });
  assertEquals(outsider.status, 403);

  const ok = await handleRequest(request(body, 'Bearer service-key'), deps);
  assertEquals(ok.status, 200);
  const parsed = (await ok.json()) as { payloads: unknown[] };
  assertEquals(parsed.payloads.length, 1);
  assertEquals(notification.status, 'pending');
  assertEquals(sent.length, 0);
});

Deno.test('handler returns 404 for unknown notifications', async () => {
  const deps = fakeDeps({ notification: null });
  const res = await handleRequest(
    request({ notification_id: 'missing' }, 'Bearer service-key'),
    deps,
  );
  assertEquals(res.status, 404);
});

Deno.test('handler forbids non-dry-run sends from user JWTs', async () => {
  const notification = row({ status: 'pending' }) as StoredNotification;
  const deps = fakeDeps({ notification, tokens: ['tok'] });
  const res = await handleRequest(
    request({ notification_id: 'notif-1' }, 'Bearer user-jwt'),
    deps,
  );
  assertEquals(res.status, 403);
  assertEquals(notification.status, 'pending');
});

Deno.test('handler does not re-send already-sent notifications', async () => {
  const notification = row({ status: 'sent', attempts: 1 }) as StoredNotification;
  const sent: { token: string }[] = [];
  const deps = fakeDeps({ notification, tokens: ['tok'], sentPayloads: sent });
  const res = await handleRequest(
    request({ notification_id: 'notif-1' }, 'Bearer service-key'),
    deps,
  );
  assertEquals(res.status, 200);
  assertEquals(sent.length, 0);
});

Deno.test('handler marks no-token notifications skipped and sends otherwise', async () => {
  const skipped = row({ status: 'pending' }) as StoredNotification;
  const skippedDeps = fakeDeps({ notification: skipped, tokens: [] });
  const skippedRes = await handleRequest(
    request({ notification_id: 'notif-1' }, 'Bearer service-key'),
    skippedDeps,
  );
  assertEquals(skippedRes.status, 200);
  assertEquals(skipped.status, 'skipped');

  const fresh = row({ status: 'pending' }) as StoredNotification;
  const sent: { token: string }[] = [];
  const okDeps = fakeDeps({ notification: fresh, tokens: ['tok'], sentPayloads: sent });
  const okRes = await handleRequest(
    request({ notification_id: 'notif-1' }, 'Bearer service-key'),
    okDeps,
  );
  assertEquals(okRes.status, 200);
  assertEquals(sent.length, 1);
  assertEquals(fresh.status, 'sent');
  assertEquals(fresh.attempts, 1);
});

Deno.test('handler prunes unregistered tokens and reports failure', async () => {
  const notification = row({ status: 'pending' }) as StoredNotification;
  const deps = fakeDeps({
    notification,
    tokens: ['dead-token'],
    sendResult: { ok: false, errorCode: 'UNREGISTERED' },
  });
  const res = await handleRequest(
    request({ notification_id: 'notif-1' }, 'Bearer service-key'),
    deps,
  );
  assertEquals(res.status, 502);
  assertEquals(notification.status, 'failed');
});

Deno.test('handler does not burn attempts when FCM is not configured', async () => {
  const notification = row({ status: 'pending', attempts: 2 }) as StoredNotification;
  const deps = fakeDeps({ notification, tokens: ['tok'] });
  const res = await handleRequest(
    request({ notification_id: 'notif-1' }, 'Bearer service-key'),
    { ...deps, getAccessToken: () => Promise.resolve(null) },
  );
  assertEquals(res.status, 503);
  assertEquals(notification.status, 'failed');
  // The CAS claim bumped attempts; the config-error path must restore it.
  assertEquals(notification.attempts, 2);
  const patched = notification as unknown as Record<string, unknown>;
  assertEquals(typeof patched.next_attempt_at, 'string');
  assertEquals(patched.last_error, 'fcm_not_configured');
});
